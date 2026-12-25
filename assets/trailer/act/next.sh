#!/usr/bin/env bash
# next.sh : what waits for Blender, in short batches. First one look at each thing; then `next.sh go` paints it all.
cd "$(dirname "$0")"
if [ "$1" != go ]; then
  bash night.sh mira-noche 480 10 look 04 08 09 10 & SCENE=worlds bash night.sh mira-mundos 480 12 b look & wait
  SCENE=worlds bash night.sh mira-mundos 480 12 a look W6
else
  bash batch.sh dos 640 24 04 08 "09 10" & (SCENE=worlds bash night.sh mundos-b 640 24 b; SCENE=worlds bash night.sh mundos-a 640 24 a) & wait
fi
