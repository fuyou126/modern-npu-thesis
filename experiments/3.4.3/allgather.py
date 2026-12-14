"""复现 3.4.3 的 AllGather 实验。Windows x64，CPython 3.12.16，标准库。

使用随论文提供的 hccl_format（c6348ce），在项目根目录执行
python -B experiments/3.4.3/allgather.py。也可用 uv 指定解释器版本：
uv run --no-project --python 3.12.16 python -B experiments/3.4.3/allgather.py
先验证 NHR 临时调度版本，再串行运行 30 个独立进程，写入
allgather_samples.csv 和 allgather_results.csv。原 hccl_format 保持不变。
不改动同目录下的 AllReduce 实验及其数据。
"""

import gc
import json
import subprocess
import sys
from collections import Counter
from pathlib import Path
from statistics import median
from time import perf_counter_ns

from direct_nhr import SOURCE, temporary_model

# 先导入指定版本，避免 scale 间接导入 benchmark 时优先解析到原版组件。
worker = __name__ == "__main__" and sys.argv[1:2] in (["--worker"], ["--check"])
root = Path(sys.argv[2]) if worker else SOURCE
sys.path.insert(0, str(root))
from hccl_format.AllGather import nhr, rhd
from hccl_format.Operator.operator import Algo_AllGather, DataType, Topo, algo_operator
from scale import peak_working_set, save

for module in (nhr, rhd):
    if not Path(module.__file__).resolve().is_relative_to(root.resolve()):
        raise RuntimeError(f"导入的组件不在本次实验目录下：{module.__file__}")

INPUT_BYTES = 32 * 2**20  # 与 3.4.2 的 32 MiB 单卡输入相同
SIZES = (64, 128, 256, 512, 1024)
REPEATS = 3


def model_args(p, algo):
    return dict(comm_name="all_gather", group=[[i] for i in range(p)],
                count=INPUT_BYTES // 2, data_type=DataType.FP16, topo=Topo.MESH,
                algo=algo, out_filename=None)


def check_reference():
    """单独进程比较 NHR 原版和临时版，仅排除随调度方式变化的起止时刻。"""
    from importlib.util import module_from_spec, spec_from_file_location
    original = SOURCE / "hccl_format" / "AllGather"
    assert Path(rhd.__file__).read_bytes() == (original / "rhd.py").read_bytes()
    spec = spec_from_file_location("original_nhr", original / "nhr.py")
    ref = module_from_spec(spec)
    spec.loader.exec_module(ref)
    for p in (8, 64, 128):
        expected = ref.all_gather_nhr_format("AllGather", list(range(p)), DataType.FP16,
                                             INPUT_BYTES // 2, p, Topo.MESH)["ranks"]
        actual = algo_operator(**model_args(p, Algo_AllGather.NHR))["ranks"]
        assert expected.keys() == actual.keys()
        for rank, seq in expected.items():
            for old, new in zip(seq, actual[rank], strict=True):
                for key in ("start_time", "end_time"):
                    old.pop(key)
                    new.pop(key)
                assert old == new, (rank, old, new)
        print(f"NHR {p} ranks: {sum(map(len, expected.values()))} records verified", flush=True)


def check_sequence(ranks, p, algo):
    """检查本卡时间连续性、每轮收发对端、数据量和跨卡同步次数。"""
    is_nhr = algo == Algo_AllGather.NHR
    k = p.bit_length() - 1
    assert p == 2**k and set(ranks) == {str(i) for i in range(p)}
    send = {"TxAsync": "RxAsync", "TxAck": "RxAck", "PostFinAck": "WaitFinAck",
            "TxDataSignal": "RxDataSignal", "TxWaitDone": "RxWaitDone"}
    tx, rx = Counter(), Counter()
    for rank, seq in ranks.items():
        r = int(rank)
        assert len(seq) == (12 * k + 1 if is_nhr else 7 * k)
        assert sum(o["operation"] == "DataReceivedAck" for o in seq) == (0 if is_nhr else k)
        assert sum(o["operation"] == "MemCopy" for o in seq) == int(is_nhr)
        end = 0.0
        for idx, o in enumerate(seq):
            assert o["index"] == idx and o["start_time"] == end
            end = o["end_time"]
            assert end == o["start_time"] + o["during_time"]
            name = o["operation"]
            key = (o["phase"], o["src"], o["dst"], o["msg_size"])
            if name in send:
                assert r == o["src"]
                tx[send[name], key] += 1
            elif name in send.values():
                assert r == o["dst"]
                rx[name, key] += 1
            else:
                assert name in ("MemCopy", "DataReceivedAck")
        for direction, field, sign in (("TxAsync", "dst", 1), ("RxAsync", "src", -1)):
            transfers = [(o["phase"], o[field], o["msg_size"]) for o in seq if o["operation"] == direction]
            for j in range(k):
                peer = (r + sign * (p >> (j + 1))) % p if is_nhr else r ^ (1 << j)
                assert transfers[j] == (j + 1, peer, INPUT_BYTES << j)
            assert len(transfers) == k
    assert tx == rx


def measure(p, algo):
    args = model_args(p, algo)
    algo_operator(**model_args(8, algo))  # 小规模预热，回收后再计时
    gc.collect()
    start = perf_counter_ns()
    result = algo_operator(**args)
    elapsed = perf_counter_ns() - start
    peak = peak_working_set()  # 进程自启动至调用返回时的峰值工作集，含解释器

    ranks = result["ranks"]
    assert result["algo_name"] == algo.name.lower()
    check_sequence(ranks, p, algo)
    return dict(ranks=p, algorithm=algo.name, input_bytes=INPUT_BYTES,
                records=sum(map(len, ranks.values())), scheduler="per_rank",
                time_ns=elapsed, peak_ws_bytes=peak)


def main(directory):
    subprocess.run([sys.executable, "-B", __file__, "--check", str(directory)], check=True)
    samples, results = [], []
    for p in SIZES:
        for name in ("RHD", "NHR"):
            rows = []
            for run in range(1, REPEATS + 1):
                cmd = [sys.executable, "-B", __file__, "--worker", str(directory), str(p), name]
                row = json.loads(subprocess.check_output(cmd, text=True))
                print(run, row, flush=True)
                rows.append(row)
                samples.append(dict(run=run, **row))
            common = {key: val for key, val in rows[0].items() if key not in ("time_ns", "peak_ws_bytes")}
            assert all(all(row[key] == val for key, val in common.items()) for row in rows)
            results.append(dict(**common, median_s=median(r["time_ns"] for r in rows) / 1e9,
                                median_peak_ws_MB=median(r["peak_ws_bytes"] for r in rows) / 1e6))
    save("allgather_samples.csv", samples)
    save("allgather_results.csv", results)


if __name__ == "__main__":
    if len(sys.argv) == 5 and sys.argv[1] == "--worker":
        print(json.dumps(measure(int(sys.argv[3]), Algo_AllGather[sys.argv[4]])))
    elif len(sys.argv) == 3 and sys.argv[1] == "--check":
        check_reference()
    elif len(sys.argv) == 1:
        with temporary_model() as directory:
            main(directory)
    else:
        raise SystemExit("Usage: python -B experiments/3.4.3/allgather.py")
