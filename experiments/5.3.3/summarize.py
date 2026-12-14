"""Regenerate all tables using the original per-sample JSON and per-rank CSV."""
import argparse
import csv
import json
from fractions import Fraction
from math import gcd
from pathlib import Path
from shutil import copyfile
from statistics import median
from zipfile import ZIP_DEFLATED, ZipFile

from run import ALGO, PATTERNS, MIB, csv_rows, digest, generate_trees

SCALES = (32, 64, 128, 256, 512, 1024)
SCENARIOS = [(p, n, 3) for p in ("span", "pair") for n in SCALES]
SCENARIOS += [(p, n, 15) for p in ("span", "pair") for n in (32, 128)]
SCENARIOS += [("mixed", 128, 15), ("full", 128, 3.28125)]


def plan(pattern, p, mib):
    cycle = PATTERNS[pattern]
    cards = cycle * (p // sum(cycle))
    assert sum(cards) == p
    hosts = [h for h, k in enumerate(cards) for _ in range(k)]
    ids = iter(range(p))
    groups = [[next(ids) for _ in range(k)] for k in cards]
    n = len(cards)
    size = int(mib * MIB)
    cuts = sorted({Fraction(j, k) for k in cards for j in range(k+1)})
    rings = len(cuts)-1
    # Reproduce the byte conversion of the source model and guard against
    # truncation, padding or a final zero-length slice at any server count.
    segments = [int(float(right-left)*size) for left, right in zip(cuts, cuts[1:])]
    assert sum(segments) == size and all(s > 0 and s % (128*n) == 0 for s in segments)
    trees, parents, _, sizes = generate_trees(groups, size // 4)
    assert sum(sizes) * 4 == size and all(b > 0 for b in sizes)
    # All chosen tree shards are exactly divisible across each local group.
    assert all(b % k == 0 for b in sizes for k in cards)
    edges = [(cards[i], cards[j]) for i, row in enumerate(parents)
             for tree in row for j in tree]
    assert len(edges) == (n - 1) * trees
    # Every positive intersection is transferred once in each direction.
    flows = dict(ring=2*n*(p-1), ahc=2*rings*n*(n-1),
                 tree=2*sum(a+b-gcd(a, b) for a, b in edges))
    ops = dict(ring=p*(12*p-7),
               ahc=rings*n*(12*n-7)+sum(k*(13*k+2) if k > 1 else 12 for k in cards),
               tree=6*flows["tree"]+sum(k*(trees*(4*k-3)+2*(k-1)) for k in cards))
    def depth(server, t):
        parent = parents[server][t]
        return 1+depth(parent[0], t) if parent else 0
    heights = [max(depth(i, t) for i in range(n)) for t in range(trees)]
    return hosts, sizes, rings, flows, ops, heights


def sample(raw, name, ranks, plan_data):
    hosts, sizes, _, flows, ops, _ = plan_data
    j = json.loads((raw / (name+".json")).read_text())
    path = raw / (name+".csv")
    with path.open(newline="") as f:
        rows = list(csv.DictReader(f))
    p, a, n = j["cards"], j["algo"], j["servers"]
    size = int(j["mib"] * MIB)
    assert j["timelines"] == len(rows) == len(hosts) == p
    assert j["trees"] == len(j["tree_elements"])
    assert j["tree_elements"] == (sizes if a == "tree" else [])
    assert [int(r["rank"]) for r in rows] == list(range(p))
    assert [int(r["host"]) for r in rows] == hosts and n == max(hosts)+1
    assert len({r["start_us"] for r in rows}) == 1
    assert j["max_us"] == max(float(r["duration_us"]) for r in rows)
    assert j["ops"] == sum(int(r["ops"]) for r in rows) == ops[a], (name, j["ops"], ops)
    assert j["data_flows"] == sum(int(r["data_flows"]) for r in rows) == flows[a]
    assert j["peak_B"] == max(int(r["sent_B"]) for r in rows)
    assert j["payload_B"] == sum(int(r["sent_B"]) for r in rows)
    assert j["payload_B"] == (2*n*(p-1)*size//p if a == "ring" else 2*(n-1)*size)
    assert j["config_sha256"] == digest((raw/"network.conf").read_bytes())
    assert j["topology_sha256"] == digest((raw/f'{j["pattern"]}_{p}.topo').read_bytes())
    ranks.extend(dict(sample=name, **r) for r in rows)
    j["tree_elements"] = " ".join(map(str, j["tree_elements"]))
    return dict(sample=name, **j, rank_sha256=digest(path.read_bytes()))


def summarize(work, out):
    raw = work/"raw"
    results, samples, ranks, regression = [], [], [], []
    with (work/"ref"/"ahc_check.csv").open(newline="") as file:
        probes = {r["pattern"]: r for r in csv.DictReader(file)}
    for pattern, p, mib in SCENARIOS:
        count = 3 if p == 32 and mib == 3 else 1
        ref = plan(pattern, p, mib)
        row = dict(pattern=pattern, cards=p, servers=max(ref[0])+1, mib=mib,
                   trees=len(ref[1]), tree_heights=" ".join(map(str,ref[5])),
                   ahc_groups=ref[2], repeats=count)
        hashes = set()
        for a in ALGO:
            batch = []
            for rep in range(1, count+1):
                name = f"{pattern}_{p}_{mib}_{a}_{rep}"
                j = sample(raw, name, ranks, ref)
                assert (j["pattern"], j["cards"], j["mib"], j["algo"], j["rep"]) == (pattern,p,mib,a,rep)
                hashes.add(j["topology_sha256"])
                samples.append(j)
                batch.append(j)
            assert len({s["operations_sha256"] for s in batch}) == 1
            row[a+"_ops"] = j["ops"]
            row[a+"_ms"] = f'{median(s["max_us"] for s in batch)/1000:.6f}'
            row[a+"_flows"] = j["data_flows"]
            row[a+"_peak_B"] = j["peak_B"]
            if count == 3:
                name = batch[0]["sample"]
                full = sample(work/"plain", name, [], ref)
                assert full["operations_sha256"] == batch[0]["operations_sha256"]
                assert full["binary_sha256"] == batch[0]["binary_sha256"]
                assert full["topology_sha256"] == batch[0]["topology_sha256"]
                assert full["config_sha256"] == batch[0]["config_sha256"]
                if a == "ahc":
                    reference = probes[pattern]
                    status = reference["status"]
                    same = ""
                else:
                    reference = sample(work/"ref", name, [], ref)
                    status = "completed"
                    same = reference["rank_sha256"] == full["rank_sha256"]
                for field in ("config_sha256","topology_sha256","operations_sha256"):
                    assert reference[field] == full[field]
                equal = full["rank_sha256"] == batch[0]["rank_sha256"]
                if not equal or same is False:
                    print("Inspect per-rank timing differences for", name)
                regression.append(dict(sample=name, full_us=full["max_us"],
                                       compact_us=batch[0]["max_us"], ranks_equal=equal,
                                       ch4_status=status, ch4_us=reference["max_us"],
                                       ch4_ranks_equal=same))
        assert len(hashes) == 1
        for a in ("ring", "ahc"):
            rate = 100 * (1 - float(row["tree_ms"])/float(row[a+"_ms"]))
            row["saving_vs_"+a+"_pct"] = f"{rate:.4f}"
        results.append(row)
    assert len(samples) == 66 and len(ranks) == 14208 and len(regression) == 6
    assert len({s["binary_sha256"] for s in samples}) == len({s["config_sha256"] for s in samples}) == 1
    assert set(f.stem for f in raw.glob("*.json")) == {s["sample"] for s in samples}
    out.mkdir(exist_ok=False, parents=True)
    for name, records in (("results",results),("samples",samples),("ranks",ranks),("regression",regression)):
        csv_rows(out/(name+".csv"), records)
    copyfile(raw/"network.conf", out/"network.conf")
    with ZipFile(out/"records.zip","x",compression=ZIP_DEFLATED) as z:
        for folder in (raw, work/"plain", work/"ref"):
            for f in sorted(folder.iterdir()):
                if f.suffix in (".json", ".csv", ".topo", ".conf"):
                    z.write(f, f.relative_to(work))
    for pattern in ("span","pair"):
        table = ["| 总卡数 | 服务器数 | 树数 | 原子操作数/条 | < | < | 完成时间/ms | < | < |",
                 "| ^ | ^ | ^ | Ring | AHC | 分层多树 | Ring | AHC | 分层多树 |"]
        for r in results:
            if r["pattern"] == pattern and r["mib"] == 3:
                fields = [str(r[x]) for x in ("cards","servers","trees")]
                fields.extend(str(r[a+"_ops"]) for a in ALGO)
                fields.extend(f'{float(r[a+"_ms"]):.3f}' for a in ALGO)
                table.append("| " + " | ".join(fields) + " |")
        (out/f"table-{pattern}.txt").write_text("\n".join(table)+"\n", encoding="utf-8")
    print(f"Validated {len(samples)} samples, {len(ranks)} timelines, {len(regression)} format comparisons.")


if __name__ == "__main__":
    if not __debug__:
        raise ValueError("Do not disable assertions")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("work", type=Path, help="Directory containing raw/ and plain/")
    parser.add_argument("output", type=Path, help="New directory for aggregate files")
    args = parser.parse_args()
    summarize(args.work, args.output)
