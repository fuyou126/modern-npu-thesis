"""重跑表 5-5 的 15 MiB 建模，按 Rank 统计全部原子操作。"""
import csv
from pathlib import Path

import baselines
from run import MIB, PATTERNS, TX, operations


HERE = Path(__file__).resolve().parent
REFERENCE = HERE.parent / "5.3.2/data/results.csv"
OUT = HERE / "ops15"
SCALES = (32, 64, 128, 256, 512, 1024)
SIZE = 15 * MIB


def measure(algo, group):
    """沿用仿真实验的建模入口，在仿真编码和附加控制包之前计数。"""
    host = [s for s, row in enumerate(group) for _ in row]
    p = len(host)
    lengths, rows = [], []
    for rank, ops in enumerate(operations(algo, group, SIZE, lengths)):
        stages = [0, 0, 0]
        inter = flows = sent = 0
        for i, op in enumerate(ops):
            assert op["index"] == i and op["stage"] in (0, 1, 2)
            stages[op["stage"]] += 1
            src, dst = op["src"], op["dst"]
            if host[src] != host[dst]:
                inter += 1
                if op["operation"] in TX:
                    assert rank == src and op["msg_size"] > 0
                    flows += 1
                    sent += op["msg_size"]
        rows.append(dict(cards=p, algo=algo, rank=rank, server=host[rank],
                         ops=len(ops), stage0=stages[0], stage1=stages[1], stage2=stages[2],
                         intra_ops=len(ops)-inter, inter_ops=inter, flows=flows, sent_B=sent))
    assert len(rows) == p
    return rows, len(lengths)


def check(rows, group, trees, ref):
    """用原实验的跨机流数、端口峰值和独立的分阶段公式复核计数。"""
    p, n = len(rows), len(group)
    algo = rows[0]["algo"]
    flows = sum(r["flows"] for r in rows)
    assert flows == int(ref[algo + "_flows"])
    assert max(r["sent_B"] for r in rows) == float(ref[algo + "_peak_MiB"]) * MIB
    q = sum(len(g) * (len(g)-1) for g in group)
    # 3、5 卡等分区间的公共切点将消息划分为 7 个逻辑区间。
    expected = {
        "ring": (p * (6*(p-1)+4), p, 6*p*(p-1)),
        "ahc": (8*p+7*q, 7*n*(12*(n-1)+5), 7*p+6*q),
        "tree": (trees*p+(trees+2)*q, 3*flows, 3*flows+3*trees*q),
    }[algo]
    if algo == "tree":
        assert trees == int(ref["trees"])
        assert sum(r["inter_ops"] for r in rows) == 6*flows
    totals = tuple(sum(r[f"stage{i}"] for r in rows) for i in range(3))
    assert totals == expected, (p, algo, totals, expected)
    assert sum(r["ops"] for r in rows) == sum(totals)


def save(name, rows):
    with (OUT / name).open("w", encoding="utf-8", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=rows[0], lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def main():
    if not __debug__:
        raise RuntimeError("请启用 Python 断言以执行校验")
    with REFERENCE.open(encoding="utf-8-sig", newline="") as f:
        refs = [r for r in csv.DictReader(f) if r["pattern"] == "mixed" and float(r["mib"]) == 15]
    assert sorted(int(r["cards"]) for r in refs) == list(SCALES)
    assert PATTERNS["mixed"] == [3, 5]
    summary, ranks = [], []
    for ref in refs:
        p = int(ref["cards"])
        cards = PATTERNS["mixed"] * (p // 8)
        ids = iter(range(p))
        group = [[next(ids) for _ in range(k)] for k in cards]
        assert len(group) == int(ref["servers"]) == p // 4
        if p <= 128:
            # 逐条比对紧凑生成器与两个未经修改的原始函数的非计时字段。
            baselines._check(cards, 15)
        result = dict(cards=p, servers=len(group), mib=15, trees=None)
        for algo in ("ring", "ahc", "tree"):
            rows, trees = measure(algo, group)
            check(rows, group, trees, ref)
            ranks.extend(rows)
            if algo == "tree":
                result["trees"] = trees
            result[algo + "_ops"] = sum(r["ops"] for r in rows)
            print(p, algo, result[algo + "_ops"], "OK", flush=True)
        summary.append(result)
    OUT.mkdir(exist_ok=True)
    save("results.csv", summary)
    save("ranks.csv", ranks)


if __name__ == "__main__":
    main()
