# Prueba técnica D36 · Rojo con archivos `.luau` y Wally con tipos de paquetes

- **Tarea:** R001-T002 · **Fecha:** 2026-12-12 · **Máquina:** Windows 11, Rokit 1.2.0
- **Pasa si:** el lugar construye y los paquetes resuelven tipos.
- **Resultado:** pasa. Se queda Wally 0.3.2; pesde no hace falta.

## Qué se corrió

Herramientas instaladas con `rokit install` (salida de `rokit list` y de cada `--version`):

```text
• jest-roblox → christopher-buss/jest-roblox-cli @ 0.4.12
• luau-lsp    → JohnnyMorganz/luau-lsp           @ 1.70.1
• lune        → lune-org/lune                    @ 0.11.2
• rojo        → rojo-rbx/rojo                    @ 7.7.1
• selene      → Kampfkarren/selene               @ 0.33.0
• stylua      → JohnnyMorganz/StyLua             @ 2.6.0
• wally       → UpliftGames/wally                @ 0.3.2

rojo: Rojo 7.7.1
luau-lsp: 1.70.1
selene: selene 0.33.0
stylua: stylua 2.6.0
lune: lune 0.11.2
wally: wally 0.3.2
jest-roblox: 0.4.12
```

Paquetes con `wally install`:

```text
[INFO ] Updating package index https://github.com/UpliftGames/wally-index...
[INFO ] Downloaded 50 packages!
```

Quedan `Packages/` (Trove 1.8.0 y Signal 2.0.3), `DevPackages/` (Jest 3.10.0, JestGlobals 3.10.0 y
sus 46 dependencias) y `wally.lock`, de 258 líneas.

Construcción y mapa de fuentes:

```text
$ rojo build default.project.json -o build/game.rbxl
Building project 'dont-wake-the-beast'
Built project to game.rbxl
exit 0
$ rojo build test.project.json -o build/test.rbxl
Building project 'dont-wake-the-beast-tests'
Built project to test.rbxl
exit 0
$ rojo sourcemap default.project.json -o sourcemap.json
Created sourcemap at sourcemap.json
exit 0
```

`build/game.rbxl` pesa 17.423 bytes y `build/test.rbxl`, 670.962.

## Tipos de los paquetes

Módulo temporal `src/shared/Infra/TrialTrove.luau`, en `--!strict`, que hace
`require(ReplicatedStorage.Packages.Trove)`. Primero con un error sembrado, para comprobar que el
analizador ve el tipo real y no `any`:

```lua
local wrong: number = trove:Add(Instance.new("Part"))
```

```text
$ luau-lsp analyze --platform=roblox --definitions=@roblox=<globalTypes.d.luau> --sourcemap=sourcemap.json src/shared/Infra/TrialTrove.luau
[game/ReplicatedStorage/Shared/Infra/TrialTrove](11,1): TypeError: Expected this to be 'number', but got 'Part'
exit 1
```

El analizador resolvió `Trove.new()` y dedujo que `trove:Add(Instance.new("Part"))` devuelve
`Part`. Sin el error sembrado, y con `local part: Part = trove:Add(Instance.new("Part"))`:

```text
$ luau-lsp analyze --platform=roblox --definitions=@roblox=<globalTypes.d.luau> --sourcemap=sourcemap.json src/shared/Infra/TrialTrove.luau src/shared/Config/Game.luau
exit 0
```

El módulo temporal se borró al terminar. Formato y linter sobre el esqueleto:

```text
$ stylua --check src
exit 0
$ selene src
0 errors
0 warnings
0 parse errors
exit 0
```

## Decisión que se anota al cierre (D36)

Rojo 7.7.1 construye el lugar con archivos `.luau` y Wally 0.3.2 instala paquetes cuyos tipos
resuelve luau-lsp 1.70.1 a través del mapa de fuentes de Rojo. Se mantienen los dos.

## Lo que queda abierto

- **Definiciones de Roblox para el analizador.** `luau-lsp analyze` las necesita como archivo
  (`--definitions=@roblox=<ruta>`) y Rokit no las instala. En esta prueba se usó la copia que
  guarda la extensión de VS Code en la máquina (`globalTypes.PluginSecurity.d.luau`, del
  2026-07-09). De dónde las toma la puerta de calidad se decide en R001-T005.
- **`rokit install` pide confiar en cada herramienta la primera vez.** En esta máquina se marcaron
  con `rokit trust`; en integración continua va `--no-trust-check` (R001-T007).
