# Auditoría línea a línea: mapas-5 (Roblox Map Builder, examples)

Ruta base de los archivos: `roblox-map-builder/examples/`. Todos leídos con Read, ninguno ejecutado.

## Cobertura

| Archivo | Líneas en lista | Líneas leídas | Leído entero | Propósito |
| --- | --- | --- | --- | --- |
| skyrise/sky_models3.py | 107 | 107 | sí | Modelos de props (mesa, lava, árbol, farola, cartel); `import bpy` indirecto (bmesh/mathutils), corre dentro de Blender |
| skyrise/sky_models4.py | 209 | 209 | sí | Detalle del suelo, puentes y fuente; dentro de Blender (bmesh) |
| skyrise/sky_props.py | 525 | 525 | sí | Kit de props Skyrise; dentro de Blender; importa módulos hermanos |
| sugarworks/sugar_kit_sheet.py | 53 | 53 | sí | Hoja de QA de props, renderiza PNG; `import bpy` |
| sugarworks/sugar_map.py | 275 | 275 | sí | Genera el mapa Sugarworks, guarda .blend, previews y JSON; `import bpy` |
| sugarworks/sugar_props.py | 433 | 433 | sí | Kit de props Sugarworks; dentro de Blender |
| towncity/city_paint.py | 219 | 219 | sí | Atlas pintado con numpy, UV remap; usa bpy |
| towncity/hooks_lua.py | 59 | 59 | sí | Standalone: anchors.json a módulo Lua |
| towncity/studio.sh | 7 | 7 | sí | Lanza Blender (prop_studio.py) y contact_sheet.py |
| towncity/town_kit.py | 6 | 6 | sí | Reexporta los módulos del kit |
| towncity/town_landmarks.py | 584 | 584 | sí | Props de hitos (ayuntamiento, estación, banco, etc.); dentro de Blender |
| towncity/town_map.py | 620 | 620 | sí | Genera el mapa Maple Junction, guarda .blend, anchors.json, previews; `import bpy` |
| towncity/town_props.py | 487 | 487 | sí | Generador de fachadas y piezas; dentro de Blender |
| towncity/town_street.py | 256 | 256 | sí | Mobiliario urbano y árboles; dentro de Blender |
| towncity/town_vehicles.py | 213 | 213 | sí | Coches, autobús, tren; dentro de Blender |
| valleylake/compare.py | 9 | 9 | sí | Standalone (PIL): imagen lado a lado |
| valleylake/grid.py | 10 | 10 | sí | Standalone (PIL): cuadrícula de PNG |
| valleylake/hooks_lua.py | 47 | 47 | sí | Standalone: anchors.json a Lua |
| valleylake/paint.py | 148 | 148 | sí | Atlas pintado numpy, remap UV; usa bpy en `atlas`/`install` |
| valleylake/post.py | 11 | 11 | sí | Standalone (PIL/numpy): bloom de preview |
| valleylake/studio.sh | 6 | 6 | sí | Lanza Blender con prop_studio.py |
| valleylake/turn.sh | 11 | 11 | sí | Lanza turntable.py y compone hoja con Python |
| valleylake/turntable.py | 33 | 33 | sí | Turntable de un prop, `import bpy`, evalúa una expresión |
| valleylake/valley_map.py | 1010 | 1010 | sí | Genera el mapa Mistvale Lake; `import bpy`; escribe .blend, JSON, previews |
| valleylake/valley_props.py | 1069 | 1069 | sí | Kit de props Mistvale; dentro de Blender |
| voidrealm/grid.py | 10 | 10 | sí | Standalone (PIL): igual que valleylake/grid.py |
| voidrealm/hooks_lua.py | 58 | 58 | sí | Standalone: anchors.json a Lua |
| voidrealm/post.py | 11 | 11 | sí | Standalone: igual que valleylake/post.py |
| voidrealm/studio.sh | 6 | 6 | sí | Lanza Blender con prop_studio.py |

Total: 29 archivos, 6492 líneas leídas, todos enteros.

## Hallazgos

1. valleylake/turntable.py:15, severidad Bajo. `P = eval(A[0], vars(FP))` evalúa una expresión recibida por línea de comandos (`sys.argv` tras `--`); la teclea el desarrollador, pero cualquier script que lo invoque con texto no confiable ejecutaría código.
2. valleylake/turntable.py:5, severidad Bajo. `sys.path.insert(0, os.getcwd())` antepone el directorio de trabajo, fuera del paquete; `import valley_props` y otros resolverían contra un archivo plantado en el cwd.
3. valleylake/turn.sh:4-10, severidad Bajo. `$out` y `$expr` (argumentos) se interpolan en el código de `python -c "..."` y se pasan a `eval` en turntable.py; un argumento con comillas o `$()` ejecutaría código.
4. towncity/studio.sh:5-6, valleylake/studio.sh:5, voidrealm/studio.sh:5, valleylake/turn.sh:4-5, severidad Informativo. Ejecutan lo que digan las variables de entorno `BLENDER`, `PYTHON` y `MOD` (`"${BLENDER:-blender}"`); por diseño, pero un entorno hostil las redirige a otro binario.
5. valleylake/hooks_lua.py:3,46 y voidrealm/hooks_lua.py:3,56-57, severidad Informativo. Leen `anchors.json` y escriben `roblox/*.lua` con rutas relativas al cwd, no al paquete. towncity/hooks_lua.py:4,55-57 usa `HERE` y escribe en `HERE/roblox` y `HERE/Hooks.lua` (dentro del paquete).
6. towncity/hooks_lua.py:6-10, valleylake/hooks_lua.py:7, voidrealm/hooks_lua.py:4-9, severidad Informativo. Los valores de `anchors.json` se insertan en Lua con `"%s"` sin escapar; si el JSON lo generara otro origen, podría inyectarse código Lua que luego corre en Studio. El JSON lo escribe el propio mapa (town_map.py:611, valley_map.py:1001).
7. sky_props.py:4-5, sugar_props.py:4-5, town_props.py:10-12, valley_props.py:9-11, city_paint.py:13-14, town_map.py:15, valley_map.py:16, severidad Informativo. `sys.path.insert` a carpetas hermanas dentro del paquete (`whispering_grove`, `medievalbattle`, `scripts`, `valleylake`, `oaktrees`), construidas desde `__file__`; sin ruta externa.
8. sky_props.py:521-524, severidad Informativo. `from sky_models import *` y `sky_models2` importan módulos que no están en mi lista y no he leído.
9. Dependencias no auditadas en esta pasada (fuera de mi lista): `forest_props`, `battle_props`, `pro_lib`, `roblox_materials`, `gen_trees`, `prop_studio.py`, `contact_sheet.py`, `sky_models.py`, `sky_models2.py`.

## Sin hallazgos

Sin red, procesos lanzados desde Python, `exec`/`compile`/`__import__`/`importlib`, `pickle`/`marshal`/`np.load`, datos codificados, lectura de credenciales/navegador/SSH/home, borrados, rutas absolutas ni nombres de usuario fijos, ni lógica dependiente de fecha, usuario o máquina en ninguno de los 29 archivos. Escrituras solo en `HERE/previews`, `HERE/*.blend`, `HERE/anchors.json`, `HERE/material_map.json` o cwd relativo (ver 5).

Archivos sin ningún hallazgo propio: skyrise/sky_models3.py, skyrise/sky_models4.py, sugarworks/sugar_kit_sheet.py, sugarworks/sugar_map.py, sugarworks/sugar_props.py, towncity/city_paint.py, towncity/town_kit.py, towncity/town_landmarks.py, towncity/town_map.py, towncity/town_props.py, towncity/town_street.py, towncity/town_vehicles.py, valleylake/compare.py, valleylake/grid.py, valleylake/paint.py, valleylake/post.py, valleylake/valley_map.py, valleylake/valley_props.py, voidrealm/grid.py, voidrealm/post.py. (sky_props.py solo el punto 7-8.)
