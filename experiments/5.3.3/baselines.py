"""逐 Rank 输出参考模型的 Ring、AHC 操作，供网络仿真重新计时。

1024 卡 Ring 共有 12,575,744 个操作。保留原函数的切分、分组、循环和
同步次序，只在内存中替换操作存储并去掉独立带宽模型的计时。每个操作
保存一个模板编号及一个 phase，按 Rank 恢复字典。直接运行本文件可用
原始函数逐条校验两种基线，传入 --large 还会分批遍历 1024 卡序列。
"""

import ast
import inspect
import sys
from array import array
from collections import Counter
from pathlib import Path

SOURCE = Path(__file__).resolve().parents[2] / "参考材料" / "HCCL 集合通信算法建模源码"
sys.path.insert(0, str(SOURCE))
from hccl_format.AllReduce.ahc import all_reduce_ahc_format
from hccl_format.AllReduce.ring_allreduce import all_reduce_ring_format
from hccl_format.util import DataType, Topo


FUNCTIONS = {"ring": all_reduce_ring_format, "ahc": all_reduce_ahc_format}
SIGNALS = {"TxAck", "RxAck", "TxDataSignal", "RxDataSignal", "TxWaitDone",
           "RxWaitDone", "Post", "Wait", "PostFinAck", "WaitFinAck"}


def _compact_function(name, emit):
    """按源码的函数名和变量名定位计时段。源码结构变化时停止，避免误删。"""
    original = FUNCTIONS[name]
    module = ast.parse(inspect.getsource(original))
    body = module.body[0].body

    def position(identifier):
        matches = []
        for i, node in enumerate(body):
            if isinstance(node, ast.FunctionDef) and node.name == identifier:
                matches.append(i)
            elif isinstance(node, (ast.AnnAssign, ast.Assign)):
                target = node.target if isinstance(node, ast.AnnAssign) else node.targets[0]
                if isinstance(target, ast.Name) and target.id == identifier:
                    matches.append(i)
        if len(matches) != 1:
            raise RuntimeError(f"{name} 源码结构已改变，无法唯一定位 {identifier}")
        return matches[0]

    if name == "ring":
        # 保留两个阶段的原子操作构造，去掉各自的预调度。
        del body[position("scheduled_ag"):]
        del body[position("stream_times"):position("ops_allgather")]
        writer = body[position("add_op_to")]
        local_stream = "stream[0]"
    else:
        # AHC 的 Post/Wait 每个方向都只有一条源流和一条目的流。
        # 同一源流各次信号依次发生，原计时后的同刻合并不改变序列。
        del body[position("stream_times"):]
        writer = body[position("_append_op")]
        local_stream = "stream_single"

    writer.body = ast.parse(
        "_emit(performer, stage, phase, op_type, src, dst, msg_size, "
        f"{local_stream}, stream_remote, protocol)"
    ).body
    scope = dict(original.__globals__, _emit=emit)
    exec(compile(module, inspect.getfile(original), "exec"), scope)
    return scope[original.__name__]


def generate(name, group, size):
    """group 按服务器分组且 Rank 从 0 连续编号，size 为每卡 FP32 输入字节数。"""
    group = [list(row) for row in group]
    ranks = [r for row in group for r in row]
    if len(group) < 2 or not all(group) or ranks != list(range(len(ranks))):
        raise ValueError("需要至少两台非空服务器，Rank 须从 0 依次排列")
    if size <= 0 or size % 4:
        raise ValueError("每卡输入须为正整数个 FP32 元素")
    if name == "ahc" and any(size % (4 * len(row)) for row in group):
        raise ValueError("AHC 基线需要以完整 FP32 元素等分机内分片")

    # stream 和 stream_remote 用不可变值参与去重，解码时再创建独立列表。
    codes = [array("I") for _ in ranks]
    phases = [array("i") for _ in ranks]
    lookup, templates = {}, []

    def emit(rank, stage, phase, kind, src, dst, length, stream, remote, protocol):
        key = (stage, kind, src, dst, length, stream, tuple(remote), protocol)
        code = lookup.get(key)
        if code is None:
            code = lookup[key] = len(templates)
            # 对应两个原函数末尾的同步消息赋值和 Ring 本地拷贝协议清空。
            op = dict(stage=stage, operation=kind, src=src, dst=dst,
                      msg_size=4 if kind in SIGNALS else length,
                      protocol="" if name == "ring" and kind == "MemCopy" else protocol.value)
            if kind == "EmptyCopy":
                op["during_time"] = 0.0
            templates.append((op, stream, tuple(remote)))
        codes[rank].append(code)
        phases[rank].append(phase)

    generator = _compact_function(name, emit)
    generator("AllReduce", ranks if name == "ring" else group, DataType.FP32,
              size // 4, len(ranks), Topo.MESH)
    del generator, lookup
    for r in ranks:
        ops = []
        for idx, code in enumerate(codes[r]):
            base, stream, remote = templates[code]
            op = base.copy()
            op["index"] = idx
            op["phase"] = phases[r][idx]
            op["stream"] = [stream]
            op["stream_remote"] = list(remote)
            ops.append(op)
        codes[r] = phases[r] = None
        yield ops


def _check(cards, mib, compare=True):
    """比对每一张卡的每一个非计时字段，另核对信号配对和跨机字节数。"""
    size, p = mib * 2**20, sum(cards)
    ids = iter(range(p))
    group = [[next(ids) for _ in range(n)] for n in cards]
    server = [s for s, n in enumerate(cards) for _ in range(n)]
    for name, original in FUNCTIONS.items():
        if compare:
            reference = original("AllReduce", list(range(p)) if name == "ring" else group,
                                 DataType.FP32, size // 4, p, Topo.MESH)["ranks"]
        count = transferred = seen = 0
        for r, ops in enumerate(generate(name, group, size)):
            seen += 1
            count += len(ops)
            if compare and len(ops) != len(reference[str(r)]):
                raise AssertionError((name, r, "操作数量不一致"))
            pairs = Counter()
            for i, op in enumerate(ops):
                kind = op["operation"]
                if compare:
                    ref = reference[str(r)][i]
                    expected = {k: v for k, v in ref.items()
                                if k not in ("start_time", "end_time", "alg_bw", "during_time")
                                or (k == "during_time" and kind == "EmptyCopy")}
                    if op != expected:
                        raise AssertionError((name, r, i, op, expected))
                if kind == "Post":
                    pairs[op["stream"][0], op["stream_remote"][0]] += 1
                if kind == "Wait":
                    pairs[op["stream_remote"][0], op["stream"][0]] -= 1
                if kind in ("TxWithReduce", "TxAsync") and server[op["src"]] != server[op["dst"]]:
                    transferred += op["msg_size"]
            if any(pairs.values()):
                raise AssertionError((name, r, pairs))
        if seen != p:
            raise AssertionError((name, seen, p))
        if name == "ahc" and transferred != 2 * (len(group) - 1) * size:
            raise AssertionError(("AHC 机间总量", transferred))
        if name == "ring" and count != p * (12 * (p - 1) + 5):
            raise AssertionError(("Ring 操作总数", count))
        print(name, p, mib, count, transferred, "OK", flush=True)


if __name__ == "__main__":
    for case in [([2, 2, 4, 8], 1), ([4] * 4, 1), ([1, 1, 2, 4, 8, 4, 4, 8], 1),
                 ([2, 2, 3, 3], 120), ([3, 5] * 4, 15)]:
        _check(*case)
    if "--large" in sys.argv:
        _check([2, 2, 4, 8] * 64, 1, compare=False)
