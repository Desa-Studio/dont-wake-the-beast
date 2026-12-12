# Auditoría línea a línea: mapas-3 (Roblox Map Builder, carpeta examples)

Ruta base de los paquetes: `folk map generation (blender logic)/roblox-map-builder/examples/`. Todos los archivos se leyeron enteros con la herramienta Read, sin ejecutar nada. No se encontró texto dirigido a agentes de IA en comentarios, docstrings ni cadenas.

## Cobertura

| Archivo (relativo a examples/) | Líneas en lista | Líneas leídas | Leído entero | Propósito |
| --- | --- | --- | --- | --- |
| eggplots/hooks_lua.py | 58 | 58 | sí | Standalone. Convierte `anchors.json` en el módulo Lua `roblox/EggsteadHooks.lua` (anclas invisibles). |
| eggplots/sheet.py | 12 | 12 | sí | Standalone (PIL). Hoja de contacto PNG de props front/back. |
| eggplots/studio.sh | 6 | 6 | sí | Shell. Lanza Blender en segundo plano con `prop_studio.py` para QA de primeros planos. |
| fishcenter/fish_map.py | 797 | 797 | sí | Blender (`bpy`). Genera el mapa Tidehook Lagoon, `anchors.json`, `.blend` y renders. |
| fishcenter/fish_props.py | 1321 | 1321 | sí | Blender (`bmesh`, `mathutils`). Kit de props geométricos del mapa de pesca. |
| fishcenter/hooks_lua.py | 48 | 48 | sí | Standalone. `anchors.json` a `roblox/TidehookLagoonHooks.lua`. |
| fishcenter/studio.sh | 6 | 6 | sí | Shell. Igual que eggplots/studio.sh con `--module fish_props`. |
| frostpeak/frost_kit_sheet.py | 52 | 52 | sí | Blender. Renderiza hoja QA del kit Frostpeak. |
| frostpeak/frost_map.py | 359 | 359 | sí | Blender. Genera el pueblo Frostpeak, `.blend` y renders. |
| frostpeak/frost_props.py | 283 | 283 | sí | Blender. Kit de props de nieve (cabaña, pino, pozo, puesto, torre de hielo). |
| medievalbattle/battle_map.py | 565 | 565 | sí | Blender. Genera el mapa Riverfield Siege (arena espejada). |
| medievalbattle/battle_props.py | 1609 | 1609 | sí | Blender. Kit de props medievales (torres, muros, máquinas de asedio). |
| medievalbattle/closeup.py | 20 | 20 | sí | Blender. Render de detalle de un prop elegido por expresión de línea de comandos. |
| moonclean/moon_map.py | 560 | 560 | sí | Blender. Genera el mapa Moon Sweepers (cráter terraceado). |
| moonclean/moon_props.py | 756 | 756 | sí | Blender. Kit de props espaciales. |

Total: 15 archivos, 6452 líneas leídas, todas.

## Hallazgos

Resumen: no hay red, no hay procesos lanzados desde Python, no hay `exec`/`compile`/`__import__`/`importlib`, no hay `pickle`/`marshal`/`np.load`, no hay datos codificados ni ofuscados, no hay lectura de credenciales ni de carpetas del usuario, no hay rutas absolutas ni nombres de usuario, y nada depende de fecha, usuario o máquina. Los puntos siguientes son los únicos relevantes.

1. **medievalbattle/closeup.py, línea 14, Bajo.** `eval(A[0], vars(FP))` ejecuta como código Python el primer argumento de línea de comandos (`P = eval(A[0], vars(FP))`). Es el patrón esperado ("expr" que teclea el desarrollador), pero cualquier agente o script que lo invoque con texto no confiable ejecutaría código arbitrario dentro de Blender.
2. **medievalbattle/closeup.py, línea 4, Bajo.** `sys.path.insert(0, os.getcwd())` antepone el directorio actual al path de importación; `battle_props` y `pro_lib` se resuelven desde ahí. Si se ejecuta desde una carpeta con un `battle_props.py` o `pro_lib.py` ajenos, se importaría ese código. Es una ruta fuera del paquete, no fija.
3. **eggplots/studio.sh, línea 5, y fishcenter/studio.sh, línea 5, Bajo.** Ejecutan `"${BLENDER:-blender}"`: el binario lo decide la variable de entorno `BLENDER` (o el `blender` del PATH). Además pasan `"$@"` (expresiones del usuario) a `scripts/prop_studio.py`, que no está en esta lista y puede evaluar esas expresiones; conviene confirmarlo en la auditoría de ese archivo. La salida se filtra con `grep` y se descarta el resto (`2>&1`).
4. **eggplots/hooks_lua.py, líneas 4-12 y 55, y fishcenter/hooks_lua.py, líneas 3-7 y 46, Bajo.** Leen `anchors.json` del directorio actual e interpolan nombres, tipos y atributos dentro del código Lua generado sin escapar comillas. Si `anchors.json` no es de confianza, se puede inyectar código Lua en el módulo generado, que luego se ejecutaría dentro del juego. En el flujo normal el JSON lo escribe `egg_map.py`/`fish_map.py` del propio kit. Escriben solo en `roblox/` relativo al cwd (eggplots crea la carpeta, fishcenter no).
5. **Informativo, todos los `*_map.py` y `frost_kit_sheet.py`.** `sys.path.insert(0, HERE)` (carpeta del script) y, en `fish_props.py` líneas 9-11, `frost_props.py` línea 6, `battle_props.py` línea 9 y `moon_props.py` línea 8, rutas relativas a `../../examples/*` y `../../scripts`. Todas quedan dentro del paquete. Los módulos `pro_lib`, `roblox_materials` y `forest_props` no están en esta lista.
6. **Informativo, escrituras.** Los scripts de mapa escriben solo en la carpeta del propio script (`previews/`, `*_map.blend`, `anchors.json`, `material_map.json`): fish_map.py 16/788-789, frost_map.py 11/350, battle_map.py 13/558, moon_map.py 12/538, frost_kit_sheet.py 10. `closeup.py` línea 19 escribe en la ruta que se le pase como argumento (`os.path.abspath(A[1])`). `sheet.py` línea 11 escribe `sheet.png` dentro del directorio dado como argumento. No hay borrados.
7. **Informativo, funcional, no de seguridad.** `fish_map.py` usa `re` en `place()` (línea 114) pero lo importa en la línea 137; funciona porque `place()` se llama después. `frost_props.py` usa la clave de brillo `'rune'` (línea 277) que no define en `G.GLOW`. Posible comentario con código viejo en `battle_map.py` línea 375 (inocuo).

## Sin hallazgos

- eggplots/sheet.py (solo lee PNG del directorio dado y escribe `sheet.png`)
- fishcenter/fish_props.py
- frostpeak/frost_kit_sheet.py (solo el Informativo 5/6 común)
- frostpeak/frost_map.py (solo Informativo 5/6)
- frostpeak/frost_props.py (solo Informativo 5/7)
- medievalbattle/battle_map.py (solo Informativo 5/6)
- medievalbattle/battle_props.py (solo Informativo 5; `import bpy` dentro de `add_into`, línea 231, es legítimo)
- moonclean/moon_map.py (solo Informativo 5/6)
- moonclean/moon_props.py

Juicio global: sin conducta maliciosa; código de generación geométrica coherente con su propósito, con solo riesgos Bajos por `eval` de argumento de línea de comandos, `os.getcwd()` en el path y Lua generado sin escapar.
