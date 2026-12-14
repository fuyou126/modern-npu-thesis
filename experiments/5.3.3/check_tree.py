"""Replay the unmodified multi-tree model, tracking the input ranks of each shard."""
from collections import Counter, defaultdict, deque


def _require(ok, *context):
    if not ok:
        raise ValueError(context)


def _partition(group, length):
    """以所有服务器分片的共同切点划分一棵树内不可再分的区间。"""
    boundaries = {len(row): [i * length // len(row) for i in range(len(row) + 1)]
                  for row in group}
    cuts = sorted(set().union(*boundaries.values()))
    index = {x: i for i, x in enumerate(cuts)}
    owned = {}
    for row in group:
        b = boundaries[len(row)]
        for r, a, z in zip(row, b, b[1:]):
            owned[r] = range(index[a], index[z])
    return cuts, owned


def _trees(group, host, phases, ranks):
    """由上行发送记录反推父节点，再自底向上求每个子树应含的 Rank。"""
    parents = {t: {} for t in phases}
    incoming = Counter()
    for ops in ranks.values():
        for op in ops:
            if op["operation"] not in ("TxWithReduce", "TxAsync"):
                continue
            stage, t, a, b = op["stage"], op["phase"], op["src"], op["dst"]
            _require(t in phases and a in host and b in host, "无效的发送端点或树编号", op)
            incoming[stage, t, b] += 1
            if stage == 1:
                parent = parents[t].setdefault(host[a], host[b])
                _require(parent == host[b] and parent != host[a], "父节点冲突", op)
    expected = {}
    for t, parent in parents.items():
        _require(len(parent) == len(group) - 1, "树的根节点数不为 1", t)
        children = Counter(parent.values())
        masks = [sum(1 << r for r in row) for row in group]
        leaves = deque(i for i in range(len(group)) if not children[i])
        while leaves:
            i = leaves.popleft()
            if i in parent:
                j = parent[i]
                masks[j] |= masks[i]
                children[j] -= 1
                if not children[j]:
                    leaves.append(j)
        _require(not any(children.values()), "服务器间存在环", t)
        expected[t] = masks
    return parents, expected, incoming


def _events(r, ops, group, host, partitions):
    """校验机内操作与机间三元组，将收发两端归一为同一个事件。"""
    row = group[host[r]]
    at = row.index(r)
    peers = row[at + 1:] + row[:at]
    pos = 0

    def take(stage, t, kind, a, b, length, protocol="HCCS"):
        nonlocal pos
        _require(pos < len(ops), "操作缺失", r, pos, kind)
        op = ops[pos]
        expected = (stage, t, kind, a, b, length, protocol)
        actual = (op["stage"], op["phase"], op["operation"], op["src"],
                  op["dst"], op["msg_size"], op["protocol"])
        _require(actual == expected and op["stream"] == ["masterStream"]
                 and not op["stream_remote"], "操作不符", r, pos, actual, expected)
        pos += 1
        return stage, t, kind, a, b

    def nbytes(t, card):
        cuts, owned = partitions[t]
        span = owned[card]
        return 4 * (cuts[span.stop] - cuts[span.start])

    for t in partitions:
        if nbytes(t, r):
            yield take(0, t, "MemCopy", r, r, nbytes(t, r))
    for a in peers:
        yield take(0, -1, "TxAck", r, a, 4)
    for a in peers:
        yield take(0, -1, "RxAck", a, r, 4)
    for t in partitions:
        if nbytes(t, r):
            for a in peers:
                yield take(0, t, "HcclReduceAsync", a, r, nbytes(t, r))

    last_stage, gathered = 1, set()
    while pos < len(ops):
        op = ops[pos]
        stage, t = op["stage"], op["phase"]
        _require(last_stage <= stage <= 2 and t in partitions and t not in gathered,
                 "阶段倒置或分发后仍有操作", r, pos, stage, t)
        last_stage = stage
        if op["protocol"] == "HCCS":
            _require(stage == 2 and peers, "意外的机内操作", r, pos)
            gathered.add(t)
            for a in peers:
                yield take(2, t, "TxAck", r, a, 4)
            for a in peers:
                yield take(2, t, "RxAck", a, r, 4)
                yield take(2, t, "MemCopy", a, r, nbytes(t, a))
            continue

        _require(pos + 2 < len(ops), "机间三元组不完整", r, pos)
        data = ops[pos + 1]
        a, b = data["src"], data["dst"]
        _require(a in host and b in host and host[a] != host[b] and r in (a, b),
                 "机间端点错误", r, pos)
        cuts, owned = partitions[t]
        x = max(owned[a].start, owned[b].start)
        y = min(owned[a].stop, owned[b].stop)
        _require(x < y, "空交集上发生传输", r, pos)
        tx = "TxWithReduce" if stage == 1 else "TxAsync"
        take(stage, t, "RxAck" if r == a else "TxAck", b, a, 4, "RoCE v2")
        take(stage, t, tx if r == a else "RxAsync", a, b, 4 * (cuts[y] - cuts[x]), "RoCE v2")
        take(stage, t, "TxWaitDone" if r == a else "RxWaitDone", a, b, 4, "RoCE v2")
        yield stage, t, tx, a, b
    _require(not peers or len(gathered) == len(partitions), "缺失机内 AllGather", r)


def check(group, size, lengths, ranks):
    """逐卡校验，一次只保留各主流队首事件。size 为字节，lengths 为元素数。"""
    group = [list(row) for row in group]
    p = sum(map(len, group))
    host = {r: s for s, row in enumerate(group) for r in row}
    _require(len(group) >= 2 and all(group) and set(host) == set(range(p))
             and set(ranks) == set(map(str, host)), "通信域或 Rank 不完整")
    _require(lengths and min(lengths) > 0 and 4 * sum(lengths) == size, "树分片总长不符")
    partitions = {t: _partition(group, length) for t, length in enumerate(lengths, 1)}
    parents, subtree, incoming = _trees(group, host, partitions, ranks)
    full = (1 << p) - 1
    state = {r: {t: [0] * (len(cuts) - 1) for t, (cuts, _) in partitions.items()}
             for r in host}
    streams = {r: _events(r, ranks[str(r)], group, host, partitions) for r in host}
    head = {r: next(streams[r], None) for r in host}
    ready = deque(host)
    signals = defaultdict(deque)
    covered = defaultdict(int)
    transfers = inter_bytes = 0

    def advance(r):
        head[r] = next(streams[r], None)
        if head[r] is not None:
            ready.append(r)

    while ready:
        r = ready.popleft()
        if head[r] is None:
            continue
        stage, t, kind, a, b = head[r]
        if kind == "TxAck":
            # 机内 ACK 异步投递，同一有向卡对必须按先后顺序消费。
            signals[a, b].append((stage, t))
            ready.append(b)
        elif kind == "RxAck":
            if not signals[a, b]:
                continue
            _require(signals[a, b].popleft() == (stage, t), "机内 ACK 错配", head[r])
        elif stage == 0:
            for i in partitions[t][1][b]:
                previous = state[b][t][i]
                _require((previous == 0) == (kind == "MemCopy") and not previous & (1 << a),
                         "机内规约缺失初始化或重复来源", head[r], i)
                state[b][t][i] = previous | (1 << a)
        elif kind == "MemCopy":
            for i in partitions[t][1][a]:
                _require(state[a][t][i] == full and not state[b][t][i],
                         "机内分发不完整或重复写入", head[r], i)
                state[b][t][i] = full
        else:
            # 机间 ACK 与随后的数据操作之间没有其他操作。两端共同就绪才推进。
            if head[a] != head[b]:
                continue
            _require(not incoming[stage, t, a], "收齐前提前转发", head[r])
            incoming[stage, t, b] -= 1
            child, parent = (host[a], host[b]) if stage == 1 else (host[b], host[a])
            _require(parents[t].get(child) == parent, "广播未沿原树反向执行", head[r])
            cuts, owned = partitions[t]
            x = max(owned[a].start, owned[b].start)
            y = min(owned[a].stop, owned[b].stop)
            mask = (1 << y) - (1 << x)
            _require(not covered[stage, t, child] & mask, "同一树边重复发送", head[r])
            covered[stage, t, child] |= mask
            transfers += 1
            inter_bytes += 4 * (cuts[y] - cuts[x])
            for i in range(x, y):
                src, dst = state[a][t][i], state[b][t][i]
                if stage == 1:
                    _require(src == subtree[t][child] and dst and not src & dst,
                             "子树规约不完整或重复", head[r], i)
                    state[b][t][i] = src | dst
                else:
                    _require(src == full and dst == subtree[t][child],
                             "广播的来源不完整或目的分片异常", head[r], i)
                    state[b][t][i] = src
            advance(a)
            advance(b)
            continue
        advance(r)

    blocked = [(r, op) for r, op in head.items() if op is not None]
    _require(not blocked, "队首操作无法配对或存在循环依赖", blocked[:6])
    _require(not any(signals.values()) and not any(incoming.values()), "残留同步或收发操作")
    for t, (cuts, _) in partitions.items():
        for child in parents[t]:
            for stage in (1, 2):
                _require(covered[stage, t, child] == (1 << (len(cuts) - 1)) - 1,
                         "树边未传遍全部区间", t, stage, child)
        for r in host:
            _require(all(v == full for v in state[r][t]), "最终输出缺少贡献", r, t)
    _require(inter_bytes == 2 * (len(group) - 1) * size, "机间字节总量不符")
    return dict(ranks=p, trees=len(lengths), spans=sum(len(c) - 1 for c, _ in partitions.values()),
                transfers=transfers, inter_B=inter_bytes, operations=sum(map(len, ranks.values())))
