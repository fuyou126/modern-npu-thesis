#!/usr/bin/env bash
# Build only in a fresh directory. Uses the local Chapter 4 sources including
# the successful return from SendPacketComplete in the ns-3 build copy.
set -euo pipefail
root=${1:-"$HOME/AI_ComSim"}
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d /tmp/ch532.XXXXXXXX)
echo "$work"
cp -r "$root/astra-sim-alibabacloud" "$root/simai_ns3_frontend" "$work/"
sim="$work/ns-3-alibabacloud/simulation"
mkdir -p "$sim"
rsync -a --exclude=/build --exclude=/cmake-cache --exclude=.lock-ns3_linux_build \
  "$root/build/allreduce_910b/ns-3-alibabacloud/simulation/" "$sim/"
cd "$sim"
sed -i 's/pCnt = 1025;/pCnt = 272;/' src/point-to-point/model/switch-node.h
python3 "$here/compact.py" "$work"
./ns3 configure -d release --enable-mtp --disable-werror > "$work/config.log" 2>&1
cmake --build cmake-cache --target scratch_AstraSimNetwork -j "${JOBS:-7}" > "$work/build.log" 2>&1
echo "Ready: $work/ns-3-alibabacloud/simulation/build/scratch/ns3.36.1-AstraSimNetwork"
