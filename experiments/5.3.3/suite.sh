#!/usr/bin/env bash
# Run from WSL. All files are written under a fresh temporary directory.
set -euo pipefail
cd "$(dirname "$0")"
root=$(realpath "${AI_COMSIM_ROOT:-$HOME/AI_ComSim}")
if (( $# )); then
    build=$(realpath "$1")
else
    build=$(bash build.sh "$root" | sed -n '1p')
fi
exe="$build/ns-3-alibabacloud/simulation/build/scratch/ns3.36.1-AstraSimNetwork"
test -x "$exe"
work=$(mktemp -d /tmp/scale533.XXXXXXXX)
echo "$work"
python3 -B - <<'PY'
import run
for label in ("span", "pair"):
    run.baselines._check(run.PATTERNS[label], 3)
PY
function simulate_case {
    python3 -B run.py --binary "$exe" --root "$root" --out "$work/raw" "$@"
}
# Each simulation is an independent single-threaded process. This serial
# schedule also works when memory cannot accommodate multiple backends.
for pattern in span pair; do
    simulate_case --pattern "$pattern" --cards 32 --rep 1 2 3
    simulate_case --pattern "$pattern" --cards 64 128 256 512 1024
    simulate_case --pattern "$pattern" --cards 32 128 --mib 15
    python3 -B run.py --binary "$exe" --root "$root" --plain --out "$work/plain" \
        --pattern "$pattern" --cards 32
    python3 -B run.py --binary "$root/build/allreduce_910b/SimAI_simulator" \
        --root "$root" --plain --out "$work/ref" --pattern "$pattern" --cards 32 --algo ring tree
done
simulate_case --pattern mixed --cards 128 --mib 15
simulate_case --pattern full --cards 128 --mib 3.28125
python3 -B reference.py "$root" "$work/ref/ahc_check.csv"
python3 -B summarize.py "$work" "$work/data"
python3 -B plot.py "$work/data"
bash environment.sh "$build" "$root" > "$work/data/environment.txt"
echo "$work/data"
