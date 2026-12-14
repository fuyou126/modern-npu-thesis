#!/usr/bin/env bash
# Run the four distributions serially in WSL with the Chapter 4 working copy.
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
work=$(mktemp -d /tmp/topo533.XXXXXXXX)
echo "$work"
for pattern in uniform centered mixed skewed; do
    python3 -B run.py --binary "$exe" --root "$root" --out "$work/raw" \
        --pattern "$pattern" --cards 1024 --mib 24.375 --algo ring ahc tree
done
python3 -B topology/collect.py "$work/raw" "$work/data"
{
    bash environment.sh "$build" "$root" | sed '1s/5.3.3(3)/5.3.3(4)/'
    sha256sum topology/*.py topology/*.sh
    (cd "$work/raw" && sha256sum network.conf *.topo)
} > "$work/data/environment.txt"
echo "$work/data"
