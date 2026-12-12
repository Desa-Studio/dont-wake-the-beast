# Auditoría línea a línea: scripts Blender de LihFolk Vault V2

Alcance: 15 archivos Python (`45 Procedural Blender Assets/scripts` y `skills/roblox-blender-modeling/scripts`), 7166 líneas, todas leídas con Read. Después se hizo un grep de comprobación (subprocess, socket, urllib, http, eval, exec, compile, __import__, pickle, marshal, base64, environ, getenv, expanduser, .ssh, handlers, timers, shutil, os.remove, unlink, open) sobre los 15 archivos; solo coincide con lo ya anotado abajo. No se ejecutó nada ni se abrió ningún `.blend`.

## Cobertura

Rutas relativas a `LihFolk Vault V2` (carpeta interior; `45 Procedural…` está en `LihFolk Vault V2/45 Procedural Blender Assets/scripts/`, las skills en `skills/roblox-blender-modeling/scripts/`).

| Archivo | Líneas en lista | Líneas leídas | Leído entero | Propósito |
| --- | --- | --- | --- | --- |
| 45 Procedural Blender Assets/scripts/build_celestial_gate.py | 384 | 384 | sí | Genera un portal de piedra con vórtice, cristales y render de preview; corre dentro de Blender (`bpy`, `-b --factory-startup`) |
| 45 Procedural Blender Assets/scripts/build_chibi_chicken.py | 268 | 268 | sí | Gallina chibi con rig y pose, render y `.blend`; Blender |
| 45 Procedural Blender Assets/scripts/build_cosmic_sword.py | 334 | 334 | sí | Espada cósmica con nebulosa, rocas y render; Blender |
| 45 Procedural Blender Assets/scripts/build_dash.py | 269 | 269 | sí | Animación de "dash" de un R15 con efectos; abre un `.blend` externo, renderiza stills y MP4; Blender |
| 45 Procedural Blender Assets/scripts/build_log_cabin.py | 615 | 615 | sí | Cabaña de troncos nevada en 8 módulos; importa `lihfolk_bpy`/`lihfolk_curves`; Blender |
| 45 Procedural Blender Assets/scripts/build_low_poly_trees.py | 149 | 149 | sí | Tres árboles low-poly, exporta FBX y preview; Blender |
| 45 Procedural Blender Assets/scripts/build_mesh_vfx_pack.py | 460 | 460 | sí | Paquete de VFX en malla con texturas procedurales (numpy), exporta FBX/GLB; Blender |
| 45 Procedural Blender Assets/scripts/build_shop_stand.py | 162 | 162 | sí | Puesto de mercado estilizado, render y GLB; Blender |
| 45 Procedural Blender Assets/scripts/build_void_owl.py | 423 | 423 | sí | Búho "Void" con rig, máscaras pintadas y renders; Blender |
| 45 Procedural Blender Assets/scripts/build_wolf_v3.py | 284 | 284 | sí | Lobo low-poly con rig, ciclo de caminata, renders y GLB; Blender |
| 45 Procedural Blender Assets/scripts/pose_void_owl.py | 94 | 94 | sí | Posa el rig del búho y renderiza; se lanza con `blender -b VoidOwl_v4.blend --python …`; Blender |
| skills/roblox-blender-modeling/scripts/lihfolk_bpy.py | 557 | 557 | sí | Librería de ayudantes (finish, QA, gate, renders de revisión, export GLB/FBX); Blender |
| skills/roblox-blender-modeling/scripts/lihfolk_creature.py | 1275 | 1275 | sí | Constructor de criaturas desde un JSON (SDF, remesh, bake Cycles, rig, animación, export, previews); librería y CLI dentro de Blender |
| skills/roblox-blender-modeling/scripts/lihfolk_curves.py | 1041 | 1041 | sí | Matemática de curvas y constructores de malla (sweep, lathe, extrude); Blender (`bpy`, `bmesh`) |
| skills/roblox-blender-modeling/scripts/lihfolk_house.py | 851 | 851 | sí | Constructores paramétricos de casas, tuberías de gate/export/preview; Blender |

Total: 15 archivos, 7166 líneas leídas, todos enteros.

### Entradas y salidas por archivo

- Los 10 `build_*.py` y `pose_void_owl.py`: no leen variables de entorno ni argumentos propios. Escriben en `<carpeta del script>/out/` (se crea con `os.makedirs`): PNG, `.blend`, FBX, GLB y MP4. `build_dash.py` lee `../../18 Rigs and Skeletons/R15_Blocky/R15_Blocky.blend` (existe en la bóveda). `pose_void_owl.py` lee el `.blend` abierto desde la línea de comandos. `build_log_cabin.py` lee los módulos `lihfolk_*` de `skills/…/scripts` y escribe además `out/build_info.json`.
- `lihfolk_bpy.py`: no lee archivos. `render_review`, `export_glb` y `export_fbx` escriben en la carpeta o ruta que pasa quien llama.
- `lihfolk_creature.py`: CLI `-- spec.json <out_dir> [--blend f] [--no-render]`. Lee el JSON de spec (`json.load`) y, en `glb_check`, el GLB que él mismo exportó (lectura binaria con `json.loads` sobre el trozo JSON). Escribe en `<out_dir>`: PNG de bake y previews, `.glb`, `.fbx`, `_stats.json` y opcionalmente `.blend`.
- `lihfolk_curves.py`: no lee ni escribe archivos.
- `lihfolk_house.py`: no lee archivos. `export_modules` y `render_preview` escriben en la ruta que pasa quien llama.

## Hallazgos

| # | Archivo | Líneas | Severidad | Hallazgo |
| --- | --- | --- | --- | --- |
| 1 | build_dash.py | 9-10 | Medio | Abre con `bpy.ops.wm.open_mainfile` un `.blend` de otra carpeta de la bóveda (`R15_Blocky.blend`); un `.blend` puede llevar scripts/drivers embebidos que no se leyeron aquí y que se ejecutarían si la auto-ejecución está activa. El `.blend` no se abrió ni se analizó. |
| 2 | build_log_cabin.py | 10 | Bajo | `sys.path.append(...)` añade una ruta fuera de la carpeta del script (`<bóveda>/skills/roblox-blender-modeling/scripts`, tres niveles arriba); resuelve a la carpeta hermana de la misma bóveda, que contiene los `lihfolk_*` ya revisados, pero el módulo que se importe se ejecuta con todos los permisos. |
| 3 | pose_void_owl.py | 2, 9 | Bajo | Depende de `VoidOwl_v4.blend` pasado por línea de comandos; el script no lo valida. Si se abre otro `.blend`, se ejecuta su contenido embebido como en el hallazgo 1 (el script en sí solo hace `bpy.data.objects["VoidOwlRig"]`). |
| 4 | lihfolk_creature.py | 1225 | Informativo | `build_creature` llama a `bpy.ops.wm.read_factory_settings(use_empty=True)`: borra la escena abierta. Es inofensivo con `--factory-startup`, pero destructivo si se ejecuta desde un Blender interactivo o por el MCP. Igual en 8 de los `build_*` (p. ej. build_celestial_gate.py:13). |
| 5 | lihfolk_creature.py | 35 | Informativo | `sys.path.append(os.path.dirname(os.path.abspath(__file__)))`: añade su propia carpeta, dentro del paquete. |
| 6 | lihfolk_creature.py | 1245 | Informativo | `"date": time.strftime("%Y-%m-%d")` se guarda en `_stats.json`; es solo metadato, ninguna lógica depende de la fecha. |
| 7 | build_log_cabin.py | 612 | Informativo | `json.dump(info, open(OUT + "/build_info.json", "w"))` sin cerrar el archivo; escribe dentro de `out/`. |
| 8 | build_celestial_gate.py, build_chibi_chicken.py, build_low_poly_trees.py, build_void_owl.py | 5, 5, 5, 11 | Informativo | Las docstrings citan otros nombres de archivo (`build_portal.py`, `build_chicken_chibi.py`, `build_trees.py`, `build_void_owl_v4.py`); descuido de nomenclatura, el código no hace nada con eso. |
| 9 | build_log_cabin.py | 11-13 | Informativo | `importlib.reload(lf)` y `importlib.reload(lc)` sobre módulos propios; no es carga dinámica de código externo. |
| 10 | lihfolk_creature.py, lihfolk_bpy.py, lihfolk_house.py | 1259, 540-546, 796-811 | Informativo | Las rutas de salida vienen de los argumentos del llamador y se escribe en ellas sin restricción; es esperado para una librería de export, pero el script no impide escribir fuera de la carpeta de trabajo si se le pasa esa ruta. |

Revisado y negativo en todos los archivos: red, procesos, `eval`/`exec`/`compile`/`__import__`, deserialización insegura (`pickle`, `marshal`, `allow_pickle`), datos codificados u ofuscados, lectura de credenciales, tokens, datos de navegador, claves SSH o archivos del home, borrado de archivos, rutas absolutas o nombres de usuario fijos, dependencia de usuario/máquina, `bpy.app.handlers`, temporizadores, texto dirigido a agentes de IA. Las docstrings y comentarios son descripciones técnicas del flujo de trabajo; no contienen instrucciones dirigidas a una IA.

## Sin hallazgos

Sin ningún hallazgo (ni siquiera Informativo): build_chibi_chicken.py (salvo la docstring y `read_factory_settings` ya anotadas), build_cosmic_sword.py, build_low_poly_trees.py, build_mesh_vfx_pack.py, build_shop_stand.py, build_wolf_v3.py, lihfolk_bpy.py (salvo el punto 10), lihfolk_curves.py, lihfolk_house.py (salvo el punto 10). Estos archivos solo hacen geometría y materiales procedurales, renders y exports a `out/` o a la ruta pedida.
