# Auditoría línea a línea: mapas-4 (Roblox Map Builder, examples)

Raíz del paquete: `folk map generation (blender logic)/roblox-map-builder/`. Todo lo leído con la herramienta Read, sin ejecutar nada.

## Cobertura

| Archivo (relativo al paquete) | Líneas en lista | Líneas leídas | Leído entero | Propósito |
| --- | --- | --- | --- | --- |
| examples/oaktrees/gen_trees.py | 1065 | 1065 | sí | Genera árboles procedurales (malla + texturas numpy) y exporta GLB/PNG; corre en Blender (`import bpy`), headless |
| examples/onsenvillage/closeup.py | 20 | 20 | sí | Render de primer plano de un prop del kit onsen; Blender (`bpy`) |
| examples/onsenvillage/onsen_map.py | 610 | 610 | sí | Construye el mapa "Yumori Springs", guarda .blend, JSON y renders; Blender |
| examples/onsenvillage/onsen_props.py | 885 | 885 | sí | Kit de props (casas, pagoda, piscinas, árboles) para onsen; Blender (`bmesh`, `mathutils`) |
| examples/petsim/hooks_lua.py | 59 | 59 | sí | Convierte anchors.json en módulos Lua (Hooks.lua / PuffpawHooks.lua); standalone Python |
| examples/petsim/pet_map.py | 687 | 687 | sí | Construye el mapa "Puffpaw Isles", guarda .blend, JSON y renders; Blender |
| examples/petsim/pet_props.py | 1063 | 1063 | sí | Kit de props estilo chibi para el mapa petsim; Blender |
| examples/petsim/sheet.py | 12 | 12 | sí | Hoja de contacto de PNG con PIL; standalone |
| examples/petsim/studio.sh | 6 | 6 | sí | Lanza Blender en headless con prop_studio.py para QA de primeros planos; shell |
| examples/plusspeed/plus_map.py | 283 | 283 | sí | Construye el mapa "+1 Speed Run" con bloques y escribe PlusSpeed.rbxmx; Blender |
| examples/plusspeed/plus_props.py | 362 | 362 | sí | Kit de props de bloques; al final reimporta plus_props_fix y plus_props_v3; Blender |
| examples/plusspeed/plus_props_fix.py | 116 | 116 | sí | Reemplazos v2 de props; Blender (vía `blocks`) |
| examples/plusspeed/plus_props_v3.py | 256 | 256 | sí | Props detallados v3 (lámparas, tienda, hatchery...); Blender (vía `blocks`) |
| examples/plusspeed/plus_props_v4.py | 247 | 247 | sí | Props de pixel-art v4 (zapatilla, huevo, portal, medalla); Blender (vía `blocks`) |
| examples/skyrise/sky_kit_sheet.py | 54 | 54 | sí | Hoja de QA de props de Skyrise con renders; Blender |
| examples/skyrise/sky_map.py | 454 | 454 | sí | Construye el mapa "Skyrise Simulator" (islas flotantes), .blend y renders; Blender |
| examples/skyrise/sky_models.py | 246 | 246 | sí | Modelos v2 (árboles, subsuelo de isla, puerta de zona); Blender |
| examples/skyrise/sky_models2.py | 299 | 299 | sí | Modelos v2 parte 2 (nodos de recurso, estaciones); Blender |

Total: 18 archivos, 7 067 líneas, todas leídas.

Módulos importados que no están en mi lista y por tanto no leí: `pro_lib`, `blocks`, `roblox_materials`, `sky_props`, `forest_props`, `battle_props`, `scripts/prop_studio.py`. Lo que hagan queda fuera de esta auditoría.

## Hallazgos

1. **closeup.py, línea 14, Bajo.** `eval(A[0], vars(FP))` evalúa una expresión que viene de un argumento de línea de comandos que escribe el desarrollador (patrón de uso documentado en la línea 1). No lee de fichero ni de red.
2. **closeup.py, línea 4, Bajo.** `sys.path.insert(0, os.getcwd())` antepone el directorio actual, que no es el del paquete. Ejecutado desde una carpeta con un `onsen_props.py` o `pro_lib.py` ajeno (línea 6 y 7), se importaría ese código. Riesgo de secuestro de imports dependiente del cwd.
3. **studio.sh, línea 5, Bajo.** Ejecuta `"${BLENDER:-blender}"`: el binario lo decide la variable de entorno `BLENDER`. Además pasa `"$@"` (las expresiones del usuario) a `prop_studio.py`, que no está en mi lista. La salida se filtra con grep y se descarta el resto.
4. **gen_trees.py, líneas 25 y 929, Informativo.** `--ref` permite leer cualquier imagen (por defecto `OUT/reference.jpg`) que se carga como pixeles para la hoja de contacto. Solo lectura de imagen, sin ejecución.
5. **gen_trees.py, líneas 20-27, 1040-1041 y 1060, Informativo.** `--out` decide dónde se crean carpetas y se escriben PNG, GLB y `report.json`. Por defecto es la carpeta del script. `json.load` sobre `report.json` en `OUT` (datos de fichero, solo JSON, sin deserialización peligrosa).
6. **hooks_lua.py, líneas 4 y 56-57, Informativo.** Lee `anchors.json` de la carpeta del script y escribe `Hooks.lua` y `roblox/PuffpawHooks.lua` allí mismo. Genera código Lua a partir de datos del JSON interpolados con `%`; el Lua resultante es un módulo normal de Roblox (CollectionService, atributos), sin red ni ejecución dinámica. Si `anchors.json` se manipulara, se inyectaría texto en el Lua generado.
7. **onsen_map.py:8, pet_map.py:6, plus_map.py:4, sky_map.py:4, sky_kit_sheet.py:3, Informativo.** `sys.path.insert(0, HERE)` con la carpeta del propio script (dentro del paquete).
8. **onsen_props.py, líneas 10-12, y pet_props.py, líneas 8-10, Informativo.** `sys.path.insert(0, ...)` hacia `examples/whispering_grove`, `examples/medievalbattle` y `scripts`, todas dentro del paquete. plus_props.py línea 4-5 hace lo mismo con `../../scripts`.
9. **onsen_map.py:572, 600-603, pet_map.py:674-679, plus_map.py:266-269, sky_map.py:432-442, Informativo.** Escriben dentro de la carpeta del script (`previews/`, `roblox/`, `material_map.json`, `fx_points.json`, `anchors.json`, `.blend`). `plus_map.py` genera `PlusSpeed.rbxmx` vía `write_rbxmx` (en `blocks`, no leído). `material_skin()` importa `roblox_materials` dinámicamente desde `scripts` (import normal, no `importlib`).
10. **sky_kit_sheet.py, línea 19, Informativo.** `__import__('math')` con cadena literal fija dentro de una lambda; no es dinámico en la práctica. Además la cabecera (línea 1) nombra `frost_kit_sheet.py`, discrepancia cosmética con el nombre real del archivo.
11. **plus_props.py:360-361 y plus_props_fix.py:4, Informativo.** Importaciones circulares (`from plus_props_fix import *` y `import plus_props as K`). Es estructura, no riesgo.
12. **sheet.py, líneas 4-11, Informativo.** Lee todos los PNG de un directorio dado por argumento y escribe `sheet.png` ahí. Usa PIL, sin red.

Lo buscado y no encontrado en estos 18 archivos: acceso a red (sockets, urllib, requests, http), `subprocess`/`os.system`/`Popen`, `exec`, `compile`, `importlib`, `pickle`, `marshal`, `np.load`, datos codificados u ofuscados (base64, hex largos, cadenas comprimidas), lectura de credenciales o de ficheros del home del usuario, escritura o borrado fuera de la carpeta de salida, rutas absolutas o nombres de usuario fijos, y lógica dependiente de fecha, usuario o máquina. Los comentarios y docstrings son descriptivos y no contienen texto dirigido a agentes.

## Sin hallazgos

Sin ningún hallazgo de severidad Bajo o superior: onsen_map.py, onsen_props.py, pet_map.py, pet_props.py, plus_map.py, plus_props.py, plus_props_fix.py, plus_props_v3.py, plus_props_v4.py, sky_kit_sheet.py, sky_map.py, sky_models.py, sky_models2.py, hooks_lua.py, sheet.py, gen_trees.py (solo observaciones informativas arriba).
