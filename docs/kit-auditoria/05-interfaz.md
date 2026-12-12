# 05 · Auditoría de kits de interfaz y pack de iconos

Auditoría de solo lectura (Read/Grep/shell de listado). No se ejecutó ni instaló nada de los paquetes; no se usó la red. Las rutas son relativas a `C:\Users\xkodi\desa-studio\dont-wake-the-beast\kit-folk` (`K`).

- A = `K\folk-toybox-ui\folk-toybox-ui` ("Folk 3D Toybox UI")
- B = `K\_audit\stud-ui-clean\stud-ui-clean-roblox` ("Stud UI Clean Roblox")
- C = `K\_audit\folk-stud-ui\folk-stud-ui` (skill "Folk Stud UI")
- D = `K\FOLK Icon Pack (1)`

## Veredicto

| Paquete | Veredicto | Motivo corto |
| --- | --- | --- |
| A Toybox | Instalar con condiciones | Sin patrones de puerta trasera. Sin licencia (no hay archivo ni cláusula del código). Iconos con "free to use in your game" solo en `assets\icons\ICONS.md:3`. |
| B Stud UI Clean | Instalar con condiciones | Código limpio, MIT. Condición: sus 1022 iconos y texturas son `rbxassetid` del autor, no subidos por nosotros. |
| C Folk Stud UI | Instalar con condiciones | Los 2 `.py` son benignos, pero la skill pide levantar un servidor HTTP local y subir imágenes a la cuenta de Studio. Sin licencia. |
| D Icon Pack | Instalar con condiciones | SVG limpios, pero solo `Ranks` y `Keyboard Keys` son CC0. El resto, sin licencia y de origen recopilado. |

Ninguno es "No instalar" por seguridad. Ninguno cumple la guía de ingeniería tal cual (ver Encaje).

## Hallazgos de seguridad

### 1. `.py` de C (leídos enteros)
Ambos benignos: sin red, sin `subprocess`/`os.system`, sin `eval`/`exec`/`pickle`, sin blobs ni lectura de credenciales.

- `C\scripts\icons.py`: usa `os.walk` sobre `~/Downloads`, `~/Desktop` y `~/Documents` solo para buscar nombres de archivo con "icon pack" (`icons.py:19-25`). Hasta 3 niveles de profundidad. Lee zip o carpeta por ruta (`:36-41`). Escribe solo en la carpeta de salida que se le pasa (`get`, `:56-65`, `os.makedirs` + `open(dest,"wb")`). Esa carpeta de salida la elige el agente, no el script. `test()` usa un directorio temporal (`:70`).
- `C\scripts\prepare_background.py`: solo Pillow. Abre una imagen, la difumina y la guarda en la ruta de salida (`:20-23`). Dependencia: `PIL`.

### 2. Patrones de puerta trasera en Luau/Lua (A, B, C)
Búsqueda de `require(<número>)`, `loadstring`, `getfenv`/`setfenv`, `HttpService`, `MarketplaceService`, `TeleportService`, `UserId`, `PromptPurchase`, `string.char`, base64, `RequestAsync`, etc. Resultado:

- Ningún `require(<número>)`, `loadstring`, `getfenv`/`setfenv`, `TeleportService`, user id fijo, cadena ofuscada, `RequestAsync`/`GetAsync`/`PostAsync` en A, B ni C.
- A: `HttpService` solo para `JSONDecode` de un atributo local: `A\src\screens\IndexClient.client.luau:1,11` y `QuestsClient.client.luau:63`. Sin salida a la red.
- A: `MarketplaceService` en `A\src\screens\ShopClient.client.luau:4`. Está declarado, pero sin prompts ocultos (no hay `Prompt*` en la búsqueda). El `ProductId` sale del atributo del botón (`:86`).
- C: `MarketplaceService` solo aparece en un comentario: `C\scripts\FolkStudClient.lua:6`. Los handlers `buy`/`gift` están vacíos.
- B: no usa ninguno de los servicios sensibles.
- Cada `require` de A, B y C apunta a módulos hermanos (`ToyboxBase`, `ScreenKit`, `ScreenMotion`, `StudUI`, `StudMotion`, `CheckUIIcons`, `FolkStudUI`).
- A y C no contienen cadenas ofuscadas ni blobs. B: `CheckUIIcons.luau` (2395 líneas) es una tabla de ids (`rbxassetid://`). No lo leí entero (solo búsqueda por patrones).

### 3. Archivos de instrucciones (SKILL.md, README, references)
No hay instrucciones de leer carpetas ajenas, cambiar permisos o ajustes del agente, instalar nada en silencio, ni ocultar acciones. Sí hay instrucciones fuera de "construir UI" que conviene saber:

- C `references\studio-workflow.md:44-50`: ordena levantar `py -m http.server 8770 --bind 127.0.0.1 --directory "<folder>"` en segundo plano para que `upload_image` suba PNG a Roblox. Es local (127.0.0.1) y pide pararlo después, pero implica ejecutar Python y subir assets a la cuenta de Studio.
- C `references\icon-pack.md:21`: dice avisar al usuario de qué sube, "porque van a la cuenta de Studio". Es transparente, no oculto.
- C `SKILL.md:19`: manda ejecutar `py scripts/icons.py where` en el arranque y rastrear Downloads/Desktop/Documents (ver arriba).
- C `references\studio-workflow.md:13-16`: usa `loadstring(...Source)()` en `execute_luau` de Studio. Está en la documentación, no en el código del paquete. Es un patrón que nuestra guía no debe adoptar.
- B `README.md:80` (y `:286`): `git clone https://github.com/TemporaryLooker22/Stud-UI-Clean-Roblox ~/.claude/skills/...`. Es instrucción para un humano, no para el agente.
- A `SKILL.md` paso 3: pide pegar un script en la barra de comandos de Studio que clona módulos y llama a `require(...).build()`. Es normal, pero construye instancias en Studio.
- B `SKILL.md:55-59` y `references\checklist.md:48-49`: construir en Edit mode vía `execute_luau` hacia `StarterGui`. Instrucción de Studio, no de salir del alcance.
- No se halló: lectura de `.env`, tokens, claves, ajustes del agente, ni "no se lo digas al usuario".

### 4. SVG de D
`<script`: 0. `onload=`: 0. `xlink:href="http`: 0. `href="http`: 0. También 0 para `javascript:`, `<foreignObject`, `data:text`. Hay 4 SVG con PNG embebido en base64 (`href="data:image/png;base64,..."`): `D\Ranks\shield-master-6.svg`, `shield-onyx-6.svg`, `shield-platinum-6.svg`, `shield-ruby-6.svg`. Es una imagen, no código. Aun así, Roblox no acepta SVG: se usa el PNG.

Archivos que no son de iconos en D: `README.txt`, `Keyboard Keys\License.txt`, `Ranks\License.txt` y 6 JPG (`Menu and Controls\ButtonBar_*.jpg`). Nada ejecutable.

## Licencias

| Paquete | Qué permite | Qué falta o prohíbe |
| --- | --- | --- |
| A | Código sin ninguna licencia en el paquete (sin archivo LICENSE, nada en SKILL.md). Iconos: `ICONS.md:3` "free to use in your game". | Sin términos, el código queda en "todos los derechos reservados" por defecto: no hay permiso explícito de uso comercial, de compartirlo en equipo ni de commit al repo. Hay que pedir licencia o confirmar por escrito al autor. Los ids de assets (estudios, rayos, sombra) son del autor y "pueden ser moderados" (`SKILL.md`, sección Icons). |
| B | MIT (`B\LICENSE`, Copyright 2026 TemporaryLooker22): uso comercial, copia, modificación, sublicencia y distribución. Compartir en equipo y commit en repo privado: permitido, conservando el aviso. `CheckUIIcons.luau` también MIT (`THIRD_PARTY_NOTICES.md`). | Las imágenes viven en Roblox bajo sus Términos de uso. Los ids son del autor del paquete y pueden no cargar en nuestro juego (`references\icons-and-assets.md:63-64`). Debemos subir copias propias. Sin garantías. |
| C | Sin licencia ni aviso en el paquete. | Mismo problema que A: sin términos explícitos. `references\icon-pack.md:44` remite a las licencias del pack D. Las referencias de imágenes (`references\images\*.webp`) son capturas de otro juego: "copy the construction, never its art" (`SKILL.md`). |
| D | `Ranks` y `Keyboard Keys`: CC0 (RhosGFX), sin atribución obligatoria (`Ranks\License.txt`, `Keyboard Keys\License.txt`). Uso comercial, equipo y repo privado: sin límites. | Las otras 4 carpetas (`Currency and Items`, `Eggs`, `Emojis`, `Menu and Controls`) no traen licencia: `README.txt` dice que "came with no licence" y remite a un catálogo comunitario. Para uso comercial no hay permiso demostrable. |

Origen de D: no son iconos propios. `Ranks` y `Keyboard Keys` son de RhosGFX. El resto parece recopilado: los nombres (`... 1st Outline 256px.png`, `Black`, `White`) coinciden con el registro de B (`references\icon-catalog.md`, "Check-UI Clean Roblox"), y hay series `_Glossy`, `_Sim`, `_Flat_*` de procedencia distinta. Los emojis (`Emojis\`) son además un estilo de emoji genérico: sin licencia, riesgo de marca. No pude confirmar el autor ni la licencia original de esas carpetas.

## Comparación

| Aspecto | A Toybox | B Stud UI Clean | C Folk Stud UI |
| --- | --- | --- | --- |
| Cómo se produce | Módulos Luau que crean la UI con `Instance.new`. Por defecto se ejecuta `.build()` en el command bar de Studio y deja ScreenGui en StarterGui; un LocalScript hijo la anima por nombres. Los módulos pueden correr en runtime, pero la skill no lo plantea. | Módulos Luau (`StudUI`, `StudMotion`) + `default.project.json` de Rojo. La skill indica construir en Edit mode con `execute_luau` hacia StarterGui, pero el kit puede llamarse en runtime. | Módulo `FolkStudUI` + cliente. La skill obliga a construir en Studio con `loadstring` vía MCP; "patch the live GUI" y las ediciones de usuario en Studio son la fuente de verdad. |
| Pantallas listas | 7: Shop, Index, Free Rewards, Daily Rewards, Quests, Backpack, Settings, + plantilla + HUD rail 2x4 | Ejemplos: Shop, HUD, Rebirth, Daily, Index con tabs, controlador. 14 capturas. | HUD izquierdo, Shop, Quests, Rebirth, Backpack, Index, Settings |
| Archivos `--!strict` | 0/23 (`ToyboxBase` es `--!nonstrict`; el resto sin directiva) | 1/9 (`CheckUIIcons`, que es datos). `StudUI` y `StudMotion` son `--!nonstrict`; los 6 ejemplos sin directiva. | 0/3 (los 3 `.lua` sin directiva) |
| Móvil y gamepad | Móvil: `ScreenInsets = DeviceSafeInsets` en `HudRail.luau:26`; escalado por `UIScale` con `fit`; el 3D tilt se desactiva en táctil. Sin gamepad: 0 `Selectable`, 0 `SelectionImageObject`, 0 `GamepadEnabled`. | `DeviceSafeInsets` (`StudUI.luau:631`), `WindowScale` = clamp(min(vx/1050, vy/620), 0.52, 1.18) (`StudMotion`). Gamepad solo `ButtonB`/Escape para cerrar (`StudMotion.luau:282`). Sin foco por mando. | `IgnoreGuiInset = true` (`FolkStudUI.lua:128`). Sliders con código táctil "only mouse tested". Sin gamepad ni foco. |
| Cobertura de nuestras pantallas | HUD parcial (rail de botones; sin barras ni contadores), tienda Robux, colección (Index), mochila. Faltan: Sleep bars, cart health, Speed/coins counters, Sprint/Calm/Capture, upgrades, pen, rebirth, biomas. | HUD (ejemplo 02), upgrades (ejemplo 01/04 adaptable), rebirth (ejemplo 03), colección con tabs de rareza (05), tienda Premium. Barra de progreso `UI.ProgressBar`. Faltan: barra Sleep por bestia, cart cage, botones de acción con gamepad, pen con venta, biomas. | Shop, Rebirth, Backpack (lista con rareza), Index (silueta "???"), Settings. Faltan: HUD de juego, upgrades, pen con venta, biomas y barras. |
| Trabajo de adaptar | Alto: reescribir a `--!strict`, quitar el 3D plane y los 7 `RenderStepped`, separar estado de UI, añadir gamepad. Cada pantalla de 140-190 líneas. | Medio-alto: tipar `StudUI` (896 líneas, partir en <400), sustituir ids del autor por propios, añadir gamepad. Ya es un kit coherente. | Alto: tipar, partir `FolkStudUI.lua` (857 líneas), quitar `loadstring`/flujo MCP, añadir gamepad y limpieza de conexiones. |

## Encaje con nuestra guía

### 6. Cómo se produce la UI y qué llega al juego

- A: código Luau en repo + ScreenGui construidos en Studio. Llega a Studio: 4 ModuleScripts en ReplicatedStorage, un LocalScript en StarterPlayerScripts, y por cada pantalla un ScreenGui en StarterGui con su LocalScript dentro. El flujo del autor guarda el resultado como instancias en el lugar. Viola "UI como código en el repo" salvo que llamemos `build()` en runtime desde nuestros scripts.
- B: módulos Luau + `default.project.json`, ya mapeables con Rojo (`StudUI`, `StudMotion`, `CheckUIIcons` en ReplicatedStorage). Los ejemplos devuelven funciones `return function(UI, Icons, parent)` que se pueden llamar en runtime.
- C: la skill es un flujo de instrucciones para una IA que construye instancias en Studio por MCP. El código `FolkStudUI.lua` es una librería normal, pero la documentación está pensada para el flujo MCP y las ediciones manuales.

### 7. Componentes, tema, móvil, animación, imágenes

- A: `ToyboxBase` (primitivas), `ScreenKit` (shell, panel, button, icon, rays), `ScreenMotion` (ventana, 3D plane, tilt, springs, DoF, FOV, cascade, burst), `HudRail`. Tema: paleta por pantalla (cabeceras cyan/verde/rosa/etc.). Rareza: `K.RARITY` + `rarityFx` en `BackpackClient` (halo respirando, destellos, arcoíris). Animación: tweens y springs; 7 bucles `RenderStepped`. Imágenes: 41 PNG propios (`ICONS.md`) más 4 efectos (rayos, sombra, glow, studs), con ids del autor. Son ≈45 para subir.
- B: `UI.Window`, `UI.Button` (estilos Stud/Glossy/Chunky), `UI.ProductCard`, `UI.ItemSlot`, `UI.ProgressBar`, `UI.Pill`, `UI.ScrollList`, `UI.NotifBadge`, `UI.RobuxBadge`, `UI.Sunburst`, etc. Tema: `design-tokens.md`, 7 temas de botón y 8 rarezas (Common a Cosmic, con `UI.Rarities`). Animación: tweens press/hover, bucle único `RenderStepped` para idle (`StudMotion.luau:131-150`), Window con blur y FOV. Imágenes: 1022 iconos del registro en ids del autor, más texturas (studs, sunburst, cabecera, 8 paneles de rareza). Para un juego propio hay que subir solo los que se usen.
- C: `M.hud`, `M.shop`, `M.quests`, `M.backpack`, `M.index`, `M.settings`, `M.rebirth`, `M.live`. Tema: tokens de color y reglas en `style-spec.md` (307 líneas); rareza por Common..Divine. Animación: un bucle `RenderStepped` con tablas `spin/float/wiggle/beat/glint/turn/slide` dirigidas por atributos (`FolkStudUI.lua:842-851`). Imágenes: studs, rayos, tienda, rebirth y 3 de regalo (`references\asset-ids.md`), ≈7 ids; el resto son placeholders o del pack D.

### 8. Calidad frente al estándar

| | A | B | C |
| --- | --- | --- | --- |
| `--!strict` | 0 de 23 (1 `--!nonstrict`) | 1 de 9 (datos) | 0 de 3 |
| Tamaños | máx. 321 líneas (`ScreenMotion`); todos < 400 | `StudUI` 896, `CheckUIIcons` 2395 (datos), `StudMotion` 329 | `FolkStudUI` 857, `sample_config` 85, cliente 24 |
| Estado global | `_G`/`shared`: 0. Estado por atributos del ScreenGui/jugador (`Open`, `Settled`, `GymOwned`, `Set_<Key>`) | `_G`: 0. Tablas de módulo `spins/sways/pulses/strokes` | `_G`: 0. Atributos del GUI |
| Limpieza de conexiones | 42 `:Connect`, 12 `Disconnect/Destroy`. Los `RenderStepped` no se desconectan | 11 `:Connect`, 1 `Disconnect/Destroy`. Bucle idle por tabla, con auto-limpieza de objetos huérfanos | 15 `:Connect`, 0 `Disconnect/Destroy`. `RenderStepped` sin desconectar |
| Trabajo por frame | 11 `RenderStepped`. Reubica un plano 3D por frame (`ScreenMotion.luau:104-126, 152-165`) | 1 bucle central sobre objetos registrados | 1 bucle que recorre las listas por frame |
| `Instance.new` | 23 (en primitivas y también en pantallas/clientes) | 8 (en `new` local de `StudUI`) | 2 |
| Dependencia de librería UI | Ninguna (ni react-lua ni Fusion) | Ninguna | Ninguna |

Ninguno separa reglas de UI de forma limpia. A y C contienen mocks de cliente ("Rewards, claims and quest progress ... are client-only mocks"). Ninguno cumple `--!strict` en el núcleo.

### 10. Con o sin react-lua

- A: sustituye a react-lua, no convive bien. Está acoplado al ciclo "construir una vez y animar por nombres", usa planos 3D en Workspace y bucles propios. Solo sirve como referencia visual y de efectos.
- B: puede ir debajo o al lado de react-lua. Cada `UI.*` es un constructor que devuelve una instancia, así que se podría envolver en una primitiva de react-lua (dentro de la regla "`Instance.new` solo en primitivas") o usar sus tokens y sus ids de icono como datos. Es el que mejor se ajusta.
- C: sustituye a react-lua y exige el flujo MCP. Solo referencia.

## Iconos

### 11. D: qué necesita el juego

Formatos: PNG (3152), SVG (971; Roblox no los acepta), 6 JPG. Tamaños: `Currency and Items`, `Menu and Controls`, `Emojis`, `Keyboard Keys`, `Ranks` en 256 px. `Eggs` hasta 1641x821 (Roblox reduce al subir). Series `_Glossy`, `_Sim`, `_Bold`, `_Flat_*` con tamaño mixto (p. ej. `CoinPiggy_Glossy.png` 380x340). Se miró por nombres, sin abrir cada imagen.

| Necesidad | Carpeta y ejemplos hallados |
| --- | --- |
| Monedas | `Currency and Items`: `Coin_1_Sim.png`, `Coin_Blue_Flat_Outline.png`, `Cash_Glossy.png`, `CashBundle_1_Sim.png`, `CoinPiggy_Glossy.png`, `Blue Coin 1st Outline 256px.png` |
| Velocidad | `Blue Shoe`/`Red Shoe 1st Outline 256px.png`, `Shoe_Glossy.png` (no hallé un icono de rayo en la búsqueda por nombre) |
| Sueño (Sleep) | Solo `Emojis\Outline Sleeping face 256.png` y `Sleepy face`. No hay icono de "Zzz"/luna en la búsqueda. |
| Carro (cart) | `Golden Shopping Cart`/`Red Shopping Cart 1st Outline 256px.png`, `GemCart_Glossy.png`. Es un carrito de compras, no un carro con jaula. |
| Tienda | `Menu and Controls\Basket_*_Sim.png` (6 colores), `Golden Shopping Bag`/`Red Shopping Bag 1st Outline`, `Robux_Bold.png`, `Golden Robux`/`Green Robux 1st Outline` |
| Ajustes | `Settings 1 1st Outline 256px.png`, `Gear_Flat_Regular/Outline.png` |
| Rareza | `Ranks\` (CC0): 9 gemas y metales en 3 formas (diamond, hexagon, shield: amethyst, bronze, gold, master, onyx, platinum, ruby, sapphire, silver, wood) con 363 PNG; también estrellas (`Blue Star 1st Outline`) |
| Mando y teclado | `Keyboard Keys\` (CC0, 1216 PNG, 608 SVG); en C solo los `_4x`. Faltan glifos de mando. |
| Rebirth, índice, trofeo, candado | `Rebirth_Glossy.png`, `Rebirth_Bold.png`, `Book_Glossy.png`, `Golden Trophy`, `Lock 1st Outline`, `Heart 1st Outline` |

Subida a Roblox: orientativamente 25-40 PNG para esta lista (HUD, 3 botones, 6 paneles, 8 rarezas), no el pack entero. Aviso de licencia: de esa lista, solo `Ranks` y `Keyboard Keys` son CC0; el resto no tiene licencia demostrable. La estimación es mía, no medida.

## Recomendación

**Adoptar: ninguno como dependencia. Usar B (Stud UI Clean) como base de tokens y referencia de componentes, y no instalar A ni C.** Si hubiera que elegir un solo kit para instalar, sería B.

Motivos:
- B tiene licencia MIT explícita y es el único con proyecto Rojo (`default.project.json`) y módulos que pueden construir la UI en runtime desde el repo.
- B cubre más de nuestras pantallas por diseño (HUD, upgrades, rebirth, colección con rareza, tienda Robux) y su sistema de tokens de rareza de 8 niveles encaja con "rarity + mutation".
- A es más rico en efectos (halos por rareza, 3D tilt, DoF) pero no tiene licencia, tiene 0 archivos strict y un plano 3D por frame que choca con "mobile first". C depende del flujo MCP por instancias y tampoco tiene licencia.

Ninguno llega al estándar sin trabajo: 0-1 archivos strict, ningún gamepad real, ninguno separa reglas de UI. Por eso la recomendación honesta es **"usarlos solo como referencia visual, con B como cantera de tokens y primitivas"**: portar a nuestras primitivas de react-lua (tipadas, <400 líneas, limpieza de conexiones) los patrones de B (botón stud, ventana, slot, barra, pill) en vez de instalar el kit. Subiremos nuestros propios assets: no confiar en `rbxassetid` ajenos.

Segundo lugar: A, solo si su autor confirma una licencia, y únicamente como referencia de `rarityFx` y de la cascada de aparición.

Condiciones antes de instalar B (si se decide): subir copias propias de las texturas necesarias (studs, sunburst, paneles) y de los iconos usados; no usar `CheckUIIcons` como dependencia de producción; revisar que los ids no estén moderados.

Pack D: úsese `Ranks` (rarezas) y `Keyboard Keys` (teclas) sin reparo, ambos CC0. Para monedas, escudos y tienda, es preferible generar o dibujar iconos propios, dado que no hay licencia verificable.

## Lo que no pude revisar

- No abrí cada PNG/JPG de D (≈3,150): el análisis de iconos es por nombres de archivo y por muestras. Solo vi 3 capturas de A, B y C, no todas.
- No leí línea por línea todo el Luau de A, B y C. Leí por búsquedas de patrones y por muestreo de `StudMotion.luau`, `ScreenMotion.luau`, los clientes de A y `FolkStudUI.lua` (final). `StudUI.luau` (896 líneas), `FolkStudUI.lua` (857) y `CheckUIIcons.luau` (2395) no los leí enteros. La ausencia de puertas traseras se basa en grep, no en lectura completa.
- No leí enteros `style-spec.md` de C, `design-tokens.md`, `components.md`, `layouts-and-archetypes.md`, `motion-and-sound.md` ni `icon-catalog.md` de B: se buscaron patrones de riesgo. Tampoco leí `README.md` de B completo (300 líneas).
- No probé nada en Studio (sin ejecución), así que rendimiento, estabilidad en móvil y gamepad real son inferencias del código.
- Los `.webp` de C no los vi todos (solo `index.webp`).
- No audité `K\_audit\vault-v2`, `LihFolk-Stud-Voxel-Pack-Full`, `LIH.FOLK.VAULT.V2.FULL`, `treadmill skill + asset pack`, `folk map generation` ni los `.zip`/`.skill` (se asumen duplicados de las carpetas auditadas). No comprobé que los `.zip`/`.skill` coincidan con las carpetas.
- No consulté ninguna fuente externa (sin red): el origen y la licencia de las carpetas sin licencia de D no están verificados.
