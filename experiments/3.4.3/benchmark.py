"""在 CPython 3.12.16 环境中执行 python -B experiments/3.4.3/benchmark.py。

第 3.4.3 节实验采用 Windows 11 x64、i9-13900HX、16 GiB 内存，
直接导入所附 hccl_format（c6348ce）。仅依赖标准库。计时结束后另测内存，
tracemalloc 会显著放慢 RHD 的配对循环，全部测试需数分钟。
脚本会更新同目录的 samples.csv（逐次计时）和 results.csv（汇总结果）。
"""

import csv
import gc
import sys
import tracemalloc
from collections import defaultdict, deque
from pathlib import Path
from statistics import median
from time import perf_counter_ns

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "参考材料" / "HCCL 集合通信算法建模源码"))
from hccl_format.Operator.operator import Algo_AllReduce, DataType, Topo, algo_operator

MIB = 1 << 20
ALGORITHMS = (Algo_AllReduce.RING, Algo_AllReduce.RHD)
WARMUP, REPEATS = 3, 15


def count_probes(ranks):
    """按 rhd.py 的 Rank 顺序还原配对循环访问的候选位置总数，独立于计时。"""
    counterpart = {"TxAsync": "RxAsync", "TxAck": "RxAck", "TxWaitDone": "RxWaitDone"}
    ops = [op for seq in ranks.values() for op in seq]
    positions = defaultdict(deque)
    for i, op in enumerate(ops):
        if op["operation"] in counterpart.values():
            positions[op["operation"], op["src"], op["dst"]].append(i)
    probes = 0
    for i, op in enumerate(ops):
        if op["operation"] in counterpart:
            queue = positions[counterpart[op["operation"]], op["src"], op["dst"]]
            # 源码从 i+1 向后逐项检查，跳过已调度的记录，找不到则查到末尾。
            while queue and queue[0] <= i:
                queue.popleft()
            end = queue.popleft() if queue else len(ops) - 1
            probes += end - i
    return probes


def make_args(p, size, algo):
    group = [[rank] for rank in range(p)]
    return dict(comm_name="all_reduce", group=group, count=size // 2,
                data_type=DataType.FP16, topo=Topo.MESH, algo=algo)


def timed_runs(cases):
    samples = {case: [] for case in cases}
    # 同一 p 下轮换测试顺序，避免始终先测同一算法或数据量。
    for i in range(WARMUP + REPEATS):
        offset = i % len(cases)
        for case in cases[offset:] + cases[:offset]:
            args = make_args(*case)
            gc.collect()
            start = perf_counter_ns()
            result = algo_operator(**args)
            elapsed = perf_counter_ns() - start
            del result
            if i >= WARMUP:
                samples[case].append(elapsed)
    return samples


def profile(case, samples):
    p, size, algo = case
    args = make_args(*case)
    gc.collect()
    tracemalloc.start()
    try:
        result = algo_operator(**args)
        peak = tracemalloc.get_traced_memory()[1]
    finally:
        tracemalloc.stop()
    ranks = result["ranks"]
    assert list(ranks) == [str(i) for i in range(p)]
    k = p.bit_length() - 1
    assert p == 2 ** k and size % (128 * p) == 0
    ring = algo == Algo_AllReduce.RING
    expected = 12 * (p - 1) + 5 if ring else 15 * k + 1
    for ops in ranks.values():
        assert len(ops) == expected
        assert sum(o["operation"] == "DataReceivedAck" for o in ops) == (0 if ring else 2 * k)
    return dict(ranks=p, input_bytes=size, algorithm=algo.name.lower(),
                records=sum(map(len, ranks.values())),
                median_ms=median(samples) / 1e6, peak_bytes=peak, peak_MiB=peak / MIB,
                pair_probes=0 if ring else count_probes(ranks))


def write_csv(name, rows):
    with (HERE / name).open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def main():
    samples = {}
    for p in (4, 8, 16, 32, 64, 128):
        sizes = (64 * 1024, MIB, 8 * MIB, 32 * MIB, 128 * MIB) if p == 16 else (32 * MIB,)
        cases = [(p, size, algo) for size in sizes for algo in ALGORITHMS]
        samples.update(timed_runs(cases))
        for case in cases:
            print(case, median(samples[case]) / 1e6, "ms", flush=True)
    write_csv("samples.csv", [
        dict(ranks=p, input_bytes=size, algorithm=algo.name.lower(), run=i, time_ns=t)
        for (p, size, algo), values in samples.items() for i, t in enumerate(values, 1)
    ])
    rows = []
    for case, times in samples.items():
        rows.append(profile(case, times))
        print(rows[-1], flush=True)
    write_csv("results.csv", rows)


if __name__ == "__main__":
    main()
