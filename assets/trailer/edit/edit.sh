#!/usr/bin/env bash
# edit.sh [trailer|clip1|clip2|clip3|all] : the edit, out of the takes of D:. It runs from a copy, so that nothing it needs falls in the repository.
# It installs nothing: Remotion has to be in $WORK already (specs/007-tanda-1/v2-trailer.md, V2-T3).
HERE="$(cd "$(dirname "$0")" && pwd)"; LINE=/d/desa-studio-trabajo/tanda1/v2; WORK=$LINE/montaje
[ -d "$WORK/node_modules/remotion" ] || { echo "edit: Remotion is not in $WORK"; exit 1; }
mkdir -p "$WORK/src" "$WORK/public" "$LINE/salida"
cp "$HERE/package.json" "$HERE/tsconfig.json" "$WORK/"; cp "$HERE"/src/* "$WORK/src/"
cp "$HERE/../shots.json" "$LINE/takes.json" "$WORK/src/"
cp -u "$(ls "$LOCALAPPDATA"/Roblox/Versions/*/content/fonts/Montserrat-Black.ttf | head -1)" "$WORK/public/"
# The takes weigh: a link of folders, not a copy.
[ -e "$WORK/public/takes" ] || cmd //c mklink //J "$(cygpath -w "$WORK/public/takes")" "$(cygpath -w "$LINE/takes")" >/dev/null
cd "$WORK" && npx tsc -p . || exit 1
WHAT="${1:-all}"; [ "$WHAT" = all ] && WHAT="trailer clip1 clip2 clip3"
for id in $WHAT; do npx remotion render src/index.ts "$id" "$LINE/salida/$id.mp4" --codec=h264 --crf=17 --concurrency=4 || exit 1; done
