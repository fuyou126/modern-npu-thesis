"""Check and summarize the twelve 1024-rank simulations for section 5.3.3 (4)."""
import argparse
from collections import Counter
from pathlib import Path
from statistics import pstdev
import sys
from zipfile import ZIP_DEFLATED, ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from run import ALGO, MIB, PATTERNS, baselines, csv_rows
from summarize import plan, sample
from plot_ports import draw


CARDS, SERVERS, MIB_PER_RANK = 1024, 256, 24.375
CASES = ("uniform", "centered", "mixed", "skewed")


def collect(raw, out):
    results, samples, ports = [], [], []
    for label, pattern in zip("ABCD", CASES, strict=True):
        cycle = PATTERNS[pattern]
        assert SERVERS % len(cycle) == 0
        assert sum(cycle) * (SERVERS // len(cycle)) == CARDS
        # Compare compact and original model operations on eight servers.
        baselines._check(cycle * (8 // len(cycle)), MIB_PER_RANK)
        ref = plan(pattern, CARDS, MIB_PER_RANK)
        hosts, sizes, rings, _, _, heights = ref
        assert max(hosts) + 1 == SERVERS
        result = dict(label=label, pattern=pattern,
                      four_servers=" ".join(map(str, cycle * (4 // len(cycle)))),
                      sd_cards=f"{pstdev(cycle):.6f}", cards=CARDS, servers=SERVERS,
                      mib=MIB_PER_RANK, ahc_groups=rings, trees=len(sizes),
                      max_height=max(heights))
        ns = {}
        for algo in ALGO:
            name = f"{pattern}_{CARDS}_{MIB_PER_RANK}_{algo}_1"
            rows = []
            j = sample(raw, name, rows, ref)
            assert (j["pattern"], j["mib"], j["algo"], j["rep"]) == (
                pattern, MIB_PER_RANK, algo, 1)
            assert all(float(r["duration_us"]) > 0 and
                       abs(float(r["end_us"]) - float(r["start_us"])
                           - float(r["duration_us"])) < .0011 for r in rows)
            # One acknowledgement and one completion signal per data flow,
            # plus the final pair of control flows per ring and server.
            n_rings = {"ring": 1, "ahc": rings, "tree": 0}[algo]
            assert j["logged_flows"] == 3 * j["data_flows"] + 2 * SERVERS * n_rings
            if algo == "ring":
                senders = [r for r in rows if int(r["sent_B"]) > 0]
                assert len(senders) == len({r["host"] for r in senders}) == SERVERS
                assert all(int(r["data_flows"]) == 2 * (CARDS - 1) for r in senders)
            if algo == "ahc":
                assert j["peak_B"] * min(cycle) * SERVERS == j["payload_B"]
                for r in rows:
                    k = cycle[int(r["host"]) % len(cycle)]
                    assert int(r["sent_B"]) * k * SERVERS == j["payload_B"]
                    assert int(r["data_flows"]) % (2 * (SERVERS - 1)) == 0
                result["max_rings_per_rank"] = (
                    max(int(r["data_flows"]) for r in rows) // (2 * (SERVERS - 1))
                )
            loads = Counter(int(r["sent_B"]) for r in rows)
            for size, count in sorted(loads.items(), reverse=True):
                ports.append(dict(label=label, algo=algo, sent_B=size,
                                  sent_MiB=f"{size / MIB:.9f}", ports=count))
            samples.append(j)
            ns[algo] = round(j["max_us"] * 1000)
            result[algo + "_ms"] = f"{ns[algo] / 1e6:.6f}"
            result[algo + "_flows"] = j["data_flows"]
            result[algo + "_payload_B"] = j["payload_B"]
            result[algo + "_peak_MiB"] = f'{j["peak_B"] / MIB:.9f}'
        assert result["ahc_payload_B"] == result["tree_payload_B"]
        for algo in ("ring", "ahc"):
            saving = 100 * (ns[algo] - ns["tree"]) / ns[algo]
            result[f"saving_vs_{algo}_pct"] = f"{saving:.6f}"
        result["fastest"] = min(ns, key=ns.get)
        results.append(result)

    assert len(samples) == 12 and sum(j["timelines"] for j in samples) == 12288
    assert len({j["topology_sha256"] for j in samples}) == len(CASES)
    for field in ("config_sha256", "binary_sha256"):
        assert len({j[field] for j in samples}) == 1
    assert {p.stem for p in raw.glob("*.json")} == {j["sample"] for j in samples}
    out.mkdir(parents=True, exist_ok=False)
    csv_rows(out / "results.csv", results)
    csv_rows(out / "samples.csv", samples)
    csv_rows(out / "ports.csv", ports)
    draw(out)
    with ZipFile(out / "records.zip", "x", compression=ZIP_DEFLATED) as archive:
        for path in sorted(raw.iterdir()):
            if path.suffix in (".csv", ".json", ".topo", ".conf"):
                archive.write(path, "raw/" + path.name)
    print("Verified 12 simulations and 12288 timelines.")
    for r in results:
        times = [f'{float(r[a + "_ms"]):.3f}' for a in ALGO]
        print(r["four_servers"], *times, r["fastest"], sep=" | ")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run with Python assertions enabled")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("raw", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    collect(args.raw, args.out)
