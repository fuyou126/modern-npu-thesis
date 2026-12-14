#!/usr/bin/env bash
# From WSL, use the existing build directory as an optional argument.
# All runs use a single backend configuration. Run serially for limited RAM.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$(realpath "${AI_COMSIM_ROOT:-$HOME/AI_ComSim}")
if [[ $# == 0 ]]; then
    build=$(bash build.sh "$root" | sed -n '1p')
else
    build=$(realpath "$1")
fi
exe="$build/ns-3-alibabacloud/simulation/build/scratch/ns3.36.1-AstraSimNetwork"
test -x "$exe"
work=$(mktemp -d /tmp/large533.XXXXXXXX)
echo "$work"
function simulate_large_case {
    python3 -B run.py --binary "$exe" --root "$root" --out "$work/raw" "$@"
}
simulate_large_case --pattern mixed --mib 24.375 --cards 32 64 128 256 --rep 1 2 3
simulate_large_case --pattern mixed --mib 24.375 --cards 512 1024
simulate_large_case --pattern span --mib 24.375 --cards 128
simulate_large_case --pattern pair --mib 24.375 --cards 128
simulate_large_case --pattern full --mib 26.25 --cards 64
python3 -B run.py --binary "$exe" --root "$root" --out "$work/plain" \
    --pattern mixed --mib 24.375 --cards 32 --plain
python3 -B large/collect.py "$work" "$work/data"
python3 -B large/plot_scale.py "$work/data"
{
    bash environment.sh "$build" "$root"
    sha256sum large/*.py large/*.sh "$work/data/network.conf"
} > "$work/data/environment.txt"
echo "$work/data"
