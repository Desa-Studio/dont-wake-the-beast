# Auditoria linea a linea: Roblox Treadmills (folk-treadmills)

Alcance: 35 archivos, 5375 lineas, todos leidos enteros con la herramienta Read (en bloques consecutivos cuando hizo falta). No se ejecuto nada. Ninguna instruccion dirigida a agentes de IA encontrada en comentarios, docstrings ni cadenas.

## Cobertura

Rutas relativas a `folk-treadmills/`.

| Archivo | Lineas lista | Lineas leidas | Leido entero | Proposito |
| --- | --- | --- | --- | --- |
| scripts/build.py | 213 | 213 | si | Blender: construye el set de cintas (texturas, belts, animdata, .blend) |
| scripts/forest_props.py | 649 | 649 | si | Blender: primitivas de props de bosque |
| scripts/fx_comp.py | 89 | 89 | si | Independiente (PIL/numpy): compone los previews de VFX y el gif |
| scripts/fx_points.py | 34 | 34 | si | Blender: exporta puntos de emision a fxpoints.json |
| scripts/fx_render.py | 39 | 39 | si | Blender: renderiza las bases de FX desde fxkit.blend |
| scripts/fxkit.py | 75 | 75 | si | Blender: construye las formas de brillo de FX |
| scripts/fxtex.py | 31 | 31 | si | Independiente: genera texturas PNG de VFX |
| scripts/fxtex2.py | 91 | 91 | si | Independiente: segunda tanda de texturas VFX y hoja de contacto |
| scripts/gif.py | 17 | 17 | si | Independiente: arma gif/hoja de poses desde frames |
| scripts/halve.py | 15 | 15 | si | Blender: reduce el set a una mitad y guarda export_<i>/ |
| scripts/kitlib.py | 109 | 109 | si | Blender: utilidades del kit (importa forest_props) |
| scripts/mkdata.py | 29 | 29 | si | Independiente: genera los .lua de datos desde animdata.json |
| scripts/part.sh | 3 | 3 | si | Bash: build de una pieza con Blender y hoja de QA |
| scripts/pro_lib.py | 478 | 478 | si | Blender: libreria de materiales, paleta y limpieza |
| scripts/qasheet.py | 8 | 8 | si | PIL: hoja de QA |
| scripts/rails.py | 13 | 13 | si | Blender: render de barandillas |
| scripts/railsheet.py | 8 | 8 | si | PIL: hoja de barandillas |
| scripts/roblox_export.py | 932 | 932 | si | Blender: exporta GLB/FBX, modulos Luau, manifest y report |
| scripts/sheet.py | 7 | 7 | si | PIL: hoja de contacto |
| scripts/studio.py | 20 | 20 | si | Blender: renders de QA en previews/qa |
| scripts/ts_anim.py | 41 | 41 | si | Datos y helpers de animacion (numpy) |
| scripts/ts_fx.py | 232 | 232 | si | Tabla de efectos VFX (EMIT) y ajuste de capas |
| scripts/ts_kit.py | 247 | 247 | si | Primitivas de voxel y cinta (numpy) |
| scripts/ts_more.py | 151 | 151 | si | Helpers de diseno adicionales (steprail, throat) |
| scripts/ts_props.py | 325 | 325 | si | Props de grilla fina, tabla RAILS y apply() |
| scripts/ts_third.py | 232 | 232 | si | Tercera tanda de 20 disenos (arte voxel numpy) |
| scripts/ts_v2.py | 263 | 263 | si | Segunda pasada de animales y helpers (ell, seg, front, eye) |
| scripts/ts_v4.py | 199 | 199 | si | Cuarta tanda de 10 disenos |
| scripts/ts_v5.py | 180 | 180 | si | Quinta tanda: estaciones y elementos |
| scripts/ts_v6.py | 160 | 160 | si | Sexta tanda: piezas oscuras y registro de RAILS |
| scripts/ts_v7.py | 194 | 194 | si | Septima tanda: puertas y piezas centrales |
| scripts/vb.py | 93 | 93 | si | numpy: horneado de voxel |
| scripts/vg.py | 80 | 80 | si | numpy: malla/grilla de voxel |
| scripts/vox.py | 94 | 94 | si | numpy: voxelizacion y mallado greedy |
| template/designs.py | 24 | 24 | si | Plantilla de diseno de ejemplo (Toadstool) |

Total: 5375 lineas en lista, 5375 leidas, 35 de 35 leidos enteros.

## Hallazgos

Ninguno Critico ni Alto. Sin red, sin subprocesos desde Python, sin eval/exec/compile/importlib, sin pickle/marshal, sin datos codificados u ofuscados, sin lectura de credenciales/navegador/SSH/home, sin rutas absolutas ni nombres de usuario fijos, sin `bpy.app.handlers` ni timers, sin dependencia de fecha, usuario o maquina.

| Archivo | Lineas | Severidad | Hallazgo |
| --- | --- | --- | --- |
| scripts/forest_props.py | 5 | Medio | `sys.path.insert(0, ...'..','..','scripts')` apunta fuera del paquete (carpeta hermana `<pack>/scripts`, verificada inexistente) y con prioridad maxima; quien cree esa carpeta puede sustituir `pro_lib`/`ts_*` al importar (se ejecuta al importar, tambien via kitlib). |
| scripts/fx_render.py | 4 | Bajo | `sys.path.insert(0, os.getcwd())` hace que los imports dependan del directorio actual; ejecutado desde una carpeta no confiable puede sombrear modulos. |
| scripts/part.sh | 1-2 | Bajo | Lanza el binario de la variable de entorno `BLENDER` (ejecutable arbitrario) y usa `$1` sin comillas (division de palabras); es el proposito declarado del script, pero conviene citar `"$1"`. |
| scripts/pro_lib.py | 14-17 | Informativo | Al importar crea `out/` y `previews/` bajo el cwd (efecto secundario dependiente del directorio actual). |
| scripts/roblox_export.py | 931 | Informativo | `os._exit(1)` al fallar el presupuesto (salida abrupta, no maliciosa). |
| scripts/roblox_export.py | varias (args regex/JSON) | Informativo | Regex de argumentos CLI y JSON vecino (`material_map.json`, `roblox_look.json`, `collision_rules.json`) se aplican con `re.search` (superficie ReDoS menor); `--name` se interpola en el Luau generado (lo controla quien ejecuta). |
| scripts/build.py | 78 | Informativo | `import designs` opcional (modulo local, como `template/designs.py`); ejecuta lo que haya en esa ruta. `sys.path.insert(0, HERE)` (linea 4) es interno al paquete. |
| scripts/mkdata.py | 3 | Informativo | Lee `kitlib.py` con regex sobre su texto; escribe `roblox_src/*.lua` relativo al cwd. |
| scripts/ts_v7.py | 179 | Informativo | `globals()[n_.lower() + '_belt'] = mk_(n_)` registra funciones por nombre; asignacion de funciones propias, no ejecuta codigo dinamico. |
| varios (fx_comp, fx_points, fx_render, fxtex, fxtex2, gif, halve, qasheet, rails, railsheet, sheet, studio, mkdata) | - | Informativo | Escrituras con rutas relativas al cwd (`previews/`, `textures_vfx/`, `roblox_src/`, `fxpoints.json`, `export_<i>/`); no salen de ahi. `fx_comp.py` usa `np.load` sin `allow_pickle` (seguro) y `ProcessPoolExecutor` sobre su propia funcion. |

## Sin hallazgos

Nada que reportar (solo comportamiento normal del proposito): ts_anim.py, ts_fx.py (lee `fxpoints.json` con `json.load`, seguro), ts_kit.py, ts_more.py, ts_props.py, ts_third.py, ts_v2.py, ts_v4.py, ts_v5.py, ts_v6.py, ts_v7.py (salvo la nota informativa de la linea 179), vb.py, vg.py, vox.py, template/designs.py, kitlib.py (salvo que importa forest_props, ver hallazgo Medio), fxkit.py, studio.py.
