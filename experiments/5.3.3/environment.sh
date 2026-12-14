#!/usr/bin/env bash
# Identify the actual build, including local source changes.
set -euo pipefail
cd "$(dirname "$0")"
build=$(realpath "$1")
root=$(realpath "${2:-$HOME/AI_ComSim}")
echo '5.3.3(3) 910B, one blocking FP32 AllReduce per invocation'
date --iso-8601=seconds
grep -E '^PRETTY_NAME=' /etc/os-release
uname -r
grep -m1 'model name' /proc/cpuinfo
python3 -V
g++ --version | sed -n '1p'
echo 'AI_ComSim WSL working copy'
git -C "$root" rev-parse HEAD
git -C "$root" diff --stat -- astra-sim-alibabacloud/astra-sim/
echo 'ns-3 release, --enable-mtp, -t 1, AS_SEND_LAT=3'
echo 'SHA-256 of simulator and selected sources'
(
    cd "$build"
    base=ns-3-alibabacloud/simulation
    src=astra-sim-alibabacloud/astra-sim
    sha256sum "$base"/build/scratch/ns3.36.1-AstraSimNetwork \
        "$base"/build/lib/libns3.36.1-{applications,point-to-point}.so \
        "$base"/src/point-to-point/model/{rdma-hw.cc,switch-node.h,switch-mmu.cc} \
        "$src"/network_frontend/ns3/{entry,common}.h "$src"/system/MockHcclFlowModel.cc \
        "$src"/system/collective/{HcclFlowScheduler.cc,HcclFlowScheduler.hh,HccsSim.hh}
)
echo 'SHA-256 of the HCCL input models and scripts'
sha256sum "../../参考材料/HCCL 集合通信算法建模源码/hccl_format"/AllReduce/{ring_allreduce,ahc,muti_tree}.py
sha256sum *.py *.sh
