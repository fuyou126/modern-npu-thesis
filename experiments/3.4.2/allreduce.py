"""复现第 3.4.2 节。用 python -B allreduce.py 生成结果表和原始序列压缩包。

使用项目所附 hccl_format（c6348ce）。限各卡同时开始、同轮等长、
全双工且无竞争的单流算例。带宽以十进制 GB/s 计，输入以 KiB、MiB 计。
原始序列和 raw_time_us 保留源码默认参数，仅供核对。论文采用 estimate_us，
其操作数、同步次数和耗时均不计 RHD 的 DataReceivedAck。
"""

import csv
import json
import sys
from collections import Counter
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / "参考材料" / "HCCL 集合通信算法建模源码"))
from hccl_format.Operator.operator import Algo_AllReduce, DataType, Topo, algo_operator
from hccl_format.util import ACK_US

SIZES = (64 * 1024, 1 << 20, 8 << 20, 32 << 20, 128 << 20)
LOCAL_GBPS = 28
REMOTE_GBPS = 25
SEND = {"TxAsync", "TxWithReduce"}
SYNC = {"TxAck", "TxWaitDone", "TxDataSignal"}
RECEIVE = {"RxAsync", "RxAck", "RxWaitDone", "RxDataSignal"}
LOCAL = {"MemCopy", "HcclReduceAsync"}


def summarize(result, size):
    ranks = result["ranks"]
    p = len(ranks)
    ops = ranks["0"]
    # 比对各卡的操作次序和各轮负载，确认可用同一条时间线估算。
    def profile(seq):
        return [(o["phase"], o["operation"], o["msg_size"]) for o in seq]

    order_errors = 0
    sends, receives = Counter(), Counter()
    for rank, seq in ranks.items():
        assert profile(seq) == profile(ops)
        for i, o in enumerate(seq):
            kind = o["operation"]
            assert o["index"] == i and o["stream"] == ["masterStream"]
            if i and o["start_time"] < seq[i - 1]["end_time"] - 1e-8:
                order_errors += 1
            if kind == "DataReceivedAck":
                assert result["algo_name"] == "rhd"
                continue
            assert kind in SEND | SYNC | RECEIVE | LOCAL
            # 将收发双方的一次传输或通知归到同一个键。
            if kind in LOCAL:
                assert o["src"] == o["dst"] == int(rank)
            else:
                key = ("data" if kind in SEND or kind == "RxAsync" else kind[2:],
                       o["phase"], o["src"], o["dst"], o["msg_size"])
                if kind in RECEIVE:
                    assert o["dst"] == int(rank)
                    receives[key] += 1
                else:
                    assert o["src"] == int(rank)
                    sends[key] += 1
    assert sends == receives

    ops = [o for o in ops if o["operation"] != "DataReceivedAck"]
    tx = [(o["phase"], o["msg_size"]) for o in ops if o["operation"] in SEND]
    rx = [(o["phase"], o["msg_size"]) for o in ops if o["operation"] == "RxAsync"]
    assert tx == rx and [phase for phase, _ in tx] == list(range(1, len(tx) + 1))
    sent = sum(n for _, n in tx)
    copied = sum(o["msg_size"] for o in ops if o["operation"] == "MemCopy")
    reduced = sum(o["msg_size"] for o in ops if o["operation"] == "HcclReduceAsync")
    assert sent * p == 2 * (p - 1) * size and copied * p == size
    sync = sum(o["operation"] in SYNC for o in ops)
    assert sync == 2 * len(tx) + (2 if result["algo_name"] == "ring" else 0)
    # 发送与接收同时进行。各卡等时到达同步点，接收通知不再累加开销。
    transfer_us = sent * 1e6 / (REMOTE_GBPS * 10**9)
    local_us = (copied + reduced) * 1e6 / (LOCAL_GBPS * 10**9)
    estimate_us = sync * ACK_US + transfer_us + local_us
    return dict(ranks=p, algorithm=result["algo_name"], input_bytes=size,
                local_GBps=LOCAL_GBPS, remote_GBps=REMOTE_GBPS,
                ops_per_rank=len(ops), rounds=len(tx), sync_count=sync,
                sent_bytes=sent, copy_bytes=copied, local_reduce_bytes=reduced,
                sync_us=sync * ACK_US, transfer_us=transfer_us, local_us=local_us,
                estimate_us=estimate_us, raw_time_us=result["time"],
                stream_order_errors=order_errors)


def main():
    rows = []
    archive = ROOT / "dist" / "3.4.2" / "traces.zip"
    archive.parent.mkdir(parents=True, exist_ok=True)
    with ZipFile(archive, "w", compression=ZIP_DEFLATED) as traces:
        for p in (4, 8, 16, 32, 64):
            for algo in (Algo_AllReduce.RING, Algo_AllReduce.RHD):
                for size in SIZES:
                    result = algo_operator("all_reduce", [[i] for i in range(p)],
                                           size // 2, data_type=DataType.FP16,
                                           topo=Topo.MESH, algo=algo)
                    rows.append(summarize(result, size))
                    traces.writestr(f"{p}/{algo.name}_{size}.json", json.dumps(result))
    with (HERE / "results.csv").open("w", encoding="utf-8", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=rows[0].keys(), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)
    print(f"{len(rows)} cases verified. Raw traces: {archive}")


if __name__ == "__main__":
    main()
