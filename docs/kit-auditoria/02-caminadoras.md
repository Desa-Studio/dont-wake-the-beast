# Auditoría 02: Roblox Treadmills (folk-treadmills v1.0.0)

Paquete: `dont-wake-the-beast/kit-folk/treadmill skill + asset pack/folk-treadmills`. Auditoría de solo lectura: no se ejecutó nada del paquete, no se abrió ningún `.blend`, no se usó la red. Rutas abajo relativas a esa carpeta (`P/`).

## Veredicto

**Instalar con condiciones.**

No encontré código malicioso: ningún acceso de red, ningún proceso hijo, ningún `eval`/`exec`, ningún blob codificado, ninguna lectura de credenciales ni escritura fuera de la carpeta de trabajo, y el Luau no tiene patrones de puerta trasera. Las condiciones salen de la licencia y de lo que no se pudo revisar, no de hallazgos hostiles.

Condiciones:

1. **Licencia primero.** La licencia es propietaria, sin autor identificado ni contacto, y prohíbe "copiar, compartir, subir" el paquete o cualquier parte. Compartirlo entre tres desarrolladores y hacer commit a un repositorio son los dos usos dudosos (ver `## Licencia`). Antes de meterlo en el repo hay que tener permiso escrito del autor o confirmar que la fuente de la carpeta es "una fuente autorizada". Mientras tanto, el paquete queda fuera del repo del juego (carpeta local ignorada por git).
2. **No abrir `models/treadmill_set.blend` ni `assets/fxkit.blend` en Blender** con "Auto Run Python Scripts" activado. No hacen falta: los GLB de `models/kit/` y los PNG ya están listos. Si alguien los abre, Blender debe tener el auto-ejecutado apagado (es el valor por defecto) y una máquina sin credenciales.
3. **No ejecutar los scripts de `scripts/`** salvo que se quiera reconstruir un diseño; para usar los 84 modelos listos no hacen falta. Si se ejecutan, hacerlo en una carpeta de trabajo vacía y copiada (escriben en el directorio actual).
4. **No instalar `roblox_src/` tal cual.** No cumple el estándar del estudio (ver `## Qué hay que reescribir`) y está pensado para un juego distinto (la cinta empuja al jugador desde el cliente). Se usa solo como referencia; el Luau del juego se escribe propio.
5. Si se quiere la skill en Claude: revisar que su `description` (dispara "siempre que el usuario pida una caminadora") no se active por accidente en otras tareas.

## Hallazgos de seguridad

Búsquedas hechas con `grep` sobre los 34 `.py`, el `.sh`, 11 `.lua`, JSON y `.md`.

### 1. Scripts `.py` y `.sh`

- **Red:** cero coincidencias de `requests`, `urllib`, `http`, `socket`, `curl`, `wget`, `ftp`, `smtp` en todo `scripts/` y `template/`.
- **Procesos:** cero de `subprocess`, `os.system`, `os.popen`.
- **Código dinámico:** cero de `eval(`, `exec(`, `compile(`, `__import__`, `importlib`, `ctypes`.
- **Ofuscación:** cero de `base64`, `marshal`, `pickle`; sin cadenas hex largas ni blobs (búsqueda de 80+ caracteres base64 y de `\x..`: sin resultados).
- **Credenciales/entorno:** las únicas lecturas de entorno son `os.environ.get('RES')` (`scripts/build.py:207`), `STEP` (`build.py:211`, `scripts/fx_render.py:33`) y `ONLY` (`fx_render.py:18`, `scripts/rails.py:9`, `scripts/studio.py:11`, `15`). Son opciones de render, no secretos. Sin `expanduser`, `APPDATA`, `~/.claude`, `Startup`, `token`, `cookie`, `password`.
- **Escrituras:** todas en la carpeta del script o el directorio actual: `scripts/build.py:196` (`stats.json`, `animdata.json`), `build.py:204` (`treadmill_set.blend` o `part.blend`), `scripts/fxkit.py:70` (`fxkit.blend`), `scripts/halve.py:14` (`export_N/`), `scripts/mkdata.py:9` (`roblox_src/*.lua`), `scripts/fxtex.py:5` y `fxtex2.py:10` (`textures_vfx/`), `scripts/pro_lib.py:14-17` (`out/`, `previews/` en el cwd), `scripts/roblox_export.py:22` y `124` (carpeta `roblox/` junto al `.blend`), `gif.py`, `fx_comp.py`, `qasheet.py`, `railsheet.py`, `sheet.py` (`previews/`). Ninguna a home, `~/.claude`, APPDATA ni arranque.
- **Menor, importación fuera del paquete:** `scripts/forest_props.py:5` añade `../../scripts` a `sys.path` y luego importa `pro_lib` (`forest_props.py:8`). Si existiera otra carpeta `scripts` dos niveles arriba con un `pro_lib.py`, se ejecutaría esa. Riesgo bajo; `kitlib.py:6` importa `forest_props`, así que se activa en toda construcción. Además `scripts/fx_render.py:4` hace `sys.path.insert(0, os.getcwd())` (importa lo que haya en el directorio actual). Mitigación: construir siempre en una carpeta vacía propia.
- **Menor, borrado:** `SKILL.md:39` manda `rm -f roblox/*_Palette.png`, relativo al cwd. Inofensivo en la carpeta correcta; mal cwd borraría PNG con ese patrón.
- **Dentro de Blender** (necesitan `bpy`): `build.py`, `forest_props.py`, `fx_points.py`, `fx_render.py`, `fxkit.py`, `halve.py`, `pro_lib.py`, `rails.py`, `roblox_export.py`, `studio.py`. Los `ts_*.py`, `kitlib.py`, `vox.py`, `vg.py`, `vb.py`, `ts_fx.py` son módulos puros que `build.py` importa dentro de Blender (`ts_*` pasan por `kitlib.py` -> `pro_lib.py`, que importa `bpy`). **Standalone** (Python con numpy y Pillow): `gif.py`, `sheet.py`, `qasheet.py`, `railsheet.py`, `fx_comp.py`, `fxtex.py`, `fxtex2.py`, `mkdata.py`. El único `.sh` es `scripts/part.sh` (2 líneas, lanza Blender con `$BLENDER` y `grep`; sin red).
- Archivos grandes de datos: `scripts/fxpoints.json` (218 KB, lo lee `ts_fx.py:134`) y `models/animdata.json`; son datos.

### 2. Instrucciones de la skill (`SKILL.md`, `references/vfx.md`, `CHANGELOG.md`)

Sin hallazgos hostiles. No dice que lea carpetas ajenas, cambie permisos o ajustes, instale nada en silencio, contacte servicios ni oculte acciones. Al contrario, limita: "Import into Studio only when asked; never press Play" (`SKILL.md:19`). Puntos a vigilar:

- `SKILL.md:22` y `SKILL.md:105`: el flujo "Studio-tested import" usa un add-on de Blender de subida a Roblox (`upload_operator.RBX_OT_upload.upload(...)`) que **no está en el paquete**. Ese add-on sube a Roblox con credenciales propias del usuario; no lo evalué. Es solo "bajo petición".
- `SKILL.md:3`: la `description` es muy amplia (caminadora, "even if Blender is not named"). Es un disparador agresivo, no un riesgo.
- Referencias a archivos que no existen en el paquete: `references/roblox_pipeline.md` (citado en `scripts/roblox_export.py:13`, `31`, `36`), `references/images/vfx_textures.png` (`references/vfx.md:3`), y los módulos `TreadmillSetASetup`..`DSetup` que exigen los KitPrep (ver 3). El paquete es un recorte de una skill mayor.

### 3. Lua (11 archivos)

Búsqueda de `require(<número>)`, `loadstring`, `getfenv`/`setfenv`, `HttpService`, `MarketplaceService`, `TeleportService`, `InsertService`, `DataStore`, `MessagingService`, `RemoteEvent`/`RemoteFunction`, `UserId`, `kick`, `string.char`, escapes decimales, `rbxassetid` y caracteres no ASCII: **cero coincidencias** en `roblox_src/` y `models/*.lua`. Los únicos `require` son de módulos por nombre (`ReplicatedStorage.TreadmillData` etc., `roblox_src/TreadmillAnimator.client.lua:7`, `roblox_src/TreadmillVFX.client.lua:7-10`, `roblox_src/TreadmillRig.lua:10`). Los `vfx_ready/*.lua` son tablas de datos; la única lógica es un `setmetatable` (`vfx_ready/TreadmillEffects.lua:607-609`). Las líneas largas (hasta 2280 caracteres) son listas de puntos "x,y,z,..." y tablas de capas, no ofuscación.

- `models/TreadmillSet{A,B,C,D}KitPrep.lua:6` hace `require(...TreadmillSetXSetup:Clone())` de un módulo **que no viene en el paquete**; hay que escribirlo o los scripts no sirven. Usan `AssetService:CreateMeshPartAsync` (`TreadmillSetAKitPrep.lua:16`) sobre `MeshId` ya importados; no llaman fuera de Roblox.
- Ningún script crea RemoteEvents ni toca la economía: todo es cosmético más la cinta.

### 4. `.blend`

| Archivo | Comprimido | `import os` | `subprocess` | `urllib` | `socket` | `bpy.app.handlers` | `exec(`/`eval(` |
|---|---|---|---|---|---|---|---|
| `models/treadmill_set.blend` (23 MB) | sí, cabecera zstd `28 b5 2f fd` | 0 | 0 | 0 | 0 | 0 | 0 |
| `assets/fxkit.blend` (0,9 MB) | no (`BLENDER17-01`) | 0 | 1 | 0 | 1 | 0 | 0 |

- En `fxkit.blend`, `subprocess` y `socket` aparecen una vez como parte de nombres de estructuras internas de Blender (`max_shader_compilation_subprocesses`, `socket_type`, es decir el esquema DNA del formato), no como texto de un script: no hay bloque de texto, ni `import `, ni `bpy.` en el archivo.
- **`treadmill_set.blend` está comprimido con zstd**, por lo que los ceros **no prueban nada**: no tenía `zstd` para descomprimirlo en la tubería, y abrirlo con Blender estaba prohibido. **Riesgo residual real:** puede llevar un script embebido que se ejecute al abrir si el auto-ejecutado de Blender está activo. No se puede descartar con este método. Mitigación: no abrirlo (no hace falta, los GLB y los PNG son equivalentes) o abrirlo solo en una máquina/VM desechable con auto-ejecutado apagado y ver el editor de texto.
- Los `.glb` (512), `.png` y `.gif`/`.jpg` no se analizaron más allá de leer sus cabeceras JSON/PNG; solo contienen malla/textura.

## Licencia

`LICENSE.md` ("folk-treadmills License (Proprietary)", "Copyright (c) 2026 the skill author", sin nombre ni contacto):

- **Uso comercial en juego:** permitido. "may install and use the Skill for their own work, including commercial game projects" (`LICENSE.md:9-11`), y el apartado 3 dice que lo que se genera con la skill pertenece al licenciatario (`LICENSE.md:23-26`).
- **Compartir en el equipo:** zona gris. El licenciatario es "la persona u organización que obtuvo una copia" (`LICENSE.md:9`), así que una organización cuenta, pero el apartado 2.1 prohíbe "copy, share, upload, publish or otherwise redistribute the Skill or any part of it" sin permiso escrito (`LICENSE.md:15`). Dar copias a tres desarrolladores no está expresamente autorizado ni prohibido.
- **Commit a un repositorio:** zona gris hacia "no". Subirlo a un repo alojado (GitHub u otro) cae en "copy/upload" de 2.1; un repo privado del estudio es defendible pero no está cubierto. Un repo con las 512 mallas y los PNG de la skill no es "output generado": los 84 modelos listos son archivos de la skill (apartado 1 dice que todo "in this folder" es la Skill), no resultado de que el estudio los generase. Subir los meshes a Roblox dentro del juego publicado es el uso previsto, pero los archivos fuente no deben salir del estudio.
- Otros: prohíbe usar la skill "to train, fine-tune or evaluate machine-learning models" (`LICENSE.md:19`; usarla con un agente no es entrenar, pero no la metáis en datasets); sin garantía (4); termina al incumplirla (5: "delete all copies").
- Falta de procedencia: no hay autor, URL ni contacto para pedir permiso, y la licencia exige haber obtenido la copia "from the author or an authorised source". Hay que confirmar de dónde salió la carpeta.

## Inventario

**84 treadmills, 512 `.glb`, 84 atlas de textura, 84 cintas PNG.** El manifiesto es `models/animdata.json` (nombre, rareza, partes móviles, cinta) y `roblox_src/vfx_ready/TreadmillData.lua`. **No hay tema por treadmill** en ningún manifiesto: el tema solo se deduce del nombre y de las imágenes (`references/images/gallery/<Nombre>.jpg`, `set_1..4.jpg`). `scripts/ts_fx.py` tiene un `THEME` para los efectos laterales apagados; no lo leí por completo.

Rarezas (suman 84): Common 7, Uncommon 9, Rare 10, Epic 14, Legendary 22, Mythic 14, Secret 8.

**Triángulos: el paquete no los registra** (`stats.json`, que `build.py:194` escribiría con `tris`, no se incluyó; `SKILL.md:17` solo da el rango "1.5k-14k típico, 35k para los más grandes"). Los calculé sumando los recuentos de los accesores de índices de cada GLB (cabecera JSON de glTF, leída con `grep`), dividido entre 3. Es un cálculo mío, no un dato del paquete. Los recuentos incluyen el cuerpo, los resplandores (`_Glow_*`), los rodillos y todas las partes móviles; la cinta es un quad de 6 triángulos. Medidas: mallas de un treadmill entre 3 y 17 archivos; total por treadmill de 1.174 a 33.214 triángulos; la malla del cuerpo llega a 22.364 (Reactor), por encima del límite de 20.000 por MeshPart que el exportador de la skill usa (`roblox_export.py:36`).

Ordenado por rareza y total de triángulos (nombre, archivos GLB, total de tris):

- **Common:** Boxcar 4/1.174, IronGym 3/2.750, Haystack 4/2.978, Cobble 4/3.008, Lumber 4/3.298, Sandcastle 4/7.020, Picnic 4/9.312.
- **Uncommon:** Barn 6/3.102, Arcade 6/4.362, Mineshaft 3/6.516, Pipeworks 6/8.380, Bloom 4/9.406, Cactus 7/9.496, Campfire 3/11.642, Bee 8/13.058, Tire 12/14.464.
- **Rare:** Burger 4/5.586, Pirate 4/6.490, Sugar 6/7.186, Tidal 4/8.244, Panda 5/9.010, Popcorn 6/9.042, Jelly 13/9.408, Frog 7/11.498, Penguin 7/11.966, Elephant 7/15.530.
- **Epic:** Summer 8/5.976, Volcano 4/6.856, Train 12/7.068, Samurai 4/7.108, Mecha 4/7.140, Autumn 5/8.562, Rocket 5/9.060, Winter 4/10.778, Neon 3/11.290, Frost 6/12.228, Gorilla 7/14.408, Spring 14/15.118, Dino 13/15.486, Spider 13/19.746.
- **Legendary:** Shark 4/6.268, Golem 5/6.388, Clockwork 6/6.574, Lion 6/6.576, Royal 5/7.220, Cascade 3/7.268, Executioner 4/7.462, Phantom 6/8.694, Monolith 5/9.312, Boulder 3/9.862, Unicorn 17/11.726, Ufo 12/12.200, Bloodmoon 4/13.196, Cyclone 10/13.724, Angler 8/13.944, Glacier 3/14.560, Cobra 8/15.598, Witchbrew 6/17.452, Chronos 5/22.980, Dreadnought 4/23.656, Reactor 4/24.042, Gauntlet 4/25.850.
- **Mythic:** Soulforge 4/10.892, Vaultlock 4/13.358, Hydra 9/13.572, Kraken 10/14.694, Dreadknight 4/17.932, Cryptskull 4/18.442, Dragon 8/19.660, Phoenix 7/20.124, Inferno 6/20.340, Thunder 4/20.960, Reaper 3/22.048, Maelstrom 6/24.516, Nightcrown 5/30.982, Astrolabe 6/31.632.
- **Secret:** Prism 6/9.416, Glitch 6/10.390, Singularity 8/12.474, StarWhale 16/16.064, Eclipse 4/17.892, Hellrift 4/20.714, Voideye 4/25.596, Shatterworld 5/33.214.

**Partes por treadmill:** de 1 a 15 partes móviles (344 en total, `TreadmillData.lua`), más cuerpo, cinta y rodillo en archivos GLB (3 a 17 por treadmill). **Texturas:** los 84 atlas `models/textures/*.png` son de **1024x1024** (el estándar del estudio es 512 máximo; además el exportador permite hasta 1024, `roblox_export.py:39`). Las cintas `models/belts/*.png` son de 216-288 px de ancho y 96-864 de alto (24 de las 84 superan los 512 de alto: de 576 a 864). Las texturas de efectos `assets/textures_vfx/*.png`: 37 de 256x256 y 6 de 1024x1024. Tamaño del paquete: 148 MB (104 MB en `models/kit`).

## Propuesta de once niveles

Criterio: rareza creciente con los menores triángulos totales de cada rareza (cuerpo + partes + rodillo), una malla de cuerpo bajo 12.000 y sin nada con mallas sobre 20.000. Los datos de triángulos son los calculados desde los GLB (ver `## Inventario`); no incluyen los efectos de partículas.

| Nivel (rebirth) | Treadmill | Rareza | Triángulos totales | Partes móviles |
|---|---|---|---|---|
| 0 | Boxcar | Common | 1.174 | 2 |
| 1 | IronGym | Common | 2.750 | 1 |
| 2 | Barn | Uncommon | 3.102 | 4 |
| 3 | Arcade | Uncommon | 4.362 | 4 |
| 4 | Burger | Rare | 5.586 | 2 |
| 5 | Pirate | Rare | 6.490 | 2 |
| 6 | Summer | Epic | 5.976 | 6 |
| 7 | Volcano | Epic | 6.856 | 2 |
| 8 | Shark | Legendary | 6.268 | 2 |
| 9 | Soulforge | Mythic | 10.892 | 2 |
| 10 | Prism | Secret | 9.416 | 4 |

Total de la escalera: unos 64.000 triángulos para los once; un solo treadmill visible en cada momento ronda 1.200-11.000. Ocho jugadores por servidor con 8 treadmills cargados serían como mucho 8 x 11.000 = 88.000 triángulos en el peor nivel; sale con margen en móvil.

Lo que **falta** para decidir con seguridad: (a) los triángulos están calculados por mí desde las cabeceras glTF, no medidos en Studio (RenderFidelity, el motor puede simplificar); (b) no vi las 11 imágenes de la galería de la propuesta ni valoré legibilidad, tema ni coherencia visual con el juego (solo miré `set_1.jpg`); (c) el tema "El hechizo de la bestia" del juego no está en el paquete; (d) el coste de las partículas por nivel no está medido. Summer tiene 8 mallas y 6 partes móviles; si interesa menos draw calls, sustituir por Rocket o Samurai. Prism (Secret) es la opción más barata en Secret; el siguiente es Glitch.

## Cómo llega a Roblox

Flujo del paquete (`SKILL.md:98-102`):

1. 3D Importer: `models/kit/*.glb` a `ServerStorage.TreadmillSetKit` (unidades en studs, el origen del archivo es la bisagra).
2. ModuleScripts en ReplicatedStorage: `TreadmillData`, `TreadmillEffects`, `TreadmillPoints`, `TreadmillFloaters` (de `roblox_src/vfx_ready/`) y `TreadmillRig`; LocalScripts `TreadmillAnimator` y `TreadmillVFX` en StarterPlayerScripts.
3. Opcional: subir `belts/*.png` y `textures_vfx/*.png` y pegar sus ids en `BeltImages` / `VFXImages` (sin ids, la cinta se ve pero no se desplaza).
4. `Rig.Build(kit, "Phoenix", cf, workspace)`; atributos `Running` y `RunSpeed`; `Burst` dispara un efecto.

Qué hacen los scripts:

- **`roblox_src/TreadmillRig.lua` (constructor del rig; `--!strict`).** Un ModuleScript (servidor o cliente, depende de quién lo llame; el comentario lo sitúa en ServerStorage o ReplicatedStorage). Clona del kit el cuerpo, la cinta y cada parte móvil; pone material y `Massless`; cuerpo soldado al `Root` (`:106` deja la cinta anclada); cada parte móvil cuelga de un `Motor6D` desde `Root` con `C0` en la bisagra (`:122-127`). Etiqueta el modelo con `CollectionService` ("Treadmill") y atributos `Treadmill`, `Rarity`, `Running`, `RunSpeed` (`:136-140`). `ModelStreamingMode = Atomic` (`:69`).
- **`roblox_src/TreadmillAnimator.client.lua` (animador; `--!strict`, LocalScript).** **Cliente.** Un único `PreRender:Connect` (`:198`) recorre todos los modelos etiquetados, desplaza la textura de la cinta (`:236`), mueve los `Motor6D.C0` de las partes móviles cada fotograma (`:232`) y hace el parpadeo de los ojos.
- **`roblox_src/TreadmillVFX.client.lua` (efectos; `--!strict`, LocalScript).** **Cliente.** Crea y destruye partículas, luces y cometas cerca de la cámara (`NEAR` 350 studs), con un `Heartbeat` a 20 Hz (`:235`) y un `PreRender` (`:275`).

**¿La cinta mueve físicamente al jugador? Sí, pero solo desde el cliente.** `TreadmillAnimator.client.lua:156` pone `CARRY = true` y `:225` asigna `belt.AssemblyLinearVelocity = root.CFrame.ZVector * 16 * BELT_DIR * e.v` a la pieza `Belt`, que es una `Part` anclada (`TreadmillRig.lua:106`: "its own anchored part, so AssemblyLinearVelocity can carry players"). El diseño supone que el jugador camina hacia delante a WalkSpeed 16 (`TreadmillAnimator.client.lua:155`: "run forward and you stay in place"). `SKILL.md:106` dice que se verificó "en Play: belts scroll and carry at 16 studs/s". Consecuencias para este juego:

- La velocidad se escribe **en cada cliente** (LocalScript), no en el servidor: el servidor ve la cinta a 0. Con física de cliente normal, la cinta funciona en el cliente del dueño; **en el modo de autoridad de servidor de Roblox** (el servidor simula el personaje) la cinta no arrastraría al personaje en el servidor y habría desajuste/rollback.
- No hace falta mover al jugador: el diseño del juego es "correr en el sitio" con la Speed decidida por el servidor. La cinta debe ser **solo visual**: `CARRY = false`, textura que se desplaza en el cliente y animación de correr en el sitio. No hay nada en el paquete que anime al personaje.

**Instancias por treadmill** (cálculo a partir de `TreadmillRig.lua`, sin ejecutar): `Model`, `Root`, `Body` y sus mallas de resplandor (+1 `WeldConstraint` por cada una más 1 al `Root`), `Belt` más `Texture` (o malla de cinta + weld si no hay imagen), carpeta `Joints`, y por parte móvil: sus MeshParts, sus welds y un `Motor6D`; más `AnimationController` + `Animator`. Por ejemplo Frost (4 partes móviles) son unas 20-25; un treadmill de 15 partes móviles pasa de 50. Los efectos añaden, solo en el cliente y solo mientras estás cerca: por capa 1 `Part` + 1 `ParticleEmitter`, por luz 1 `Part` + `PointLight`, por cometa 1 `Part` + 2 `Attachment` + `Trail` (`TreadmillVFX.client.lua:150-201`).

**Conexiones:** 4 globales en el animador/VFX (`PreRender` del animador, `Heartbeat` y `PreRender` del VFX, y las señales de etiquetas) y **1 conexión por treadmill** en VFX (`GetAttributeChangedSignal("Burst")`, `:222`). El coste real está en los bucles por fotograma sobre todos los treadmills cercanos (ver siguiente sección).

**`--!strict`:** `TreadmillRig.lua`, `TreadmillAnimator.client.lua` y `TreadmillVFX.client.lua` empiezan con `--!strict`. **No** lo tienen los cuatro módulos de datos de `vfx_ready/` ni los cuatro `KitPrep`. No ejecuté `luau-lsp analyze`; el código usa muchos `any` y `:: any` (por ejemplo `TreadmillAnimator.client.lua:164`, `:205`; `TreadmillVFX.client.lua:151`), así que que "pase strict" no significa tipado real.

## Qué hay que reescribir

Contra el estándar (Luau `--!strict`, efectos cosméticos solo en el cliente, todo lo estático anclado, sin bucles por instancia, reutilizar mallas, texturas hasta 512, streaming activo):

1. **Cinta con `AssemblyLinearVelocity` (`TreadmillAnimator.client.lua:156`, `:225`).** Quitar el arrastre (`CARRY = false` o borrar la línea) y no usarlo: la autoridad del movimiento y de la Speed es del servidor. La cinta solo hace de decorado.
2. **Anclaje de lo estático.** `TreadmillRig.lua:80` pone `Anchored = false` en el cuerpo y lo suelda al `Root`; solo la cinta y el `Root` están anclados. Lo estático debe ir anclado (cuerpo, cinta); las únicas partes sin anclar serían las móviles con `Motor6D` (`:117`). Mejor: construir los modelos una vez en edición (script de plugin) y dejar los estáticos anclados en el `.rbxl`, evitando `Rig.Build` en tiempo de ejecución.
3. **Bucles por instancia.** `TreadmillAnimator.client.lua:202-237` y `TreadmillVFX.client.lua:242-271` y `:279-329` recorren todos los treadmills y todas sus partes cada fotograma (`FindFirstChild` por parte y fotograma, `:228-233`). Reescribir con un manejador que solo anima el treadmill del jugador local y los más cercanos, o con `TweenService`/animaciones para movimientos cíclicos (spin, rock, bob), sin bucle propio por treadmill.
4. **VFX.** Mantener en cliente, pero reducir: 5-6 capas y 2 luces en Mythic/Secret son demasiado para móvil. Quitar `TreadmillFloaters` (viene vacío) y `Points` (spray por fotograma, `:275-306`); usar emisores fijos. Las luces `PointLight` y las cometas `Trail` por treadmill también son costosas en móvil. Los `ParticleEmitter` se crean y destruyen en `build`/`clear` (`:150-206`).
5. **Texturas:** reducir los 84 atlas de 1024 a 512 (o 256: son paletas planas) y recortar las cintas a 512 de alto máximo (24 pasan; el resto ronda 288x192-288x480, aceptable). Las texturas de efectos de 1024 (6) bajan a 256-512.
6. **Mallas:** de las 11 propuestas, ninguna pasa de 11.130 triángulos en el cuerpo; no hay que decimar. Si se usara alguna otra, vigilar los cuerpos sobre 20.000 (Reactor 22.364).
7. **Datos y módulos:** los `vfx_ready/*.lua` no son `--!strict` y `TreadmillEffects.lua` pesa 116 KB (tabla de todas las 84); cargar solo las 11 y partirlo por nivel. `TreadmillData.lua` lista 84 treadmills; recortar a las 11 propuestas.
8. **Streaming:** `ModelStreamingMode.Atomic` en `TreadmillRig.lua:69` es correcto; mantenerlo en las 11 y no cachear `Belt` ni `Joints` (el propio paquete lo avisa, `SKILL.md:108`).
9. **Colisión:** `collision_rules.json` pide `PreciseConvexDecomposition` para casi todos los cuerpos (`models/collision_rules.json`); para un treadmill sobre el que se está de pie basta una caja o un plano; precise es caro y no lo necesita un juego donde el personaje corre en el sitio. Los `KitPrep.lua` exigen un módulo `Setup` ausente.
10. **Estilo:** `TreadmillRig.lua:13` deja `YAW_FIX = 0` sin verificar (el paquete pide un `AxisProbe` que no incluye: `AxisProbe.glb` no está); comprobar la orientación al importar.

## Requisitos

Para **usar los modelos ya hechos** (lo que recomiendo): Roblox Studio con el 3D Importer; ningún Blender ni Python. Los GLB están exportados con "Khronos glTF Blender I/O v5.2.39" (versión de Blender 5.x).

Para **reconstruir o añadir diseños** (`SKILL.md:22`): Blender 5.x (variable `BLENDER` con la ruta), Python 3 con `numpy` y `Pillow`, y `py` como comando de Python. Opcional: el add-on de Blender de subida a Roblox (no incluido; `SKILL.md:105`) con credenciales de Open Cloud del usuario. **No pide servidores MCP ni conexiones externas**; el flujo "Studio-tested" lo hace por Studio y es solo a petición.

Pasos de "elegir un treadmill" a "meshes con id en el juego":

1. Elegir el nombre (de `animdata.json`) y mirar `references/images/gallery/<Nombre>.jpg`.
2. Tomar de `models/kit/` todos los `.glb` que empiecen por ese nombre (cuerpo, `Belt`, `Roller`, partes y `Lids`), y de `models/belts/<Nombre>_Belt.png` la cinta.
3. Importar con el 3D Importer a `ServerStorage` (o subir a Roblox con el flujo de Open Cloud del estudio); cada MeshPart recibe su `MeshId`. **No se obtienen ids sin subir**: la subida a Roblox es el paso que da los `MeshId`/`TextureID`.
4. Rebajar los atlas a 512 antes de subirlos; subir la cinta y pegar su id en `BeltImages`.
5. Ejecutar el prep de colisión si se mantiene (`KitPrep`) tras escribir el módulo `Setup` que falta.
6. Montar el rig (o dejarlo hecho en edición) y cablear el Luau propio.

## Lo que no pude revisar

- **El contenido de `models/treadmill_set.blend` (23 MB, zstd).** No lo descomprimí ni lo abrí. Los conteos de cadenas sospechosas en él (todos 0) no valen: es un archivo comprimido. Queda el riesgo residual de un script embebido con auto-ejecutado.
- **Los 512 `.glb` y 84+84+43 `.png`, 4 `.gif` y 90 `.jpg`:** solo leí las cabeceras (JSON de glTF, dimensiones PNG); no abrí las imágenes salvo `references/images/set_1.jpg`. No miré los metadatos EXIF de las imágenes.
- **Ejecución real:** no corrí nada de Blender, Python ni Luau, ni `luau-lsp`; no medí triángulos en Studio ni coste de partículas; no probé la cinta en Play ni en autoridad de servidor (es deducción desde el código).
- **Lectura parcial del código:** leí completos `SKILL.md`, `LICENSE.md`, `CHANGELOG.md`, `references/vfx.md`, `TreadmillRig.lua`, `TreadmillAnimator.client.lua`, `TreadmillVFX.client.lua`, `models/TreadmillSetAKitPrep.lua` y `template/designs.py`. El resto de los `.py` (unas 12.000 líneas, muchos con líneas de 200+ caracteres) los revisé **con búsquedas de patrones** (`grep`), no línea a línea; un comportamiento sin esos patrones no lo habría visto. Las tablas de datos Lua (`TreadmillEffects`, `TreadmillPoints`, `TreadmillData`) las revisé por muestreo y por `grep`.
- **Referencias ausentes del paquete:** `references/roblox_pipeline.md`, `references/images/vfx_textures.png`, los módulos `TreadmillSet?Setup`, `AxisProbe.glb`, `stats.json`, y el add-on de subida a Roblox. No sé qué contienen.
- **Procedencia y autor** de la licencia: no hay forma de comprobar si la copia viene de una fuente autorizada.
- No miré las 83 imágenes de galería restantes ni valoré la calidad visual para el juego.
