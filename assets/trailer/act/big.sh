#!/usr/bin/env bash
# big.sh <1|2> : everything at 1920, in two lanes that never take more than two turns of Blender. Each group is a turn of its own and
# what is painted stays, so it can be stopped and run again. The first lane ends with the night from its last shot back, to meet the second.
HERE="$(cd "$(dirname "$0")" && pwd)"; cd "$HERE"
if [ "$1" = 1 ]; then
  SCENE=title bash night.sh hd-titulo 1920 24
  for s in b a; do for g in "W1 W2 W3" "W4 W5 W6"; do SCENE=worlds bash night.sh hd-mundos-$s 1920 24 $s $g; done; done
  bash batch.sh hd-noche 1920 24 "10 11" 09 08 07 06 05
else
  bash batch.sh hd-noche 1920 24 "01 02" 03 04 05 06 07 08
fi
