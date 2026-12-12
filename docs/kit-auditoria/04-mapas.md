# 04 - Auditoría: Roblox Map Builder (Blender logic) v1.1.0

Paquete: `dont-wake-the-beast/kit-folk/folk map generation (blender logic)/roblox-map-builder` (75 MB: 115 `.py`, 14 `.sh`, 55 `.lua`, 55 JSON, 73 `.md`, 203 jpg + 48 png). Auditoría de solo lectura: no se ejecutó, instaló ni modificó nada del paquete. Rutas de evidencia relativas a esa carpeta (`roblox-map-builder/`).

## Veredicto

**Instalar con condiciones.**

Seguridad: limpia. No hay red, procesos, código ofuscado, credenciales ni escrituras fuera de la carpeta de trabajo (ver abajo). El riesgo real no es técnico sino de licencia y de encaje.

Condiciones:

1. **Licencia (bloqueante para compartir):** la licencia prohíbe copiar o compartir el paquete (`LICENSE.md` sección 2.1). Los tres desarrolladores no pueden recibirlo copiado entre sí ni meterlo en un repo compartido sin permiso escrito del autor, o sin que cada uno lo obtenga de la fuente autorizada. Además no hay nombre ni contacto del autor ("the skill author"). Pedir permiso escrito y confirmar la procedencia antes de instalar.
2. No dejar que el agente use el add-on "Upload to Roblox" de Blender ni el MCP de Studio con sesión iniciada sin aprobación expresa (el skill los menciona; ver hallazgos informativos).
3. Ejecutar Blender siempre con `--factory-startup` y desde una carpeta de build dedicada (los scripts hacen `sys.path.insert(0, os.getcwd())`).
4. Bajar el presupuesto por defecto (`--budget` 450.000 triángulos es demasiado para móvil de gama baja) y tratar la salida como andamiaje: hay que post-procesar el Luau (no es `--!strict`, no contempla streaming).
5. Usarlo solo para escenografía, como ya está previsto; los marcadores de gameplay los pone nuestro código.

Encaje: parcial. Hay una base útil (`plusspeed`: plaza con cintas de correr, zonas en línea con puertas, estilo bloque), pero no hay pantano, y el estilo de mallas del resto es suave/low-poly, no bloque.

## Hallazgos de seguridad

Método: grep sobre los 115 `.py` y 14 `.sh` (red, subprocess, eval/exec/compile, base64/marshal/pickle/hex largo, entorno/credenciales, escritura/borrado, rutas absolutas, `~`, APPDATA) y los 55 `.lua`; lectura de todos los `.sh` y de los scripts centrales.

**Resultado: sin hallazgos críticos ni altos.** Ninguna coincidencia real de: `requests/urllib/http/socket/curl/wget/webbrowser`, `subprocess/os.system/Popen/ctypes`, `base64/marshal/pickle/zlib`, `rmtree/os.remove/shutil.*` (solo `import shutil` sin uso en `scripts/roblox_export.py:15`), `expanduser/APPDATA/.claude`, lecturas de tokens o cookies. Las coincidencias de "curl" son geometría (rizos de hojas, p. ej. `examples/candyland/candy_props.py:805`); "http://" solo aparece en el namespace XML de `scripts/blocks.py:162`. Sin caracteres no ASCII ni ids numéricos sospechosos en `.sh`/`.lua`/`.py`.

Los 14 `.sh` (leídos completos, 4-10 líneas cada uno): 12 son `studio.sh` y 2 son `turn.sh`. Todos llaman a `"${BLENDER:-blender}" -b --factory-startup --python scripts/prop_studio.py` (o `turntable.py`) para renders de control de calidad, filtran la salida con `grep`, y `towncity/studio.sh:6` y los `turn.sh` lanzan además Python+PIL para componer una hoja de contacto. Escriben solo en la carpeta `<outdir>` indicada.

Hallazgos menores / informativos:

| Gravedad | Dónde | Qué |
|---|---|---|
| Baja | `scripts/prop_studio.py:16` y `:41` | `__import__(MOD)` y `eval(expr, vars(FP))` sobre argumentos de línea de comandos (el agente pasa expresiones como `"trophy()"`). Solo es explotable si se le pasa texto no confiable. Misma técnica en `examples/canyonbazaar/closeup.py:14`, `examples/creaturelab/turntable.py:15`, `examples/valleylake/turntable.py:15`, `examples/medievalbattle/closeup.py:14`, `examples/onsenvillage/closeup.py:14`, `examples/warehouse/wh_map.py:50` (cadena interna). |
| Baja | `examples/creaturelab/turn.sh:6-10`, `examples/valleylake/turn.sh:6-10` | `$out` se interpola dentro de código `python -c`; una ruta con comillas inyectaría código. Solo con argumentos hostiles. |
| Baja | `scripts/prop_studio.py:12`, `closeup.py:4`, `turntable.py:5` | `sys.path.insert(0, os.getcwd())`: importa módulos de la carpeta actual; ejecutar solo desde la carpeta de build. |
| Info | `scripts/pro_lib.py:14-17` | Crea `out/` y `previews/` bajo el directorio actual. El exportador escribe solo en `--out` (por defecto `roblox/` junto al `.blend`): `scripts/roblox_export.py:22,124,625,656,920-921`. |
| Info | `examples/warehouse/wh_real.py:12-137` | Lee `os.environ` solo para parámetros numéricos de render (SAMPLES, EXPOSURE...), no secretos. |
| Info | `SKILL.md:69-70`, `references/roblox_pipeline.md:74,238-247` | Menciona subir mallas con el add-on "Upload to Roblox" (sesión Roblox iniciada en un Blender interactivo) y `InsertService:LoadAsset` en Studio. Dice "importing into a place happens only on request". Es un flujo opcional, pero implica cuenta de Roblox; no aprobarlo por defecto. |
| Info | `SKILL.md:126`, `references/layout_patterns.md:79` | Sugiere leer "read-only" las Parts de un juego de referencia por el MCP de Studio. Dentro del ámbito de construir mapas, pero es acceso a Studio. |

Instrucciones del skill (pregunta 2): `SKILL.md` (210 líneas) y las `references/*.md` solo tratan de construir mapas. No hay instrucciones para cambiar ajustes o permisos propios, instalar software, contactar servicios externos ni ocultar acciones. Líneas relevantes, todas acotadas: "Never raise a budget or pass `--allow-over` unless that was explicitly requested" (`SKILL.md:40`), "Never bypass with `--no-clip-check` unless explicitly requested" (`SKILL.md:53`), "Never invent asset ids" (`references/roblox_pipeline.md:75`). Búsqueda de `pip install|settings.json|permission|.claude|silently|hidden|ignore previous|api key|token|credential` en los `.md`: solo falsos positivos (texto de arte, "hidden valley", "permission" en la licencia).

Lua (pregunta 3): grep sobre los 55 `.lua` de `require(<número>)`, `loadstring`, `getfenv/setfenv`, `HttpService`, `MarketplaceService`, `TeleportService`, `UserId`, `RemoteEvent/Function`, `InsertService`, `DataStore`, `string.char`, escapes `\ddd`, `.Source`: **0 coincidencias**. Los únicos `rbxassetid` son cadenas vacías (`M.PaletteTexture = ""`, `M.WaterTexture = ""`, p. ej. `examples/eggplots/roblox_sample/EggsteadSetup.lua:13,1274`). La plantilla que genera todos los `Setup.lua` está en `scripts/roblox_export.py:412-605` (leída completa) y la de `KitPrep` en `:627-655`; `Hooks.lua` se genera en `examples/*/hooks_lua.py` (leído `eggplots`, `dunedesert` y `petsim` parcialmente; el resto es el mismo patrón).

## Licencia

`LICENSE.md` (34 líneas, propietaria, "All rights reserved", "licensed, not sold"):

- **Uso comercial de lo generado: sí.** Sección 3: los mapas, mallas, texturas y módulos Luau generados "belong to the Licensee", que puede usar, vender y publicar libremente (p. ej. dentro de experiencias Roblox). Sección 1 permite además uso en "commercial game projects".
- **Compartir los archivos del skill: no.** Sección 2.1 prohíbe copiar, compartir, subir, publicar o redistribuir el skill o parte de él, modificado o no. 2.2 prohíbe vender, alquilar, sublicenciar o transferir. 2.3 prohíbe publicar derivados (skills, packs, plantillas, tutoriales). 2.4 prohíbe usar el skill o su salida que reproduzca su contenido para entrenar o evaluar modelos de ML. 2.5 prohíbe quitar avisos.
- Excepción: el "Licensee" es quien obtuvo la copia "from the author or an authorised source" (sección 1). Tres desarrolladores = tres licenciatarios, cada uno con su copia de fuente autorizada; copiarla entre nosotros o commitearla a un repo común cuenta como compartir. `SKILL.md:8` lo resume como "personal use by the licensee; no redistribution".
- Sin nombre ni contacto del autor, sin fecha más allá de "2026", sin garantía (sección 4), terminación por incumplimiento con borrado de copias (sección 5).
- Nota: el output de los scripts incluye `.lua` generados con cabecera "generated by roblox-map-builder"; son salida nuestra (sección 3), pero si copiamos plantillas del exportador a nuestro código estaríamos redistribuyendo parte del skill.

## Cómo funciona

Pipeline (de `SKILL.md` y `references/roblox_pipeline.md`):

1. **Brief** (`BRIEF.md`): juego, arquetipo, tamaño, spawn, un héroe visible, 3-5 distritos, red de caminos, paleta, look, lista "no esto" y tabla de diferencias con mapas anteriores. Plantillas en `examples/*/BRIEF.md`.
2. **Kit de props** (`<build>_props.py`): funciones en Python/bmesh por prop, en espacio Roblox (X este, Y arriba, Z sur, 1 unidad = 1 stud, frente = -Z). Cada prop se revisa en primeros planos con `scripts/prop_studio.py` (front + back).
3. **Layout** (`<build>_map.py`): una función de altura `H(x, z)` para el suelo y la colocación, caminos, props de mano, dispersión con `random.Random` con semilla, `place()` apoyado en el punto más bajo, suelo al final, horizonte fuera de la zona jugable. Plano cenital con `render_plan.py` + `annotate_plan.py`.
4. **Renders de revisión** (Eevee, headless) y checklist (`quality_checklist.md`, `bug_gallery.md`). Es manual y obligatorio ("Review loop", `SKILL.md:115`).
5. **Exportar**: un solo comando, `blender -b <map>.blend --python scripts/roblox_export.py -- --name <Mapa>` (`SKILL.md:140`).
6. **Entrar en Roblox**: ruta A, Studio *File > Import 3D* de todos los `kit/*.glb`, `static/*.glb` y `AxisProbe.glb` a `ServerStorage.<Mapa>Kit`, insertar `<Mapa>Setup.lua` como ModuleScript, ejecutar `<Mapa>KitPrep.lua` una vez en la barra de comandos (modo Edit), comprobar la orientación con `AxisProbe` (`M.YAW_FIX` 0 o 180), y `require(...).Build(kit, workspace)` + `ApplyLook()`. Ruta B: subir con el add-on de Blender y montar el kit con `InsertService:LoadAsset` (`roblox_pipeline.md:238-264`).

Manual: el brief, los modelos, el layout, la revisión visual, el import en Studio, KitPrep, el AxisProbe y el Build.

**Rojo:** el paquete no menciona Rojo ni `.rbxlx` de forma nativa. La ruta documentada es Studio con barra de comandos (modo Edit) y guardar el lugar; los `.lua` generados son ModuleScripts que se pueden meter a mano en un árbol Rojo, pero `Build()` crea instancias en Edit, no es un flujo de sistema de archivos. Se podría exportar el resultado ya construido a `.rbxm` y sincronizarlo, pero eso lo tenemos que montar nosotros.

## Qué exporta

`roblox_export.py` (928 líneas, leído completo) escribe en `roblox/`:

- `kit/<Prop>.glb`: un modelo por prop (MeshPart sólida + una MeshPart `_Glow_<clave>` por color de brillo), origen = pivote.
- `static/<Chunk>.glb`: suelo/hardscape/horizonte troceado bajo 18.000 tris y 2.000 studs; planos enormes (mar, falda) pasan a Parts mosaico (`BigParts`).
- `AxisProbe.glb`: pieza de comprobación de orientación.
- `<Mapa>_Palette.png`: paleta compartida (512 px por defecto).
- `<Mapa>Setup.lua`: ModuleScript con tablas de filas (`M.Rows`: prop, grupo, posición, matriz de rotación, escala), `M.Collision`, `M.Glow`, `Build()`, `ApplyLook()`, `AnimateWater()`.
- `<Mapa>KitPrep.lua`: script de barra de comandos que fija `CollisionFidelity` por prop (re-crea la malla con `AssetService:CreateMeshPartAsync` si Studio la rechaza) y `RenderFidelity` Automatic.
- `manifest.json` y `report.md` (límites, presupuestos, tabla de colisión, checks de colocación, avisos).
- Formato alternativo `--fmt fbx`; `--materials` sustituye la textura por un Material Roblox por MeshPart (~4x más MeshParts).
- Opcional `Hooks.lua` por mapa (no lo hace el exportador sino `examples/*/hooks_lua.py` desde `anchors.json`).

Colisión: por nombre de prop con regex, `none | box | hull | precise` (`roblox_export.py:55-112`), con reglas propias del mapa en `collision_rules.json`.

Iluminación: `ApplyLook()` ajusta `Lighting` (ClockTime, Brightness, ColorShift_Top, Ambient/OutdoorAmbient), crea `Atmosphere`, `BloomEffect` y `ColorCorrectionEffect` a partir del sol, la neblina y el cielo de Blender (`roblox_export.py:366-393, 574-603`). Escribe sobre `Lighting`: ejecutarlo solo si lo queremos.

Validador duro (sale con código 1 y `EXPORT_FAILED`): presupuestos de triángulos y comprobaciones de solapes, flotados, agua, cascadas, colisión sin sentido y (con `--cliff-buffer`) distancia a acantilados (`roblox_export.py:658-884`).

## Encaje con nuestra guía

Muestra evaluada: `examples/eggplots/roblox_sample/EggsteadSetup.lua` y el resto de la plantilla en `scripts/roblox_export.py:412-605` (los 55 `.lua` comparten plantilla; los tamaños van de 1,4 KB `KitPrep` a 184 KB `Setup` de eggplots con 1.158 props colocados).

| Criterio nuestro | Estado | Evidencia |
|---|---|---|
| Luau `--!strict` | **No.** Ninguno de los 55 `.lua` empieza con `--!strict` (grep `-L` = 55 de 55). Hay anotaciones de tipo sueltas (`kit: Instance`, `Model`) pero sin modo estricto. | `roblox_export.py:412` (primera línea es un comentario) |
| Streaming (no asumir que las instancias existen) | **No lo contempla.** `Build()` crea todo de una vez en servidor o en Edit y clona desde `ServerStorage`; solo hay una viñeta sobre `StreamingEnabled` (`roblox_pipeline.md:173-178`): cada prop es su propio Model (se transmite como unidad), pero los grupos son Folders y no Models. `AnimateWater` hace un único `GetDescendants()` en cliente (`roblox_export.py:546-571`) y no ve partes que lleguen después. Los `Hooks` son Parts invisibles que también se transmiten. | ver líneas citadas |
| Todo estático anclado | **Sí.** `p.Anchored = true` en cada BasePart y repaso final que ancla lo que falte y avisa (`roblox_export.py:454, 531-535`); `CanTouch = false`. | |
| Colisión desactivada donde no hace falta | **Sí en modo malla** (`CanCollide`/`CanQuery` según `none/box/hull/precise`; brillo `CanCollide=false`, `CastShadow=false`: `roblox_export.py:461-471`). **En modo Parts (`blocks.py:write_rbxmx`) no**: las Parts colisionan por defecto salvo las translúcidas (`blocks.py:182-185`). | |
| Reutilización de mallas/texturas | **Sí.** Cada prop es un único asset MeshPart compartido por todas las copias; una paleta compartida (`roblox_pipeline.md:16`, `:170`). | |
| Texturas hasta 512 px | **Por defecto sí** (paleta 512 px, `scripts/pro_lib.py:~33` `IMG = 512`), pero el límite del exportador es 1.024 y solo avisa (`roblox_export.py:40,363`). Los mapas con atlas pintado (valleylake, towncity, dunedesert, cave, voidrealm...) usan 1.024; los árboles realistas con alpha-card usan `SurfaceAppearance`. | |
| Presupuesto de triángulos para móvil bajo | **Insuficiente por defecto.** Duro: 450.000 tris en el mapa, 12.000 por prop, 30.000 por héroe, 150.000 estáticos (`roblox_export.py:42-46`), 20.000 por MeshPart. Se pueden bajar con `--budget`. Un mapa grande al tope (440k) no es "gama baja". | |

Conflictos de filosofía a conocer: el skill exige que "Every map is a different game and must look and play vastly different" y "New prop kit per map" (`SKILL.md:71-72`), pensado para producir mapas distintos, no para ampliar una misma guía de arte; y "Original geometry only... no flags/banners" (`SKILL.md:68`). Hay que indicarle en el brief que reutilice nuestro kit.

## Mapas de ejemplo aprovechables

No hay `.blend`, `.glb`, `.fbx` ni `.rbxm` en el paquete: solo scripts Python, JSON, `.lua` y capturas. Cualquier ejemplo hay que reconstruirlo ejecutando Blender, y el `.rbxmx` de `plusspeed` está truncado (`examples/plusspeed/roblox_sample/PlusSpeed_head.rbxmx.txt`, 4 KB). Valorado con las capturas (`references/screenshots/plus_hub.jpg`, `plus_track.jpg`, `examples/petsim/previews/map_overview.png`, `examples/canyonbazaar/previews/map_overview.jpg`) y los `BRIEF.md`:

| Necesidad nuestra | Más cercano | Valoración |
|---|---|---|
| Plaza (hub) con fila de corrales y cinta | `examples/plusspeed/` (+1 Speed Run): hub con plaza de hierba, camino ajedrezado, 6 cintas de entrenamiento, pastelería/huevos, tienda, arco START, árboles voxel, estilo bloque con tachuelas, mediodía brillante. | **El más cercano.** Estilo bloque (Parts), hub con cintas. Falta la fila de 8 corrales: la plantilla de 8 parcelas idénticas está en `examples/eggplots/` (`plot()` x 8, `PLOTS` con id/centro/yaw, `egg_map.py:210`), en estilo low-poly plano, no bloque. |
| Tres biomas en línea unidos por puertas | `plusspeed`: franja recta de 8 zonas de 250 studs con puerta de zona al inicio (Meadow, Desert, Beach, Candy, Snow, Volcano, Neon City, Space) y muros de cañón escalonados; `canyonbazaar`: carrera lineal con plaza > calle de mercado con puerta > oasis > desfiladero > templo. | Estructura muy parecida a la que queremos (línea + puertas). |
| Meadow | `plusspeed` zona 1 (césped ajedrezado, árboles voxel, `plus_track.jpg`); `petsim` isla pradera (suave tipo chibi, no bloque). | Aprovechable la de `plusspeed`. |
| Swamp | **Ninguno.** Búsqueda de swamp/marsh/mangrove/bog en el paquete: sin ejemplo (solo `marshmallow` en `candyland`). Lo más cercano en agua: `valleylake` (lago), `fishcenter`. | Hay que construirlo desde cero. |
| Canyon | `canyonbazaar` (cañón lineal con estratos y paredes de mesa, low-poly facetado, estética más realista y de atardecer); `plusspeed` (cañón de bloques escalonados). | `canyonbazaar` sirve de método; `plusspeed` de estilo. |

Ojo con el número de Parts del modo bloque: `plusspeed` tiene ~10,7k Parts (`SKILL.md:126`), y 7,6k según el checklist (`quality_checklist.md:112`); sin mallas compartidas, es mucho para móvil. Recomendado: modo malla con kit propio.

## Requisitos y límites

Requisitos en la máquina (de `SKILL.md`, `pro_lib.py` y los ejemplos):

- **Blender** (headless, `-b --factory-startup`). Versión no declarada en `SKILL.md`; un comentario de `examples/whispering_grove/forest_props.py:1` dice "background Blender 5.2", y se usan APIs recientes (`Specular IOR Level`, vista `AgX`). Asumir Blender 4.x-5.x; no verificado.
- **Python** del sistema con **Pillow** para hojas de contacto, planos anotados y `turn.sh` (`scripts/contact_sheet.py`, `annotate_plan.py`); dentro de Blender: `numpy` y `mathutils` (incluidos con Blender), usados por los generadores de texturas.
- Variables opcionales `BLENDER` y `PYTHON` (`SKILL.md:209`).
- Para subir mallas: add-on "Upload to Roblox" y sesión Roblox iniciada en un Blender interactivo; para leer un juego de referencia o hacer capturas: MCP de Studio (opcional).
- Roblox Studio con Import 3D; `Lighting.Technology = Future` para las PointLights.

Límites declarados (`references/roblox_pipeline.md`, "Known gaps" y checklist):

- No genera Roblox Terrain: el suelo es malla (`:189-193`).
- No modela texto: rótulos con `SurfaceGui` a mano.
- El exportador no sube nada.
- La escala de textura de `--materials` en MeshParts no está verificada en Studio (`:216`).
- El check de solapes se salta rocas entre sí; los presupuestos no sustituyen un test en móvil real.
- El decimador por exportación no funciona en estos mapas ("a lossless coplanar merge saved ~0", `SKILL.md:64`), así que el recorte es manual.
- Número de props y MeshParts de los ejemplos: 24-143 props de kit, 239-1.158 props colocados, 281-1.292 MeshParts, 174.654-448.719 tris colocados (de los `report.md` de `roblox_sample`).

### Marcadores de gameplay y layout restringido (pregunta 9)

- **Layout:** sí se puede restringir, porque el layout es código Python escrito por el agente: coordenadas, `reserve`, `keepout`, `H(x,z)` y plantillas repetidas con `local()`/`plot()`. Una secuencia lineal de tres zonas con puertas fijas y 8 corrales en posiciones fijas es directamente expresable (modelos: `plusspeed` y `eggplots`). No hay un formato declarativo; cada restricción se escribe en el script del mapa y la comprueba el validador.
- **Marcadores:** sí. `anchor(name, kind, pos, yaw, size, group, attrs)` (`examples/eggplots/egg_map.py:103`) -> `anchors.json` -> `hooks_lua.py` -> `<Mapa>Hooks.lua`: tabla de filas `M.Rows` (datos puros) y `Build(root)` que crea Parts invisibles, ancladas, sin colisión, con atributo `HookKind`, etiqueta de `CollectionService` `<Mapa>_<kind>` y atributos propios (`examples/eggplots/roblox_sample/EggsteadHooks.lua`). Caminos: `Path01..Path15` con atributo `Order` en eggplots; `hooks.json` en `canyonbazaar`. Para nuestro caso (potholes, barro, rocas, bestias y spawns los pone nuestro código por semilla) lo útil sería exportar solo zonas y límites como datos y no como Parts, y leer `M.Rows` (datos) en lugar de buscar Parts en el workspace, para tolerar streaming.

## Lo que no pude revisar

- **No leí en su totalidad** los 115 `.py`: lectura completa de `scripts/roblox_export.py`, `prop_studio.py`, `contact_sheet.py`, `render_plan.py`, `annotate_plan.py`, `roblox_materials.py`, `kit_sheet_template.py`, `post_export.py` (cavemap), `closeup.py` (canyonbazaar), `turntable.py` (creaturelab), `hooks_lua.py` (eggplots) y los 14 `.sh`: **14 `.sh` + 11 `.py` completos**. `scripts/blocks.py` (190 líneas) y `scripts/pro_lib.py` (477) solo en parte (cabeceras, `write_rbxmx` y grep). Los demás ~100 `.py` (props, mapas, generadores de árboles, paleta) solo con grep de patrones: sin coincidencias reales. Además leí fragmentos de `wh_real.py`, `gen_trees.py` y `hooks_lua.py` de `dunedesert` y `petsim`.
- Un grep no encuentra ofuscación que no use los patrones buscados (por ejemplo, cadenas construidas con aritmética de caracteres o con `getattr` dinámico); busqué `__import__`, `importlib`, `eval`, `exec` y no hay más de los citados.
- **Lua:** grep completo a los 55 sin coincidencias; leí enteros solo la plantilla de generación (en `roblox_export.py`), `PlusSpeedSetup.lua`, `TidehookLagoonHooks.lua` y la cabecera de `EggsteadSetup.lua`. No abrí uno a uno los otros ~50 (son salida de la misma plantilla, con tablas de filas de datos).
- **Documentación:** leí `SKILL.md`, `LICENSE.md`, `CHANGELOG.md`, `roblox_pipeline.md` completos y fragmentos de `layout_patterns.md`, `map_archetypes.md` y `quality_checklist.md`; el resto de los 73 `.md` (SETUP/BRIEF/cookbook/bug_gallery...) solo con grep de instrucciones sospechosas.
- Imágenes: vi 4 capturas (`plus_hub.jpg`, `plus_track.jpg`, `petsim/map_overview.png`, `canyonbazaar/map_overview.jpg`); el resto de 250 imágenes no.
- No ejecuté nada (ni Blender ni Python), así que no verifiqué que los scripts funcionen, la versión mínima de Blender, ni que `Build()` sea tolerante a streaming en un place real; las conclusiones sobre streaming y colisión salen de leer el código generado.
- No pude confirmar la autoría ni la procedencia (la licencia no nombra al autor) ni el alcance real de "authorised source".
- Binarios: búsqueda de `.exe/.dll/.zip/.so/.pyc/.blend/.glb/.fbx/.rbxm*` sin resultados; no hay ejecutables ocultos.
