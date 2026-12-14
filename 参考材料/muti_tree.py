from collections import defaultdict, deque
from dataclasses import asdict
from fractions import Fraction
from functools import reduce
import json
from math import gcd
import os
from typing import List, Dict, Sequence, Tuple
from hccl_format import util
from hccl_format.util import _dtype_bytes, DataType, Topo, Operation, BandWidth, Protocol



def all_reduce_muti_tree_format(comm_name: str,
                                group: List,
                                datatype: DataType,
                                count: int,
                                device: int,
                                topo: Topo,
                                out_filename: str = None,
                                start_time: float = 0.0) -> Dict:
    """

    """
    algo_name = "muti_tree"
    if not isinstance(group, (list, tuple)) or not group:
        raise ValueError("group 必须包含至少两台服务器")
    group = group if isinstance(group[0], (list, tuple)) else [group]
    if len(group) < 2:
        raise ValueError("group 必须包含至少两台服务器")
    if any(not isinstance(server, (list, tuple)) or not server for server in group):
        raise ValueError("每台服务器必须包含至少一个 rank")
    ranks = [rank for server in group for rank in server]
    if any(type(rank) is not int for rank in ranks) or len(set(ranks)) != len(ranks):
        raise ValueError("group 必须使用唯一的整数 rank")
    if type(device) is not int or device != len(ranks):
        raise ValueError("device 必须等于 group 的 rank 总数")
    if type(count) is not int or count <= 0:
        raise ValueError("count 必须是正整数")
    tree_num, father, child, tree_data_count = generate_trees(group, count)

    # constants
    ACK_US = util.ACK_US
    BANDWIDTH_GIB_S_level0 = BandWidth.level0.value
    BANDWIDTH_GIB_S_level1 = BandWidth.level1.value

    unit_bytes = _dtype_bytes(datatype)

    def get_send_matrix(m, n, data_size):
        send = [i * data_size // m for i in range(m + 1)]
        recv = [j * data_size // n for j in range(n + 1)]

        return [
            [
                max(0, min(send[i + 1], recv[j + 1])
                    - max(send[i], recv[j]))
                for j in range(n)
            ]
            for i in range(m)
        ]

    def get_recv_count(n, data_size):
        return {
            i: (i + 1) * data_size // n - i * data_size // n
            for i in range(n)
        }

    def get_intra_ranks(group, i):
        for ranks in group:
            if i in ranks:
                idx = ranks.index(i)
                return ranks[idx + 1:] + ranks[:idx]

    rank_ops: Dict[int, List[Operation]] = {rank: [] for rank in ranks}

    def master_stream() -> str:
        return "masterStream"

    # 每条 Operation 仅绑定 1 个本地 stream；多本地流在加入时拆分
    def _append_op(performer: int, stage: int, phase: int, op_type: str, src: int, dst: int,
                   msg_size: int, stream_single: str, stream_remote: List[str], protocol: Protocol = Protocol.RoCE):
        op = Operation(
            index=len(rank_ops[performer]),
            stage=stage,
            phase=phase,
            stream=[stream_single],
            stream_remote=list(stream_remote),
            operation=op_type,
            src=src,
            dst=dst,
            msg_size=msg_size,
            start_time=0.0,
            end_time=0.0,
            during_time=0.0,
            alg_bw=0.0,
            protocol=protocol.value
        )
        rank_ops[performer].append(op)

    def add_op(performer: int, stage: int, phase: int, op_type: str, src: int, dst: int,
               msg_size: int, stream: List[str], stream_remote: List[str], protocol: Protocol = Protocol.RoCE):
        local_streams = list(stream) if stream else [master_stream()]
        for s in local_streams:
            _append_op(performer, stage, phase, op_type, src, dst, msg_size, s, stream_remote, protocol)

    # -------- 组内 ReduceScatter -----------
    stage = 0

    for server in group:
        card_num = len(server)

        # 计算当前服务器在每棵树上的数据分配情况。
        # tree_recv_counts[t][i] 表示：
        # 当前服务器第 i 张卡在第 t 棵树上负责的元素数。
        tree_recv_counts = [
            get_recv_count(card_num, tree_data_count[t])
            for t in range(tree_num)
        ]
        for local_idx, r in enumerate(server):
            peers = get_intra_ranks(group, r)
            # 1. 将当前 rank 自己负责的数据片复制到归约缓冲区。
            for tree in range(tree_num):
                phase = tree + 1
                recv_count = tree_recv_counts[tree][local_idx]
                if recv_count == 0:
                    continue
                add_op(
                    performer=r,
                    stage=stage,
                    phase=phase,
                    op_type="MemCopy",
                    src=r,
                    dst=r,
                    msg_size=recv_count * unit_bytes,
                    stream=[master_stream()],
                    stream_remote=[],
                    protocol=Protocol.HCCS
                )
            # 2. 通知机内其他 rank，本地输入数据已就绪。
            # 所有树共用一次机内 ACK 同步。
            phase = -1
            for remote_rank in peers:
                add_op(
                    performer=r,
                    stage=stage,
                    phase=phase,
                    op_type="TxAck",
                    src=r,
                    dst=remote_rank,
                    msg_size=0,
                    stream=[master_stream()],
                    stream_remote=[],
                    protocol=Protocol.HCCS
                )
            # 3. 等待其他 rank 的输入数据就绪。
            for remote_rank in peers:
                add_op(
                    performer=r,
                    stage=stage,
                    phase=phase,
                    op_type="RxAck",
                    src=remote_rank,
                    dst=r,
                    msg_size=0,
                    stream=[master_stream()],
                    stream_remote=[],
                    protocol=Protocol.HCCS
                )
            # 4. 按树进行机内 ReduceScatter。
            for tree in range(tree_num):
                phase = tree + 1
                recv_count = tree_recv_counts[tree][local_idx]
                # 当前 rank 在这棵树上没有负责的数据。
                if recv_count == 0:
                    continue
                for remote_rank in peers:
                    # 只获取其他 rank 中属于当前 rank
                    # 负责区间的数据，并执行归约。
                    add_op(
                        performer=r,
                        stage=stage,
                        phase=phase,
                        op_type="HcclReduceAsync",
                        src=remote_rank,
                        dst=r,
                        msg_size=recv_count * unit_bytes,
                        stream=[master_stream()],
                        stream_remote=[],
                        protocol=Protocol.HCCS
                    )

    # --------- 将每个Rank的数据Reduce到对应的树的根节点上----------
    stage = 1
    for server in range(len(group)):
        for tree in range(tree_num):
            phase = tree + 1
            # 从孩子节点接收
            server_children = child[server][tree]
            for server_child in server_children:
                m = len(group[server_child])
                n = len(group[server])
                send_matrix = get_send_matrix(m,n, tree_data_count[tree])
                for i in range(m):
                    for j in range(n):
                        if send_matrix[i][j] > 0:
                            send_i = group[server_child][i]
                            recv_j = group[server][j]
                            add_op(performer=recv_j, stage=stage, phase=phase, op_type="TxAck", src=recv_j, dst=send_i,
                                   msg_size=0,stream=[master_stream()], stream_remote=[], protocol=Protocol.RoCE)
                            add_op(performer=recv_j, stage=stage, phase=phase, op_type="RxAsync", src=send_i, dst=recv_j,
                                   msg_size=send_matrix[i][j] * unit_bytes, stream=[master_stream()], stream_remote=[], protocol=Protocol.RoCE)
                            add_op(performer=recv_j, stage=stage, phase=phase, op_type="RxWaitDone", src=send_i, dst=recv_j,
                                   msg_size=0, stream=[master_stream()], stream_remote=[], protocol=Protocol.RoCE)
            # 向父节点发送
            server_fathers = father[server][tree]
            for server_father in server_fathers:
                m = len(group[server])
                n = len(group[server_father])
                send_matrix = get_send_matrix(m,n, tree_data_count[tree])
                for i in range(m):
                    for j in range(n):
                        if send_matrix[i][j] > 0:
                            send_i = group[server][i]
                            recv_j = group[server_father][j]
                            add_op(performer=send_i, stage=stage, phase=phase, op_type="RxAck", src=recv_j, dst=send_i,
                                   msg_size=0, stream=[master_stream()], stream_remote=[], protocol=Protocol.RoCE)
                            add_op(performer=send_i, stage=stage, phase=phase, op_type="TxWithReduce", src=send_i, dst=recv_j,
                                   msg_size=send_matrix[i][j] * unit_bytes, stream=[master_stream()], stream_remote=[],
                                   protocol=Protocol.RoCE)
                            add_op(performer=send_i, stage=stage, phase=phase, op_type="TxWaitDone", src=send_i, dst=recv_j,
                                   msg_size=0, stream=[master_stream()], stream_remote=[], protocol=Protocol.RoCE)

    # --------- 将根节点的数据Broadcast到各个子节点上----------
    stage = 2
    for server in range(len(group)):
        for tree in range(tree_num):
            phase = tree + 1
            # 从父亲节点接收
            server_fathers = father[server][tree]
            for server_father in server_fathers:
                m = len(group[server_father])
                n = len(group[server])
                send_matrix = get_send_matrix(m, n, tree_data_count[tree])
                for i in range(m):
                    for j in range(n):
                        if send_matrix[i][j] > 0:
                            send_i = group[server_father][i]
                            recv_j = group[server][j]
                            add_op(performer=recv_j, stage=stage, phase=phase, op_type="TxAck", src=recv_j, dst=send_i,
                                   msg_size=0, stream=[master_stream()], stream_remote=[], protocol=Protocol.RoCE)
                            add_op(performer=recv_j, stage=stage, phase=phase, op_type="RxAsync", src=send_i,
                                   dst=recv_j,msg_size=send_matrix[i][j] * unit_bytes, stream=[master_stream()], stream_remote=[],
                                   protocol=Protocol.RoCE)
                            add_op(performer=recv_j, stage=stage, phase=phase, op_type="RxWaitDone", src=send_i,
                                   dst=recv_j,msg_size=0, stream=[master_stream()], stream_remote=[], protocol=Protocol.RoCE)

            # 向孩子节点发送
            server_children = child[server][tree]
            for server_child in server_children:
                m = len(group[server])
                n = len(group[server_child])
                send_matrix = get_send_matrix(m, n, tree_data_count[tree])
                for i in range(m):
                    for j in range(n):
                        if send_matrix[i][j] > 0:
                            send_i = group[server][i]
                            recv_j = group[server_child][j]
                            add_op(performer=send_i, stage=stage, phase=phase, op_type="RxAck", src=recv_j, dst=send_i,
                                   msg_size=0, stream=[master_stream()], stream_remote=[], protocol=Protocol.RoCE)
                            add_op(performer=send_i, stage=stage, phase=phase, op_type="TxAsync", src=send_i,
                                   dst=recv_j,msg_size=send_matrix[i][j] * unit_bytes, stream=[master_stream()], stream_remote=[],
                                   protocol=Protocol.RoCE)
                            add_op(performer=send_i, stage=stage, phase=phase, op_type="TxWaitDone", src=send_i,
                                   dst=recv_j,msg_size=0, stream=[master_stream()], stream_remote=[], protocol=Protocol.RoCE)

            # 根 Rank 先转发各自已归约的分片，再进行机内 AllGather。
            if server_fathers or server_children:
                recv_count = get_recv_count(len(group[server]), tree_data_count[tree])
                for r in group[server]:
                    peers = get_intra_ranks(group, r)
                    for remote_rank in peers:
                        add_op(performer=r, stage=stage, phase=phase, op_type="TxAck", src=r,
                               dst=remote_rank,
                               msg_size=0,
                               stream=[master_stream()], stream_remote=[], protocol=Protocol.HCCS)
                    for remote_rank in peers:
                        add_op(performer=r, stage=stage, phase=phase, op_type="RxAck", src=remote_rank,
                               dst=r,
                               msg_size=0,
                               stream=[master_stream()], stream_remote=[], protocol=Protocol.HCCS)
                        add_op(performer=r, stage=stage, phase=phase, op_type="MemCopy", src=remote_rank,
                               dst=r,
                               msg_size=recv_count[group[server].index(remote_rank)] * unit_bytes,
                               stream=[master_stream()], stream_remote=[],
                               protocol=Protocol.HCCS)

    # ---------- 调度 / 计时 ----------
    events = {}
    transmitters = {"TxAck", "TxAsync", "TxWithReduce"}
    receivers = {"RxAck", "RxAsync"}
    paired_operations = transmitters | receivers
    pairs = defaultdict(lambda: ([], []))
    for rank, ops in rank_ops.items():
        for op in ops:
            event = (rank, op.index)
            events[event] = [op]
            if op.operation in paired_operations:
                is_ack = op.operation in ("TxAck", "RxAck")
                key = (op.stage, op.phase, op.protocol, op.src, op.dst, is_ack)
                pairs[key][0 if op.operation in transmitters else 1].append(event)

    ack_senders = {}
    transfer_events = {}
    for key, (senders, receivers_for_pair) in pairs.items():
        if len(senders) != len(receivers_for_pair):
            raise ValueError(f"找不到匹配的通信操作 {key}")
        for sender, receiver in zip(senders, receivers_for_pair):
            send_op = events[sender][0]
            if send_op.operation == "TxAck":
                ack_senders[receiver] = sender
                continue
            recv_op = events[receiver][0]
            if send_op.msg_size != recv_op.msg_size:
                raise ValueError(f"发送和接收的字节数不一致 {key}")
            # 将发送和接收作为同一次传输，等待两端本地流就绪。
            events[sender].append(recv_op)
            del events[receiver]
            transfer_events[receiver] = sender

    successors = defaultdict(list)
    pending = dict.fromkeys(events, 0)

    def add_dependency(before, after):
        successors[before].append(after)
        pending[after] += 1

    for rank, ops in rank_ops.items():
        previous = None
        for op in ops:
            local_event = (rank, op.index)
            event = transfer_events.get(local_event, local_event)
            if previous is not None:
                add_dependency(previous, event)
            previous = event
    for receiver, sender in ack_senders.items():
        add_dependency(sender, receiver)

    start_time = float(start_time)
    ready_at = dict.fromkeys(events, start_time)
    ready = deque(event for event, count in pending.items() if count == 0)
    completed = 0
    max_end = start_time
    synchronization = {"TxAck", "RxAck", "TxWaitDone", "RxWaitDone"}
    bandwidths = {
        Protocol.HCCS.value: BANDWIDTH_GIB_S_level0,
        Protocol.RoCE.value: BANDWIDTH_GIB_S_level1,
    }
    while ready:
        event = ready.popleft()
        op = events[event][0]
        start = ready_at[event]
        if op.operation in synchronization:
            duration, bandwidth = ACK_US, 0.0
            op.msg_size = 4
        else:
            link_bandwidth = bandwidths[op.protocol]
            duration = op.msg_size / (1024 ** 3 * link_bandwidth) * 1_000_000.0
            bandwidth = link_bandwidth if duration > 0 else 0.0
        end = start + duration
        for item in events[event]:
            item.start_time = start
            item.end_time = end
            item.during_time = duration
            item.alg_bw = bandwidth
        max_end = max(max_end, end)
        completed += 1

        for successor in successors[event]:
            # ACK 的两端可以重叠计时，但接收不能在发送之前开始。
            dependency_time = start if ack_senders.get(successor) == event else end
            ready_at[successor] = max(ready_at[successor], dependency_time)
            pending[successor] -= 1
            if pending[successor] == 0:
                ready.append(successor)

    if completed != len(events):
        rank, index = next(event for event, count in pending.items() if count)
        raise ValueError(f"通信操作存在循环依赖，rank {rank} 的操作 {index} 无法调度")
    total_time = max_end - start_time

    # ---------- 输出 JSON ----------
    ranks_dict = {str(rank): [asdict(op) for op in ops] for rank, ops in rank_ops.items()}

    result = {
        "comm_name": comm_name,
        "algo_name": algo_name,
        "group": group,
        "datatype": datatype.name,
        "count": count,
        "device": device,
        "topo": topo.name,
        "time": total_time,
        "ranks": ranks_dict
    }

    if out_filename:
        os.makedirs("output", exist_ok=True)
        with open(os.path.join("output", out_filename), "w", encoding="utf-8") as f:
            json.dump(result, f, indent=2, ensure_ascii=False)

    return result

def _extra_degree_budgets(ports, count, lower, degree_cap):
    # Each server sends and receives count elements even when it is always a leaf.
    # 840 is the LCM of the supported port counts, so all integer loads are exact in ticks.
    ticks_per_element = 840
    needed = (len(ports) - 2) * count
    max_extra = degree_cap * count

    def at(ticks):
        return [min(max_extra, ticks * port // ticks_per_element - count) for port in ports]

    left = (count * lower.numerator * ticks_per_element + lower.denominator - 1) // lower.denominator
    budgets = at(left)
    if sum(budgets) >= needed:
        return budgets

    # One element time on the slowest server covers all integer rounding.
    right = left + ticks_per_element // min(ports)
    while left + 1 < right:
        middle = (left + right) // 2
        if sum(at(middle)) >= needed:
            right = middle
        else:
            left = middle
    return at(right)


def _allocate_extra_degrees(budgets, needed):
    """Apportion the load within the server budgets, rounding cumulative quotas."""
    if needed == 0:
        return [0] * len(budgets)
    available = sum(budgets)
    if available == needed:
        return budgets
    prefix = assigned = 0
    extras = []
    for budget in budgets:
        prefix += budget
        next_assigned = prefix * needed // available
        extras.append(next_assigned - assigned)
        assigned = next_assigned
    return extras


def _fill_tree_degrees(minimums, maximums, needed):
    # Concentrate extra degrees on high-fanout nodes before building the tree by level.
    needed -= sum(minimums)
    for server in sorted(range(len(maximums)), key=maximums.__getitem__, reverse=True):
        increase = min(needed, maximums[server] - minimums[server])
        minimums[server] += increase
        needed -= increase
        if needed == 0:
            break
    return minimums


def _split_degree_load(extras, units, per_tree, cap):
    """Yield bounded integer degree vectors with their integer slice sizes."""
    while units:
        # Enforce 0 <= load - size * degree <= (units - size) * cap for each server.
        # With size == 1 the bounds always admit an integer vector of sum per_tree.
        size = max(1, units // 3)
        while True:
            capacity_left = (units - size) * cap
            minimums = [max(0, (load - capacity_left + size - 1) // size) for load in extras]
            maximums = [min(cap, load // size) for load in extras]
            if (sum(minimums) <= per_tree <= sum(maximums)
                    and all(low <= high for low, high in zip(minimums, maximums))):
                break
            size //= 2
        row = _fill_tree_degrees(minimums, maximums, per_tree)
        # Coalesce consecutive units for which the same tree is still feasible.
        size = units
        for load, degree in zip(extras, row):
            if degree:
                size = min(size, load // degree)
            if degree < cap:
                size = min(size, (units * cap - load) // (cap - degree))
        yield [degree + 1 for degree in row], size
        extras = [load - size * degree for load, degree in zip(extras, row)]
        units -= size


def _build_tree(degrees: Sequence[int], rotation: int) -> Tuple[List[int], int]:
    """Build by decreasing degree and return the parents and tree height."""
    server_count = len(degrees)
    order = sorted(range(server_count), key=lambda server: (-degrees[server], (server - rotation) % server_count))
    parents = [-1] * server_count
    depths = [0] * server_count
    first_child = 1
    for position, server in enumerate(order):
        # Every non-root server has already used one edge to connect to its parent.
        child_count = degrees[server] - (position != 0)
        next_child = first_child + child_count
        for index in range(first_child, next_child):
            child = order[index]
            parents[child] = server
            depths[child] = depths[server] + 1
        first_child = next_child
    return parents, depths[order[-1]]


def generate_trees(group: Sequence[Sequence[int]], count: int):
    """Build server trees minimizing max_i(sum_t(count_t * degree_it) / ports_i).

    The objective assumes independent, equal-speed, full-duplex ports with
    perfect traffic sharing within each server. Father and child are indexed
    by server, then tree. A root has an empty father list. The final list
    contains the positive element count for every tree.
    """
    ports = [len(server) for server in group]
    server_count = len(ports)
    if server_count < 2 or any(not 1 <= port <= 8 for port in ports):
        raise ValueError("group 必须包含至少两台服务器，每台服务器有 1 到 8 张卡")
    if type(count) is not int or count <= 0:
        raise ValueError("count 必须是正整数")

    per_tree = server_count - 2
    # A path takes at most 2*count in the port model, so no optimum needs degree > 16.
    cap = min(per_tree, 15)
    lower = max(Fraction(1, min(ports)), Fraction(2 * (server_count - 1), sum(ports)))
    budgets = _extra_degree_budgets(ports, count, lower, cap)
    father = [[] for _ in ports]
    child = [[] for _ in ports]
    sizes = []

    def append_tree(parents, size):
        tree_index = len(sizes)
        sizes.append(size)
        for server, parent in enumerate(parents):
            father[server].append([] if parent == -1 else [parent])
            child[server].append([])
        for server, parent in enumerate(parents):
            if parent != -1:
                child[parent][tree_index].append(server)

    single_caps = [budget // count for budget in budgets]
    if sum(single_caps) >= per_tree:
        row = _fill_tree_degrees([0] * server_count, single_caps, per_tree)
        parents, height = _build_tree([degree + 1 for degree in row], 0)
        if count == 1 or height <= server_count.bit_length():
            append_tree(parents, count)
            return len(sizes), father, child, sizes

    def append_forest(extras, units, repeats):
        for row, weight in _split_degree_load(extras, units, per_tree, cap):
            parents, _ = _build_tree(row, len(sizes) % server_count)
            append_tree(parents, weight * repeats)

    # Plan the bulk on a small exact block instead of scaling work with the tensor size.
    block = lower.denominator // reduce(gcd, ports, lower.denominator)
    block = 2 if block == 1 else block
    repeats, tail = divmod(count, block)
    if repeats > 1:
        block_budgets = [
            min(cap * block, port * block * lower.numerator // lower.denominator - block)
            for port in ports
        ]
        bulk = _allocate_extra_degrees(block_budgets, block * per_tree)
        blocks_to_move = 1
        while repeats > 1:
            tail_budgets = [min(cap * tail, budget - repeats * load) for budget, load in zip(budgets, bulk)]
            if sum(tail_budgets) >= tail * per_tree:
                append_forest(bulk, block, repeats)
                if tail:
                    append_forest(_allocate_extra_degrees(tail_budgets, tail * per_tree), tail, 1)
                return len(sizes), father, child, sizes
            # Increase the tail when its per-element degree cap leaves too little usable budget.
            repeats -= blocks_to_move
            tail += blocks_to_move * block
            blocks_to_move *= 2

    append_forest(_allocate_extra_degrees(budgets, count * per_tree), count, 1)
    return len(sizes), father, child, sizes
