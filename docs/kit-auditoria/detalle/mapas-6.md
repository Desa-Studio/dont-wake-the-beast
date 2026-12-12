# Auditoria linea a linea: mapas-6 (Roblox Map Builder)

Todas las rutas son relativas a `roblox-map-builder/`. Todos los ficheros se leyeron con Read hasta su ultima linea. No se ejecuto nada. Ningun fichero contenia texto dirigido a agentes de IA.

## Cobertura

| Fichero | Lineas (lista) | Lineas leidas | Leido entero | Proposito |
|---|---|---|---|---|
| examples/voidrealm/void_map.py | 649 | 649 | si | Genera el mapa "Shattered Void" en Blender (`import bpy`), guarda .blend, JSON y renders |
| examples/voidrealm/void_paint.py | 64 | 64 | si | Atlas pintado con numpy; reutiliza `valleylake/paint.py` (standalone/Blender) |
| examples/voidrealm/void_props.py | 768 | 768 | si | Biblioteca de props del mapa Void (bmesh, Blender) |
| examples/warehouse/fitlib.py | 66 | 66 | si | Comprobacion de recorte/flotacion de props con BVH (Blender) |
| examples/warehouse/kitlib.py | 143 | 143 | si | Paleta y primitivas del kit de almacen (Blender) |
| examples/warehouse/studio.sh | 5 | 5 | si | Lanza `blender -b` con `prop_studio.py` para renders QA |
| examples/warehouse/tricount.py | 10 | 10 | si | Cuenta triangulos por subensamblaje (Blender) |
| examples/warehouse/wh_equip.py | 272 | 272 | si | Props de entreplanta, oficina y equipo (Blender) |
| examples/warehouse/wh_map.py | 384 | 384 | si | Construye el mapa del almacen, escribe JSON y .blend (Blender) |
| examples/warehouse/wh_props.py | 212 | 212 | si | Palets, cargas y racks; reexporta otros modulos (Blender) |
| examples/warehouse/wh_real.py | 143 | 143 | si | Render Cycles fotorrealista sobre wh_map.blend (Blender) |
| examples/warehouse/wh_struct.py | 293 | 293 | si | Estructura, puertas de muelle, grua (Blender) |
| examples/warehouse/wh_veh.py | 105 | 105 | si | Carretilla y transpaleta (Blender) |
| examples/warehouse/wh_yard.py | 299 | 299 | si | Patio: remolque, tractora, valla, farola (Blender) |
| examples/whispering_grove/forest_map.py | 444 | 444 | si | Genera el mapa Whispering Grove (Blender) |
| examples/whispering_grove/forest_props.py | 649 | 649 | si | Biblioteca de props del bosque (Blender) |
| examples/whispering_grove/kit_sheet.py | 59 | 59 | si | Hoja QA de props del bosque (Blender) |
| references/images/src/compose.py | 101 | 101 | si | Compone imagenes de documentacion con PIL (standalone) |
| references/images/src/gallery.py | 107 | 107 | si | Renderiza pares bueno/malo para la galeria de bugs (Blender) |
| references/images/src/haze.py | 15 | 15 | si | Renderiza dos densidades de bruma (Blender) |
| scripts/annotate_plan.py | 55 | 55 | si | Anota una imagen de plano con marcadores, desde JSON (PIL, standalone) |
| scripts/blocks.py | 191 | 191 | si | Mapas por bloques: malla de previsualizacion y escritor .rbxmx (Blender) |
| scripts/contact_sheet.py | 14 | 14 | si | Hoja de contacto con PIL (standalone) |
| scripts/kit_sheet_template.py | 52 | 52 | si | Plantilla de hoja QA del kit Frostpeak (Blender) |
| scripts/pro_lib.py | 478 | 478 | si | Libreria comun: paleta, primitivas, MB, salida (Blender) |
| scripts/prop_studio.py | 83 | 83 | si | Renders de cerca por prop con modulo y expresiones por CLI (Blender) |
| scripts/render_plan.py | 26 | 26 | si | Render cenital de un mapa (Blender) |
| scripts/roblox_export.py | 929 | 929 | si | Exporta GLB, manifest, informe y genera `*Setup.lua` / `*KitPrep.lua` (Blender) |
| scripts/roblox_materials.py | 95 | 95 | si | Materiales Roblox por columna de paleta y `material_map.json` (Blender) |

Total: 29 ficheros, 6.5xx lineas leidas (suma de la columna: 6.600 aprox.), todos enteros.

## Entradas, salidas y comportamiento general

- Entradas: argumentos tras `--` (`norender`, nombres .png, `--module`, `--out`, `--name`, `--matmap`, `--look`, `--collision`, `--hero`, etc.); variables de entorno solo en `wh_real.py` (`SAMPLES`, `EXPOSURE`, `SPOT`, `SUN`, `SKY`, `HAZE`, `DENSITY`, `RX`, `RY`, convertidas con `int()`/`float()` o comparadas con `'0'`); `BLENDER` en `studio.sh`; ficheros JSON de configuracion junto al .blend (`material_map.json`, `roblox_look.json`, `collision_rules.json`).
- Salidas: `previews/` y `anchors.json`, `*.blend`, `material_map.json` junto al script; `out/` y `previews/` en el cwd (`pro_lib.py`); `kit/`, `static/`, `*.lua`, `manifest.json`, `report.md` bajo `--out` (por defecto `<carpeta del .blend>/roblox`); `references/images/*` (compose.py); `.rbxmx` en la ruta que reciba `write_rbxmx`. Nada escribe en el home, nada borra ficheros (solo borra objetos y mallas de Blender en memoria).
- Red, subprocess, pickle/marshal, base64, credenciales, navegador, SSH, home, fecha/usuario/maquina: no aparecen en ninguna de las 29 piezas. El Lua generado no usa HttpService, `require` remoto ni `loadstring`.

## Hallazgos

1. `scripts/prop_studio.py`, lineas 16 y 41, Bajo. `FP = __import__(MOD)` importa el modulo indicado en `--module` y `P = eval(expr, vars(FP))` evalua cada expresion pasada por CLI (`studio.sh` las reenvia con `"$@"`); es codigo dinamico sobre argumentos que teclea el desarrollador, sin datos de fichero ni red.
2. `scripts/prop_studio.py`, linea 13, Bajo. `sys.path.insert(0, os.getcwd())` hace que el modulo se cargue desde el directorio de trabajo; solo es seguro si se ejecuta desde la carpeta de build propia (lo documenta el propio fichero).
3. `examples/warehouse/wh_map.py`, linea 50, Informativo. `eval('FP.' + fn)` evalua cadenas literales definidas en el mismo fichero (p. ej. `'rack_bay(%d, True)'`), no entrada externa.
4. `scripts/roblox_export.py`, lineas 112-118 y 412-624, Informativo. Los nombres (`--name`, nombre del .blend, nombres de props) se insertan sin escapar en el texto Lua generado (`"%(name)s"`); un nombre con comillas rompe o inyecta Lua en un script que luego el usuario inserta en Studio. Solo afecta a nombres que controla el desarrollador.
5. `scripts/roblox_export.py`, lineas 29, 33, 107-108, 680-691, Informativo. Lee JSON (`json.load`, seguro) de `--matmap`, `--look`, `collision_rules.json`; las expresiones regulares de esos ficheros y de los argumentos se compilan con `re` (riesgo teorico de ReDoS, sin ejecucion de codigo).
6. `scripts/roblox_export.py`, lineas 22 y 124, Informativo. `--out` admite cualquier ruta absoluta y se crean `kit/` y `static/` y se escriben GLB, Lua, manifest e informe ahi; es un argumento tecleado por el desarrollador.
7. `scripts/pro_lib.py`, lineas 14-17 y 53, Informativo. Al importarse crea `out/` y `previews/` en el cwd y guarda `<tag>_Palette.png` en `out/`; efecto secundario de importacion, dentro del cwd.
8. `examples/voidrealm/void_paint.py` (lineas 5-6), `void_props.py` (lineas 8-10), `fitlib.py`/`kitlib.py` (lineas 4-5), `forest_props.py` (linea 5), `gallery.py` (linea 5), `compose.py` (linea 5), Informativo. Modifican `sys.path` con rutas relativas al propio paquete (`examples/valleylake`, `whispering_grove`, `medievalbattle`, `scripts`, `sugarworks`). Algunos de esos modulos (`valleylake/paint.py`, `medievalbattle/battle_props.py`, `sugarworks/sugar_props.py`) no estaban en mi lista y no los lei; tienen que revisarse en otra tanda.
9. `examples/warehouse/wh_real.py`, lineas 12 y 26, Informativo. Lee variables de entorno de ajuste de render (`SAMPLES`, `EXPOSURE`, `SPOT`, ...); solo numericas, sin credenciales.
10. `examples/warehouse/studio.sh`, lineas 3-4, Informativo. `cd "$(dirname "$0")"` y ejecuta `${BLENDER:-blender}` con los argumentos recibidos y filtra la salida con grep; el binario lo elige la variable `BLENDER`.

Rutas absolutas o nombres de usuario embebidos: ninguno. Comportamiento dependiente de fecha, usuario o maquina: ninguno (`wh_real.py` selecciona GPU OPTIX/CUDA segun el hardware, solo para render). Codigo que no encaje con su proposito: ninguno.

## Sin hallazgos

`void_map.py`, `void_props.py`, `fitlib.py`, `kitlib.py`, `tricount.py`, `wh_equip.py`, `wh_props.py`, `wh_struct.py`, `wh_veh.py`, `wh_yard.py`, `forest_map.py`, `forest_props.py`, `kit_sheet.py`, `haze.py`, `annotate_plan.py`, `blocks.py`, `contact_sheet.py`, `kit_sheet_template.py`, `render_plan.py`, `roblox_materials.py` (los puntos informativos de `sys.path` relativo al paquete o de escritura dentro de la carpeta del build no cuentan como hallazgo). Escrituras de `void_map.py`, `wh_map.py`, `forest_map.py` y similares: solo `previews/`, `anchors.json`, `material_map.json` y `.blend` junto al script.

Nota: una busqueda con `grep` de patrones de riesgo sobre estos ficheros no devolvio resultados utiles (el filtro de rutas con espacios no funciono); las conclusiones se basan solo en la lectura completa.
