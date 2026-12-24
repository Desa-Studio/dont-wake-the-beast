#!/usr/bin/env bash
# From the root: runs the probe in the cloud, with the ids of docs/entorno.md, and leaves nothing behind.
id() { grep -F "| $1 |" docs/entorno.md | grep -oE '[0-9]{6,}' | head -1; }
export JEST_ROBLOX_UNIVERSE_ID=$(id "Universo de pruebas") JEST_ROBLOX_PLACE_ID=$(id "Lugar de integración continua")
SPEC=tests/shared/PageLocaleProbe.spec.luau; trap 'rm -f $SPEC game.rbxl' EXIT
py -X utf8 assets/page/locale/probe.py $SPEC
bash /d/desa-studio-trabajo/tanda1/turno.sh nube l1 jest-roblox --backend open-cloud --formatters agent --testPathPattern PageLocaleProbe > /d/desa-studio-trabajo/tanda1/l1/probe.log 2>&1
CODE=$?; grep -a "Received" .jest-roblox/last-run.log | sed 's/ ;; /\n/g'; tail -n 5 /d/desa-studio-trabajo/tanda1/l1/probe.log; exit $CODE
