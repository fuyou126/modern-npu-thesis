"""在临时目录建立 3.4.3 实验用的 hccl_format 副本，仅替换 AllGather NHR 的调度。"""

import shutil
from contextlib import contextmanager
from pathlib import Path
from tempfile import TemporaryDirectory

SOURCE = Path(__file__).resolve().parents[2] / "参考材料" / "HCCL 集合通信算法建模源码"


def direct_source(source):
    """保留原函数中生成操作的所有调用，采用 RHD 倍增阶段的逐卡计时方式。"""
    def splice(start, end, replacement):
        nonlocal source
        if source.count(start) != 1 or source.count(end) != 1:
            raise ValueError(f"NHR 源码结构变动，请检查 {start!r} 和 {end!r}")
        i = source.index(start)
        j = source.index(end, i + len(start))
        source = source[:i] + replacement + source[j:]

    # 将原带宽计时函数移到首条操作之前。删除全局扫描及其专用的数据结构。
    duration = source[source.index("    def mem_duration_bytes("):source.index("    scheduled = set()")]
    splice("    # Scheduling: compute", "    # Build top-level result", "")
    splice("    # global creation order", "    def add_op_for_rank(",
           "    t = [float(start_time)] * p\n\n" + duration)
    # 保留原 NHR 信号的单项开销。Tx/RxDataSignal 在原调度器走零时长分支。
    splice("        op = Operation(", "            index=idx,", """\
        if msg_size:
            dur = mem_duration_bytes(msg_size, protocol)
            bw = (msg_size / (1024 ** 3)) * 1_000_000.0 / dur
        else:
            dur = 0.0 if op_type in ("TxDataSignal", "RxDataSignal") else ACK_US
            bw = 0.0
        op = Operation(
""")
    splice("            start_time=0.0,", "            protocol=protocol.value", """\
            start_time=t[rank],
            end_time=t[rank] + dur,
            during_time=float(dur),
            alg_bw=bw,
""")
    splice("        ops_seq.append(", "        return op", "        t[rank] += dur\n")
    splice("    # compute overall end time", "    total_time = max_end", "    max_end = max(t)\n")
    if "ops_seq" in source or "scheduled" in source:
        raise ValueError("NHR 临时副本仍引用旧的配对调度器")
    return source


@contextmanager
def temporary_model():
    """两组从同一临时目录导入，RHD 保持原版。副本创建和清理均在测量进程之外。"""
    with TemporaryDirectory(prefix="allgather-") as directory:
        root = Path(directory)
        package = root / "hccl_format"
        shutil.copytree(SOURCE / "hccl_format", package, ignore=shutil.ignore_patterns("__pycache__"))
        path = package / "AllGather" / "nhr.py"
        path.write_text(direct_source(path.read_text(encoding="utf-8")), encoding="utf-8")
        yield root
