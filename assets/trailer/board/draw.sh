#!/usr/bin/env bash
# draw.sh : the storyboard, in four sheets, out of shots.json. It uses the headless browser Playwright left on this PC.
HERE="$(cd "$(dirname "$0")" && pwd)"; OUT="${1:-/d/desa-studio-trabajo/tanda1/v2/lamina}"; WIN="$(cygpath -m "$OUT")"
SHELL_EXE="$(ls -d "$LOCALAPPDATA"/ms-playwright/chromium_headless_shell-*/*/chrome-headless-shell.exe | tail -1)"
[ -f "$OUT/img/meadow.png" ] || py -X utf8 "$HERE/cut.py" "$WIN/img"
cp "$HERE/board.html" "$OUT/"
{ printf 'window.SHOTS = '; cat "$HERE/../shots.json"; } > "$OUT/shots.js"
cp "$(ls "$LOCALAPPDATA"/Roblox/Versions/*/content/fonts/Montserrat-Black.ttf | head -1)" "$OUT/img/M.ttf"
for f in "$HERE"/../faces/*.png; do n="${f##*-}"; cp "$f" "$OUT/img/face-$n"; done
for sheet in second:1930 a:1310 bc:1620 clips:2500; do
  timeout 40 "$SHELL_EXE" --headless --hide-scrollbars --virtual-time-budget=8000 --window-size=2000,${sheet#*:} \
    --screenshot="$WIN/${sheet%:*}.png" "file:///$WIN/board.html?page=${sheet%:*}" 2>&1 | grep -iE "error|written" &
done
wait
