"""Check the original Chapter 4 binary on the 32-card AHC workloads.

The backend can stall if multiple Post signals overwrite a boolean. Bound the
wall time of this check only. A timeout never produces a measurement.
"""
import os
import subprocess
import sys
from pathlib import Path
from tempfile import TemporaryDirectory

from run import MIB, PATTERNS, csv_rows, digest, encode, inputs, verify


def probe(root, mode):
    binary = (root / "build/allreduce_910b/SimAI_simulator").resolve(strict=True)
    size = 3*MIB
    ids = iter(range(32))
    groups = [[next(ids) for _ in range(k)] for k in PATTERNS[mode]]
    with TemporaryDirectory(prefix="ref533-", dir="/tmp") as tmp:
        case = Path(tmp)
        topo = inputs(root, case, groups)
        stats, expected, _, key = encode(case, "ahc", groups, size, True)
        cmd = [str(binary), "-t", "1", "-w", "rank0.json", "-n", str(topo), "-c", "network.conf"]
        result = dict(pattern=mode, limit_s=8, binary_sha256=digest(binary.read_bytes()),
                      operations_sha256=key, config_sha256=digest((case/"network.conf").read_bytes()),
                      topology_sha256=digest(topo.read_bytes()))
        try:
            subprocess.run(cmd, cwd=case, env=dict(os.environ, AS_SEND_LAT="3"),
                           timeout=8, check=True, stdout=subprocess.DEVNULL)
        except subprocess.TimeoutExpired:
            return dict(**result, status="timeout", max_us="")
        verify(case, stats, size, expected)
        return dict(**result, status="completed", max_us=max(r["duration_us"] for r in stats))


if __name__ == "__main__":
    if not __debug__:
        raise ValueError("Do not disable assertions")
    rows = [probe(Path(sys.argv[1]).resolve(), mode) for mode in ("span", "pair")]
    csv_rows(Path(sys.argv[2]), rows)
    for row in rows:
        print(row["pattern"], row["status"], row["max_us"])
