#!/usr/bin/env bash
# A round of drafts, one picture after another and each with its own turn: round.sh icons:b icons:c thumbs:a …
B=C:/Users/xkodi/desa-studio/dont-wake-the-beast/.worktrees/b3-miticas/creatures
L=D:/desa-studio-trabajo/tanda1/l1/beasts/creatures/out/meadow_legendary
for one in "$@"; do
  if [ "${one%%:*}" = thumbs ]; then export PAGE_CREATURES=$B PAGE_BEASTS="meadow_legendary=$L"; else unset PAGE_CREATURES PAGE_BEASTS; fi
  bash assets/page/make/look.sh ${one%%:*} ${one##*:} $SAMPLES; echo "$one $(date +%T)"
done
