# Auditoría: LihFolk Stud Voxel Pack (modelos de bloques)

Paquete: `dont-wake-the-beast/kit-folk/LihFolk-Stud-Voxel-Pack-Full/lihfolk-stud-voxel`. Auditoría de solo lectura (Read, Grep, `find`, `grep`, `sed`). No se ejecutó nada del paquete, no se cargó ningún `.npz`, no hubo red. Rutas abajo relativas a la carpeta del paquete (`<pkg>`).

## Veredicto

**Instalar con condiciones.** No hay código malicioso en los `.py`, `.ps1` ni `.luau`. Pero (a) no trae licencia, (b) su guía le dice a la IA que trabaje fuera de la tarea de modelado en un par de puntos menores, y (c) encaja poco con nuestro estándar sin reescribir el Luau.

Condiciones:
1. Aclarar la licencia con LihFolk por escrito antes de usar nada en producción o redistribuirlo (ver `## Licencia`).
2. Instalar en una carpeta de proyecto o del skill, no copiar `INSTALL.md` a ciegas: ese archivo ordena a la IA escribir en `~/.claude/skills/` y usar `pip install`. Hacerlo a mano.
3. Quitar o ignorar del `SKILL.md` las líneas 48 (ChatGPT en el navegador) y 50 (`SendUserFile`) si el skill se carga en un agente.
4. Ejecutar Blender solo en modo headless con `--factory-startup` sobre scripts propios o revisados. Todos los `*_brick.py` y `examples/*.py` son código que Blender ejecuta con todos los permisos del usuario.
5. Usar numpy actual (el valor por defecto de `np.load` es `allow_pickle=False`; no usar numpy antiguo <1.16.3).
6. Reescribir los dos `.luau` (no son `--!strict`, ver `## Encaje con nuestra guía`) o no usarlos y exportar solo el `.glb`.

## Hallazgos de seguridad

Resultado general: sin red, sin credenciales, sin ofuscación, sin escrituras fuera de la carpeta de salida. Búsqueda de `requests|urllib|http|socket|curl|wget|Invoke-WebRequest|subprocess|os.system|Popen|Start-Process|eval|exec|compile|Invoke-Expression|base64|marshal|pickle|environ|getenv|APPDATA|registry|rmtree|os.remove|ctypes|__import__` en todos los `.py`/`.ps1`: solo los hallazgos listados. Búsqueda de cadenas de 60+ caracteres alfanuméricos: solo líneas de `# =====` de comentario. Ninguna URL `http(s)://` en `.py`, `.ps1`, `.md`, `.luau`, `.json`.

1. **Red: ninguna** en ningún `.py` ni `.ps1`.
2. **Proceso hijo (único): `<pkg>/scripts/post.py:43`** — `subprocess.run([ffmpeg(), ...])` para unir fotogramas en MP4. Argumentos fijos, sin shell. `ffmpeg()` (`post.py:49-53`) usa `shutil.which('ffmpeg')` o, si no existe, `import imageio_ffmpeg` (paquete pip opcional, no incluido). Solo se llega en modo `video`. Riesgo bajo.
3. **Código dinámico (único): `<pkg>/scripts/studlib.py:20-21`** — `importlib.util.spec_from_file_location(...)` + `spec.loader.exec_module(C)` carga y ejecuta el archivo de criatura que se le pasa por argumento. Es el diseño (el `.py` de la criatura es la definición del modelo). Implica que cualquier `.py` que se pase se ejecuta. No hay `eval`, `exec` ni `compile`.
4. **Inyección de `sys.path` desde el home (lectura, no escritura):** casi todos los `examples/brick/*_brick.py` (por ejemplo `war_rhino_brick.py:12`, `kraken_brick.py:9`, `props_brick.py:8`) hacen `sys.path.insert(0, ... os.path.expanduser('~/.claude/skills/stud-voxel-creatures/scripts') ...)` como alternativa si no existe `../../scripts/brick_rig.py`. Con el paquete completo se usa la ruta relativa y la del home no se toca. Si un día falta `brick_rig.py` en el paquete y existe otra carpeta `~/.claude/skills/stud-voxel-creatures/scripts`, Blender importaría código de ahí. Mismo patrón para la textura en `scripts/brick_rig.py:126` y `kraken_brick.py:14`. Riesgo bajo; recomendación: borrar esas alternativas.
5. **Variables de entorno:** `scripts/run.ps1:4` y `scripts/run_brick.ps1:4` leen `BLENDER_EXE` (ruta del ejecutable); `scripts/post_glow.py:28,33` leen `GLOW_STRONG`. Ninguna es secreto.
6. **Escrituras:** todas dentro de la carpeta de salida del modelo (`out/<Nombre>/` o `out_<archivo>/`, junto al script): `studlib.py:230,272-358` (render, JSON, `.luau`, `.blend`), `scripts/brick_rig.py:131,186,195,235-248` (PNG, GLB, JSON), `scripts/bld.py:134`, `scripts/post.py:30,33,39-42,45` (hoja, GIF, lista y MP4), `examples/brick/living_armor_brick.py:340` (`sword_test.txt`), `ember_dragon_brick.py:386` y `storm_griffin_brick.py:448` (`solid.npz` y `occ.npz` de comprobación). Nada en `~/.claude`, APPDATA, registro, carpetas de inicio ni home. `INSTALL.md` (instrucciones para la IA) sí manda copiar el skill a `~/.claude/skills/` (ver punto 3 de seguridad en SKILL abajo).
7. **Blobs codificados, marshal, pickle:** ninguno en los `.py`. Los `.luau` de ejemplo son tablas numéricas legibles.

### Los dos `.ps1` (leídos completos)
- `<pkg>/scripts/run.ps1` (11 líneas): parámetros `Creature`, `Mode` (`all|render|export|video`), `Out`. Busca Blender (`$env:BLENDER_EXE` o el `blender.exe` más reciente en `C:\Program Files\Blender Foundation\*`). Lee el `NAME = '...'` del `.py` con `Select-String`. Lanza `blender -b --factory-startup --python scripts\studlib.py -- <criatura> <modo> <salida>` y filtra la salida. Después (si no es `export`) llama `py scripts\post.py <salida>` (contorno, hoja, GIF). **Independiente** (PowerShell) que lanza Blender y Python.
- `<pkg>/scripts/run_brick.ps1` (15 líneas): igual para el pipeline de ladrillos. Lanza `blender -b --factory-startup --python <modelo.py> -- render [vistas]`, mira si el `.py` contiene `# GLOW: strong` para fijar `GLOW_STRONG=1`, y llama `py post_glow.py` y `py brick_sheet.py`. Limpia la variable al final. Sin red, sin escrituras fuera de `out_<modelo>`.

### Qué corre dónde
- **Dentro de Blender (`bpy`):** `scripts/studlib.py`, `scripts/brick_rig.py`, `scripts/bld.py` y todos los `examples/*.py` y `examples/brick/*_brick.py` (salvo `kraken_post.py`).
- **Independientes (Python normal con numpy + Pillow):** `scripts/post.py`, `post_glow.py`, `brick_sheet.py`, `compare.py`, `trace_ref.py`, `examples/brick/kraken_post.py`.
- **PowerShell:** `scripts/run.ps1`, `scripts/run_brick.ps1`.

## Seguridad de `.npz` (pregunta 2)

- Único `np.load` en el paquete: **`<pkg>/scripts/bld.py:56`** — `d = np.load(npz); col, occ, gl = d['col'], d['occ'], d['glow']`. Sin `allow_pickle` (queda en el valor por defecto `False` de numpy moderno). Lo llama `Grid.trace`, usado por `examples/brick/props_brick.py:438` con `examples/brick/refs/<Nombre>.npz`.
- Ningún `allow_pickle=True` en todo el paquete (grep sobre `.py`, `.md`, `.ps1`).
- Escritores: `scripts/trace_ref.py:47` (`np.savez` de `col`, `occ`, `glow`), `ember_dragon_brick.py:386` y `storm_griffin_brick.py:448` (`savez_compressed`). Son salida, no se vuelven a cargar con `np.load`.
- Los 4 `.npz` (`refs/Pistol.npz`, `Rifle.npz`, `Sniper.npz`, `ThornBow.npz`) se inspeccionaron sin cargarlos, buscando en los bytes (`grep -a`): cada uno declara solo dtypes `<f8` y `|b1` (float64 y bool), ninguno `|O` (objeto); por tanto no contienen arrays con pickle. No se abrieron con ningún programa.

## Hallazgos en los archivos de instrucciones (pregunta 3)

Nada oculto ni que cambie permisos o ajustes del agente. Puntos a vigilar:
1. `INSTALL.md` (línea 3): "Instructions for Claude Code" — ordena descomprimir en `~/.claude/skills/lihfolk-stud-voxel/` y "Replace any older copy of the same folder". Escribe fuera del proyecto, en la carpeta de skills del usuario.
2. `INSTALL.md` (línea 8): sugiere `py -m pip install numpy pillow`. Es una instalación de software, aunque anunciada y con paquetes comunes.
3. `INSTALL.md` (paso 3): ejecuta Blender sobre `props_brick.py` como prueba. Código del paquete.
4. `SKILL.md:48`: "make a concept sheet in ChatGPT (browser)" — pide a la IA usar un servicio externo (ChatGPT) en el navegador para generar imagen de concepto. No oculto, pero contacta un tercero.
5. `SKILL.md:49`: "sample 2-3 images online first" (línea 47 en el workflow) — pide buscar imágenes en internet.
6. `SKILL.md:50`: "Send the sheet (+ loop GIF) with SendUserFile" — usa una herramienta propia del entorno del autor que quizá no exista aquí.
7. `SKILL.md:79` y `BRIEF.md`: lanzar "one background agent per model" — delegar en subagentes en paralelo; consumo de tokens, no es daño.
8. `SKILL.md:50`: "No MP4s or Studio install unless asked." Es una restricción, no una instrucción oculta.
No hay instrucciones de leer carpetas ajenas, tocar `settings.json`, permisos, ocultar acciones ni instalar en silencio.

## Archivos `.luau` (pregunta 4)

Los 4 archivos: `references/roblox/ModelBuild.luau`, `references/roblox/ModelAnimator.luau`, `examples/output_sample/DuckData.luau`, `examples/output_sample/DuckClips.luau`.
- `grep` de `require(`, `loadstring`, `getfenv`, `setfenv`, `HttpService`, `MarketplaceService`, `TeleportService`, `UserId`, `RemoteEvent`, `game:GetService`, `string.char` y secuencias `\ddd`: **cero coincidencias** de código (solo la palabra `Animator` como nombre de clase propia y comentarios con `require(Data)` en el comentario de uso de `ModelBuild.luau:4`).
- Sin ids de usuario fijos, sin cadenas ofuscadas. `DuckData` y `DuckClips` son tablas de datos (66 cajas, 93 fotogramas) generadas por `studlib.py:340-352`.
- Ninguno empieza por `--!strict` (ni `--!nonstrict`); usan algunas anotaciones de tipo sueltas (`model: Model`, `fade: number?`).

## Licencia

- **No existe archivo de licencia ni de términos** (búsqueda de `LICENSE*`, `*terms*`, `NOTICE*`, `COPYING*` y de las palabras licence/copyright/commercial/redistribute/royalty/"all rights" en `.md`, `.py`, `.luau`, `.json`: sin resultados).
- La única atribución es `SKILL.md:8`: "Made by LihFolk (LihFolk Studios). Part of the LihFolk pack."
- Por tanto: **no hay permiso expreso** para uso comercial de los modelos generados ni para compartir los archivos del skill. Lo razonable: los modelos que generemos con nuestros propios scripts parecen de nuestra propiedad, pero los ejemplos del paquete (modelos, conceptos, `roblox_square_studs.png`, `examples/concepts/*`) no tienen término de uso. Los conceptos en `examples/concepts/` se hicieron con una IA de imágenes (`SKILL.md:48`) y `WarRhino_user_ref.png` y las armas trazadas (`refs/ref_ranged.png`, "TRACED 1:1 from the user's picture", `SKILL.md:112`) vienen de imágenes de usuario con origen desconocido: no usar esos derivados (armas, rinoceronte) sin aclarar su procedencia.
- No redistribuir el paquete fuera del equipo sin permiso escrito de LihFolk.

## Qué produce y cómo

Dos pipelines, ambos en Blender headless (`SKILL.md:12-15`):

1. **Caja con rig ("box rig")** — mascotas pequeñas animadas (`examples/duck.py`, `arctic_fox.py`, `red_panda.py`, `penguin.py`, `owl.py`, `axolotl.py`, `bunny.py`). El archivo `.py` define `PALETTE`, `BONES`, `build(K)` con `K.span/sym/box/limb/spike`, `CLIPS` y `PREVIEW` (`studlib.py:2-12`). `scripts/run.ps1` renderiza, exporta y hace hoja, GIF. Sale `<Nombre>Data.luau` (cajas, huesos, colores) y `<Nombre>Clips.luau` (fotogramas por hueso) más `.json` y `.blend` (`studlib.py:337-358`). En Roblox: `ModelBuild` crea una `Part` por caja unida con `Weld` a una "parte de hueso" invisible, y las partes de hueso se encadenan con **`Motor6D`**. Rig = **partes separadas**, no malla con piel. Muchas Parts por criatura (el pato tiene 66 cajas; el zorro y otros más).
2. **Ladrillos ("brick pipeline")** — jefes, edificios, props, terreno, armas. Un script numpy en Blender: cuadrículas de ocupación y color → caras expuestas → textura de tacos → EEVEE (`SKILL.md:65`). Cada modelo termina en `scripts/brick_rig.py::export` (`brick_rig.py:100-197`): arma una **malla con piel (skinned mesh) con pesos rígidos 1.0**, un MeshPart por hueso (más uno por color de brillo), cada pieza dividida hasta ≤20 000 triángulos. Sale `<ID>_rig.glb`, `<ID>_rig.json` (huesos, padres, pivotes en studs, triángulos por pieza) y `stud_mul.png` (512x512). **No exporta animaciones** (`export_animations=False`, `brick_rig.py:186`).

Del texto o imagen al modelo: no hay generación automática. Un humano/IA escribe un `.py` copiando el ejemplo más parecido (`SKILL.md:10`) y lo itera (hasta ~10 rondas, `SKILL.md:79`). Con imagen de referencia: "A user reference image is the spec" (`SKILL.md:47`); para objetos planos, `scripts/trace_ref.py` traza la imagen a `.npz`. No hay texto→modelo.

Llegada a Roblox Studio: para ladrillos, Avatar/3D Importer sobre el `.glb`, tipo de rig "keep bones (custom rig)", escala Studs; queda un Model con MeshParts + Bones; se añade `AnimationController` + `Animator` y se anima a mano en el Animation Editor (`SKILL.md:91`). Para cajas: pegar los `.luau` en ModuleScripts y usar `ModelBuild`/`ModelAnimator`.

## Animaciones

- **Solo el pipeline de cajas exporta clips.** Los 7 ejemplos definen 4 clips cada uno en `CLIPS` (`duck.py:108`, `arctic_fox.py:125`, `bunny.py:140`, etc.): `Idle` (90 fotogramas), `Walk`/`Hop`/`Slide`/`Swim` y una o dos acciones (`Quack`, `Flap`, `Pounce`, `Wag`, `BigJump`, `EarWiggle`, `HeadTurn`, `Happy`).
- **Clips a medida: sí se pueden.** Un clip es una función Python `fn(frame) -> {hueso: (rx, ry, rz), 'root_loc': ...}` a 30 fps (`SKILL.md:56`, ejemplo `duck.py:80-106`: `idle`, `walk`, `quack` con anticipación, golpes y asentamiento, `flap`). Basta añadir entradas a `CLIPS`; no hay lista cerrada. Por tanto *sleeping* (respiración + ronquido), *restless*, *tantrum*, *running away* e *idle en corral* se pueden escribir como funciones con senos, easing y rotaciones por hueso. Hay que escribirlas a mano (o que la IA las escriba); nada las trae hechas.
- **Pipeline de ladrillos: sin clips exportados.** El `.glb` es una pose de reposo con huesos; `pose={bone: (rx, ry, rz)}` en `export` solo renderiza una pose de prueba (`brick_rig.py:248`). Animar se hace en Studio.
- `ModelAnimator` también admite escala por hueso (clip "Inflate" mencionado en el comentario `ModelAnimator.luau:3`), útil para respirar.

## Encaje con nuestra guía

Estándar: sin Humanoid, parte primaria anclada movida con `PivotTo`, animación cosmética solo en cliente, reutilizar mallas, texturas ≤512, tope de triángulos por bestia.

**Luau (pregunta 7):**
- `ModelBuild.luau`: "Run once in Edit (or at runtime on the server)" (línea 1). Crea un `Model` con `Root` anclada (`Anchored = true`, `PrimaryPart`, líneas 14-22), partes de hueso sin colisión, `Motor6D` con `Part0` en el hueso padre (o `Root`) y una `Weld` por caja. Todo `CanCollide/CanQuery/CanTouch = false`, `Massless = true`. **No necesita Humanoid ni AnimationController.** Compatible con la premisa de `PivotTo` sobre el modelo (la `Root` anclada manda, los huesos cuelgan por Motor6D).
- `ModelAnimator.luau`: "Client side: call :Step(dt) every frame" (línea 1). Escribe `Motor6D.Transform` directamente (línea 210), sin `Animator` de Roblox, sin Humanoid. Encaja con animación cosmética en cliente. Detalle: un `Motor6D` con `Part0` anclado y `Part1` no anclado depende de que la `Root` esté anclada y las demás partes no; hay que comprobarlo en Studio.
- Ningún archivo empieza con `--!strict`. Faltan tipos en la mayoría de las funciones y tablas (`data`, `clips`, `bx`, `self`). Hay que añadir `--!strict` y tipar.
- **Qué reescribir:** (1) `--!strict` y tipos; (2) separar construcción (server, una vez) de animación (cliente); (3) reutilizar mallas: `ModelBuild` crea Parts por caja con `Instance.new` en cada llamada, no clona una plantilla ni usa MeshPart, y `_applyScale` toca `Size` y `C0` de decenas de Welds por fotograma y por bestia (coste alto en móvil con muchas bestias); (4) no hay culling por distancia ni apagado de animación lejana; (5) los clips se guardan con 4 floats por hueso cada 2 fotogramas (datos ya grandes: `DuckClips.luau` 12 KB con 9 huesos; con más huesos y varios clips se acerca al tope de 199 000 caracteres que avisa `studlib.py:353`).
- **Ventaja:** si se usan los `.glb` de ladrillos (malla con piel, 1 MeshPart por hueso), hay que usar `AnimationController` + `Animator`, que no es Humanoid pero sí lleva instancias que nuestra guía no menciona; alternativa: animar con Motor6D como arriba.

**Triángulos y partes (pregunta 8):** `<pkg>/examples/brick/out_*/*_rig.json` registra `tris` por pieza. Un solo hueso (raíz) en todos los 22. Cart 1 480; Fence 2 586; Rocks 2 714; Bush 2 098; Well 2 520; Lamp 444; Gym 1 712; Wall 2 384; Pine 5 720; Oak 7 928; Shop 6 632; Watchtower 9 350; CastleGate 16 024; Cliff 8 968; Waterfall 9 444; Pistol 4 520; Rifle 10 362; Sniper 8 028; ThornBow 27 788 (excede 20 000, 2 piezas). Los jefes de ladrillos (rinoceronte, dragón, etc.) **no traen `.glb` ni `.json`**; el `SKILL.md:28` dice que el dragón tiene ~540 000 ladrillos, así que son pesados. Los 7 modelos de caja (animales pequeños): no hay recuento de triángulos en el paquete (solo `studlib.py:359` lo imprime al correr). Partes: el pato = 66 cajas (`DuckData.luau`). Los modelos de ladrillos son 1 a 2 MeshParts. **Para móvil gama baja**: criaturas de 1 500 a 3 000 triángulos son plausibles con el pipeline de ladrillos y escalas pequeñas, pero hay que medirlo; los jefes son demasiado pesados.

**Textura:** `assets/roblox_square_studs.png` y cada `stud_mul.png` son 512x512 (cumple el tope de 512 px). Un solo PNG compartido; el color va en colores de vértice (`COLOR_0`). El brillo usa piezas emisivas sin textura que se ponen en Neon en Studio.

**Estilo:** cómico y brillante, bloques de tacos tipo LEGO, contorno negro y paleta reducida. Encaja con "bloques con acentos neón" (neón = piezas de brillo). Los jefes del paquete son oscuros y amenazantes ("NOT chibi, NOT cute", `SKILL.md:48`); las mascotas de caja (zorro ártico, panda rojo, pato, pingüino, búho, ajolote, conejo) son redondeadas y simpáticas, más cercanas a "cómico". Ojo con la regla `# Rejected` (`SKILL.md:94`): rechaza "chibi enemies".

## Modelos de ejemplo aprovechables

Visto en `examples/previews/Props_sheet.png` y `ArcticFox_sheet.png`.
- **Carro:** `examples/brick/out_Cart/Cart_rig.glb` (1 480 tris, 1 hueso; carro de madera de dos ruedas con carga de cajas de colores). Estilo bueno, pero es un carro de mercado de dos ruedas con brazos largos, no una jaula; sirve como base para los 5 carros con jaulas de 2 a 6 huecos, editando `props_brick.py`. Es el mejor punto de partida.
- **Rocas:** `out_Rocks/Rocks_rig.glb` (2 714 tris; roca gris con musgo y base de hierba): usable para obstáculos, aunque tiene disco de hierba en la base.
- **Valla:** `out_Fence/Fence_rig.glb` (2 586 tris) y `out_Wall`, `out_WallCorner`: usables para el corral. Cartel: no hay; `shop_brick.py` y `Lamp` dan ideas (el farol 444 tris).
- **Arbustos y árboles:** `Bush`, `Oak`, `Pine`: decoración.
- **Charcos, baches, barro:** no hay; habría que construirlos con `bld.py` (`blob`, `fshape`).
- **Criaturas:** no hay `.glb` de criaturas. Los 7 animales de caja existen como `.py` + hojas PNG/GIF (`examples/previews/*_walk.gif`) y se regeneran con Blender. Zorro ártico, panda rojo, pato, pingüino, búho, ajolote y conejo son mascotas, no bestias de captura. Servirían de referencia para el estilo, y sus huesos/clips como plantilla para las 12 especies + 3 legendarias.
- Conteo: 22 `.glb` (todos de props, edificios, terreno y armas); los "45+ modelos" de la descripción incluyen los jefes que solo existen como script y vistas previas.

## Requisitos

(`INSTALL.md:5-9`, `SKILL.md:43`)
- **Blender 3.6+** según `INSTALL.md`; **4.2+** según `SKILL.md` (inconsistente; asumir 4.2+, ya que `brick_rig.py:238` elige `BLENDER_EEVEE` o `BLENDER_EEVEE_NEXT`). Headless: `blender -b --factory-startup --python ...`.
- **Python 3.10+** con `numpy` y `Pillow` (para `post*.py`, `brick_sheet.py`, `compare.py`, `trace_ref.py`). `imageio_ffmpeg` o `ffmpeg` en PATH solo para vídeo.
- **PowerShell** (Windows) para los `.ps1`; en macOS/Linux, el comando de Blender directo.
- **Sin conexiones MCP** requeridas por el paquete. Lo opcional que menciona: ChatGPT en navegador (conceptos), herramienta `SendUserFile`, subagentes en segundo plano.
- **Tiempo por modelo:** los documentos no dan un tiempo por modelo; solo "gains stop after ~10 rounds" (`SKILL.md:79`) y hasta 8 rondas en `BRIEF.md`. El modelo ember_dragon "~540k bricks" sugiere minutos de render por ronda. Sin cifra fiable.
- Espacio: el paquete pesa 154 MB.

## Lo que no pude revisar

- **No leí línea a línea** los 18 scripts de jefes `examples/brick/*_brick.py` ni los 7 `examples/*.py` de cajas ni `props_brick.py`/`terrain_brick.py`/`shop_brick.py`/`tower_brick.py`/`gate_brick.py`: los revisé con búsquedas por patrón (red, proceso, código dinámico, ofuscación, rutas del home, escrituras), no leídos enteros. Leí completos `run.ps1`, `run_brick.ps1`, `post.py`, `INSTALL.md`, `BRIEF.md`, `SKILL.md`, `ModelBuild.luau` y `ModelAnimator.luau`, y partes de `bld.py`, `brick_rig.py`, `studlib.py`, `trace_ref.py`, `duck.py`.
- No leí completos `post_glow.py`, `compare.py`, `brick_sheet.py` (solo patrones).
- No abrí ningún `.glb` ni `.blend`, ni cargué `.npz` (solo cabeceras con `grep -a`). Los 22 `.glb` podrían contener datos arbitrarios; un `.glb` no ejecuta código al importarlo en Studio, pero no verifiqué su contenido.
- No leí los `*_rig.json` de los 22 modelos uno a uno (sumé `tris` con `grep`).
- De las imágenes solo vi `Props_sheet.png` y `ArcticFox_sheet.png`; no los demás `.png`/`.jpg`/`.gif` (se les pueden incrustar metadatos, no comprobado).
- No ejecuté nada: la fidelidad de las afirmaciones sobre rendimiento, el comportamiento de `Motor6D` con `PivotTo`, tiempos por modelo y versión mínima de Blender son de lectura, no de prueba.
- Origen y derechos de `WarRhino_user_ref.png`, `ref_ranged.png` y los conceptos generados con IA: desconocidos.
