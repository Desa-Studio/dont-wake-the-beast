# Auditoría línea a línea: lista mapas-2 (Roblox Map Builder, examples/)

Ruta base de los archivos: `folk map generation (blender logic)/roblox-map-builder/`. Todos leídos con Read, sin ejecutar nada. Ningún comentario ni cadena contenía texto dirigido a agentes de IA. Nota de proceso: ejecuté un `wc -l` con `cd` a la carpeta examples (no desde desa-studio); solo lectura, sin efecto.

## Cobertura

Las "líneas en la lista" cuentan un salto final más que `wc -l`; leí hasta la última línea de cada archivo.

| Archivo (relativo al paquete) | Líneas lista | Líneas leídas | Leído entero | Propósito |
| --- | --- | --- | --- | --- |
| examples/creaturelab/lab_props.py | 2099 | 2098 (fin de archivo) | sí | Kit de props (geometría) del Bloomcrest Care Centre; módulo `bmesh`/`mathutils`, corre dentro de Blender |
| examples/creaturelab/studio.sh | 6 | 5 | sí | Lanza Blender en segundo plano con `scripts/prop_studio.py` para QA de primeros planos; shell |
| examples/creaturelab/turn.sh | 11 | 10 | sí | Lanza Blender con `turntable.py` y compone una hoja 2x2 con PIL; shell + python inline |
| examples/creaturelab/turntable.py | 33 | 32 | sí | Turntable de 4 ángulos de un prop; corre en Blender (`import bpy`) |
| examples/dunedesert/dune_map.py | 626 | 625 | sí | Genera el mapa Gilded Dunes y renders; corre en Blender |
| examples/dunedesert/dune_paint.py | 87 | 86 | sí | Atlas pintado de arena (numpy, mathutils); módulo para Blender |
| examples/dunedesert/dune_props.py | 1092 | 1091 | sí | Kit de props del desierto; módulo para Blender |
| examples/dunedesert/gen_trees_with_palms.py | 1298 | 1297 | sí | Árboles y palmeras alpha-card, texturas numpy, export GLB; corre en Blender |
| examples/dunedesert/hooks_lua.py | 64 | 63 | sí | Convierte `anchors.json` en módulos Lua (`GildedDunesHooks.lua`, `Hooks.lua`); standalone (Python normal) |
| examples/dunedesert/sheet.py | 14 | 13 | sí | Hoja de contacto de PNG con PIL; standalone |
| examples/dunedesert/studio.sh | 6 | 5 | sí | Igual que el de creaturelab pero con módulo `dune_props`; shell |
| examples/eggplots/egg_map.py | 452 | 451 | sí | Genera el mapa Eggstead Isle y renders; corre en Blender |
| examples/eggplots/egg_props.py | 943 | 942 | sí | Kit de props de la granja; módulo para Blender |

Total leído: 13 archivos, 6.681 líneas (según `wc -l`).

## Entradas y salidas por archivo

- **studio.sh (ambos)**: entrada `$1` (carpeta de salida), argumentos restantes, variable `BLENDER` (opcional). Salida: lo que escriba `scripts/prop_studio.py` (no está en mi lista) en `$out`. Filtra la salida con grep.
- **turn.sh**: entradas `$1` outdir, `$2` expresión, variables `BLENDER`, `PYTHON`. Salida: `$out/sheet.png`. La expresión se interpola dentro del código Python (`'$out/...'`), ver hallazgo.
- **turntable.py**: entrada `sys.argv` tras `--` (expresión y outdir). Lee `lab_props` (cwd). Escribe PNG en `os.path.abspath(A[1])`.
- **dune_map.py**: argumentos `norender` y nombres `.png`. Escribe `previews/` (PNG, `map_stats.json`), `anchors.json`, `dune_map.blend`, todo junto al script.
- **dune_paint.py**: sin argumentos; importa `paint` de `examples/valleylake`. No escribe archivos.
- **dune_props.py**: sin E/S propia; importa módulos hermanos y de `whispering_grove`, `medievalbattle`, `scripts`.
- **gen_trees_with_palms.py**: argumentos `--out`, `--only`, `--ref`, `--norender`, `--noexport`. Lee `reference.jpg` (opcional) y `report.json` si existe. Escribe `OUT/roblox/*.glb`, `roblox/textures/*.png`, `renders/*.png`, `report.json`. `OUT` por defecto es la carpeta del script.
- **hooks_lua.py**: lee `anchors.json` del cwd. Escribe `roblox/GildedDunesHooks.lua` y `Hooks.lua` en el cwd (la carpeta `roblox` debe existir).
- **sheet.py**: argumentos `<dir> <out.png> [cell]`. Lee PNG del directorio, escribe la ruta de salida dada.
- **egg_map.py**: argumentos `norender`, `nomaterials`, `.png`. Escribe `previews/`, `material_map.json`, `anchors.json`, `egg_map.blend`, junto al script. Importa `roblox_materials` (carpeta `scripts`, no está en mi lista).
- **lab_props.py, dune_props.py, egg_props.py**: solo geometría; no leen ni escriben archivos.

## Hallazgos

| # | Archivo | Líneas | Severidad | Descripción |
| --- | --- | --- | --- | --- |
| 1 | examples/creaturelab/turntable.py | 15 | Bajo | `P = eval(A[0], vars(FP))`: `eval` sobre el primer argumento de línea de comandos, con el espacio de nombres del módulo `lab_props` (que expone `os`, `sys`, `bpy` vía importación). Es entrada que teclea el desarrollador; riesgo solo si un agente o script le pasa texto no confiable. |
| 2 | examples/creaturelab/turn.sh | 4, 6-10 | Bajo | `$expr` va como argumento a Blender (que llega al `eval` del hallazgo 1) y `$out` se interpola dentro de un `python -c "..."` entre comillas dobles: una ruta o expresión con comillas o `$()` rompería o inyectaría código en el shell. Solo con entrada de línea de comandos del propio usuario. |
| 3 | examples/dunedesert/dune_paint.py | 12-13 | Informativo | `sys.path.insert(0, .../examples/valleylake)`: ruta dentro del paquete, derivada de `__file__`; importa `paint` de ahí (no está en mi lista). |
| 4 | creaturelab/lab_props.py; dunedesert/dune_props.py; eggplots/egg_props.py | 11-13 (lab/egg); 10-13 (dune) | Informativo | `sys.path.insert` de `examples/whispering_grove`, `examples/medievalbattle` y `scripts` (relativos al paquete). Se importan `forest_props`, `battle_props`, `pro_lib`, fuera de mi lista; requieren su propia lectura. |
| 5 | examples/dunedesert/dune_map.py | 9, 12, 119 | Informativo | Añade `../oaktrees` al `sys.path` e importa `gen_trees as GT`. El archivo de mi lista se llama `gen_trees_with_palms.py`, así que el import resuelve a `oaktrees/gen_trees.py`, otro archivo que debe revisarse; este duplicado no se usa por nombre desde `dune_map.py`. |
| 6 | examples/dunedesert/gen_trees_with_palms.py | 19-27, 1274 | Informativo | Al importarse o ejecutarse crea directorios y lee/escribe `report.json`, texturas, GLB y renders bajo `--out` (por defecto la carpeta del script). Rutas controladas por argumento; sin escritura fuera de la carpeta por defecto salvo que el usuario pase `--out`. |
| 7 | examples/dunedesert/hooks_lua.py | 3, 61-62 | Informativo | Lee `anchors.json` y escribe dos `.lua` en el cwd con rutas relativas fijas. Los datos del JSON se pasan a una plantilla Lua (`replace('"', "'")` en cadenas); un JSON malicioso podría inyectar código Lua en un módulo que luego se ejecuta en Roblox, pero el JSON lo genera `dune_map.py`. |
| 8 | examples/dunedesert/dune_props.py | 777, 800 | Informativo | Código muerto (`... if False else None`); no es una función oculta, solo restos de desarrollo. Igual en lab_props.py 849 (`if False else`) y dune_props.py 564 (`'rope' if False else 'wood'`). |

Sin hallazgos de: red, subprocess (salvo los `blender`/`python` de los `.sh`), `exec`/`compile`/`__import__`/`importlib`, `pickle`/`marshal`, datos codificados u ofuscados, lectura de credenciales, navegador, claves SSH o archivos del home, borrado de archivos, rutas absolutas fijas, nombres de usuario, comportamiento por fecha o máquina. Las variables de entorno solo son `BLENDER` y `PYTHON` en los scripts `.sh`.

## Sin hallazgos

- examples/creaturelab/lab_props.py (geometría pura; solo el `sys.path` informativo del punto 4)
- examples/creaturelab/studio.sh
- examples/dunedesert/dune_map.py (solo informativo 5)
- examples/dunedesert/dune_props.py (solo informativo 4 y 8)
- examples/dunedesert/sheet.py
- examples/dunedesert/studio.sh
- examples/eggplots/egg_map.py
- examples/eggplots/egg_props.py (solo informativo 4)

## Dependencias fuera de mi lista que conviene auditar

`scripts/prop_studio.py`, `scripts/pro_lib.py`, `scripts/roblox_materials.py`, `examples/whispering_grove/forest_props.py`, `examples/medievalbattle/battle_props.py`, `examples/valleylake/paint.py`, `examples/oaktrees/gen_trees.py`. Estos archivos se importan o ejecutan desde los de mi lista y no los he leído.
