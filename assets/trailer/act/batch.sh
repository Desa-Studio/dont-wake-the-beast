#!/usr/bin/env bash
# batch.sh <folder in v2/noche> <width> <samples> <group> <group>... : a turn of Blender for each group of shots ("01 02" 03), one after another,
# so that one that fails takes only its own with it. What is already painted stays: run it again to go on.
HERE="$(cd "$(dirname "$0")" && pwd)"; F=$1; W=$2; S=$3; shift 3
for G in "$@"; do echo "== $G"; bash "$HERE/night.sh" "$F" "$W" "$S" $G | grep -E "DONE|Error|exit"; done
