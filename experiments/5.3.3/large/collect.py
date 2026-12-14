"""Validate the new large-message jobs. No time or winning-margin filters."""
import argparse
import json
import sys
from pathlib import Path
from statistics import median
from shutil import copyfile
from zipfile import ZipFile, ZIP_DEFLATED

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from summarize import sample, plan, SCALES
from run import ALGO, PATTERNS, MIB, baselines, csv_rows

CASES = [("mixed", n, 24.375, 3 if n <= 256 else 1) for n in SCALES]
CASES += [("span",128,24.375,1), ("pair",128,24.375,1), ("full",64,26.25,1)]


def model_check():
    """Compare all non-time fields to the original 32-rank HCCL functions."""
    n = 32
    size = int(24.375 * MIB)
    ids = iter(range(n))
    group = [[next(ids) for _ in range(k)] for k in PATTERNS["mixed"]*4]
    counts = {}
    for algo, fn in baselines.FUNCTIONS.items():
        ranks = list(range(n)) if algo == "ring" else group
        original = fn("AllReduce", ranks, baselines.DataType.FP32,
                      size//4, n, baselines.Topo.MESH)["ranks"]
        counts[algo] = sum(map(len,original.values()))
        for i, batch in enumerate(baselines.generate(algo,group,size)):
            expected = original.pop(str(i))
            assert len(expected) == len(batch)
            for actual, ref in zip(batch, expected):
                ignore = {"start_time","end_time","alg_bw"}
                if ref["operation"] != "EmptyCopy":
                    ignore.add("during_time")
                assert actual == {k:v for k,v in ref.items() if k not in ignore}
        assert not original
    return counts


def collect(work, out):
    raw = work/"raw"
    results, samples, ranks, checks = [], [], [], []
    model_counts = model_check()
    for pattern, p, mib, reps in CASES:
        ref = plan(pattern, p, mib)
        row = dict(pattern=pattern, cards=p, servers=max(ref[0])+1, mib=mib,
                   trees=len(ref[1]), tree_heights=" ".join(map(str,ref[5])),
                   ahc_groups=ref[2], repeats=reps)
        hashes = set()
        times = {}
        for algo in ALGO:
            batch = []
            for rep in range(1, reps+1):
                name = f"{pattern}_{p}_{mib}_{algo}_{rep}"
                j = sample(raw, name, ranks, ref)
                assert (j["pattern"],j["cards"],j["mib"],j["algo"],j["rep"]) == (pattern,p,mib,algo,rep)
                hashes.add(j["topology_sha256"])
                batch.append(j)
                samples.append(j)
            assert len({j["operations_sha256"] for j in batch}) == 1
            first = batch[0]
            if p == 32:
                plain = sample(work/"plain",first["sample"],[],ref)
                for key in ("topology_sha256","config_sha256","operations_sha256","binary_sha256"):
                    assert plain[key] == first[key]
                if algo in model_counts:
                    assert model_counts[algo] == first["ops"]
                checks.append(dict(sample=first["sample"],json_us=plain["max_us"],
                                   compact_us=first["max_us"],
                                   rank_csv_equal=plain["rank_sha256"]==first["rank_sha256"],
                                   original_ops=model_counts.get(algo,"direct")))
            # Read the simulator's microseconds to nanosecond precision before rounding.
            ns = [round(j["max_us"]*1000) for j in batch]
            times[algo] = median(ns)
            row[algo+"_ops"] = first["ops"]
            row[algo+"_ms"] = f"{times[algo]/1e6:.6f}"
            row[algo+"_spread_ns"] = max(ns)-min(ns)
            row[algo+"_flows"] = first["data_flows"]
            row[algo+"_payload_B"] = first["payload_B"]
            row[algo+"_peak_B"] = first["peak_B"]
        assert len(hashes)==1
        for baseline in ("ring","ahc"):
            drop = 100*(times[baseline]-times["tree"])/times[baseline]
            row["saving_vs_"+baseline+"_pct"] = f"{drop:.6f}"
        row["fastest"] = min(times,key=times.get)
        results.append(row)

    assert len(samples)==51 and len(ranks)==9888 and len(checks)==3
    assert {f.stem for f in raw.glob("*.json")} == {j["sample"] for j in samples}
    assert len({j["binary_sha256"] for j in samples}) == 1
    assert len({j["config_sha256"] for j in samples}) == 1
    out.mkdir(parents=True,exist_ok=False)
    for path, rows in (("results",results),("samples",samples),("ranks",ranks),("regression",checks)):
        csv_rows(out/(path+".csv"), rows)
    copyfile(raw/"network.conf",out/"network.conf")
    with ZipFile(out/"records.zip","x",compression=ZIP_DEFLATED) as z:
        for folder in (raw,work/"plain"):
            for f in sorted(folder.iterdir()):
                if f.suffix in (".json",".csv",".conf",".topo"):
                    z.write(f,f.relative_to(work))
    table = ["| 总卡数 | 服务器数 | 树数 | 原子操作数/条 | < | < | 完成时间/ms | < | < |",
             "| ^ | ^ | ^ | Ring | AHC | 分层多树 | Ring | AHC | 分层多树 |"]
    for r in results:
        if r["pattern"]=="mixed":
            values = [str(r[k]) for k in ("cards","servers","trees")]
            values += [str(r[a+"_ops"]) for a in ALGO]
            values += [f'{float(r[a+"_ms"]):.3f}' for a in ALGO]
            table.append("| "+" | ".join(values)+" |")
    (out/"table-5-5.txt").write_text("\n".join(table)+"\n",encoding="utf-8")
    print(f"Verified {len(samples)} runs and {len(ranks)} rank timelines.")
    print("\n".join(table))


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Do not disable assertions")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("work",type=Path)
    parser.add_argument("output",type=Path)
    args = parser.parse_args()
    collect(args.work, args.output)
