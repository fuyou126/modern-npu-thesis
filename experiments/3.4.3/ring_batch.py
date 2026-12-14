"""第 3.4.3 节的等长分片 Ring 实验适配器。直接执行本文件可校验结果。"""

import inspect
import sys
from pathlib import Path

SOURCE = Path(__file__).resolve().parents[2] / "参考材料" / "HCCL 集合通信算法建模源码"
if str(SOURCE) not in sys.path:
    sys.path.insert(0, str(SOURCE))
from hccl_format.AllReduce.ring_allreduce import all_reduce_ring_format
from hccl_format.Operator.operator import Algo_AllReduce, DataType, algo_operator

BATCH_SIZE = 32


def _compile_batch():
    """仅在独立命名空间内限制 Rank 遍历范围，不改动组件文件或已导入的模块。"""
    source = inspect.getsource(all_reduce_ring_format)
    changes = [
        ("def all_reduce_ring_format(", "def all_reduce_ring_format(active, ", 1),
        ("for r in range(p):", "for r in active:", 9),
    ]
    # 保留全域分片表和全局片号。只轮转本批的索引，避免各批重复更新 p 个片号。
    for name in ("rx_slice_index", "tx_slice_index"):
        changes.append((f"[(idx + p - 1) % p for idx in {name}]",
                        f"{{r: ({name}[r] + p - 1) % p for r in active}}", 1))
    for old, new, expected in changes:
        if source.count(old) != expected:
            raise RuntimeError(f"Ring 源码已变动，请核对分批逻辑：{old}")
        source = source.replace(old, new)
    namespace = all_reduce_ring_format.__globals__.copy()
    exec(compile(source, "<ring_batch>", "exec"), namespace)
    return namespace["all_reduce_ring_format"]


_batch_format = _compile_batch()


def run_batch(args, active):
    """按完整通信域调度 active 内的 Rank，返回批外序列为空的原格式结果。"""
    group = args["group"]
    p = len(group)
    if (args["comm_name"] != "all_reduce" or args["algo"] != Algo_AllReduce.RING
            or args["data_type"] != DataType.FP16 or p < 2
            or any(row != [i] for i, row in enumerate(group))):
        raise ValueError("本实验只适用于连续编号、多机单卡的 FP16 Ring AllReduce")
    # 等长分片保证各卡 ReduceScatter 结束时刻一致，批内最大值等于全局最大值。
    if args["count"] <= 0 or (2 * args["count"]) % (128 * p):
        raise ValueError("每个分片须等长且按 128 字节对齐")
    if (not isinstance(active, range) or not 0 < len(active) <= BATCH_SIZE
            or active.step != 1 or active.start < 0 or active.stop > p):
        raise ValueError("active 必须是域内至多 32 个连续 Rank 的非空 range")
    return _batch_format(active, comm_name="AllReduce", group=[row[0] for row in group],
                         datatype=args["data_type"], count=args["count"], device=p,
                         topo=args["topo"], start_time=args.get("start_time", 0.0))


if __name__ == "__main__":
    from benchmark import make_args, MIB

    for p in (64, 128):
        args = make_args(p, 32 * MIB, Algo_AllReduce.RING)
        reference = algo_operator(**args)
        for start in range(0, p, BATCH_SIZE):
            active = range(start, min(start + BATCH_SIZE, p))
            result = run_batch(args, active)
            expected = dict(reference, ranks={
                str(i): reference["ranks"][str(i)] if i in active else [] for i in range(p)
            })
            if result != expected:
                raise AssertionError(f"{p} 卡 {active} 与原始输出不一致")
            del result, expected
        total = sum(map(len, reference["ranks"].values()))
        print(f"{p} ranks, {total} records: all fields match")
        del reference
