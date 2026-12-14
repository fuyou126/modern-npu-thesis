"""第 3.4.3 节扩展实验，Windows x64、CPython 3.12.16。

python -B experiments/3.4.3/ring_batch.py  # 先与原版逐字段比对
python -B experiments/3.4.3/scale.py       # 覆盖 scale_samples.csv 及 scale_results.csv
另含 128 卡原版 Ring 对照实验（ring_full）。三次独立测量同时运行，各自串行。
单项复测如 python -B experiments/3.4.3/scale.py rhd 1024，只打印该组结果。
"""

import csv
import ctypes
import gc
import json
import subprocess
import sys
from statistics import median
from time import perf_counter_ns

from benchmark import HERE, MIB, Algo_AllReduce, algo_operator, count_probes, make_args

SIZES = (64, 128, 256, 512, 1024)
INPUT = 32 * MIB
BATCH = 32
REPEATS = 3


class ProcessMemoryCounters(ctypes.Structure):
    _fields_ = [("cb", ctypes.c_uint32), ("page_faults", ctypes.c_uint32)] + [
        (name, ctypes.c_size_t) for name in (
            "peak_working_set", "working_set", "peak_paged_pool", "paged_pool",
            "peak_nonpaged_pool", "nonpaged_pool", "pagefile", "peak_pagefile")
    ]


def peak_working_set():
    """当前独立测量进程自启动至今的峰值工作集，单位为字节。"""
    info = ProcessMemoryCounters()
    info.cb = ctypes.sizeof(info)
    kernel = ctypes.WinDLL("kernel32", use_last_error=True)
    if not kernel.K32GetProcessMemoryInfo(ctypes.c_void_p(-1), ctypes.byref(info), info.cb):
        raise ctypes.WinError(ctypes.get_last_error())
    return info.peak_working_set


def measure(algorithm, p):
    if p not in SIZES or algorithm not in ("ring", "ring_full", "rhd"):
        raise ValueError("请选择实验范围内的卡数及算法")
    if algorithm == "ring_full" and p != 128:
        raise ValueError("原版全量 Ring 对照组采用 128 卡")
    ring = algorithm != "rhd"
    batched = algorithm == "ring"
    if batched:
        from ring_batch import run_batch
    algo = Algo_AllReduce.RING if ring else Algo_AllReduce.RHD
    args = make_args(p, INPUT, algo)
    # 用同算法的小用例预热一次，避免解释器冷启动开销。
    warm = make_args(8, INPUT, algo)
    if batched:
        run_batch(warm, range(8))
    else:
        algo_operator(**warm)
    gc.collect()
    width = BATCH if batched else p
    k = p.bit_length() - 1
    expected = 12 * (p - 1) + 5 if ring else 15 * k + 1
    elapsed = records = probes = 0
    finish = None
    for begin in range(0, p, width):
        active = range(begin, min(begin + width, p))
        start = perf_counter_ns()
        result = run_batch(args, active) if batched else algo_operator(**args)
        elapsed += perf_counter_ns() - start
        # 计时之外校验覆盖范围、记录条数、算子完成时刻及接收确认数。
        ranks = result["ranks"]
        assert [int(key) for key, ops in ranks.items() if ops] == list(active)
        assert finish is None or finish == result["time"]
        finish = result["time"]
        for rank in active:
            ops = ranks[str(rank)]
            assert len(ops) == expected
            assert sum(o["operation"] == "DataReceivedAck" for o in ops) == (0 if ring else 2 * k)
            records += len(ops)
        del ops
        if not ring:
            peak = peak_working_set()
            probes = count_probes(ranks)
        del ranks, result
    if ring:
        peak = peak_working_set()
    assert records == p * expected
    return dict(ranks=p, algorithm=algorithm, input_bytes=INPUT, ranks_per_call=width,
                records=records, pair_probes=probes, time_ns=elapsed, peak_ws_bytes=peak)


def repeat(algorithm, p):
    # 各进程串行完成自己的整组建模。并发的三次独立重复不合计时间或内存。
    cmd = [sys.executable, "-B", __file__, "--worker", algorithm, str(p)]
    processes = [subprocess.Popen(cmd, stdout=subprocess.PIPE, text=True)
                 for _ in range(REPEATS)]
    rows = []
    for i, proc in enumerate(processes, 1):
        output, _ = proc.communicate()
        if proc.returncode:
            raise subprocess.CalledProcessError(proc.returncode, cmd)
        row = dict(run=i, **json.loads(output))
        print(row, flush=True)
        rows.append(row)
    return rows


def summarize(rows):
    common = {k: v for k, v in rows[0].items() if k not in ("run", "time_ns", "peak_ws_bytes")}
    assert all(all(row[k] == v for k, v in common.items()) for row in rows)
    return dict(**common, median_s=median(r["time_ns"] for r in rows) / 1e9,
                median_peak_ws_MiB=median(r["peak_ws_bytes"] for r in rows) / MIB)


def save(name, rows):
    with (HERE / name).open("w", newline="", encoding="utf-8") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def main():
    if len(sys.argv) == 4 and sys.argv[1] == "--worker":
        print(json.dumps(measure(sys.argv[2], int(sys.argv[3]))))
    elif len(sys.argv) == 3:
        print(summarize(repeat(sys.argv[1], int(sys.argv[2]))))
    elif len(sys.argv) == 1:
        samples, results = [], []
        cases = [(p, a) for p in reversed(SIZES) for a in ("rhd", "ring")]
        for p, algorithm in cases + [(128, "ring_full")]:
            rows = repeat(algorithm, p)
            samples.extend(rows)
            results.append(summarize(rows))
            save("scale_samples.csv", samples)
            save("scale_results.csv", results)
    else:
        raise SystemExit("Usage: scale.py [ring|rhd|ring_full ranks]")


if __name__ == "__main__":
    main()
