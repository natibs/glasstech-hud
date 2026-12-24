#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source setup/motion.sh
unset GLASSTECH_REDUCED_MOTION
gdbus() { echo "$renderer"; }
renderer=llvmpipe
[[ $(gt_motion_profile) == reduced ]]
renderer='virgl (Mesa Intel HD 530)'
[[ $(gt_motion_profile) == virtual ]]
[[ $(GLASSTECH_REDUCED_MOTION=0 gt_motion_profile) == full ]]
renderer='Mesa Intel HD 530'
[[ $(gt_motion_profile) == full ]]
[[ $(GLASSTECH_REDUCED_MOTION=1 gt_motion_profile) == reduced ]]
