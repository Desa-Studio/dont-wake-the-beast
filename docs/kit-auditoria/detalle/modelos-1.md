# Auditoría línea a línea: modelos-1 (LihFolk Stud Voxel Pack, examples)

Todos los archivos se leyeron enteros con la herramienta Read. Ruta base de la tabla: `LihFolk-Stud-Voxel-Pack-Full/lihfolk-stud-voxel/`. No se ejecutó nada. Solo se usó shell para `wc -l` y `grep` (confirmación de patrones, sin red).

## Cobertura

| Archivo | Líneas en la lista | Líneas leídas | Leído entero | Propósito |
| --- | --- | --- | --- | --- |
| examples/arctic_fox.py | 127 | 127 | sí | Definición de datos (paleta, huesos, build, clips) de un zorro ártico; módulo puro (solo `import math`), lo carga un constructor externo |
| examples/axolotl.py | 151 | 151 | sí | Igual: definición de datos de un ajolote (branquias, huesos, clips); solo `import math` |
| examples/brick/abyssal_angler_brick.py | 433 | 433 | sí | Jefe rape abisal en voxeles; corre en Blender (`import bpy`), genera .blend, renders y rig |
| examples/brick/arcane_train_brick.py | 280 | 280 | sí | Locomotora de vapor voxel; Blender |
| examples/brick/bone_hydra_brick.py | 557 | 557 | sí | Hidra de hueso, 3 cuellos; Blender |
| examples/brick/ember_dragon_brick.py | 491 | 491 | sí | Dragón de brasa con alas; Blender |
| examples/brick/frost_mammoth_brick.py | 369 | 369 | sí | Mamut de escarcha; Blender |
| examples/brick/gate_brick.py | 80 | 80 | sí | Puerta de castillo estática; usa `bld.Grid` (no leído); sin `import bpy` directo |
| examples/brick/kraken_brick.py | 421 | 421 | sí | Kraken con 8 tentáculos y agua; Blender |
| examples/brick/kraken_post.py | 55 | 55 | sí | Post-proceso independiente (PIL/numpy): halos de brillo y hojas de contacto sobre PNG |
| examples/brick/lich_king_brick.py | 564 | 564 | sí | Rey lich flotante con bastón; Blender |
| examples/brick/living_armor_brick.py | 506 | 506 | sí | Armadura viviente con espada; Blender |
| examples/brick/mimic_chest_brick.py | 480 | 480 | sí | Cofre mimic con patas; Blender |
| examples/brick/props_brick.py | 450 | 450 | sí | Props de naturaleza, pueblo y armas con `bld.Grid`; sin `import bpy` directo (lo usará `bld`, no leído) |
| examples/brick/scarecrow_king_brick.py | 558 | 558 | sí | Rey espantapájaros con guadaña; Blender |

Total: 15 archivos, 5.520 líneas leídas (suma de la lista). `wc -l` da una menos en cada archivo porque la lista cuenta la última línea sin salto final.

## Entradas, salidas y patrones comunes

- Entradas: `sys.argv` tras `--` (`render`, `views`, nombres de vista, nombre de prop en `props_brick.py`); archivo `assets/roblox_square_studs.png` (relativo a `HERE/../..`); en `kraken_post.py` el argumento 1 es un directorio de salida.
- Salidas (todas con `HERE` como base): carpeta `out_<script>/` con `.blend`, `render/*.png` (_mask, _glow), más lo que escribe `brick_rig.export` (no leído); `ember_dragon` añade `solid.npz` (línea 386, `np.savez_compressed`, sin pickle); `living_armor` añade `sword_test.txt` (línea 340).
- No hay: red, `subprocess`/`os.system`, `eval`/`exec`/`compile`/`__import__`/`importlib`, `pickle`/`marshal`/`allow_pickle`, datos codificados u ofuscados, lectura de credenciales, tokens, datos de navegador, claves SSH, `getenv`/`environ`, borrados de archivos, rutas absolutas ni nombres de usuario fijos, comportamiento dependiente de fecha, usuario o máquina. Verificado con lectura completa y con `grep` de los patrones.
- Único `os.makedirs`: línea de `REN` (dentro de `out_<script>/render`). Único `open(..., 'w')`: `living_armor_brick.py:340`.
- `bpy.data.objects.remove` solo limpia la escena de Blender (no el disco).

## Hallazgos

### H1. Medio. `sys.path.insert(0, ...)` con respaldo a `~/.claude/skills/...` (12 archivos)
Cada script antepone al `sys.path` la primera carpeta que contiene `brick_rig.py` (o `bld.py`): primero `HERE/../../scripts`, y si no existe, una carpeta dentro de la home del usuario. Al ir con `insert(0, ...)`, todo módulo de esa carpeta sombrea al resto (incluida la stdlib) y su código se ejecuta al importar. Si el paquete está intacto, gana la ruta relativa; el riesgo aparece al mover los scripts o si falta `scripts/`. Si ninguna existe, `next()` lanza `StopIteration`.

Lista completa de fallbacks (archivo:línea):
- abyssal_angler_brick.py:13 (`~/.claude/skills/stud-voxel-creatures/scripts`)
- arcane_train_brick.py:12 (idem)
- bone_hydra_brick.py:12 (idem)
- ember_dragon_brick.py:11 (idem)
- frost_mammoth_brick.py:10 (idem)
- gate_brick.py:6 (`~/.claude/skills/lihfolk-stud-voxel/scripts`, busca `bld.py`)
- kraken_brick.py:9 (`.../stud-voxel-creatures/scripts`)
- kraken_brick.py:13-14 (segundo fallback: la imagen `~/.claude/skills/stud-voxel-creatures/assets/roblox_square_studs.png`; solo se lee como textura)
- lich_king_brick.py:12 (idem)
- living_armor_brick.py:11 (idem)
- mimic_chest_brick.py:11 (idem)
- props_brick.py:8 (`.../lihfolk-stud-voxel/scripts`, busca `bld.py`)
- scarecrow_king_brick.py:10 (`.../stud-voxel-creatures/scripts`)

arctic_fox.py, axolotl.py y kraken_post.py no tienen fallback.

### H2. Bajo. Dependencias no leídas ejecutan código y escriben
`brick_rig.py` (importado en 11 scripts; `brick_rig.export(...)` escribe artefactos y rig) y `bld.py` (`Grid`, `export`, `trace` en gate_brick.py y props_brick.py) quedan fuera de esta lista. Lo que hacen no se puede juzgar desde estos archivos.

### H3. Bajo. Escritura fuera de una carpeta de salida dedicada
- gate_brick.py:79: `g.export('CastleGate', HERE, glow=GLOW)` exporta directo en la carpeta de ejemplos.
- props_brick.py:449: `g.export(name, HERE, glow=GLOW)`, igual.
Es el directorio del propio script, no un destino arbitrario, pero no usa `out_<script>/`.

### H4. Bajo. `props_brick.py:438`/`443` carga `refs/<nombre>.npz` vía `g.trace(...)`
El nombre sale de la tabla `PROPS` (no de argv libre) y la ruta es `HERE/refs/`. La seguridad de la carga (si `bld.py` usa `np.load` con `allow_pickle`) depende de `bld.py`, no leído.

### H5. Bajo. `kraken_post.py:9-10, 30, 39, 54`
Si se pasa un directorio como argumento 1, escribe `*_fx.png` en `<dir>/render` y `sheet.png` en `<dir>`. `side_by_side.png` se escribe en la carpeta del script (línea 54), no en la salida. Sin argumento y sin `out_kraken*`, `sorted(...)[-1]` falla con `IndexError`. Solo lee PNG/JPG con PIL.

### H6. Informativo. Incoherencias de código y comentarios
- arcane_train_brick.py:149: `stud[:] = False and kind == 1` evalúa a `False`, y el comentario dice lo contrario (que todo ladrillo sólido lleva stud). Tampoco `stud` se usa luego en `build`.
- arcane_train_brick.py:1/5: el comentario habla de `train_fable.py`; el archivo se llama distinto.
- kraken_post.py:1: el docstring habla de `kraken.py`; el archivo hermano es `kraken_brick.py`.
- props_brick.py:152-153 y 429-433 definen entradas de `PROPS` (`ThornBow`, `Sniper`, `Pistol`, `Rifle`) que se sobrescriben en 442-443; las definiciones previas son código muerto.
- gate_brick.py:6 y props_brick.py:8 usan el nombre de skill `lihfolk-stud-voxel`; los demás usan `stud-voxel-creatures`. Los dos nombres hacen que el respaldo apunte a carpetas distintas.
- Cabeceras que mencionan `scripts/run_brick.ps1` (abyssal_angler:2, bone_hydra:2, ember_dragon:2/4, frost_mammoth:2/4, kraken:2, lich_king:4, living_armor:4, mimic_chest:4): es un lanzador PowerShell que no está en esta lista; solo se cita en comentarios.
- lich_king_brick.py:412: `assert` aborta el script si hay solapes; living_armor_brick.py:341 imprime "Error" sin abortar.

### H7. Informativo. Escrituras de resultados auxiliares
ember_dragon_brick.py:386 (`solid.npz`) y living_armor_brick.py:340 (`sword_test.txt`) escriben dentro de `out_<script>/`. Dentro de la carpeta de salida; sin riesgo.

## Sin hallazgos

- examples/arctic_fox.py: datos puros, sin E/S.
- examples/axolotl.py: datos puros, sin E/S.
(El resto de archivos solo tiene los hallazgos H1-H7 arriba; ninguno contiene código ajeno a su propósito declarado.)

## Juicio global
Código de generación procedural de modelos coherente con su propósito; sin red, procesos, ejecución dinámica ni acceso a credenciales. Lo único destacable es el patrón de `sys.path` con respaldo a `~/.claude/skills` y las dependencias `brick_rig.py` y `bld.py` no cubiertas por esta lista.
