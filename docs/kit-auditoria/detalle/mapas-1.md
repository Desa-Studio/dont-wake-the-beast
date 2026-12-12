# Auditoría línea a línea: mapas-1 (Roblox Map Builder, examples)

Ruta base de los archivos: `folk map generation (blender logic)/roblox-map-builder/`. Total: 25 archivos, 6806 líneas, todas leídas con Read.

## Cobertura

| Archivo | Líneas (lista) | Líneas leídas | Leído entero | Propósito |
| --- | --- | --- | --- | --- |
| examples/candyland/candy_map.py | 724 | 724 | sí | Genera el mapa Sugarcrest en Blender (`import bpy`); escribe .blend, JSON y renders |
| examples/candyland/candy_props.py | 1223 | 1223 | sí | Kit de props de geometría procedural (bpy/bmesh) para candyland |
| examples/candyland/candy_studio.py | 12 | 12 | sí | Wrapper para prop_studio con materiales de previsualización |
| examples/candyland/hooks_lua.py | 55 | 55 | sí | Standalone: anchors.json a Hooks.lua (Luau generado) |
| examples/candyland/studio.sh | 6 | 6 | sí | Lanza Blender en segundo plano con prop_studio.py para renders QA |
| examples/canyonbazaar/canyon_map.py | 614 | 614 | sí | Genera el mapa Canyon Bazaar en Blender (bpy) |
| examples/canyonbazaar/canyon_props.py | 861 | 861 | sí | Kit de props procedurales (bpy/bmesh) |
| examples/canyonbazaar/closeup.py | 20 | 20 | sí | Render de un prop suelto en Blender (bpy) |
| examples/canyonbazaar/grid.py | 11 | 11 | sí | Standalone (PIL): mosaico de imágenes con etiquetas |
| examples/canyonbazaar/studio.sh | 6 | 6 | sí | Lanza Blender con prop_studio.py |
| examples/cavemap/cave_map.py | 951 | 951 | sí | Genera el mapa Glowroot Caverns en Blender (bpy) |
| examples/cavemap/cave_ores.py | 145 | 145 | sí | Props de mineral (bpy), redefine ore_pile y cart_load |
| examples/cavemap/cave_paint.py | 73 | 73 | sí | Atlas pintado con numpy; reutiliza valleylake/paint.py |
| examples/cavemap/cave_palette.py | 40 | 40 | sí | Datos de paleta (diccionarios puros) |
| examples/cavemap/cave_props.py | 473 | 473 | sí | Kit de props procedurales (bpy) |
| examples/cavemap/cave_props2.py | 255 | 255 | sí | Parte 2 del kit: minería, puentes, estaciones |
| examples/cavemap/cave_props3.py | 459 | 459 | sí | Parte 3: estaciones, héroe, cascada, importa cave_ores |
| examples/cavemap/grid.py | 10 | 10 | sí | Standalone (PIL): mosaico de `*_<tag>.png` de un directorio |
| examples/cavemap/hooks_lua.py | 68 | 68 | sí | Standalone: anchors.json a GlowrootCavernsHooks.lua |
| examples/cavemap/palette_sheet.py | 33 | 33 | sí | Standalone (PIL): hoja de muestras a previews/palette.png |
| examples/cavemap/post.py | 11 | 11 | sí | Standalone (PIL, numpy): bloom sobre un PNG |
| examples/cavemap/post_export.py | 22 | 22 | sí | Standalone: reescribe reglas de colisión en roblox/GlowrootCavernsSetup.lua y manifest.json |
| examples/cavemap/studio.sh | 6 | 6 | sí | Lanza Blender con prop_studio.py |
| examples/creaturelab/hooks_lua.py | 52 | 52 | sí | Standalone: anchors.json a BloomcrestHooks.lua |
| examples/creaturelab/lab_map.py | 676 | 676 | sí | Genera el mapa Bloomcrest en Blender (bpy) |

Los módulos importados que no están en esta lista (pro_lib, roblox_materials, forest_props, battle_props, medievalbattle, valleylake/paint.py, scripts/prop_studio.py, lab_props) NO se leyeron. Cualquier conclusión sobre ellos queda fuera de este informe.

## Hallazgos

Ningún hallazgo de severidad Crítico, Alto o Medio. No hay red, procesos, ni deserialización insegura. Tampoco hay datos codificados, lectura de credenciales, ni rutas absolutas o nombres de usuario. Ningún archivo depende de fecha, usuario o máquina.

1. **examples/canyonbazaar/closeup.py:14, severidad Bajo.** `P = eval(A[0], vars(FP))` evalúa como código Python el primer argumento de línea de comandos (`"expr"`), con el espacio de nombres de canyon_props. Es la entrada que teclea el desarrollador, no datos de archivo ni de red.
2. **examples/canyonbazaar/closeup.py:4, severidad Bajo.** `sys.path.insert(0, os.getcwd())` antepone el directorio de trabajo al path de importación. Si el cwd contuviera un `pro_lib.py` o `canyon_props.py` ajeno, se importaría ese código. Depende de dónde se ejecute.
3. **examples/candyland/studio.sh:5, canyonbazaar/studio.sh:5, cavemap/studio.sh:5, severidad Bajo.** `"${BLENDER:-blender}"` ejecuta lo que diga la variable de entorno BLENDER. Los `"$@"` (expresiones del usuario) se pasan a `prop_studio.py`, que no se leyó y probablemente evalúa esas expresiones. Todo es entrada del desarrollador.
4. **cavemap/hooks_lua.py:3, post_export.py:12-20, creaturelab/hooks_lua.py:3 y 51, severidad Informativo.** Usan rutas relativas al cwd (`anchors.json`, `roblox/...`), a diferencia de los hooks de candyland que usan `HERE`. Si se ejecutan desde otra carpeta, leen o escriben allí. `post_export.py` reescribe `roblox/GlowrootCavernsSetup.lua` y `manifest.json` in situ (escritura dentro de lo esperado).
5. **candyland/hooks_lua.py:10-11, cavemap/hooks_lua.py:11, creaturelab/hooks_lua.py:7, severidad Informativo.** Insertan nombres y atributos de anchors.json en cadenas Lua con `%s` sin escapar. El JSON lo genera el propio mapa, así que no hay riesgo real salvo que se manipule anchors.json a mano.
6. **candyland/candy_props.py:204, 352-356, 984, 1096; cavemap/cave_props3.py:420, severidad Informativo.** Uso de `__import__('mathutils')`, `__import__('bpy')` y `__import__('pro_lib')` con cadena constante. Es estilo compacto, no carga dinámica de código arbitrario.
7. **candyland/candy_map.py:8 y 14, 701; canyonbazaar/canyon_map.py:8, 13; cavemap/cave_map.py:7; creaturelab/lab_map.py:9; candy_props.py:5-6; canyon_props.py:11-13; cave_props.py:8-11; cave_paint.py:5-6, severidad Informativo.** Modifican `sys.path` solo hacia carpetas del propio paquete (`HERE`, `examples/whispering_grove`, `medievalbattle`, `valleylake`, `scripts`). Ninguna sale del paquete. Los módulos `pro_lib` y `roblox_materials` vienen de `scripts/`, que no estaba en la lista.
8. **candy_map.py:702-709, canyon_map.py:574 y 602-606, cave_map.py:941-943, lab_map.py:619 y 664-668, hooks_lua.py (todos), severidad Informativo.** Las escrituras (material_map.json, anchors.json, hooks.json, previews/, *.blend, Hooks.lua, roblox/*.lua) van todas a `HERE`, a `previews/` o a `roblox/`. No hay borrados, ni escrituras fuera de la carpeta del paquete o de trabajo.

## Sin hallazgos

Sin ninguna observación relevante (ni siquiera informativa): candyland/candy_studio.py, canyonbazaar/canyon_props.py (solo geometría), canyonbazaar/grid.py, cavemap/cave_ores.py, cavemap/cave_palette.py, cavemap/cave_props.py, cavemap/cave_props2.py, cavemap/grid.py, cavemap/palette_sheet.py, cavemap/post.py, cavemap/cave_map.py, creaturelab/lab_map.py, candyland/candy_props.py (salvo el punto informativo 6) y canyon_map.py (salvo 7 y 8).
