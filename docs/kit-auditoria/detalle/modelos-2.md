# Auditoria linea a linea: LihFolk Stud Voxel Pack (lote modelos-2)

Rutas relativas a `LihFolk-Stud-Voxel-Pack-Full/lihfolk-stud-voxel/`. Todos los archivos se leyeron enteros con Read. Ningun archivo se ejecuto ni se modifico. Ningun comentario, docstring ni cadena contiene instrucciones dirigidas a agentes de IA.

## Cobertura

| Archivo | Lineas (lista) | Lineas leidas | Leido entero | Proposito |
| --- | --- | --- | --- | --- |
| examples/brick/scorpion_king_brick.py | 357 | 357 | si | Modelo voxel de jefe escorpion; Blender (bpy); renderiza y exporta GLB rigged |
| examples/brick/shop_brick.py | 78 | 78 | si | Edificio estatico "Shop" con bld.Grid; Blender |
| examples/brick/storm_griffin_brick.py | 532 | 532 | si | Modelo de jefe grifo; Blender |
| examples/brick/swamp_croc_brick.py | 370 | 370 | si | Modelo de jefe cocodrilo; Blender |
| examples/brick/terrain_brick.py | 153 | 153 | si | Piezas de terreno (Cliff, Waterfall, Wall, WallCorner) con bld.Grid; Blender |
| examples/brick/tower_brick.py | 80 | 80 | si | Torre de vigia estatica con bld.Grid; Blender |
| examples/brick/tyrant_rex_brick.py | 429 | 429 | si | Modelo de jefe T-Rex; Blender |
| examples/brick/venom_widow_brick.py | 344 | 344 | si | Modelo de jefe arana; Blender |
| examples/brick/volcano_tortoise_brick.py | 452 | 452 | si | Modelo de jefe tortuga volcan; Blender |
| examples/brick/war_mech_brick.py | 445 | 445 | si | Modelo de mech de guerra; Blender |
| examples/brick/war_rhino_brick.py | 300 | 300 | si | Modelo de rinoceronte (ejemplo base); Blender |
| examples/bunny.py | 142 | 142 | si | Definicion de criatura (datos + funciones de animacion) para studlib; modulo puro Python, cargado desde Blender |
| examples/duck.py | 110 | 110 | si | Idem, pato |
| examples/owl.py | 134 | 134 | si | Idem, buho |
| examples/penguin.py | 137 | 137 | si | Idem, pinguino |
| examples/red_panda.py | 148 | 148 | si | Idem, panda rojo |
| scripts/bld.py | 139 | 139 | si | Ayudante de edificios estaticos (clase Grid); corre dentro de Blender via brick_rig |
| scripts/brick_rig.py | 251 | 251 | si | Rig y exportacion GLB/JSON, luego reimporta y renderiza; Blender (import bpy diferido) |
| scripts/brick_sheet.py | 18 | 18 | si | Hoja de contacto de PNG con Pillow; Python independiente |
| scripts/compare.py | 55 | 55 | si | Superpone silueta de render sobre concepto (NumPy + Pillow); Python independiente |
| scripts/post.py | 58 | 58 | si | Contorno, hoja, GIF y MP4 (ffmpeg); Python independiente |
| scripts/post_glow.py | 50 | 50 | si | Contorno + brillo (bloom) sobre renders; Python independiente |
| scripts/run.ps1 | 12 | 12 | si | Lanzador PowerShell: Blender + studlib.py + post.py |
| scripts/run_brick.ps1 | 16 | 16 | si | Lanzador PowerShell: Blender + modelo + post_glow + brick_sheet |
| scripts/studlib.py | 361 | 361 | si | Ejecutor de criaturas (rig de cajas, render, export Luau/JSON); Blender |
| scripts/trace_ref.py | 49 | 49 | si | Traza un mapa de color .npz desde una imagen; Python independiente (NumPy + Pillow) |

Total: 25 archivos, 5220 lineas en la lista, 5220 leidas, todos "leido entero: si".

## Hallazgos

Resumen de comportamiento comun (para contextualizar):
- Entradas: argumentos tras `--` (`sys.argv`), `BLENDER_EXE` (run.ps1:4, run_brick.ps1:5), `GLOW_STRONG` (post_glow.py:28/33, fijado por run_brick.ps1:12), assets del paquete `assets/roblox_square_studs.png`, ficheros .npz (bld.py:56).
- Salidas: siempre dentro de carpeta `out_<ID>` junto al script (modelos), `<script>/out/<NAME>` o la ruta del 3.er argumento (studlib.py:22), o `OUT` pasado a `brick_rig.export`. Nunca borran nada (no hay `remove`, `unlink`, `rmtree`; el unico `Remove-Item` es `Remove-Item Env:GLOW_STRONG`, run_brick.ps1:12 y :15, que borra una variable de entorno).
- Sin red, sin lectura de credenciales/tokens/navegador/SSH, sin pickle/marshal, sin datos codificados u ofuscados, sin comportamiento dependiente de fecha, usuario o maquina (semillas fijas; la fecha "2026-11" en war_rhino_brick.py:1 es solo un comentario).

1. **Medio** - Fallback de `sys.path` a `~/.claude/skills/...` (importa codigo desde el HOME del usuario si no existe la ruta relativa del paquete). Cada una usa `next(p for p in (<ruta del paquete>, <ruta del HOME>) if exists(...))`; la ruta del paquete tiene prioridad, pero si falta se ejecuta codigo de otra carpeta fuera del paquete. Ademas el nombre del skill alternativo (`stud-voxel-creatures`) no coincide con el del paquete (`lihfolk-stud-voxel`).
   - examples/brick/scorpion_king_brick.py:11 (`stud-voxel-creatures`, busca brick_rig.py)
   - examples/brick/storm_griffin_brick.py:11 (idem)
   - examples/brick/swamp_croc_brick.py:12 (idem)
   - examples/brick/tyrant_rex_brick.py:12 (idem)
   - examples/brick/venom_widow_brick.py:11 (idem)
   - examples/brick/volcano_tortoise_brick.py:13 (idem)
   - examples/brick/war_mech_brick.py:12 (idem)
   - examples/brick/war_rhino_brick.py:12 (idem)
   - examples/brick/shop_brick.py:6 (`lihfolk-stud-voxel`, busca bld.py)
   - examples/brick/terrain_brick.py:10 (idem)
   - examples/brick/tower_brick.py:6 (idem)
   - Si ninguna ruta existe, `next()` lanza StopIteration (falla, no ejecuta nada).

2. **Bajo** - scripts/brick_rig.py:125-126: fallback de lectura a `~/.claude/skills/stud-voxel-creatures/assets/roblox_square_studs.png` si falta el PNG del paquete. Solo lee una imagen (no cambia `sys.path`), pero sale del paquete y depende del HOME; mismo nombre de skill discrepante.

3. **Bajo** - scripts/studlib.py:13, 21: `importlib.util.spec_from_file_location` + `spec.loader.exec_module(C)` carga y ejecuta el `.py` de criatura pasado en `argv[0]` (codigo arbitrario con los permisos del proceso Blender). Es el proposito declarado (cargar la definicion de criatura), pero la seguridad depende de que el archivo indicado sea de confianza. Los cinco ejemplos incluidos (bunny, duck, owl, penguin, red_panda) son datos y funciones puras de animacion, sin efectos laterales.

4. **Bajo** - scripts/run.ps1:9-10 y scripts/run_brick.ps1:9-10: ejecutan Blender (`& $blender @a`) con `--python` sobre el script de criatura/modelo indicado; ejecutan codigo Python arbitrario del archivo pasado. Es el proposito, pero implica ejecucion de proceso externo. run.ps1:11 y run_brick.ps1:13-14 ejecutan `py` con scripts del paquete (post.py, post_glow.py, brick_sheet.py).

5. **Bajo** - scripts/post.py:43-44: `subprocess.run([ffmpeg(), ...], check=True)` (lista de argumentos, sin `shell=True`, rutas generadas internamente). `ffmpeg()` (post.py:49-53) usa `shutil.which('ffmpeg')` o importa `imageio_ffmpeg` (post.py:52) y ejecuta el binario que devuelva. Depende del PATH de la maquina. Escribe `list.txt` y `<Clip>.mp4` en la carpeta de salida (post.py:38-42).

6. **Informativo** - Rutas absolutas codificadas: `C:\Program Files\Blender Foundation\*\blender.exe` (run.ps1:5, run_brick.ps1:6) como respaldo cuando `BLENDER_EXE` no esta definido; elige la version mas alta por nombre de carpeta. Sin nombres de usuario codificados.

7. **Informativo** - scripts/bld.py:7: `sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))` (dentro del paquete). bld.py:56: `np.load(npz)` sin `allow_pickle` (por defecto False, seguro); el .npz lo produce trace_ref.py (np.savez, linea 47) o lo aporta el usuario.

8. **Informativo** - examples/brick/storm_griffin_brick.py:448: `np.savez_compressed(OUT/occ.npz)` (auditoria de componentes conectados); escribe dentro de la carpeta de salida. Todos los modelos de ejemplo hacen `os.makedirs` de `out_<ID>/render` junto al propio script (p. ej. scorpion_king_brick.py:13), es decir, dentro del paquete de ejemplos, no fuera.

9. **Informativo** - scripts/brick_rig.py:204 (`bpy.ops.wm.read_factory_settings`) reinicia la sesion de Blender al verificar; solo afecta a la sesion headless. Exporta e importa su propio GLB (brick_rig.py:186-187, 205).

10. **Informativo** - Discrepancias menores entre codigo y comentarios (sin impacto de seguridad): tyrant_rex_brick.py:357 y venom_widow_brick.py:262 tienen `L.data.shadow_soft_size = 1.0` dentro de un comentario (la linea no se ejecuta); war_rhino_brick.py:5 menciona `rhino_fable.py` como nombre de ejecucion; tyrant_rex_brick.py:119 usa `'LEG' in dir()` (no es evaluacion dinamica); volcano_tortoise_brick.py:66 manipula `globals()` para guardar `_YW/_ZW` (no es exec/eval).

## Sin hallazgos

Archivos sin ningun hallazgo mas alla del comportamiento comun descrito arriba (solo calculo, escritura de imagenes/GLB dentro de la carpeta de salida):
- examples/bunny.py, examples/duck.py, examples/owl.py, examples/penguin.py, examples/red_panda.py (datos y animaciones puras; `import math` unicamente)
- scripts/brick_sheet.py (solo Pillow, lee `<render_dir>/*_fx.png`, escribe el PNG de salida indicado)
- scripts/compare.py (lee dos imagenes y su `_mask.png`, escribe el PNG de salida indicado)
- scripts/post_glow.py (lee `GLOW_STRONG` del entorno solo para ajustar el efecto; escribe `*_fx.png` junto a los renders)
- scripts/trace_ref.py (lee la imagen indicada, escribe el .npz indicado en `argv[7]`)

Los modelos de `examples/brick/` solo tienen los hallazgos 1, 8 y 10 (fallback de `sys.path`, escrituras en su carpeta `out_*`, detalles de comentarios); `bld.py` y `brick_rig.py` solo los hallazgos 2, 7 y 9; `studlib.py`, `post.py` y los dos `.ps1` los hallazgos 3, 4, 5 y 6.
