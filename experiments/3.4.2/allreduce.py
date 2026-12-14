"""复现表 3-11 和图 3-5。运行 python -B experiments/3.4.2/allreduce.py。

使用项目内的 hccl_format (c6348ce)，FP16，多机单卡。估算采用 28/25 GB/s，
同轮收发并行，DataReceivedAck 不另计。raw_time_us 和 stream_order_errors
保留源码默认调度的诊断信息，不用于论文耗时。sent_bytes、copy_bytes 和
local_reduce_bytes 按各轮最大字节数累加，等长时即每卡数据量。1024 卡、
64 KiB 时存在空片，这三个字段对应最长路径，而非每卡平均值。
"""
import csv
import gc
import inspect
import sys
from collections import defaultdict
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from unittest.mock import patch

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "参考材料" / "HCCL 集合通信算法建模源码"))
from hccl_format.Operator import AllReduce
from hccl_format.Operator.operator import Algo_AllReduce, DataType, Topo, algo_operator
from hccl_format.util import ACK_US

SIZES = (64 << 10, 1 << 20, 8 << 20, 32 << 20, 128 << 20)
LOCAL_GBPS, REMOTE_GBPS = 28, 25
# Ring 每张卡约有 12p 条操作，将每批的操作数限制在约 24 万条。
RING_BATCH_LIMIT = 240_000
SEND = {"TxAsync", "TxWithReduce"}
SYNC = {"TxAck", "TxWaitDone", "TxDataSignal"}
LOCAL = {"MemCopy", "HcclReduceAsync"}


def adapted(original, **scope):
    """只调整内存中的副本。保留源码的分片、原子操作和调度。"""
    source = inspect.getsource(original)
    if original is AllReduce.all_reduce_ring_format:
        # Ring 各 Rank 独立调度，两阶段之间取最大结束时刻。保留全域分片索引。
        assert source.count("for r in range(p):") == 9
        source = source.replace("for r in range(p):", "for r in batch:")
    else:
        # 配对循环只访问相同端点的后续操作，仍按原顺序判断操作类型和调度状态。
        assert source.count("n_ops = len(ops_seq)") == 1
        assert source.count("range(pos + 1, n_ops)") == 5
        source = source.replace("n_ops = len(ops_seq)", """
    positions = {}
    for j, (_, event) in enumerate(ops_seq):
        positions.setdefault((event.src, event.dst), []).append(j)""")
        source = source.replace("range(pos + 1, n_ops)",
                                "(k for k in positions[op.src, op.dst] if k > pos)")
    # 操作已生成完毕，直接读取其字段，避免 asdict 复制每条记录。
    env = dict(original.__globals__, asdict=vars, **scope)
    exec(compile(source, inspect.getfile(original), "exec"), env)
    return env[original.__name__]


def batches(p, algo, size):
    ring = algo == Algo_AllReduce.RING
    fn = AllReduce.all_reduce_ring_format if ring else AllReduce.all_reduce_rhd_format
    batch = []
    run = adapted(fn, batch=batch)
    group = [[i] for i in range(p)]
    step = max(1, RING_BATCH_LIMIT // (12 * p)) if ring else p
    with patch.object(AllReduce, fn.__name__, run):
        for start in range(0, p, step):
            ranks = range(start, min(start + step, p))
            batch[:] = ranks
            # 分片不等长时，末卡在规约阶段收发量最大。每批带上它以保持全域屏障。
            if ring and size < 128 * p and p - 1 not in ranks:
                batch.append(p - 1)
            result = algo_operator("all_reduce", group, size // 2, data_type=DataType.FP16,
                                   topo=Topo.MESH, algo=algo)
            for r in ranks:
                yield r, result["ranks"][str(r)]
            del result


def measure(case):
    p, algo, size = case
    pending = {}
    sent, copied, reduced = defaultdict(int), defaultdict(int), defaultdict(int)
    raw = total_sent = total_copied = errors = 0
    for r, ops in batches(p, algo, size):
        previous = sync = ignored = rounds = 0
        for i, o in enumerate(ops):
            kind, phase, n = o["operation"], o["phase"], o["msg_size"]
            assert o["index"] == i and o["stream"] == ["masterStream"]
            errors += o["start_time"] < previous - 1e-8
            previous = o["end_time"]
            raw = max(raw, previous)
            if kind == "DataReceivedAck":
                assert algo == Algo_AllReduce.RHD
                ignored += 1
                continue
            src, dst = o["src"], o["dst"]
            if kind in LOCAL:
                assert src == dst == r
                if kind == "MemCopy":
                    total_copied += n
                    copied[phase] = max(copied[phase], n)
                else:
                    reduced[phase] = max(reduced[phase], n)
                continue
            tx = kind in SEND or kind in SYNC
            assert r == (src if tx else dst)
            key = (phase, src, dst, "data" if kind in SEND or kind == "RxAsync" else kind[2:], n)
            if key in pending:
                peer_tx = pending.pop(key)
                assert peer_tx != tx
            else:
                pending[key] = tx
            if kind in SEND:
                rounds += 1
                assert phase == rounds
                total_sent += n
                sent[phase] = max(sent[phase], n)
            elif kind in SYNC:
                sync += 1
            else:
                assert kind in ("RxAsync", "RxAck", "RxWaitDone", "RxDataSignal")
        counts = len(ops) - ignored, rounds, sync
        if r == 0:
            first = counts
        assert counts == first
    assert not pending and total_sent == 2 * (p - 1) * size and total_copied == size
    assert sync == 2 * rounds + (2 if algo == Algo_AllReduce.RING else 0)
    v, c, h = sum(sent.values()), sum(copied.values()), sum(reduced.values())
    if size >= 128 * p:
        assert v * p == total_sent and c * p == size
    transfer_us = v / (REMOTE_GBPS * 1000)
    local_us = (c + h) / (LOCAL_GBPS * 1000)
    estimate = sync * ACK_US + transfer_us + local_us
    return (p, algo.name.lower(), size, LOCAL_GBPS, REMOTE_GBPS, *counts, v, c, h, sync * ACK_US,
            transfer_us, local_us, estimate, raw, errors)


def main():
    cases = [(2**k, algo, size) for k in range(5, 11)
             for algo in (Algo_AllReduce.RING, Algo_AllReduce.RHD) for size in SIZES]
    with ProcessPoolExecutor(max_workers=4, initializer=gc.disable) as pool:
        rows = []
        for row in pool.map(measure, cases):
            rows.append(row)
            print(*row[:3], f"{row[14]:.3f} us", flush=True)
    with (HERE / "results.csv").open("w", encoding="utf-8", newline="") as f:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow("ranks algorithm input_bytes local_GBps remote_GBps ops_per_rank rounds "
                        "sync_count sent_bytes copy_bytes local_reduce_bytes sync_us transfer_us "
                        "local_us estimate_us raw_time_us stream_order_errors".split())
        writer.writerows(rows)


if __name__ == "__main__":
    main()
