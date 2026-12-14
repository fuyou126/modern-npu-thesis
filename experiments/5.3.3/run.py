"""Run one blocking FP32 AllReduce at a time with the Chapter 4 backend (WSL)."""
import argparse
from collections import Counter
import csv
import hashlib
import itertools
import json
from pathlib import Path
import math
import os
import struct
import subprocess
import tempfile
import time

import baselines
from check_tree import check
from hccl_format.AllReduce.muti_tree import all_reduce_muti_tree_format, generate_trees
from hccl_format.util import DataType, Topo

PATTERNS = {
    "span": [1, 2, 2, 3, 4, 4, 8, 8],
    "pair": [2, 2, 3, 3, 3, 3, 8, 8],
    "mixed": [3, 5],
    "uniform": [4],
    "centered": [3, 4, 4, 5],
    "skewed": [3, 3, 4, 6],
    "full": [1, 2, 3, 4, 5, 6, 7, 8, 1, 2, 3, 3, 4, 4, 5, 6],
}
ALGO = {"ring": "ring", "ahc": "ahc-ring concurrent direct-ring-ring concurrent direct",
        "tree": "muti_tree"}
KINDS = ("TxAck","RxAck","TxWithReduce","TxAsync","RxAsync","RxWaitDone",
         "TxWaitDone","TxDataSignal","RxDataSignal","MemCopy","HcclReduceAsync",
         "Post","Wait","EmptyCopy")
CODES = {k: i for i, k in enumerate(KINDS)}
STREAMS = {"masterStream": 0, **{f"subStream_{i}": i+1 for i in range(16)}}
PACK = struct.Struct("<9i").pack
TX = {"TxWithReduce", "TxAsync"}
SIGNAL = {"TxAck": "ack", "TxDataSignal": "done", "RxAck": "ack", "RxDataSignal": "done"}
MIB = 2**20


def digest(data):
    return hashlib.sha256(data).hexdigest()


def inputs(root, case, group):
    """Only participating endpoints get IDs. A Leaf serves exactly one server."""
    n = sum(map(len, group))
    m = len(group)
    if m > 256 or n > 1024:
        raise ValueError("Topology exceeds this build's capacities")
    links = []
    for j, ranks in enumerate(group):
        for a, b in itertools.combinations(ranks, 2):
            links.append(f"{a} {b} 448Gbps 0.000025ms 0")
        for a in ranks:
            links.append(f"{a} {n+j} 200Gbps 0.0005ms 0")
        links.append(f"{n+j} {n+m} 1600Gbps 0.0005ms 0")
    topo = case / "topology"
    lines = [f"{n+m+1} 8 0 {m+1} {len(links)} 910B", " ".join(map(str, range(n, n+m+1)))]
    topo.write_text("\n".join(lines+links)+"\n")
    (case / "visualization").mkdir()
    conf = (root/"astra-sim-alibabacloud/inputs/config/AI_ComSim.conf").read_text()
    assert "BUFFER_SIZE 32" in conf
    conf = conf.replace("BUFFER_SIZE 32", "BUFFER_SIZE 128")
    conf = conf.replace("ENABLE_TRACE 1", "ENABLE_TRACE 0")
    for key in ("QLEN", "QP"):
        conf = conf.replace(f"{key}_MON_INTERVAL 100\n", f"{key}_MON_INTERVAL 2000000\n")
    conf += "\nHCCS_PEER_BW_GBPS 148\nHCCS_SIGNAL_NS 2000\n"
    (case/"network.conf").write_text(conf)
    return topo


def operations(name, group, size, lengths):
    if name in ("ring", "ahc"):
        yield from baselines.generate(name, group, size)
    else:
        n = sum(map(len, group))
        lengths.extend(generate_trees(group, size//4)[3])
        model = all_reduce_muti_tree_format("AllReduce", group, DataType.FP32,
                                            size//4, n, Topo.MESH)
        check(group, size, lengths, model["ranks"])
        for r in range(n):
            yield model["ranks"].pop(str(r))


def encode(case, name, group, size, plain):
    server = [i for i, row in enumerate(group) for _ in row]
    n, m = len(server), len(group)
    pairs, expected = Counter(), Counter()
    lengths, stats = [], []
    op_hash = hashlib.sha256()
    volume, reduced = 0, 0
    for r, ops in enumerate(operations(name, group, size, lengths)):
        compact = bytearray(struct.pack("<I", len(ops)))
        sent, flows = 0, 0
        for op in ops:
            k, src, dst, b = op["operation"], op["src"], op["dst"], int(op["msg_size"])
            intra = server[src] == server[dst]
            if k in TX or k == "RxAsync":
                assert b > 0 and b % 4 == 0
                assert r == (src if k in TX else dst)
                pairs[src,dst,b] += 1 if k in TX else -1
                if k in TX:
                    volume += b
                    if not intra:
                        sent += b
                        flows += 1
                        expected[src,dst,b] += 1
                        expected[src,dst,4] += 1  # adapter inserts TxDataSignal
            elif k in SIGNAL:
                assert b == 4
                pairs[src,dst,SIGNAL[k]] += 1 if k.startswith("Tx") else -1
                if k.startswith("Tx") and not intra:
                    expected[src,dst,4] += 1
            elif k in ("MemCopy","HcclReduceAsync") and src != dst:
                assert intra and dst == r
                volume += b
            elif k == "EmptyCopy":
                assert op.get("during_time",0) == 0
            if k in ("TxWithReduce","HcclReduceAsync"):
                reduced += b
            assert len(op["stream"]) == 1 and len(op["stream_remote"]) <= 1
            compact += PACK(op["stage"], op["phase"], CODES[k], src, dst, b,
                            STREAMS[op["stream"][0]],
                            STREAMS[op["stream_remote"][0]] if op["stream_remote"] else -1,
                            int(intra))
            if plain:
                op["protocol"] = "HCCS" if intra else "RoCE v2"
                for field in ("start_time","end_time","alg_bw","during_time"):
                    op.pop(field,None)
        op_hash.update(compact)
        stats.append(dict(rank=r, host=server[r], ops=len(ops), data_flows=flows, sent_B=sent))
        if not plain:
            (case/f"rank{r}.ops").write_bytes(compact)
            ops = [dict(index=0, stage=0, phase=-1, operation="Sidecar", src=r, dst=r,
                        stream=["masterStream"], stream_remote=[], protocol="HCCS", msg_size=0)]
        result = dict(algo_name=ALGO[name], count=size//4, datatype="FP32",
                      topo="MESH", ranks={r: ops})
        layer = {"operator_name": "all_reduce", "data_size(byte)": size, "data_type": "FP32",
                 "comm_group": list(range(n)), "src": -1, "dst": -1, "nonblock": 0,
                 "additional": "AllReduce", "result": result}
        (case/f"rank{r}.json").write_text(json.dumps([layer], separators=(",", ":")))
    assert len(stats) == n and not any(pairs.values()), pairs.most_common(4)
    assert reduced == (n-1)*size and volume == 2*reduced, (volume,reduced)
    if name != "ring":
        assert sum(r["sent_B"] for r in stats) == 2*(m-1)*size
    return stats, expected, lengths, op_hash.hexdigest()


def verify(case, stats, size, expected):
    actual = Counter()
    for r, row in enumerate(stats):
        lines = (case/f"rank{r}.json_timeline.txt").read_text().splitlines()
        [fields] = [line.split() for line in lines if "all_reduce" in line]
        index, op, length, start, end, duration = fields
        t = float(duration)
        assert (index,op,int(length)) == ("0","all_reduce",size)
        assert math.isfinite(t) and t>0 and abs(float(end)-float(start)-t) < .0011
        row.update(start_us=float(start), end_us=float(end), duration_us=t)
        path = case/f"visualization/flows_files/rank_{r}_flows.txt"
        if not path.exists():
            continue  # interior ranks on a flat ring can have no RoCE traffic
        with path.open() as f:
            next(f)
            for line in f:
                v = line.split()
                src, dst, b = int(v[0]), int(v[1]), int(v[6])
                assert src == r and stats[src]["host"] != stats[dst]["host"]
                actual[src,dst,b] += 1
    assert actual == expected, ((actual-expected).most_common(4), (expected-actual).most_common(4))
    assert len({r["start_us"] for r in stats}) == 1
    return sum(actual.values())


def csv_rows(path, rows):
    with path.open("x", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def measure(binary, topo):
    """Use the child PID's own rusage, not the cumulative maximum over subprocesses."""
    args = [str(binary), "-t", "1", "-w", "rank0.json", "-n", str(topo), "-c", "network.conf"]
    env = dict(os.environ, AS_SEND_LAT="3")
    actions = [(os.POSIX_SPAWN_OPEN, 1, os.devnull, os.O_WRONLY, 0)]
    start = time.perf_counter_ns()
    pid = os.posix_spawn(args[0], args, env, file_actions=actions)
    _, status, usage = os.wait4(pid, 0)
    elapsed = time.perf_counter_ns() - start
    if status:
        raise subprocess.CalledProcessError(os.waitstatus_to_exitcode(status), args)
    return dict(wall_s=elapsed/1e9, peak_kib=usage.ru_maxrss, user_s=usage.ru_utime,
                sys_s=usage.ru_stime, major_faults=usage.ru_majflt)


def run(args, pattern, n, mib, name, rep):
    if float(mib).is_integer():
        mib = int(mib)
    size = int(mib*MIB)
    assert size == mib*MIB and size%4 == 0
    stem = f"{pattern}_{n}_{mib}_{name}_{rep}"
    target = args.out/f"{stem}.json"
    if target.exists():
        raise FileExistsError(target)
    cards = PATTERNS[pattern] * (n//sum(PATTERNS[pattern]))
    assert sum(cards) == n and len(cards)>=2 and mib>0
    assert size % (128*n) == size % (128*len(cards)*math.lcm(*cards)) == 0
    ids = iter(range(n))
    group = [[next(ids) for _ in range(k)] for k in cards]
    print(time.strftime("%T"), "start", stem, flush=True)
    with tempfile.TemporaryDirectory(prefix="run533-",dir="/tmp") as tmp:
        case = Path(tmp)
        topo = inputs(args.root,case,group)
        cfg = (case/"network.conf").read_bytes()
        (args.out/f"{pattern}_{n}.topo").write_bytes(topo.read_bytes())
        (args.out/"network.conf").write_bytes(cfg)
        stats, expected, lengths, model_hash = encode(case,name,group,size,args.plain)
        cwd = Path.cwd()
        print(time.strftime("%T"), "simulate", stem, flush=True)
        try:
            os.chdir(case)
            metrics = measure(args.binary, topo)
        finally:
            os.chdir(cwd)
        logged = verify(case, stats, size, expected)
        result = dict(pattern=pattern, cards=n, servers=len(group), mib=mib,
                      algo=name, rep=rep, trees=len(lengths), max_us=max(r["duration_us"] for r in stats),
                      peak_B=max(r["sent_B"] for r in stats), payload_B=sum(r["sent_B"] for r in stats),
                      data_flows=sum(r["data_flows"] for r in stats), logged_flows=logged,
                      ops=sum(r["ops"] for r in stats), timelines=len(stats), **metrics,
                      topology_sha256=digest(topo.read_bytes()),
                      config_sha256=digest((case/"network.conf").read_bytes()),
                      binary_sha256=digest(args.binary.read_bytes()), operations_sha256=model_hash,
                      tree_elements=lengths)
        csv_rows(args.out/f"{stem}.csv",stats)
        target.write_text(json.dumps(result, indent=2)+"\n")
        print(time.strftime("%T"), stem, result["max_us"], "us", logged, "flows",
              round(metrics["wall_s"],2), "s", metrics["peak_kib"]//1024, "MiB",flush=True)


def main():
    if not __debug__:
        raise ValueError("Do not disable input or output checks")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root",type=Path,default=Path.home()/"AI_ComSim")
    parser.add_argument("--binary",type=Path,required=True)
    parser.add_argument("--out",type=Path,required=True)
    parser.add_argument("--plain",action="store_true",help="Use the original full JSON input")
    parser.add_argument("--pattern",choices=PATTERNS,default="span")
    parser.add_argument("--cards",nargs="+",type=int,default=[32,64,128,256,512,1024])
    parser.add_argument("--mib",nargs="+",type=float,default=[3])
    parser.add_argument("--algo",nargs="+",choices=ALGO,default=list(ALGO))
    parser.add_argument("--rep",nargs="+",type=int,default=[1])
    args = parser.parse_args()
    args.binary = args.binary.resolve(strict=True)
    args.root = args.root.resolve(strict=True)
    args.out = args.out.resolve()
    args.out.mkdir(parents=True,exist_ok=True)
    for n, mib, name, rep in itertools.product(args.cards,args.mib,args.algo,args.rep):
        run(args,args.pattern,n,mib,name,rep)


if __name__ == "__main__":
    main()
