# 001 · Plan detallado del sprint 7: acabado y lanzamiento

> **Para agentes:** sub-skill obligatoria: `superpowers:subagent-driven-development` (recomendada)
> o `superpowers:executing-plans`. Los pasos usan casillas (`- [ ]`). Las tareas están en
> [tasks.json](tasks.json) (autoritativo) y [tasks.md](tasks.md); las fichas del sprint están en
> [plan.md](plan.md#sprint-7--acabado-y-lanzamiento) y este archivo las detalla y manda sobre ellas
> en archivos, dependencias y criterios.

**Objetivo:** dejar el juego entero y listo para publicar: colección con premio, bestias de tres
tamaños que se cogen con los brazos y pasean despiertas por el corral, ajustes, sonido, efectos,
teclado y mando, balance final, servidor repasado, cada pantalla mirada en tres tamaños y E01 a E18
con su evidencia. Publicar es del usuario y queda fuera.

**Arquitectura:** cinco reglas puras nuevas (`CollectionRules`, `SizeRules`, `EffectsRules`,
`PenWalkRules`, `HoldRules`). Dos servicios pequeños: `Collection`, dueño de `collection` y
`collectionClaimed`, y `Settings`, dueño de `settings`. En el cliente, `CollectionControls` y
`SettingsControls`; este último no lo lee nadie: él llama a `setDetail` y `setGroups` de quien dibuja y
suena, así las demás tareas no lo esperan. El perfil sube a la versión 6 en una sola migración.

**Stack:** el de los sprints anteriores (Luau estricto, Rojo, `jest-roblox` en Studio oculto,
luau-lsp, Selene, StyLua, Lune, Wally, ProfileStore, Trove, Signal, piezas propias de interfaz). La
norma es [docs/guia-de-ingenieria.md](../../docs/guia-de-ingenieria.md).

**Spec:** [spec.md](spec.md), «Colección», «Interfaz», «Invariantes», «El final» y E01 a E18;
[decisions.md](decisions.md): D28, D40, D51, D53, D57, D61, D63 a D68, D77, D78, D83, D84, D88 y D95 a
D107, que escribió esta tarea; y de la [spec 002](../002-generador-de-criaturas/decisions.md) sus D16,
D29, D39, D59, D98, D99 y D122. **Los números de las dos specs se repiten: aquí «D98» a secas es la de
la 001, y la de la otra se cita como «D98 de la 002».**

## Restricciones globales

Valen las de [plan.md](plan.md#restricciones-globales) y las de los sprints 2 a 6. Además:

- **No se publica, sube, compra ni crea nada en Roblox.** Lo que haría falta subir se lista.
- **El servidor decide** colección, premios, tamaños y peso. El cliente pide `{ biome }` y nada más.
- **El azar sale de jugar** (invariante 7): ninguna compra toca tamaños ni mutaciones.
- **Las monedas cambian solo en `Wallet.change`**, también el premio (motivo `collection`).
- **Ninguna animación, sonido ni efecto cambia el juego.** Con `Beast effects` en `Low` se ve menos,
  no se sabe menos: el peso, el sueño y el tamaño se siguen leyendo.
- **Ninguna rama con R001-T087 se publica en staging antes del paso 1 del ensayo D97.**
- Solo horizontal (D51). Texto del jugador corto, en inglés de EE. UU. y dentro de `Config/Copy/`.
- Todo control táctil mide 44 px reales o más en 667 × 375. Nada plano: textura, profundidad, estados
  hover, pulsado y foco, animación y efecto, con las piezas de `UI/Primitives` y `UI/Motion`.
- Ningún número suelto fuera de `Config`, `Theme` o un tema propio (`ThemeCollection`, …).
- Límites de `tools/arch`: archivo 400 líneas (aviso a 300), función y `describe` 50, 4 parámetros.

## Contexto que deja el sprint 6

Escrito en `aadbdd9`, con el sprint 5 acabándose y el 6 sin empezar. **Cada tarea vuelve a medir y a
leer sus archivos antes de tocarlos;** si un nombre de [plan-s6.md](plan-s6.md) cambió, manda el código.

1. **Archivos al borde** (`wc -l` de hoy): `BeastView/CreatureDrawings.luau` 366, `Trip/init.luau` 324,
   `Config/Validate.luau` 300, `BeastView/init.luau` 300, `ValidateWorld.luau` 298, `Carry/init.luau` y
   `PenView/init.luau` 293, `Trip/Meters.luau` 290, `ProfileRules.luau` 282, `Pen/init.luau` 276,
   `Effects.luau` 251, `BeastLook.luau` 249. Cada ficha dice qué sale de ellos.
2. **El perfil llega en versión 5.** `ProfileRules.MIGRATIONS[n]` pone un campo solo si falta;
   `RebirthRules.apply` conserva los campos que no conoce, y por eso renacer no toca la colección.
3. **Una entrega** la anuncia `Trip.BeastDelivered(session, beastId)`, también la de una bestia vendida
   en la puerta (`Delivery.sellArriving`). El registro sigue en `Beasts.get(beastId)` durante
   `RecordKeepSeconds`: ahí están su especie, mutación y tamaño.
4. **Quien dibuja una bestia** la pide a `BeastView.buildDrawing(name, species?, mutation?)`: `Carry/Follow`
   y `PenView`. Hoy la devuelve quieta y dormida. `Follow` la pone a 3 studs del pecho
   (`BeastLook.CarryOffset`), sin brazos: por eso flota. `PenShow` coloca una pieza invisible por bestia
   en `WorldLayout.penSpots` (rejilla de 6 × 5 en un corral de 26 × 18 studs).
5. **El `Zzz`** vive en `BeastBlocks`, `BeastView/init` y `BeastLook.Zzz*`; `Effects.buildBeacon` usa tres
   de esos valores. Las criaturas de malla ya respiran y hacen la burbuja; las de bloques, no.
6. **`Net`:** `NetRouter.dispatch` comprueba, en orden, forma (`bad_request`), sesión (`not_ready`), ritmo
   (`rate_limited`), `opId` repetido y manejador. No hay `CollectCoins`. `tests/security/` está vacía.
7. **La interfaz se prueba con tamaños de verdad:** en las pruebas `AbsoluteSize` funciona bajo
   `tests/client/UI/Stage.luau`. `HudLayout.isCompact` decide la disposición de teléfono (capa por debajo
   de 560 px). `Glyph` dibuja iconos sin imagen subida.

### Lo que dice Roblox hoy (documentación leída el 2026-12-22)

- **Entrada:** `UserInputService.PreferredInput` (`KeyboardAndMouse`, `Gamepad`, `Touch`) y su señal de
  cambio dicen qué dibujar; no `TouchEnabled` ni `LastInputType`. `GetStringForKeyCode` y
  `GetImageForKeyCode` dan el nombre y el dibujo de una tecla o botón. `InputActionLabel` está en beta: no
  se usa. `ContextActionService` se retira.
- **Input Action System:** un `InputContext` con `Sink` consume, a su `Priority`, solo las teclas que él
  mismo tiene atadas; el resto pasa.
- **Navegación por la interfaz:** la da el motor con `GuiService.SelectedObject`: cruceta, palanca o
  flechas mueven; `Enter`, `ButtonA` o `ButtonR2` pulsan; `ButtonSelect` o `\` la enciende. No se puede
  reasignar. `ButtonB` para volver es convención, no viene hecho. `GuiService:Select(parent)` enfoca.
- **`IKControl`:** hijo de un `Humanoid` con `Animator`; `ChainRoot`, `EndEffector`, `Target`, `Weight`,
  `SmoothTime`. La página no dice si funciona con las uniones nuevas de avatar (`AnimationConstraint`)
  ni en R6: se comprueba en Studio (R001-T113). Editar `Motor6D.C0/C1` está desaconsejado.
- **Audio:** `AudioPlayer` → `AudioFader` (`Volume`) → `AudioDeviceOutput`, unidos con `Wire`.
- **Calidad:** un `LocalScript` puede leer `UserGameSettings.SavedQualityLevel`; el nivel automático en
  curso, no.

## Precondiciones y riesgos

| # | Lo que hace falta | Quién | Qué bloquea |
|---|---|---|---|
| 1 | Sprint 6 integrado (R001-T084) | Equipo | R001-T087 y lo que depende de ella. **No** R001-T114, T113 ni T118 |
| 2 | Teléfono de referencia | Usuario | E11 y la mitad de R001-T090 |
| 3 | Dos o más personas | Usuario | E05, E06 y E07 jugados; quedan con sus pruebas |
| 4 | Ensayos D64, D74, D79, D92 y D97 en staging | Una persona | Toda publicación |
| 5 | Sesión de Windows desbloqueada | — | Capturas y medidas: con la pantalla bloqueada Studio no pinta |

Riesgos:

- **Los brazos dependen del avatar.** R001-T113 empieza con una comprobación en Studio y tiene dos
  salidas más baratas ya decididas (D100).
- **Pasear multiplica lo que se mueve:** hasta 30 bestias por corral. R001-T112 fija quién se mueve y a
  qué ritmo, y R001-T090 lo mide.
- **Un tamaño tira un número al azar más.** Va en su propio generador, o cambiarían todas las semillas de
  las pruebas y del balance (D96).
- **Si falta tiempo** sale, en este orden: R001-T118, la colección (`coleccion`, D28), R001-T117 y el
  paseo de los corrales ajenos. Nunca R001-T093, la migración ni el repaso de pantallas.

## Conflictos

| # | Ficha | Conflicto | Resolución |
|---|---|---|---|
| C1 | R001-T087, T088 | Fixtures en JSON, `Services/Persistence.luau` en los archivos | Los fixtures son Luau (`ProfileV5.luau`, `ProfileV6.luau`). `Persistence` no cambia |
| C2 | R001-T088 | «Las bestias que ya están en el corral cuentan» | Lo hace la migración 5 → 6 (R001-T087), una sola vez |
| C3 | R001-T089 | «Ningún paquete compra más que el siguiente renacimiento» contra D88 (2 h de producción, mínimo 40.000) | Se añade un tope por renacimiento a `packCoins` (D105): al 2.º renacimiento 2 h de corral pasan del millón y cuesta 150.000 |
| C4 | R001-T090 | Pide el teléfono de referencia | De noche se mide en Studio con un tope más duro (D104); el teléfono queda pendiente y dicho |
| C5 | R001-T091 | Sonido y efectos en una tarea; crea `Config/Sounds.luau` | Se parte: R001-T091 (sonido) y R001-T117 (efectos y luz). Los ids siguen en `UI/Assets.luau` |
| C6 | R001-T092 | «Cada botón muestra la tecla» solo de tres acciones | Más volver, menú y paneles (D103), y todos los botones con acción de juego |
| C7 | R001-T095 | «Todos los textos salen de una sola tabla» | `Config/Copy/` (la guía ya pide los textos en `Config`), partida en `Hud`, `Panels` y `Refusals` para que dos tareas no la escriban a la vez |
| C8 | R001-T095 | Una tarea para todas las pantallas | Se parte: paneles (R001-T095) y HUD, avisos y mundo (R001-T116) |
| C9 | R002-T022 y R002-T026 | La parte de cliente de los tamaños y `playDrawing` son de la spec 002, y esperan a criaturas sin aprobar | Se hacen aquí (R001-T114, T113, T112) con los nombres de D98 y D99 de la 002. A la 002 le quedan la vista previa y el ensayo P3 (D96) |
| C10 | `tasks.json` | R001-T096 y T098 con dueño «equipo» | Pasan a dueño «usuario»: son la página pública y publicar |

## Decisiones de este plan

Todas provisionales, tomadas de noche sin el usuario. Texto completo en [decisions.md](decisions.md).

| Decisión | Regla en una línea | La implementa |
|---|---|---|
| D95 | Se anota cada especie y mutación **entregada**; cuatro especies de un bioma pagan una vez 5.000, 40.000 o 400.000 | T087, T088, T094 |
| D96 | `Small` 15 %, `Large` 10 %; peso × 0,8 y × 1,25; monedas × 0,8 y × 1,5; normal sin marcar | T087, T111, T114 |
| D97 | Perfil versión 6: `collection`, `collectionClaimed`, `settings` y `size` en cada bestia | T087, T088 |
| D98 | Ajustes `Sound`, `Music` y `Beast effects` (`Auto`, `High`, `Low`), guardados; `Auto` baja una vez y no sube | T087, T110 |
| D99 | Las bestias del corral están despiertas y pasean, igual en todos los clientes, sin tráfico de red | T112 |
| D100 | La bestia va de lado contra el pecho, sobre los antebrazos, con `IKControl`; dos reservas sin subir nada | T113 |
| D101 | Sin `Zzz`: las de bloques también hacen la burbuja; la baliza es contorno y no relleno | T114 |
| D102 | Dos grupos de volumen; solo audio de Roblox o ya usado; sin id, silencio | T091 |
| D103 | `X`/`ButtonB` vuelve, `DPadUp` entra al menú, `1` a `7` abren paneles; la pista sigue al dispositivo | T092 |
| D104 | Studio en PC con un quinto del presupuesto del teléfono; E11 no se da por pasado | T090 |
| D105 | El paquete de monedas no pasa de 10 %, 40 % y 100 % del siguiente renacimiento | T089 |
| D106 | 3 tamaños × cada pantalla × cada estado, con doce criterios y una prueba de solapes | T087, T095, T116 |
| D107 | Reparto del sprint, nueve tareas nuevas y lo que espera al usuario | — |

## Preguntas abiertas para el usuario

Ninguna bloquea. Se sigue con la respuesta de la columna central.

| # | Pregunta | De noche se hace |
|---|---|---|
| 1 | ¿El tamaño cuenta en la colección? | No: 3 tamaños × 4 formas × 15 especies es demasiado |
| 2 | ¿La grande se llama `Big` y la pequeña `Tiny`? | Sí: `Big Snorehorn`, `Tiny Snorehorn` |
| 3 | ¿Bajan los paquetes de monedas con el tope de D105? | Sí. Afecta a los precios de D88, que aún no aprobó |
| 4 | ¿Las teclas `1` a `7` y `X`? | Sí; son una tabla en `Config/Input` |

## Foco de revisión

Los cinco fallos que más daño harían a un jugador. Cada uno tiene su prueba.

1. **El corral de un jugador antiguo no carga, o la colección le sale vacía.** Perfil 5 con 30 bestias, con
   especies repetidas, sin tamaños, y uno con una especie anotada que ya no existe. Pruebas en R001-T087
   (`ProfileRulesV6.spec`).
2. **Vende la bestia que no quería:** dos `Snorehorn`, una grande y una normal, y el índice se movió. Prueba
   en R001-T111 (`PenSizes.spec`).
3. **Con mando se queda encerrado:** el servidor le abre `Your pen is full!` mientras camina, o cierra un
   panel y el foco sigue en él y no puede saltar. Pruebas en R001-T092 (`PanelNavigation.spec`).
4. **Cobra el premio dos veces, o lo pierde al renacer o al salir.** Pruebas en R001-T088
   (`Collection.spec`).
5. **Silenció la música y suena al volver a entrar, o `Auto` le quita los efectos por el tirón de la
   carga.** Pruebas en R001-T110 (`SettingsControls.spec`, `EffectsRules.spec`).

## Valores de partida del sprint 7

«Spec» sale de la spec; «partida» es del constructor y puede cambiar.

### Tamaños (`Config.Sizes`, D96)

| Tamaño | `Chance` | `Weight` | `Coins` | Dibujo (`CreatureView.Sizes`) | Nombre |
|---|---|---|---|---|---|
| normal (sin atributo) | 0,75 | × 1 | × 1 | × 1 | `Snorehorn` |
| `Small` | 0,15 | × 0,8 | × 0,8 | × 0,8 | `Tiny Snorehorn` |
| `Large` | 0,10 | × 1,25 | × 1,5 | × 1,25 | `Big Snorehorn` |

El dibujo y las frases «la grande pesa y paga más» son del usuario; el resto, partida. La media de
monedas sube un 2 %. **E02 se mantiene:** una `Common` grande llega dormida con `Speed` 0 desde el centro
de su banda a las parcelas 1 y 4 (modelo de `MovementRules` pasado a Python). `Speed` con el que cada
una pasa a `reach` desde la parcela 4:

| Especie | `Small` | normal | `Large` |
|---|---|---|---|
| `meadow_rare` | 45 | 120 | 215 |
| `meadow_epic` | 915 | 1.125 | 1.385 |
| `swamp_epic` | 9.750 | 11.400 | 13.500 |
| `canyon_epic` | 37.350 | 45.550 | 55.800 |

### Colección (`Config.Collection`, D95)

| Bioma | `Rewards` | Por qué |
|---|---|---|
| `Meadow` | 5.000 | Un cuarto del 1.er renacimiento (20.000) |
| `Swamp` | 40.000 | Algo más de un cuarto del 2.º (150.000), que es cuando se completa |
| `Canyon` | 400.000 | Algo más de un cuarto del 4.º (1.500.000) |

### Efectos (`Config.Effects`, D98)

| Valor | Número | Qué es |
|---|---|---|
| `LowQualityMax` | 3 | Un nivel guardado de 1 a 3 empieza en `Low`; 0 (automático) empieza en `High` |
| `WarmupSeconds` | 15 | No se mide mientras carga |
| `SlowFrameSeconds` | 1/28 | Fotograma medio a partir del cual va lento |
| `SlowSeconds` | 5 | Segundos seguidos lentos para bajar |
| `HitchSeconds` | 0,5 | Un fotograma más largo no cuenta: es un tirón o la app en segundo plano |

| Quién | `High` | `Low` |
|---|---|---|
| Criaturas (`CreatureView`) | 60 studs, 40 animadas | `Low = { SwitchStuds = 30, MaxAnimated = 12 }` |
| Corrales | Pasean todos los que se ven | Pasea el propio; los ajenos, quietas en su sitio |
| Efectos | Todos | Sin confeti ni destellos; rabietas a un tercio de partículas |
| Interfaz, marcas, burbuja de sueño | Igual | Igual |

### Corral (`Config.PenWalk`, D99)

`WalkStuds` 2,5 por segundo; `LegSeconds` 14 (camina y luego se queda); `Margin` 3 studs a la valla;
`NearStuds` 60 (más cerca, cada fotograma; más lejos, cada `BeastLook.ViewCheckSeconds`). El tramo más
largo, 23,3 studs, dura 9,4 s y cabe en `LegSeconds`.

### Brazos (`BeastLook.Hold`, D100)

`BodyDepth` 0,5, `Overlap` 0,3, `Forearm` −0,2 (altura del vientre sobre el centro del personaje),
`HandSpread` 1,1, `HandDepth` 1,4, `SmoothTime` 0,1.

### Red (R001-T087)

| Acción | Argumentos | `rate` | `mutating` | Rechazos, en orden |
|---|---|---|---|---|
| `ClaimCollectionReward` | `biome` (enum de `Biome.Names`) | 3, 3 | sí | `not_ready`, `incomplete`, `already_claimed` |
| `SetSettings` | `sound` bool, `music` bool, `effects` (enum de `EffectsChoices`) | 5, 5 | sí | `not_ready` |
| `SellBeast`, `ResolveFullPen` | ganan `size` opcional (enum de `Beast.Sizes`) | igual | igual | igual |

| Código | Texto (toast `bad`) |
|---|---|
| `incomplete` | `Catch all four species first!` |
| `already_claimed` | `You already got this reward.` |

| Clave de estado | Valor | La escribe |
|---|---|---|
| `collection` | `Types/Collection.CollectionView` | `Collection` |
| `settings` | `Types/Settings.Settings` | `Settings` |

### Teclas (`Config.Input`, R001-T092, D103)

| Acción | Teclado | Mando | Qué hace |
|---|---|---|---|
| `Capture`, `Sprint`, `Calm` | `E`, `LeftShift`, `Q` | `ButtonX`, `ButtonL2`, `ButtonY` | Como hoy; las crea el servidor (D61) |
| `Back` | `X` | `ButtonB` | Cierra el panel abierto. Solo existe con un panel abierto |
| `Menu` | — | `DPadUp` | Enfoca el primer botón de `PanelButtons`. Solo sin panel abierto |
| Paneles | `1` a `7` | — | `Pen`, `Upgrades`, `Rebirth`, `Biomes`, `Shop`, `Index`, `Settings`; la misma tecla cierra |

`DPadUp` coincide con un atajo de `DevTools`: solo junto a su pedestal, que toma la tecla antes.

### Interfaz

| Pieza | Lugar y tamaño (px de la pantalla de referencia, 1050 × 620) |
|---|---|
| Botón `Index` | Uno más de `PanelButtons`, después del de tienda; en teléfono, una ficha de 80 × 72 |
| `SettingsButton` | 56 × 56, solo icono (`Settings` de `Glyph`), a la derecha de la primera fila de `PanelButtons`, a `Panels.Gap` |
| `CollectionPanel` | `PanelWindow` de siempre (640 × 470). Pestañas `Meadow`, `Swamp`, `Canyon`, `Legendary`; 4 tarjetas de 140 × 170 en una fila; barra de progreso y botón de premio debajo |
| `SettingsPanel` | `PanelWindow` de siempre. Tres filas de 72: `Sound` y `Music` con interruptor de 96 × 52; `Beast effects` con tres botones de 110 × 52 |
| `KeyHint` | Insignia de 28 × 28 en la esquina superior izquierda del botón; nunca en táctil |

## Perfil versión 6 y su migración

| Campo | Tipo | Plantilla | Validez | Dueño |
|---|---|---|---|---|
| `collection` | `{ [especie]: { [Form]: true } }` | `{}` | Tabla de tablas de `true` con textos por clave. Una especie desconocida **no** es un problema: se ignora y se conserva | `Collection` |
| `collectionClaimed` | `{ [bioma]: true }` | `{}` | Igual | `Collection` |
| `settings` | `Settings` | `{ sound = true, music = true, effects = "Auto" }` | Un valor imposible vuelve al de la plantilla; nunca impide entrar | `Settings` |
| `beasts[i].size` | `Beast.Size?` | — | `nil`, `Small` o `Large` | `Pen` |

- **Migración 5 → 6:** pone cada campo solo si falta; `collection` sale de `beasts` con
  `CollectionRules.fromBeasts`. `collectionClaimed` empieza vacía: quien ya tenga las cuatro cobra.
- **Fixtures:** `ProfileV5.luau` (existe) y `ProfileV6.luau` (nuevo).
- **Ensayo D97,** encadenado con D92, D79, D74 y D64: `trials/D97-migracion-perfil-v6.md`, copiando el de
  D92. **Vuelta atrás:** un servidor con la versión 5 rechaza un perfil 6 y expulsa sin escribir.

## Defectos aplazados: dónde cae cada uno

**Se arreglan antes de publicar:**

| Aplazado | Va a |
|---|---|
| Limpieza de sesión que se corta si una lanza (sprint 1); `Upgrades.restore` y seis nombres (T050); `SaveGapSeconds > 0`, `savePending` sin `pcall` (T104); aviso de `Sprint` cada 0,2 s y reaparición sin `Died` (T028); `entriesOf` clona para contar y tablero sin refresco (T037); montar muerto y `WalkSpeed` 0 heredado (T048, T052); mensaje de una `Legendary` que se va a media captura (T067) | R001-T115 |
| Endurecer `Net` y su prueba (sprint 1); `tests/security/` vacía | R001-T093 |
| `Config/Input` con campos sueltos y sin aviso si el contexto no llega (T099); `Sprint` que se queda puesto (T031) | R001-T092 |
| Zzz sin uso en cada dibujo, `Highlight` que tiñe el cuerpo (noche) | R001-T114 |
| `Highlight` sin `Adornee` 0,25 s, cámara desplazada con dos `Humanoid` (T032), iluminación sin fijar (sprint 1) | R001-T117 |
| Pila de ~2 M sobre la placa, monedas que parpadean entre sí, recrear dibujos al vender (T041) | R001-T112 |
| Cinta quieta 0,25 s, piezas puestas una a una, corral escrito dos veces al renacer (T054) | R001-T090 |
| Marcas de peso repintadas sin cambios (T031); `CoinsCounter` conectado al fotograma sin contar (T042) | R001-T116 |
| Dobles pulsaciones, confirmación que sobrevive a cerrar, estados inválidos sin prueba (T042, T055) | R001-T095 |
| Sonidos de compra, rescate y `Legendary` | R001-T091 |
| `tools/publish` acepta `LoadStringEnabled`; producción con ids a 0 (C4 de plan-s6); `jest.config` y plantillas fuera de la puerta; tamaño de función en specs y `State`; prueba de cableado de `DevTools` | R001-T118 |

**Se quedan para después, con motivo:**

| Aplazado | Motivo |
|---|---|
| Índice por encima de 30 no vendible (T037) | Solo con perfiles de `DevTools`; vendiendo uno de los 30 el resto baja |
| Lento 0,2 s al reaparecer del barro y saltar un charco (T105) | Nadie lo nota; no cambia una regla |
| Barras con dos causas (T027), vigía y `Hazards` (T030, T101) | Vistos una vez y no reproducidos; el registro del servidor los dirá |
| Primera publicación desde GitHub Actions, cadena de suministro de la CI, tipos con checksum | Piden secretos o publicar: lista del usuario o tras el lanzamiento |
| Reglas de `entry-points` y resolución de `require` fiel al motor en `tools/arch` | Ninguna infracción conocida |
| Respetar `ReducedMotionEnabled` | Fuera de la spec; buena primera mejora tras lanzar |
| Ojos de criaturas que se queman a amarillo | Es color de la ficha: spec 002 |

## Líneas y dependencias

| Línea | Tareas, en orden |
|---|---|
| A | R001-T087, R001-T088 (`coleccion`), R001-T111, R001-T115, R001-T089, R001-T093 |
| B | R001-T114, R001-T113, R001-T112, R001-T117, R001-T091, R001-T090, R001-T118 |
| C | R001-T094 (`coleccion`), R001-T110, R001-T092, R001-T116, R001-T095, R001-T097 |
| Usuario | R001-T086, R001-T096, R001-T098 (no bloquean a ninguna otra) |

| Tarea | Depende de | Cambio frente a plan.md |
|---|---|---|
| R001-T114 | T066, T067 | Nueva. Puede empezar **ya**, antes del sprint 6 |
| R001-T113 | T114 | Nueva. Igual |
| R001-T118 | T085 | Nueva. En cualquier momento |
| R001-T087 | T084, T085 | Añade T084: comparte `App`, `Main`, contextos y arnés con el sprint 6 |
| R001-T088 | T087 | — |
| R001-T094 | T087 | — |
| R001-T091 | T087 | Antes T090: se mide con todo puesto |
| R001-T092 | T087 | Antes T091 |
| R001-T111 | T087, T114 | Nueva |
| R001-T112 | T087, T114 | Nueva |
| R001-T117 | T087, T114 | Nueva, sale de T091 |
| R001-T110 | T087, T114 | Nueva |
| R001-T115 | T111 | Nueva, sale de T093; comparte `Pen` y `Trip` con T111 |
| R001-T089 | T088, T111 | Antes T087 |
| R001-T093 | T088, T110, T115 | Antes T092 |
| R001-T090 | T091, T111, T112, T113, T117 | Antes T087 |
| R001-T116 | T092, T110, T111 | Nueva, sale de T095 |
| R001-T095 | T089, T092, T094, T110, T111 | Antes T087 |
| R001-T097 | T089, T090, T093, T095, T113, T116 | Añade T089, T090, T113 y T116 |

**Oleadas** (lo que puede ir a la vez): **0** T114, T118 → T113 · **1** T087 · **2** T088, T094, T091, T092,
T111, T112, T117, T110 · **3** T115, T089, T116, T090 · **4** T093, T095 · **5** T097.

**Dueño de cada archivo tras R001-T087.** Ninguna pareja que pueda correr a la vez comparte uno.

- **T114:** `Controllers/BeastView/`, `Config/{BeastLook,CreatureView}.luau`, y una llamada en
  `Carry/Follow`, `PenView`, `Effects` y `Types/ClientContext`. Si T073 está abierta, T114 se integra
  antes o espera a su entrega 3.
- **T113:** `Controllers/Carry/`, `Rules/HoldRules.luau`. · **T112:** `Controllers/PenView/`,
  `Rules/PenWalkRules.luau`, `Config/PenWalk.luau`. · **T117:** `Controllers/Effects/`,
  `Config/EffectLooks.luau`, `default.project.json`.
- **T091:** `Controllers/Audio.luau`, `Config/Sounds.luau`, los sonidos de `UI/Assets.luau`,
  `assets/audio/`.
- **T088:** `Rules/CollectionRules.luau`, `Services/Collection.luau`. · **T094:**
  `Controllers/CollectionControls.luau`, `UI/Panels/Collection*.luau`, `UI/ThemeCollection.luau`.
- **T110:** `Services/Settings.luau`, `Controllers/SettingsControls.luau`, `Rules/EffectsRules.luau`,
  `Config/Effects.luau`, `UI/Panels/SettingsPanel.luau`, `UI/Hud/SettingsButton.luau`,
  `UI/ThemeSettings.luau`.
- **T092:** `Controllers/{Input,PanelControls}.luau`, `Config/Input.luau`, `Infra/GameActions.luau`,
  `UI/Primitives/{KeyHint,Window}.luau`, `UI/Motion/`, y los botones con acción de `UI/Hud/`.
- **T111:** `Rules/{SizeRules,SpawnRules,EconomyRules}.luau`, `Services/{Beasts,Trip,Pen}/`,
  `World/PenShow.luau`, `Controllers/EconomyControls/`, `UI/World/WeightIndicator.luau`,
  `UI/Panels/{PanelWindow,PenPanel,FullPenPrompt}.luau`.
- **T115** (tras T111): `Services/{PlayerSession,Upgrades,DevTools*}`, `Services/{Beasts,Trip,Pen,
  Treadmill,Persistence}/`, `Config/ValidateProgress.luau`.
- **T089:** los números de `Config/`, `Rules/ShopRules.luau`, `Services/Shop/Grants.luau`,
  `UI/Panels/ShopRows.luau`, `tests/balance/`, `docs/{balance,precios}.md`.
- **T093:** `tests/security/`, `Services/NetRouter.luau`, `Infra/Net/`. · **T118:** `tools/`,
  `jest.config`. · **T116** (tras T110): `UI/Hud/`, `UI/World/`, `Config/Copy/{Hud,Refusals}.luau`. · **T095:** `UI/Panels/`,
  `Config/Copy/Panels.luau`, los temas de los paneles.
- **T090** (al final de su línea): lo que la medida señale en `Controllers/` y `Services/World/`.

---

### R001-T085 · Plan detallado del sprint 7

- **Línea:** A · **Depende de:** R001-T084 (se adelanta, de noche)

- [x] **Paso 1:** leer el código, las specs y la documentación de Roblox; escribir este plan.
- [x] **Paso 2:** escribir D95 a D107 y corregir `tasks.json` y `tasks.md`.
- [x] **Paso 3:** autorrevisión de writing-plans.
- [x] **Paso 4: commit** `docs(001): plan detallado del sprint 7 (R001-T085)`.
- [ ] **Paso 5:** revisión con contexto limpio, y sus correcciones.
- [ ] **Paso 6:** subir el plan a Linear (hito `001·S7`): DESA-328 y siguientes, y nueve issues nuevas,
  R001-T110 a R001-T118. Anotar sus identificadores en `plan.md`.
- [ ] **Paso 7:** al cerrar R001-T084, comparar «Contexto» y las firmas con el código y corregir el plan.
- [ ] **Paso 8:** el equipo lee el plan. **Pendiente: solo pueden hacerlo ellos.**

---

### R001-T114 · Dibujo de las bestias: sin Zzz, con tamaño, con clip y con dos niveles de detalle

- **Línea:** B · **Depende de:** R001-T066, R001-T067 · **Recorte:** no
- **Conducta:** quien pide un dibujo dice también el tamaño y, si quiere, el clip. Ninguna bestia lleva
  letras encima: se sabe que duerme porque respira y hace una burbuja. Una bestia suelta que se puede
  coger se marca con un contorno que no le cambia el color.
- **Verificación:** `lune run tools/check` completo; en Studio, capturas de una de malla y una de bloques
  dormidas, y de una suelta con su baliza

**Archivos:**
- Crear: `BeastView/BlockSleeper.luau`, `BeastView/CreatureLevels.luau` (sale de `CreatureDrawings`: qué
  nivel se ve y cuáles se animan), `tests/client/Controllers/BeastView/{Sizes,BlockSleeper}.spec.luau`
- Modificar: `BeastView/{init,BeastBlocks,CreatureDrawings,CreatureTemplates,Queries}.luau`,
  `Config/{BeastLook,CreatureView}.luau`, `Types/{ClientContext,Creature}.luau`, `Controllers/Effects.luau`
  (solo la baliza), `Carry/Follow.luau` y `PenView/init.luau` (solo la llamada), sus specs y las que hablan de Zzz
  (`grep -rln "[Zz]zz" src tests`)

**Presupuesto de líneas:** `CreatureDrawings` baja de 366 a menos de 300; `BeastView/init`, a menos de 290.

**Interfaces.** Produce:

```luau
-- Types/Creature
export type Detail = "High" | "Low"
-- Types/ClientContext
export type DrawingSpec = {
	read name: string,
	read species: string?,
	read mutation: string?,
	-- The `Size` attribute as the server wrote it; unknown is drawn normal.
	read size: string?,
	-- The clip it plays from the start; without one it stays still and asleep.
	read clip: string?,
}
-- BeastViewController: these replace buildDrawing(name, species, mutation)
read buildDrawing: (spec: DrawingSpec) -> Model,          -- whoever asks owns it and destroys it
read playDrawing: (drawing: Model, clip: string) -> (),   -- nothing for blocks or a still drawing
read setDetail: (detail: Creature.Detail) -> (),
-- NearBeast gains
read size: string?,
-- Config/CreatureView gains
Sizes = { Small = 0.8, Large = 1.25 }, SizeAttribute = "Size",
Low = { SwitchStuds = 30, MaxAnimated = 12 },
Bubble = { Seconds = 3, Radius = 0.45 },   -- the bubble of a block beast
```

- `CreatureDrawings.build(name, species, animated, bodyHeight, mutation, scale)` es la firma de D98 de la
  002 y pasa de 4 parámetros: aquí es `CreatureDrawings.build(spec: DrawingSpec, bodyHeight: number?)`.
  `BeastBlocks.build(spec): Model`, un solo valor.
- La escala multiplica piezas, desplazamientos, cuerpo dormido, respiración y burbuja, y parte del centro
  del cuerpo: el servidor escala su cuerpo igual (R001-T111), así que los pies quedan en el suelo.
- `BeastLook` pierde los siete `Zzz*` y gana `BeaconFont`, `BeaconStroke` y `BeaconStrokeThickness` con sus
  valores. El `Highlight` de la baliza va con `FillTransparency = 1`; se borra `BeaconFill`.
- `BlockSleeper.step(seconds, camera)`: burbuja (`CreatureView.BubbleColor`) en el morro de cada bestia de
  bloques dormida y a menos de `SwitchStuds`; crece durante `Bubble.Seconds`, desaparece y vuelve.

- [ ] **Paso 1: pruebas que fallan.**
  - `Sizes.spec`: `it("draws a small beast at 0.8 and a large one at 1.25")` (alto de `GetExtentsSize` de
    `meadow_common` en malla y de `swamp_common` en bloques, `toBeCloseTo`); `it("draws an unknown size as
    normal")` (`"Huge"`); `it("keeps the feet of every size on the ground")` (borde inferior = pivote −
    medio cuerpo escalado); `it("breathes and blows its bubble at its own scale")`.
  - `BeastView.spec`: `it("puts no Zzz over a sleeping beast")` (ningún `BillboardGui` en `BeastViews`);
    `it("plays the clip it is asked for")` (`Idle` → `clipOf` es `Idle`); `it("stops animating a drawing
    that is destroyed")`; `it("animates only the 12 nearest in Low")` (20 criaturas a menos de 30 studs);
    `it("goes back to 40 in High")`.
  - `BlockSleeper.spec`: `it("blows a bubble over a sleeping block beast")`; `it("takes it away when the
    beast wakes up")`.
  - `Effects.spec`: `it("marks a catchable beast with an outline only")` (`FillTransparency` 1).
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "BeastView|BlockSleeper|Sizes|Effects"`.
  Expected: FAIL.
- [ ] **Paso 3: implementar;** `lune run tools/check`. Expected: `check: 6 steps passed`, y
  `grep -rn "[Zz]zz" src` sin resultados.
- [ ] **Paso 4:** en un Studio propio, las tres capturas, miradas una a una.
- [ ] **Paso 5: commit** `feat(001): dibujo de bestias con tamaño y sin Zzz (R001-T114)`.

---

### R001-T113 · Bestias cogidas con los brazos

- **Línea:** B · **Depende de:** R001-T114 · **Recorte:** no
- **Conducta:** quien lleva una bestia la abraza: va de lado contra el pecho, apoyada en los antebrazos, y
  las dos manos la tocan, con cualquier especie y tamaño y vista desde cualquier cliente. Dormida
  respira; inquieta se revuelve. En el carro, los brazos quedan libres.
- **Verificación:** `lune run tools/check` completo; en Studio, capturas de frente, de lado y por detrás con
  `meadow_common`, `meadow_epic` y una de bloques, en `Small` y `Large`, andando y saltando

**Archivos:** crear `Rules/HoldRules.luau`, `Carry/Arms.luau`, `tests/shared/Rules/HoldRules.spec.luau`,
`tests/client/Controllers/Carry/Arms.spec.luau`; modificar `Carry/Follow.luau`, `Config/BeastLook.luau`
(`Hold`; se borra `CarryOffset`), `tests/client/Controllers/Carry*.spec.luau`.

**Interfaces:**

```luau
-- Everything in the space of the carrier's HumanoidRootPart.
export type Hold = { read beast: CFrame, read left: Vector3, read right: Vector3 }
-- `extents` is the size of the drawing, long along Z. The beast lies across the chest (turned 90°).
HoldRules.pose(extents: Vector3): Hold
-- Arms: one per carrier. nil when the character has no arms to move; the beast is still held close.
Arms.take(character: Instance): Arms?
Arms.reach(arms: Arms, left: Vector3, right: Vector3): ()
Arms.release(arms: Arms): ()
```

- `beast`: girada 90° y centrada en `z = −(BodyDepth + extents.X / 2 − Overlap)`,
  `y = Forearm + extents.Y / 2`. Manos: `x = ±HandSpread`, `y = Forearm`, `z = −HandDepth`.
- **Los clips** siguen a D99 y D122 de la 002: `Sleep`, y `Stir` con `Mood` `Restless`; en el carro, `Awake`
  si la bestia está despierta. Las de bloques conservan la sacudida de hoy.
- **Tres maneras de mover los brazos (D100), en orden; vale la primera que pase:**
  1. dos `IKControl` (`EndEffector` la mano, `ChainRoot` el brazo) hacia dos `Attachment` del `HumanoidRootPart`;
  2. girar cada fotograma la `Transform` de los hombros, tras la animación (`Motor6D` o `AnimationConstraint`);
  3. sin brazos, con la bestia pegada al pecho.

- [ ] **Paso 1: comprobar en Studio (tope: una hora).** Con un avatar R15 y uno R6 del lugar de pruebas:
  ¿las dos manos quedan a menos de 0,6 studs del dibujo andando, saltando y con la bestia grande?
  Anotar en el informe cuál de las tres maneras pasa con cada uno.
- [ ] **Paso 2: pruebas que fallan.**
  - `HoldRules.spec`: `it("holds a normal beast against the chest")` (`extents` 3 × 2 × 4 → centro
    `(0, 0.8, −1.7)`); `it("moves a large one out and up")` (3,75 × 2,5 × 5 → `(0, 1.05, −2.075)`);
    `it("puts both hands under the belly")` (`(±1.1, −0.2, −1.4)`); `it("never puts a beast inside the
    chest")` (de 1 a 8 studs: cara trasera a menos de `Overlap` del cuerpo).
  - `Arms.spec`: `it("moves both hands while a beast is carried")`; `it("lets go when it is delivered")`;
    `it("frees the arms once the cart takes the beast")`; `it("holds the beast without a character that has
    arms")`; `it("takes the arms again after a respawn")`; `it("leaves nothing in a character that drops
    the beast")` (ningún `IKControl` ni `Attachment` propio).
  - `Carry.spec`: `it("plays Stir while the beast is restless")`; `it("asks for the drawing with its size")`.
- [ ] **Paso 3: correr** `jest-roblox --backend studio-cli --testPathPattern "HoldRules|Arms|Carry"`. Expected: FAIL.
- [ ] **Paso 4: implementar;** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5:** las capturas. Bueno es: las dos manos tocan la bestia, ninguna atraviesa el cuerpo, la
  cabeza del personaje se ve por detrás y el camino se ve por encima.
- [ ] **Paso 6: commit** `feat(001): bestias cogidas con los brazos (R001-T113)`.

---

### R001-T087 · Contratos del sprint 7: acciones, claves de estado, tipos y módulos

- **Línea:** A · **Depende de:** R001-T084, R001-T085 · **Recorte:** no
- **Conducta:** declara lo que comparten las tareas: tipos, `Config`, acciones, claves, perfil versión 6,
  esqueletos registrados y las herramientas de las pruebas de pantalla. Al terminar, el juego se
  comporta igual que antes.
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores, salvo los dos avisos
  esperados de acciones sin manejador
- **Entregas:** tres commits con su puerta y su revisión: (1) tipos, `Config`, acciones, claves y perfil;
  (2) servidor y arnés; (3) cliente, arnés y herramientas de pantalla.

**Archivos:**
- Crear, entrega 1: `Types/{Collection,Settings}.luau`, `Config/{Sizes,Collection,Effects}.luau`,
  `Config/ValidateFinish.luau`, `tests/fixtures/ProfileV6.luau`,
  `tests/shared/Config/ValidateFinish.spec.luau`, `tests/shared/Rules/ProfileRulesV6.spec.luau`,
  `Rules/CollectionRules.luau` (solo `formOf` y `fromBeasts`) con su `CollectionRules.spec.luau`: `tools/arch`
  pide una por regla
- Crear, entrega 2: `Services/{Collection,Settings}.luau`, `tests/server/Services/FinishContracts.spec.luau`
- Crear, entrega 3: `Controllers/{CollectionControls,SettingsControls}.luau`,
  `UI/Panels/{CollectionPanel,SettingsPanel}.luau`, `UI/Hud/SettingsButton.luau`,
  `UI/{ThemeCollection,ThemeSettings,Refusal}.luau`, `Config/Copy/{init,Hud,Panels,Refusals}.luau`,
  `tests/client/Device.luau`, `tests/client/ScreenStates/{init,Hud,Panels,Collection,Settings}.luau`,
  `tests/client/UI/Layouts.spec.luau`,
  `tests/client/Controllers/FinishContracts.spec.luau`
- Modificar: `Types/{Beast,Economy,Profile,Context,ClientContext}.luau`, `Infra/Net/Actions.luau`,
  `Infra/StateKeys.luau`, `Rules/{ProfileRules,AnalyticsMap}.luau`, `Config/ValidateProgress.luau`,
  los dos `Main`, `Controllers/{PenView/init,Effects,Audio}.luau` (un `set…` que solo guarda),
  `UI/App.luau`, `UI/Hud/PanelButtons.luau` (botón `Index` y sus textos a `Copy/Refusals`),
  `UI/Primitives/Glyph.luau` (figuras `Index` y `Settings`),
  `tests/server/{HarnessModules,ServerHarness}.luau`, `tests/client/ClientHarness.luau`, y las pruebas que
  cuentan módulos, pantallas o la versión 5 (`grep -rn "version = 5\|ProfileV5\|modules" tests`)

**Los dos `Main` quedan cableados enteros:** ninguna tarea posterior los toca.

**Interfaces.** Produce:

```luau
-- Types/Beast
export type Size = "Small" | "Large"            -- a normal beast has none
local Sizes: { Size } = { "Small", "Large" }
-- Record gains `size: Size?`; Economy.PenEntry and Profile.beasts[i] gain `read size: Beast.Size?`

-- Types/Collection
export type Form = "Normal" | Beast.Mutation
export type Obtained = { [string]: { [string]: boolean } }          -- species → Form → true
export type CollectionView = { read obtained: Obtained, read claimed: { [string]: boolean } }
export type ClaimState = "open" | "ready" | "claimed"
export type CollectionApi<S> = {
	read has: (session: S, speciesId: string) -> boolean,
	read isComplete: (session: S) -> boolean,
	-- A species or a mutation the player did not have.
	read Noted: Signal<S, string, Form>,
}
export type CollectionControlsApi = {
	read isLoaded: () -> boolean,
	read view: () -> CollectionView,
	read claim: (biome: string) -> (),
	read Changed: Signal<>,
	read Claimed: Signal<string, number>,       -- the biome and the coins it paid
	read Refused: Signal<string>,
}

-- Types/Settings
export type EffectsChoice = "Auto" | "High" | "Low"
export type Settings = { read sound: boolean, read music: boolean, read effects: EffectsChoice }
export type SettingsControlsApi = {
	read get: () -> Settings,
	read setSound: (on: boolean) -> (),
	read setMusic: (on: boolean) -> (),
	read setEffects: (choice: EffectsChoice) -> (),
	read detail: () -> Creature.Detail,         -- what Auto means now, or the choice
	read Changed: Signal<>,
}
local EffectsChoices: { EffectsChoice }
```

- `Creature.Detail` la declara R001-T114; si aún no está integrada, se declara aquí igual.
- `Economy.CoinReason` gana `"collection"`; `AnalyticsMap`: `Source`, `Gameplay`, `CollectionReward`.
- `PenView.setDetail(detail: Creature.Detail)`, `Effects.setDetail(detail)` y `Audio.setGroups(sound: boolean, music:
  boolean)`: rellenos que guardan lo que reciben.
- `ClientDeps` gana, opcionales: `savedQuality: (() -> number?)?` (nil para el nivel automático),
  `preferredInput: (() -> Enum.PreferredInput)?`, `onPreferredInput: ((listener: () -> ()) -> () -> ())?`
  (devuelve lo que deja de escuchar),
  `keyText: ((Enum.KeyCode) -> string)?`, `keyImage: ((Enum.KeyCode) -> string)?` y
  `select: ((GuiObject?) -> ())?`, `selected: (() -> GuiObject?)?` (`GuiService.SelectedObject`).
- `PanelName` gana `"Index"` y `"Settings"`. `Collection` y `Settings` arrancan tras `Vip`;
  `CollectionControls` y `SettingsControls`, tras `ShopControls` — `SettingsControls` pone los niveles en
  `start` y nadie lo llama a él. Pantallas: `SettingsButton` tras `PanelButtons`; los dos paneles tras
  `ShopPanel`.
- `ValidateFinish.all(): { string }`, llamada desde `ValidateProgress.all`: `Chance` de los tamaños mayor
  que 0 y con suma menor que 1; `Weight` y `Coins` mayores que 0, y los de `Large` por encima de 1; cada
  bioma de `Config.Biomes` tiene premio entero mayor que 0; crecen, y cada uno queda por debajo del precio
  del bioma siguiente; en `Effects`, `HitchSeconds > SlowFrameSeconds > 0`.
- `Copy.Refusals: { [string]: { [string]: string } }` por panel, más `UI/Refusal.text(group: string, code:
  string): string`: un código sin texto da `Something went wrong. Try again.`; `rate_limited` e `in_progress`,
  `Slow down! Try again.`.
- **Herramientas de pantalla** (D106):
  ```luau
  export type Screen = { read size: Vector2, read inset: number }   -- inset: px of notch on each side
  -- Phone 667×375, Notch 844×390 with an inset of 47, Tablet 1024×768 and Desktop 1920×1080.
  Device.Screens: { [string]: Screen }
  -- Mounts the real App on that screen, at the scale App gives it.
  Device.mount(harness, screen: Screen): Device
  -- The rectangle of every visible GuiButton and counter, in real px, by name.
  Device.pieces(device): { { name: string, rect: Rect, isButton: boolean } }
  -- One function per state of a screen, which seeds the harness: "Hud.Carrying", "Pen.Empty", …
  ScreenStates.all: { { name: string, seed: (harness) -> (), panel: PanelName? } }
  ```
  `ScreenStates/init` junta sus cuatro archivos, uno por tarea que los llena: `Hud` (T116), `Panels`
  (T095), `Collection` (T094) y `Settings` (T110). Nacen con los estados de las pantallas que ya existen.

- [ ] **Paso 1: pruebas que fallan (entrega 1).**
  - `ProfileRulesV6.spec`: `it("brings a version 5 profile to version 6")` con `ProfileV5`: versión 6,
    ajustes de la plantilla, nada cobrado y lo demás igual; `it("fills the collection from the beasts in the
    pen")` (dos `meadow_common`, una `Golden`, y una `swamp_rare` → tres formas en dos especies); `it("takes
    a full pen of thirty")`; `it("changes nothing when it runs twice")`; `it("lets in a profile that noted a
    species the game no longer has")`; `it("mends settings that make no sense")` (`effects = "Ultra"` →
    `Auto`, y el perfil entra); `it("rejects a beast with an unknown size")`; `it("keeps the collection and
    the settings through a rebirth")` (E14).
  - `ValidateFinish.spec`: `it("accepts the game's own config")`; `it("names a biome without a reward")`;
    `it("names sizes whose chances add up to 1")`; `it("names a large beast that pays less")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "ProfileRulesV6|ValidateFinish"`.
  Expected: FAIL. **Implementar** y `lune run tools/check`. Expected: `check: 6 steps passed`.
  **Commit** `feat(001): perfil versión 6, tamaños y colección en los contratos (R001-T087)`.
- [ ] **Paso 3: pruebas que fallan (entrega 2).** `FinishContracts.spec` (servidor): `it("boots with every
  module of sprint 7")`; `it("declares the two new actions")`; `it("sells a beast as before without a
  size")`. Implementar, puerta y **commit** `feat(001): esqueletos del servidor del sprint 7 (R001-T087)`.
- [ ] **Paso 4: pruebas que fallan (entrega 3).** `FinishContracts.spec` (cliente): `it("boots every
  controller of sprint 7")`. `Layouts.spec`, para cada una de las cuatro `Device.Screens` y cada
  estado: `it("keeps every button inside the screen")`; `it("covers no button with another")`; `it("gives
  every button 44 real px")`; `it("keeps the right thumb and the thumbstick free")` (ningún botón de panel
  sobre el cuadrado inferior izquierdo de 160 × 160 px). Un solape que ya exista se arregla aquí si es
  mover una pieza; si no, el estado queda en `KNOWN` con la tarea que lo cierra (R001-T116 la vacía).
- [ ] **Paso 5: implementar,** puerta y Play: «server started» y «client started» con todos los módulos.
- [ ] **Paso 6: commit** `feat(001): esqueletos del cliente y pruebas de pantalla (R001-T087)`.

---

### R001-T088 · Colección: registro, recompensa por bioma y guardado

- **Línea:** A · **Depende de:** R001-T087 · **Recorte:** `coleccion` · **Escenarios:** E14
- **Conducta:** cada especie y mutación que el jugador entrega queda anotada para siempre. Con las cuatro
  de un bioma puede pedir su premio, una vez en la vida.
- **Verificación:** `lune run tools/check` completo; en Play, completar `Meadow` con `DevTools` y cobrar

**Archivos:** llenar `Rules/CollectionRules.luau`, su spec y `Services/Collection.luau`; crear
`tests/server/Services/Collection.spec.luau`,
`trials/D97-migracion-perfil-v6.md`.

**Interfaces:**

```luau
CollectionRules.formOf(entry: Economy.PenEntry): Collection.Form                 -- the size does not count
CollectionRules.fromBeasts(beasts: { Economy.PenEntry }): Collection.Obtained
-- A copy with the entry noted, and whether it was new.
CollectionRules.note(obtained: Collection.Obtained, entry: Economy.PenEntry): (Collection.Obtained, boolean)
CollectionRules.progress(obtained: Collection.Obtained, biome: string): (number, number)  -- have, of 4
CollectionRules.claimState(view: Collection.CollectionView, biome: string): Collection.ClaimState
CollectionRules.isComplete(obtained: Collection.Obtained): boolean   -- every non-Legendary species
```

- Anota en `Trip.BeastDelivered` con el registro de `Beasts.get(beastId)`; publica `collection` al quedar
  lista la sesión y al cambiar, y pide `saveSoon` solo con algo nuevo.
- `ClaimCollectionReward`: comprueba, marca `collectionClaimed[biome]`, paga con
  `Wallet.change(session, premio, "collection")`, publica, guarda y devuelve las monedas. Todo sin ceder.
- **Recorte:** R001-T089 y R001-T093 siguen sin sus pruebas de premio. Quitar `Collection` de `Main` y de `HarnessModules`, y `Index` de `PanelButtons`. Los campos
  del perfil se quedan: la migración ya los llenó.

- [ ] **Paso 1: pruebas que fallan.**
  - `CollectionRules.spec`: `it("counts a species once, whatever its mutation or size")`; `it("does not count
    a Legendary for the biome")`; `it("is complete with every species that is not Legendary")` (12 con
    `Canyon`; con el registro sin una, falso); `it("ignores a species the game does not have")`; `it("does
    not touch the table it is given")`.
  - `Collection.spec`: `it("notes a delivered beast and its mutation")`; `it("notes a beast sold at the
    door")`; `it("does not note one that got away")`; `it("asks for a save only for something new")`;
    `it("pays the reward of a biome once")` (`Meadow`: +5.000; la segunda, `already_claimed` y mismo saldo);
    `it("pays once for two claims in the same frame")`; `it("refuses with three of four")` (`incomplete`);
    `it("keeps collection and claims through a rebirth and a new session")`; `it("stays shut for a session
    that is closing")` (`not_ready`); `it("lets the game run without its module")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "Collection"`. Expected: FAIL.
- [ ] **Paso 3: implementar;** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 4:** escribir el ensayo D97. **No se corre:** pide staging y una persona.
- [ ] **Paso 5: commit** `feat(001): colección y premio por bioma (R001-T088)`.

---

### R001-T094 · Panel de colección

- **Línea:** C · **Depende de:** R001-T087 (trabaja con estados sembrados) · **Recorte:** `coleccion`
- **Conducta:** el jugador ve de un vistazo qué tiene, qué le falta y qué gana al completar un bioma.
- **Verificación:** `lune run tools/check` completo; capturas en los tres tamaños de: cargando, vacío, a
  medias, premio listo, cobrado, completo, y bioma sin abrir

**Archivos:** llenar `Controllers/CollectionControls.luau`, `UI/Panels/CollectionPanel.luau`,
`UI/ThemeCollection.luau`; crear `UI/Panels/CollectionCard.luau`,
`tests/client/Controllers/CollectionControls.spec.luau`, `tests/client/UI/Panels/CollectionPanel.spec.luau`.

**La pantalla:**

| Pieza | Conseguida | Sin conseguir |
|---|---|---|
| Tarjeta de especie | Bestia en su color sobre el panel de su rareza, con brillo que gira en `Epic` y `Legendary`; nombre y monedas por segundo | Silueta negra con `?`, borde punteado y su rareza |
| Punto de mutación (3 por tarjeta) | Gema de su color que destella | Hueco con candado |

- El dibujo de la bestia es un `ViewportFrame` con `BeastView.buildDrawing`; la silueta, el mismo dibujo en
  negro. Uno por tarjeta visible, y se destruye al cambiar de pestaña.
- Bajo las tarjetas, la leyenda con la probabilidad real, leída de `Config.Mutations`: `Golden 5%`,
  `Crystal 1%`, `Shadow 0.2%`. Tocar una tarjeta conseguida la hace saltar.
- Barra `{n}/4` y botón: `Catch {4 − n} more` apagado · `Claim +5,000` con `cash`, `Glossy` y latido ·
  `Claimed` con `Check`. En `Legendary`, `Just for show. No reward here!` y sin botón.
- Un bioma sin abrir se puede mirar: sus tarjetas en silueta y `Unlock {Biome} to find these`.
- Al cobrar: toast `good` `+5,000 coins!` y el botón estalla en destellos. El punto rojo del botón `Index`
  lo pone R001-T116: `PanelButtons` es de otra tarea mientras tanto.

- [ ] **Paso 1: pruebas que fallan.** `CollectionControls.spec`: `it("reads the collection state")`;
  `it("ignores a broken one")`; `it("sends one claim for a double tap")`; `it("fires Claimed with the
  coins")`; `it("fires Refused with the code")`. `CollectionPanel.spec`: `it("says it is loading before the
  state arrives")`; `it("shows a silhouette for a species the player never had")`; `it("lights the mutation
  the player got")`; `it("shows the real chance of each mutation")` (los tres textos salen de `Config`);
  `it("offers the reward only with four of four")`; `it("marks a claimed reward")`; `it("tells why a claim
  was refused")`; `it("destroys its drawings when it closes")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "Collection(Controls|Panel)"`.
  Expected: FAIL.
- [ ] **Paso 3: implementar;** sembrar los siete estados en `ScreenStates/Collection.luau`; `lune run tools/check`.
  Expected: `check: 6 steps passed`, con `Layouts.spec` en verde para ellos.
- [ ] **Paso 4:** las capturas, miradas una a una con los [doce criterios](#los-doce-criterios-d106).
- [ ] **Paso 5: commit** `feat(001): panel de colección (R001-T094)`.

---

### R001-T111 · Tamaños: nacen, pesan, pagan y se leen

- **Línea:** A · **Depende de:** R001-T087, R001-T114 · **Recorte:** no · **Escenarios:** E02
- **Conducta:** una de cada diez bestias es grande: se ve antes de cogerla, pesa más y paga más. Una de cada
  siete es pequeña: ligera y barata. El tamaño viaja con ella hasta el corral, se guarda y se lee en cada
  sitio donde sale su nombre.
- **Verificación:** `lune run tools/check` completo; en Studio, una grande junto a una normal en el mundo,
  en brazos y en el corral

**Archivos:**
- Crear: `Rules/SizeRules.luau`, `tests/shared/Rules/SizeRules.spec.luau`,
  `tests/server/Services/{BeastSizes,PenSizes}.spec.luau`
- Modificar: `Rules/{SpawnRules,EconomyRules}.luau`, `Services/Beasts/{init,Population,Models}.luau`,
  `Services/Trip/{init,Meters,MeterViews,Delivery}.luau`, `Services/Pen/init.luau`, `World/PenShow.luau`,
  `Controllers/EconomyControls/{init,Shapes}.luau`, `UI/World/WeightIndicator.luau`,
  `UI/Panels/{PanelWindow,PenPanel,FullPenPrompt}.luau`, y sus specs

**Interfaces:**

```luau
SizeRules.weight(speciesId: string, size: Beast.Size?): number
SizeRules.coins(size: Beast.Size?): number
SizeRules.sizeFor(roll: number): Beast.Size?      -- below 0.15 Small, below 0.25 Large, nil above
SizeRules.scale(size: Beast.Size?): number        -- CreatureView.Sizes, 1 for a normal one
SpawnRules.rngFor(seed, biome, "sizes")           -- KIND_SALT.sizes = 404
EconomyRules.sameEntry(a: PenEntry, b: PenEntry): boolean   -- species, mutation and size
Beasts.spawn(speciesId, position, mutation: Beast.Mutation?, size: Beast.Size?): string
Meters.add(session: Session, beast: Beast.Record, value: number)   -- was beastId, species, value
Models.groundHeight(size: Beast.Size?): number    -- replaces GROUND_HEIGHT
```

- `Population` tira el tamaño con un generador propio, `rngFor(seed, "Meadow", "sizes")`, uno para todos
  los biomas y creado una vez al arrancar: las tiradas de puntos y
  mutaciones no cambian ni una. Una `Legendary` siempre es normal.
- `Models` y `PenShow` ponen el atributo `Size` y escalan su cuerpo con `SizeRules.scale`.
- `EconomyRules.beastRate` multiplica por `SizeRules.coins`; `sellValue` sale de ahí. `Pen.sell`,
  `Delivery.swap`, `Delivery.resolve` y `PanelWindow.same` comparan con `sameEntry`.
- El peso de la carga (`MeterViews.load`) y la marca (`WeightIndicator`) usan `SizeRules.weight`: lo que dice
  la marca es lo que pasa.
- `PanelWindow.nameOf(entry)`: `Big Golden Snorehorn`, `Tiny Snorehorn`. La fila lleva además una etiqueta
  `BIG` o `TINY` de color, legible sin leer el nombre.

- [ ] **Paso 1: pruebas que fallan.**
  - `SizeRules.spec`: `it("rolls small, large and normal at their chances")` (0 y 0,149 → `Small`; 0,15 y
    0,249 → `Large`; 0,25 y 1 → nil); `it("makes the large one heavier and dearer")` (`meadow_rare`: 43,75 y
    ×1,5; `Small`: 28 y ×0,8); `it("gives every size the scale of the drawing")`.
  - `SpawnRules.spec`: las semillas fijas de hoy siguen dando lo mismo.
  - `MovementRules.spec`: `it("brings a large Common home asleep at Speed 0")` (E02: parcelas 1 y 4, centro
    de su banda → `reach`).
  - `BeastSizes.spec`: `it("shows the size on the model")`; `it("keeps the size through capture, escape and
    recapture")`; `it("slows the carrier by the weight of the size")`; `it("stands every size on the
    ground")`; `it("never spawns a large Legendary")`; `it("does not change what mutation each beast
    rolls")` (misma semilla, con y sin tamaños).
  - `PenSizes.spec`: `it("keeps the size in the profile")`; `it("pays 12 coins a second for a large
    Snorehorn")`; `it("does not sell another size by mistake")` (`{ meadow_rare, Large }` esperado y una
    normal en ese índice → `no_such_beast`, nada cambia); `it("resolves a full pen by size")`.
  - `WeightIndicator.spec`: `it("marks a large beast by its own weight")` (`Speed` 150: normal `reach`,
    grande `tight`). `PenPanel.spec`: `it("names the size")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "Size|SpawnRules|MovementRules|WeightIndicator|PenPanel"`.
  Expected: FAIL.
- [ ] **Paso 3: implementar;** `lune run tools/check`. Expected: `check: 6 steps passed`. Si `balance` se mueve
  más de un 2 %, se anota y lo ajusta R001-T089; aquí no se toca un precio.
- [ ] **Paso 4:** las capturas de Studio.
- [ ] **Paso 5: commit** `feat(001): tamaños de bestia (R001-T111)`.

---

### R001-T112 · Bestias despiertas paseando por el corral

- **Línea:** B · **Depende de:** R001-T087, R001-T114 · **Recorte:** solo los corrales ajenos
- **Conducta:** el corral está vivo: las bestias andan, se paran, miran y vuelven a andar por todo el
  recinto. Dos jugadores que miran el mismo corral ven lo mismo. Las monedas ya no tapan la placa.
- **Verificación:** `lune run tools/check` completo; vídeo o tres capturas separadas 5 s del corral lleno, y
  de la pila con 10.000 y 2.000.000

**Archivos:** crear `Rules/PenWalkRules.luau`, `Config/PenWalk.luau`, `PenView/Herd.luau` (los dibujos y su
paseo, que salen de `init`), `tests/shared/Rules/PenWalkRules.spec.luau`,
`tests/client/Controllers/PenView/Herd.spec.luau`; modificar `PenView/{init,CoinPile}.luau`,
`tests/client/Controllers/PenView*.spec.luau`.

**Interfaces:**

```luau
export type Leg = { read from: Point, read to: Point, read startsAt: number, read walkSeconds: number }
export type Walk = { read x: number, read z: number, read heading: number, read moving: boolean }
-- The leg in course at `now` (server time): the same on every client, without any message.
PenWalkRules.leg(plot: number, slot: number, now: number): Leg
PenWalkRules.at(leg: Leg, now: number): Walk
```

- Cada tramo dura `LegSeconds` y va del punto del tramo anterior al suyo; el punto `k` sale de un `Random`
  sembrado con parcela, hueco y `k`. `Herd` guarda el tramo y solo lo recalcula al acabar.
- Clips `Walk` al andar e `Idle` parada; las de bloques andan con un saltito. La altura sale del cuerpo
  invisible de `PenShow`, que ya viene escalado.
- `drawingKey` suma `Size`. Al vender la N, las siguientes que no cambian de especie, mutación y tamaño
  conservan su dibujo: se reparten por clave y no por pieza.
- `setDetail("Low")`: los corrales ajenos se quedan quietos en sus sitios.
- La pila no pasa del borde de la placa, y cada moneda va 0,02 studs por encima de la anterior.

- [ ] **Paso 1: pruebas que fallan.**
  - `PenWalkRules.spec`: `it("never leaves the pen")` (30 huecos, 8 parcelas, 200 instantes: siempre a 3
    studs o más de la valla); `it("starts each leg where the last one ended")`; `it("walks at 2.5 studs per
    second and then rests")`; `it("fits the longest walk in a leg")`; `it("gives everyone the same place at
    the same time")`; `it("does not walk the herd in step")` (dos huecos, dos rumbos).
  - `Herd.spec`: `it("plays Walk while it moves and Idle while it rests")`; `it("keeps the drawings of the
    beasts that stay after a sale")` (vender la 3 de 10: 9 dibujos iguales, 1 a la reserva); `it("draws a
    large and a normal one apart")`; `it("stands still in other pens in Low")`; `it("still walks in the own
    pen in Low")`; `it("moves a far pen a few times per second")` (a 100 studs, 60 fotogramas: 4
    actualizaciones o menos).
  - `CoinPile.spec`: `it("never reaches over the plate")` (2.000.000); `it("puts no two coins in the same
    plane")`; E16 sigue: 20 monedas como máximo.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "PenWalk|PenView|Herd|CoinPile"`.
  Expected: FAIL.
- [ ] **Paso 3: implementar;** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 4:** en Studio con 30 bestias. Bueno es: ninguna atraviesa la valla, giran sin saltar y el
  corral no parece una coreografía.
- [ ] **Paso 5: commit** `feat(001): bestias paseando por el corral (R001-T112)`.

---

### R001-T110 · Ajustes: sonido, música y Beast effects

- **Línea:** C · **Depende de:** R001-T087, R001-T114 · **Recorte:** no
- **Conducta:** tres ajustes grandes y claros que valen al instante y se recuerdan la próxima vez. En
  `Auto`, un teléfono que va lento baja solo los efectos, sin preguntar y sin ir y venir.
- **Verificación:** `lune run tools/check` completo; capturas en los tres tamaños de `Auto`, `Low` y con el
  sonido apagado; en Play, salir y entrar

**Archivos:** llenar `Services/Settings.luau`, `Controllers/SettingsControls.luau`,
`UI/Panels/SettingsPanel.luau`, `UI/Hud/SettingsButton.luau`, `UI/ThemeSettings.luau`; crear
`Rules/EffectsRules.luau`, `UI/Primitives/Switch.luau`, `tests/shared/Rules/EffectsRules.spec.luau`,
`tests/server/Services/Settings.spec.luau`, `tests/client/Controllers/SettingsControls.spec.luau`,
`tests/client/UI/Panels/SettingsPanel.spec.luau`, `tests/client/UI/Primitives/Switch.spec.luau`.

**Interfaces:**

```luau
export type Auto = { read detail: Detail, read age: number, read slowFor: number, read average: number }
EffectsRules.start(savedQuality: number?): Auto
-- Moves on one frame of `seconds`. Once Low it stays Low.
EffectsRules.step(auto: Auto, seconds: number): Auto
EffectsRules.detailFor(choice: Settings.EffectsChoice, auto: Auto): Detail
Switch.new(parent: Instance, options: { on: boolean, onChanged: (on: boolean) -> () }): Switch.Handle
```

- `SettingsControls` aplica en el acto (`BeastView`, `PenView`, `Effects`: `setDetail`; `Audio`: `setGroups`)
  y manda `SetSettings` un segundo después del último cambio. **La música no empieza hasta que llegan los
  ajustes o pasan 5 s.** Un rechazo no deshace nada en pantalla: se repite con el siguiente cambio.
- Textos: `Sound` `On`/`Off`, `Music`, `Beast effects` `Auto` `High` `Low`; bajo ellos, `Auto picks the best
  for your device.`, `All the sparkles!`, `Fewer effects, smoother game.`

- [ ] **Paso 1: pruebas que fallan.**
  - `EffectsRules.spec`: `it("starts low on a device set to low quality")` (1 y 3 → `Low`; 4, 10 y nil →
    `High`); `it("drops after five slow seconds")` (25 fps sostenidos pasados los 15 s); `it("ignores the
    first fifteen seconds")`; `it("ignores one long hitch")` (un fotograma de 2 s); `it("never climbs back
    on its own")`; `it("obeys the player over the device")`.
  - `Settings.spec`: `it("saves the three settings")`; `it("sends the defaults to a new player")`; `it("changes
    nothing for a session that is not ready")`.
  - `SettingsControls.spec`: `it("applies a change at once and sends it once")` (cinco toques, una
    petición); `it("keeps the music quiet until the settings arrive")`; `it("does not play a muted music for
    a player who comes back")`; `it("tells every view the detail")`.
  - `SettingsPanel.spec`: `it("shows what is on")`; `it("lights the chosen effect")`. `Switch.spec`: `it("moves
    its knob and calls once")`; `it("has hover, press and focus")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "Settings|EffectsRules|Switch"`.
  Expected: FAIL.
- [ ] **Paso 3: implementar;** sembrar sus estados en `ScreenStates/Settings.luau`; `lune run tools/check`.
  Expected: `check: 6 steps passed`.
- [ ] **Paso 4:** capturas y salida y entrada en Play.
- [ ] **Paso 5: commit** `feat(001): ajustes de sonido, música y efectos (R001-T110)`.

---

### R001-T091 · Sonido final

- **Línea:** B · **Depende de:** R001-T087 · **Recorte:** no
- **Conducta:** cada cosa que hace el jugador suena corta y cómica, con música suave de fondo. Nada suena
  dos veces encima ni tapa lo importante: el sueño de la bestia.
- **Verificación:** `lune run tools/check` completo; escuchado en Studio el recorrido entero; lista de lo que
  falte en `assets/audio/README.md`

**Archivos:** crear `Config/Sounds.luau`; modificar `Controllers/Audio.luau` (si pasa de 300 líneas,
`Audio/{init,Cues}.luau`), `UI/Assets.luau` (`Sounds`), `assets/audio/README.md`,
`tests/client/Controllers/Audio.spec.luau`.

| Sonido | Cuándo | Volumen |
|---|---|---|
| `Snore` (bucle) | La bestia dormida más cercana a menos de 40 studs; más fuerte cuanto más cerca | 0,5 |
| `Restless` | Una de las que llevo pasa a inquieta | 0,8 |
| `Bump`, `Tantrum` | Como hoy | 0,8 · 1 |
| `Capture`, `Deliver` | Al completarse la captura y la entrega | 0,7 · 0,9 |
| `Coins` | Al cobrar en la placa | 0,7 |
| `Treadmill` (bucle) | Mientras entreno | 0,35 |
| `Upgrade`, `Rebirth` | Mejora comprada; renacimiento | 0,7 · 1 |
| `Purchase`, `Rescue` | `PurchaseNoticed`: `granted`, `coins` y `saved`; `rescued` | 0,9 · 1 |
| `Reward` | `CollectionControls.Claimed` | 1 |
| `Legendary` | El cartel de una `Legendary` | 1 |
| `Click`, `Refused` | Un botón pulsado; un rechazo | 0,3 · 0,5 |
| `Music` (bucle) | Siempre | 0,2 |

- `Config.Sounds: { [string]: { Volume: number, Group: "Music" | "Effects", Loop: boolean?, GapSeconds:
  number? } }`; `GapSeconds` 0,08 por defecto: el mismo sonido no se repite antes.
- Dos `AudioFader` (`Music` y `Effects`) hacia un solo `AudioDeviceOutput`; `Audio.setGroups` pone su volumen
  a 0 o a 1. Los bucles se paran, no se bajan a 0.
- **Qué audio vale (D102):** el que publica la cuenta de Roblox o uno de sus socios con licencia en la
  Creator Store, buscado con `search_asset` y comprobado con `insert_asset` en un Studio propio. Si no hay
  ninguno bueno, id vacío: calla y se lista. **No se sube nada.**

- [ ] **Paso 1: elegir los audios** y anotar id, nombre, creador y duración en el README.
- [ ] **Paso 2: pruebas que fallan** en `Audio.spec`: `it("plays each cue once")` (recorre la tabla con dobles);
  `it("snores louder the closer the beast")` (a 40 studs, 0; a 0, 0,5); `it("snores for one beast only")`;
  `it("stops snoring when the beast is taken")`; `it("runs the treadmill sound only while training")`;
  `it("mutes the music and leaves the effects")`; `it("mutes the effects and leaves the music")`; `it("does
  not stack the same sound")`; `it("stays silent and warns once without an id")`; `it("has a row in
  Config/Sounds for every asset, and the other way round")`.
- [ ] **Paso 3: correr** `jest-roblox --backend studio-cli --testPathPattern "Audio"`. Expected: FAIL.
- [ ] **Paso 4: implementar;** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5:** un recorrido en Play con sonido. Bueno es: la música no molesta a los cinco minutos y el
  ronquido se oye antes de ver a la bestia.
- [ ] **Paso 6: commit** `feat(001): sonido final (R001-T091)`.

---

### R001-T117 · Efectos finales y luz

- **Línea:** B · **Depende de:** R001-T087, R001-T114 · **Recorte:** no
- **Conducta:** cada premio se celebra en el mundo, corto y sin tapar el camino. El juego se ve igual en
  cualquier máquina: la luz queda escrita en el proyecto.
- **Verificación:** `lune run tools/check` completo; captura de cada efecto, y del mundo antes y después de la
  luz en `Meadow`, `Swamp` y `Canyon`

**Archivos:** convertir `Controllers/Effects.luau` en `Effects/{init,Tantrum,CameraShake,Beacons,Bursts}.luau`;
crear `Config/EffectLooks.luau`, `tests/client/Controllers/Effects/Bursts.spec.luau`; modificar
`tests/client/Controllers/Effects.spec.luau`, `default.project.json` (`Lighting`).

| Efecto | Cuándo | Aspecto | Duración |
|---|---|---|---|
| `Poof` | Bestia capturada | Nube blanca y tres estrellas donde estaba | 0,5 s |
| `Confetti` | Bestia entregada; más, y del color de la rareza, de `Rare` arriba | Papelitos sobre el corral | 1,2 s |
| `CoinFly` | Cobro | De 5 a 12 monedas de la placa al jugador | 0,6 s |
| `Glow` | Mejora comprada; escalón de `Speed` | Anillo verde que sube por el personaje | 0,8 s |
| `Rebirth` | Renacer | Columna de luz y destello blanco del 40 % de opacidad | 1,5 s |
| `Rescue` | `Second Chance` | Burbuja que envuelve a la bestia y la devuelve dormida | 0,8 s |

- `Bursts.play(name: string, at: CFrame, color: Color3?)`: cada efecto sale de una reserva de cuatro; con las
  cuatro en marcha, no se lanza. En `Low` solo quedan `Poof` y `Glow`, sin partículas.
- El destello no pasa de uno cada 2 s y nunca llega al blanco total: hay niños con fotosensibilidad.
- Un `Highlight` se crea con su `Adornee` puesto. El desplazamiento de la cámara se guarda por `Humanoid` y
  vuelve a cero al cambiar de personaje.
- **Luz:** leer la página actual de `Lighting` antes de escribir `LightingStyle`, `ClockTime`, `Brightness`,
  `Ambient`, `EnvironmentDiffuseScale` y una `Atmosphere` suave. Bueno es: día claro y alegre, la bestia
  dormida se distingue a 60 studs y ningún color de rareza cambia de nombre.

- [ ] **Paso 1: pruebas que fallan.** `Bursts.spec`: `it("plays each burst where it happened")` (recorre la
  tabla); `it("reuses its four of each")` (diez capturas: cuatro nubes creadas); `it("drops the confetti in
  Low")`; `it("celebrates a rare delivery more")`; `it("never flashes twice in two seconds")`; `it("leaves
  nothing in the world when it is over")`. `Effects.spec`: `it("puts the camera back when the character
  changes in the middle of a shake")`; `it("never shows a highlight without its beast")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "Effects|Bursts"`. Expected: FAIL.
- [ ] **Paso 3: implementar;** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 4:** las capturas.
- [ ] **Paso 5: commit** `feat(001): efectos finales y luz (R001-T117)`.

---

### R001-T092 · Teclado y mando

- **Línea:** C · **Depende de:** R001-T087 · **Recorte:** no
- **Conducta:** todo lo que se hace con el dedo se hace con teclado y con mando. Cada botón enseña la tecla
  del aparato en uso y cambia en cuanto el jugador cambia de aparato. El foco siempre se ve y siempre se
  puede volver.
- **Verificación:** `lune run tools/check` completo; el viaje entero y todos los paneles en Studio solo con
  teclado, y con el emulador de mando de Studio solo con mando

**Archivos:** crear `UI/Primitives/KeyHint.luau`, `Controllers/InterfaceActions.luau` (parte de `Input`: el
contexto del cliente), `tests/client/UI/Primitives/KeyHint.spec.luau`,
`tests/client/Controllers/PanelNavigation.spec.luau`; modificar `Config/Input.luau`,
`Infra/GameActions.luau`, `Controllers/{Input,PanelControls}.luau`, `Types/ClientContext.luau`,
`UI/Primitives/Window.luau`, `UI/Motion/Windows.luau`,
`UI/Hud/{CaptureButton,SprintButton,CalmButton,TreadmillPrompt,CartHud,EnergyDrinkButton,PanelButtons,SecondChanceButton}.luau`,
`tests/client/Controllers/Input.spec.luau`.

**Interfaces:**

```luau
export type Device = "Touch" | "Keyboard" | "Gamepad"
export type InterfaceAction = "Back" | "Menu" | PanelName
export type KeyHintView = { read text: string?, read image: string? }
-- InputController gains
read device: () -> Device,
read DeviceChanged: Signal<Device>,
read hintFor: (action: GameAction | InterfaceAction) -> KeyHintView?,   -- nil on touch, or without a key
read InterfaceBegan: Signal<InterfaceAction>,
-- UI/Primitives
KeyHint.new(parent: GuiObject, ctx: ClientContext, action: GameAction | InterfaceAction): KeyHint.Handle
```

- `Config/Input` pierde `Capture`, `Sprint` y `Calm` sueltos (queda `Actions`) y gana `Interface`, con las
  filas de la [tabla](#teclas-configinput-r001-t092-d103).
- El contexto `InterfaceActions` lo crea **el cliente**: solo mueve interfaz, así que no pasa por Server
  Authority (D61 sigue valiendo para las del juego). `Back` va en otro contexto, con `Priority` 2000 y
  `Sink`, activo solo con un panel abierto: así `ButtonB` no hace nada en el juego.
- Con mando, al abrirse un panel el foco va a su primer control útil (nunca al de cerrar); al cerrarse vuelve
  al botón que lo abrió si se abrió desde ahí, y si no **se suelta**, para que `ButtonA` vuelva a saltar. Un
  panel que abre el servidor hace lo mismo.
- Tocar la pantalla o mover el ratón quita el foco; volver al mando lo repone si hay panel.
- `Input` avisa una vez si el contexto del servidor no ha llegado a los 10 s. Al perder el foco la ventana o
  cambiar de aparato, suelta lo que estuviera pulsado (`Sprint` ya no se queda puesto).
- El hueco `Hold {tecla}` de `TreadmillPrompt` y de la baliza de captura usa `hintFor`.

- [ ] **Paso 1: pruebas que fallan.**
  - `Input.spec`: `it("shows the key of the device in use")` (`Capture`: `E`, imagen de `ButtonX`, nil en
    táctil); `it("changes the hints with the device")`; `it("lets go of Sprint when the device changes")`;
    `it("warns once when the server's actions never arrive")`; `it("never binds one key to two actions that
    live together")` (recorre `Config/Input`).
  - `PanelNavigation.spec`: `it("closes the panel with Back")` (cada `PanelName`, con teclado y con mando);
    `it("does nothing with Back in the game")`; `it("opens and closes each panel with its number")`; `it("puts
    the focus inside a panel the server opens")` (`FullPen`); `it("gives the jump back after closing")`
    (`selected()` nil); `it("goes back to the button that opened it")`; `it("enters the menu with DPadUp")`;
    `it("keeps the focus inside the open panel")`; `it("lets the focus go on a touch")`.
  - `KeyHint.spec`: `it("shows the image of a gamepad button")`; `it("falls back to the text of the key")`;
    `it("hides on touch")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "Input|PanelNavigation|KeyHint"`.
  Expected: FAIL.
- [ ] **Paso 3: implementar;** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 4:** los dos recorridos en Studio. Pasa si no hace falta el ratón en ningún momento: capturar,
  calmar, entregar, cobrar, comprar una mejora, vender, renacer, sacar el carro, cobrar la colección y
  cambiar un ajuste. Con mando de verdad queda **pendiente del usuario**.
- [ ] **Paso 5: commit** `feat(001): teclado y mando en todo el juego (R001-T092)`.

---

### R001-T115 · Robustez: los defectos aplazados del servidor

- **Línea:** A · **Depende de:** R001-T111 · **Recorte:** no
- **Conducta:** nada de lo que salió raro una vez puede dejar a un jugador sin guardar, sin moverse o sin
  saber qué pasó.
- **Verificación:** `lune run tools/check` completo

**Archivos:** `Services/PlayerSession.luau`, `Services/Upgrades.luau` y `Rules/UpgradeRules.luau`,
`Services/Beasts/Loose.luau`, `Services/Trip/{Deaths,Capture,Delivery}.luau`, `Services/Pen/init.luau`,
`Services/Treadmill/{init,Training}.luau`, `Services/Persistence/SaveGap.luau`,
`Config/ValidateProgress.luau`, `Services/DevTools/`, `Types/Economy.luau`; pruebas en los specs de cada uno
y `tests/server/Services/SessionCleanup.spec.luau`, nuevo.

| Defecto | Regla nueva |
|---|---|
| Una limpieza que lanza corta las siguientes | Cada función de `session.trove` corre en su `pcall`; el fallo se cuenta (`cleanup_failed`) y las demás corren |
| `Upgrades.restore` con seis nombres fijos | Una prueba exige que `UpgradeNames`, `Config.Upgrades` y la plantilla tengan los mismos |
| `SaveGapSeconds` sin comprobar; `savePending` sin `pcall` | `ValidateProgress` pide mayor que 0; un guardado que lanza no deja sin guardar a los demás |
| El aviso de `Sprint` salta a quien pasa entre dos muestras | Se mira el tramo entre las dos posiciones, no el punto |
| Reaparece sin `Died` | Si llega un personaje nuevo con carga del anterior, se trata como muerte |
| `entriesOf` clona 30 tablas para contar | `Pen.countOf(session): number` |
| Montar muerto; `WalkSpeed` 0 al reaparecer | `TreadmillMount` responde `not_ready` sin vida; al reaparecer se pone la velocidad que toca |
| La bestia desaparece a media captura y se culpa a otro jugador | Código `gone` en vez de `taken` si ya no existe; texto `It got away!` |
| El tablero de `DevTools` no baja al vender | Escucha `Pen.PenChanged` |

- [ ] **Paso 1: pruebas que fallan,** una por fila: `it("runs the other cleanups when one throws")`; `it("saves
  a player whose Trip cleanup throws")`; `it("knows every upgrade in every list")`; `it("rejects a save gap of
  0")`; `it("saves the others when one save throws")`; `it("notices a sprinter who crosses between two
  checks")` (de −13 a +13 studs en 0,2 s, cerca de la mitad); `it("drops the cargo of a character that left
  without dying")`; `it("counts a pen without copying it")`; `it("does not train a dead player")`; `it("walks
  again after dying on the treadmill")`; `it("says it got away when the beast is gone")`; `it("updates the
  board after a sale")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "SessionCleanup|Upgrades|SaveGap|Loose|Deaths|Pen|Treadmill|Capture|DevTools"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar;** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 4: commit** `fix(001): defectos aplazados del servidor (R001-T115)`.

---

### R001-T089 · Balance final y tablas de precios en monedas

- **Línea:** A · **Depende de:** R001-T088, R001-T111 · **Recorte:** no
- **Conducta:** el ritmo de la spec se cumple con todo puesto: tamaños, premios, biomas y carros. Pagar
  acerca la siguiente meta, no la salta.
- **Verificación:** `lune run tools/check` completo; `docs/balance.md` con las tablas

**Archivos:** crear `tests/balance/Final.spec.luau`; modificar `tests/balance/{BalanceSim,ProgressSim}.luau`,
`Rules/ShopRules.luau`, `Config/{Shop,ValidateShop}.luau`, `Services/Shop/Grants.luau`,
`UI/Panels/ShopRows.luau`, `docs/{balance,precios}.md`; y, solo si una meta falla,
`Config/{Upgrades,Rebirth,BiomePrices,Collection,Sizes}.luau`.

**Interfaces:**

```luau
-- `rebirths` is how many the player has; the pack never pays more than Share of the next one's coins.
ShopRules.packCoins(pack: Shop.CoinPack, coinsPerSecond: number, rebirths: number): number
```

- `Config.Shop.Packs[…].Share`: `CoinsSmall` 0,1, `CoinsMedium` 0,4, `CoinsLarge` 1 (D105). Con los diez
  renacimientos hechos no hay tope. Los mínimos bajan a lo que quepa: a un jugador nuevo, 1.000, 8.000 y
  20.000. **No cambia lo ya prometido:** quien vio una cantidad al abrir el aviso recibe esa o más.
- La simulación tira tamaños con su generador (`rngFor(seed, biome, "sizes")`), usa `SizeRules.weight` y
  cobra el premio en cuanto completa un bioma. Las cifras de los sprints 4 y 5 siguen saliendo sin ellos.

| Meta | Prueba |
|---|---|
| Primera mejora antes de 180 s | Semillas 1 a 5, parcelas 1, 4 y 8 |
| 1.er renacimiento 720–1.080 s; 2.º, 2.100–2.700 s | 30 s de caminadora por viaje, las mismas |
| Cada renacimiento tarda más que el anterior | Semilla 1, parcela 4, los diez |
| `Swamp` tras el 1.º y `Canyon` tras el 3.º | Las de R001-T107 |
| Un premio no adelanta un renacimiento más de un 10 % | Con premios y sin ellos |
| Ningún paquete paga más que el siguiente renacimiento | Los tres, en cada renacimiento de 0 a 9, con la producción simulada de ese momento |

- [ ] **Paso 1: pruebas que fallan** en `Final.spec`, una por fila de la tabla; en `ShopRules.spec`: `it("never
  pays more than its share of the next rebirth")` (`CoinsLarge` a 250/s con 1 renacimiento → 150.000;
  `CoinsMedium` → 60.000; `CoinsSmall` → 15.000); `it("pays a new player what fits")` (1.000, 8.000, 20.000);
  `it("has no cap after the last rebirth")`; `it("still pays more in a bigger pack")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "balance|ShopRules"`. Expected: FAIL.
- [ ] **Paso 3: implementar.** Si una meta falla, se cambia **un** número cada vez, empezando por `Coins` de
  los tamaños, y cada cambio se anota en `docs/balance.md` con el antes y el después.
- [ ] **Paso 4:** en `docs/balance.md`, las tablas de precios en monedas: seis mejoras por nivel, biomas,
  reparación, bebida, renacimientos, venta por especie y tamaño, premios y paquetes; y el ritmo de 15, 30 y
  60 s. En `docs/precios.md`, el tope de los paquetes.
- [ ] **Paso 5:** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 6: commit** `feat(001): balance final (R001-T089)`.

---

### R001-T093 · Repaso de autoridad: cada rechazo de E09 con su prueba

- **Línea:** A · **Depende de:** R001-T088, R001-T110, R001-T115 · **Recorte:** no · **Escenarios:** E09
- **Conducta:** un cliente modificado puede pedir lo que quiera: recibe un rechazo con nombre y nada cambia,
  ni en él ni en nadie.
- **Verificación:** `lune run tools/check` completo

**Archivos:** crear `tests/security/{Snapshot,Attacks}.luau`,
`tests/security/{Shapes,Rates,Authority,Rejections}.spec.luau`; modificar `Services/NetRouter.luau`,
`Infra/Net/init.luau` y su spec; cualquier servicio donde una prueba encuentre un agujero.

**Interfaces:**

```luau
-- A deep copy of everything a request could change: profile, balance, pen, cargo, cart, beasts, training.
Snapshot.of(harness): Snapshot.State         -- compare with toEqual
export type Attack = {
	read name: string, read action: string, read args: { [string]: unknown },
	read code: string, read arrange: (harness) -> (),
}
Attacks.all: { Attack }
```

| Ataque | Acciones | Rechazo |
|---|---|---|
| Desde lejos | `CaptureStart`, `ResolveFullPen`, `TreadmillMount`, `CartTakeOut`, `CartPark`, `CalmStart` a otro | `too_far` |
| Entregar desde lejos | No hay acción: se finge la posición y se mira que la bestia siga cargada (D57) | — |
| Con los brazos llenos | `CaptureStart` | `arms_full` |
| La caminadora de otro | `TreadmillMount` en la parcela vecina | `too_far` |
| Cobrar el corral de otro | De pie en la placa ajena: ningún saldo cambia | — |
| Sin dinero | `BuyUpgrade`, `BuyBiome`, `BuyEnergyDrink`, `CartRepair`, `Rebirth` | `no_coins` o `needs_…` |
| Lo que no es suyo o no existe | `SellBeast` con otra especie, mutación o tamaño; `CaptureFinish` de otro id | `no_such_beast`, … |
| Antes de tiempo | `CaptureFinish` a mitad de la pulsación; `BuyBiome Canyon` sin `Swamp`; `ClaimCollectionReward` con tres | el suyo |
| Gratis | `SecondChanceRequest` sin ventana; `BuyProduct SpeedX4` sin x2 | `no_window`, `needs_previous` |
| Repetida | Cada acción `mutating` dos veces con el mismo `opId` | La misma respuesta, un solo efecto |

Los códigos exactos se leen del código antes de escribir la tabla; si uno difiere, manda el código.

- [ ] **Paso 1: pruebas,** que recorren **todas** las acciones de `Actions`:
  - `Shapes.spec`: `it("refuses a wrong type in every argument of every action")` (texto, número, NaN, infinito,
    tabla, nil); `it("refuses an argument nobody declared")`; `it("refuses a number out of range")`;
    `it("refuses a mutating action without an opId")`. Todas: `bad_request` y `Snapshot` igual.
  - `Rates.spec`: `it("lets through no more than its limit out of 100 calls in a second")`, por acción.
  - `Authority.spec`: `it("refuses {name} and changes nothing")`, una por fila de `Attacks.all`, con el
    `Snapshot` **del atacante y del vecino**; `it("has an attack for every action")`: una acción nueva sin
    ataque pone la puerta en rojo.
  - `Rejections.spec`: `it("counts each refusal by its reason")`; `it("writes no name and no id of a player")`.
  - `Net.spec`: `it("gives the same server transport when it is asked twice")`; `it("survives a client that
    sends no table")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "security|Net"`. Unas pasarán a la
  primera: son regresiones. Cada una que falle es un agujero: se arregla en su servicio y se anota.
- [ ] **Paso 3: comprobar que la red de pruebas muerde:** quitar a mano la comprobación de distancia de una
  acción y ver roja su prueba; devolverla.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5: commit** `test(001): cada rechazo del servidor con su prueba (R001-T093)`.

---

### R001-T090 · Rendimiento medido en Studio

- **Línea:** B · **Depende de:** R001-T091, R001-T111, R001-T112, R001-T113, R001-T117 · **Recorte:** no ·
  **Escenarios:** E11 (solo la parte de Studio)
- **Conducta:** el peor momento del juego cabe en el presupuesto y la memoria no crece. Se dice con números
  qué se midió y qué no.
- **Verificación:** `lune run tools/check` completo; las filas de `docs/rendimiento.md` con sus cifras

**Archivos:** crear `tests/perf/full-server.luau` (guion para `execute_luau`: llena las ocho parcelas);
modificar `docs/rendimiento.md` y lo que la medida señale. Skills del MCP: `rbx-perf-profiling` y
`rbx-scene-analysis`.

**Escenas** (Play, 1280 × 720, ventana al frente, 30 s cada una tras 60 s de espera):

| # | Escena | Qué aprieta |
|---|---|---|
| 1 | Andar por `Meadow` con las criaturas dormidas a la vista | Animación y burbujas |
| 2 | De pie entre los corrales 4 y 5, los ocho con 30 bestias mezcladas y 10.000 monedas | Paseo, dibujo, pilas |
| 3 | Vuelta desde `Canyon` con el carro lleno | E11 sin los otros siete jugadores |
| 4 | Las ocho caminadoras en marcha y entregas cada 3 s | Efectos y sonido |
| 5 | Diez minutos de la 2, abriendo y cerrando cada panel una vez por minuto | Memoria |

El guion pone en cada `Plot` ajeno los atributos y las piezas `PenBeasts` que `PenView` ya lee: no finge
jugadores, y se dice.

| Medida | Bueno en el PC (D104) | Teléfono (E11, pendiente) |
|---|---|---|
| Fotogramas por segundo | 60 o más | 30 o más |
| Fotograma más largo | 33 ms | 100 ms |
| Cada etiqueta propia del MicroProfiler | 0,3 ms | 1,5 ms |
| Memoria de Luau, del minuto 2 al 10 | +2 MB o menos | Plana |
| Llamadas de dibujo | 500 o menos | 500 o menos |

- [ ] **Paso 1:** cada bucle propio lleva su `debug.profilebegin`: `grep -rn "deps.frame" src` contra
  `grep -rn "profilebegin" src`. Poner los que falten.
- [ ] **Paso 2: medir** las cinco escenas en `High` y la 2 y la 4 en `Low`. Anotar la máquina.
- [ ] **Paso 3: arreglar lo que se pase,** de mayor a menor, uno cada vez y volviendo a medir. Ya se sabe de:
  la cinta quieta 0,25 s, sus piezas puestas una a una en el mundo y el corral escrito dos veces al
  renacer. Lo de `UI/` se anota para R001-T116, que corre a la vez. Cada arreglo de lógica, con su
  prueba. Si algo no cabe, bajan primero los números de `CreatureView.Low` y `PenWalk.NearStuds`.
- [ ] **Paso 4:** en `docs/rendimiento.md`, una tabla «Studio» con antes y después, y la fila del teléfono
  como `Pendiente`, con los pasos exactos para que el usuario la mida.
- [ ] **Paso 5:** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 6: commit** `perf(001): rendimiento medido en Studio (R001-T090)`.

---

### Los doce criterios (D106)

Los usan R001-T094, R001-T095, R001-T110 y R001-T116. Cada pantalla se mira en **667 × 375**, **1024 × 768** y
**1920 × 1080**, en horizontal, con el simulador de dispositivos (skill `rbx-device-simulator-lua`) y los
estados de `ScreenStates`. Una captura es buena si:

1. **Se entiende en dos segundos:** qué es, qué hago y qué gano. El botón principal es el más grande.
2. **Se lee en el teléfono:** ningún texto por debajo de 12 px reales, ninguno cortado ni con `…`.
3. **Se toca sin apuntar:** 44 px reales, 8 px de separación.
4. **No tapa** el pulgar derecho, la palanca, el camino ni la bestia. Los paneles sí pueden.
5. **Respeta los bordes:** muesca de 47 px y barra de Roblox.
6. **No es plana:** textura o brillo, borde grueso, profundidad y sombra en fondo, tarjetas y botones.
7. **Responde:** hover, pulsado y foco distintos entre sí; el foco se ve a un metro de la tele.
8. **Se mueve:** entra y sale con rebote, los números cuentan, lo importante late. Nada late si no hay nada
   que hacer.
9. **El color dice algo y no está solo:** verde comprar, rojo no, gris no se puede, siempre con icono o
   palabra.
10. **El texto es corto y amable:** inglés de EE. UU., seis palabras por botón como mucho, sin jerga ni
    culpa. `Not enough coins!`, no `Insufficient funds`.
11. **Los números se leen igual** en todas partes (`Format`): `1,240`, `12.5K`, `3.2M`.
12. **Es de la misma familia** que las demás: mismas piezas, márgenes y esquinas.

Y cada panel tiene sus **cinco estados**:

| Estado | Bueno es |
|---|---|
| Vacío | Un dibujo, una frase que anima y un botón o una flecha hacia lo que lo llena |
| Cargando | Tarjetas grises que brillan y `Loading…`; ningún 0 ni ningún botón falso. Nunca más de 10 s sin decir algo |
| Bloqueado | Candado y qué lo abre: `Unlock Swamp first`. Se ve lo que hay detrás |
| Sin dinero | El precio en rojo y cuánto falta: `Need 350 more`. El botón se pulsa y explica; no queda muerto |
| Error | `Something went wrong. Try again.`, el botón vuelve y nada queda a medias |

---

### R001-T116 · Repaso de pantallas: HUD, avisos, tutorial y mundo

- **Línea:** C · **Depende de:** R001-T092, R001-T110, R001-T111 · **Recorte:** no
- **Conducta:** lo que el jugador ve mientras juega, en los tres tamaños y en cada momento del viaje, cumple
  los doce criterios.
- **Verificación:** `lune run tools/check` completo; las capturas finales en
  `.superpowers/sdd/noche/capturas/s7/hud/`

**Archivos:** `UI/Hud/*`, `UI/World/WeightIndicator.luau`, `UI/Primitives/Toast.luau`,
`Config/Copy/{Hud,Refusals}.luau`, `UI/{CartTheme,ThemeGuide}.luau`, `Controllers/TutorialView.luau`,
`tests/client/ScreenStates/Hud.luau`, `tests/shared/Config/Copy.spec.luau`, y los specs de cada pieza.

| Pantalla | Estados que se miran | Bueno es, además de los doce |
|---|---|---|
| Barras y contadores | Sin carga; una dormida; inquieta; seis en el carro con la jaula a la mitad; saldo 0 y 3,2 M | La barra `Sleep` manda: lo primero que se ve al llevar algo. Inquieta tiembla y cambia de color |
| `Capture`, `Calm`, `Sprint` | Nada cerca; bestia al alcance; pulsando; brazos llenos; `Calm` 0; ayudar a otro | El anillo de la captura se ve alrededor del dedo. Sin nada que hacer, `Capture` se apaga y no engaña |
| Marca de peso | `reach`, `tight`, `heavy`; normal, grande y pequeña; cinco juntas | Se distinguen por forma y no solo por color; no se pisan |
| Corral y parcela en el mundo | Cartel propio, ajeno y libre; pila con 0, 10.000 y 2 M; `Train` | Sé cuál es mi parcela desde la plaza |
| Carro | Aparcado, fuera, roto con cuenta atrás, arreglar sin dinero | Roto dice cuánto falta y cuánto cuesta |
| Barrera de bioma | Lejos, cerca, sin dinero, con dinero, sin el bioma anterior | Con dinero late |
| `Second Chance` | Abierta, pedida, sin precio, con seis bestias | No cae sobre el personaje. Sin presión falsa: la cuenta es la real |
| Tutorial | Las siete metas, con flecha cerca y lejos, y el final | Una frase; la flecha se ve contra el cielo y contra el suelo; no se pisa con nada |
| Avisos | `good`, `bad`, tres seguidos, el más largo; cartel `Legendary`; `Welcome back` con 0 y con 1,2 M | Un aviso no tapa una barra. Dos iguales no se apilan. El cartel no sale al que entra tarde |
| Botones de panel y `SettingsButton` (gana su `KeyHint`) | Con dinero para algo, con algo nuevo, con el foco y con teclas | Se sabe cuál abrir sin leer. Punto rojo: algo nuevo en la colección o un premio listo, hasta abrirlo |

- [ ] **Paso 1: pruebas que fallan.** Sembrar los estados en `ScreenStates/Hud.luau` y vaciar `KNOWN` de
  `Layouts.spec`; `Copy.spec`: `it("has words for every refusal of the server")` (recorre los códigos que el
  servidor puede devolver, sacados de `Attacks.all` si ya existe o de una lista en la prueba);
  `it("keeps every button text under 24 characters")`; `Announcement.spec`: `it("does not announce a
  Legendary that has been there a while")`; `Toast.spec`: `it("shows two equal toasts once")`.
- [ ] **Paso 2: capturar** cada estado en los tres tamaños, antes de tocar nada, y anotar en una lista cada
  criterio que falla. **Solo se arregla lo de la lista.**
- [ ] **Paso 3: arreglar,** pasar los textos a `Copy/Hud.luau` y repetir las capturas. Además, con su
  prueba: las marcas de peso solo se repintan si cambian, y `CoinsCounter` suelta el fotograma en cuanto
  termina de contar. Expected:
  `grep -rnE "[tT]ext = [\"\`]" src/client/UI/Hud src/client/UI/World` solo devuelve cadenas vacías.
- [ ] **Paso 4:** `lune run tools/check`. Expected: `check: 6 steps passed`, con `Layouts.spec` entera en verde.
- [ ] **Paso 5: commit** `feat(001): repaso del HUD, los avisos y el tutorial (R001-T116)`.

---

### R001-T095 · Repaso de pantallas: los paneles y sus cinco estados

- **Línea:** C · **Depende de:** R001-T089, R001-T092, R001-T094, R001-T110, R001-T111 · **Recorte:** no
- **Conducta:** los ocho paneles, cada uno con sus cinco estados, en los tres tamaños, cumplen los doce
  criterios. Ningún toque doble compra dos veces ni ninguna confirmación queda armada.
- **Verificación:** `lune run tools/check` completo; las capturas finales en
  `.superpowers/sdd/noche/capturas/s7/paneles/`, agrupadas en una lámina por panel

**Archivos:** `UI/Panels/*`, `Config/Copy/Panels.luau`, `UI/{Theme,ThemeShop,ThemeCollection,ThemeSettings}.luau`,
`UI/Primitives/` (menos las de R001-T116), `tests/client/ScreenStates/Panels.luau`, y los specs de cada panel.
Si corre a la vez que R001-T116, `Theme.luau` es de esta.

| Panel | Vacío | Cargando | Bloqueado | Sin dinero | Error | Además |
|---|---|---|---|---|---|---|
| Corral | Sin bestias: `Go catch a beast!` | Sí | Hueco cerrado con el nivel que lo abre | — | Venta rechazada | 30 bestias; `BIG` y `TINY`; las cuatro mutaciones; confirmar la venta |
| Corral lleno | — | — | — | — | La bestia se fue | Vender la nueva o una del corral; no se cierra por error |
| Mejoras | Todo a 0 | Sí | `Cage` y `Suspension` sin carro | Sí | Sí | Al máximo; antes y después de cada nivel |
| Renacimiento | — | Sí | Falta `Speed`; llevas una bestia | Falta dinero | Sí | Qué se pierde y qué se conserva, en dos columnas; el décimo |
| Biomas | — | Sí | `Canyon` sin `Swamp` | Sí | Sí | Abierto; qué obstáculos tiene |
| Tienda | Todo `Coming soon` | Precio sin llegar | Escalón posterior | — (lo cobra Roblox) | Rechazo | Pase activo; el tope de D105 en el paquete |
| Colección | Ninguna especie | Sí | Bioma sin abrir | — | Sí | Premio listo y cobrado |
| Ajustes | — | Ajustes sin llegar | — | — | — | `Auto` bajado a `Low` por el aparato |

- [ ] **Paso 1: pruebas que fallan.** Sembrar los estados de la tabla en `ScreenStates/Panels.luau`:
  `Layouts.spec` los recorre. En cada spec de panel que compra o vende: `it("sends one request for a double
  tap")`; `it("lets the player try again after a refusal")`; `it("says how many coins are missing")`;
  `it("shows it is loading before the state arrives")`. En `PenPanel` y `RebirthPanel`: `it("forgets an armed
  confirmation when it closes")`. En todos: `it("ignores a broken state")` (NaN, tabla sin campos).
- [ ] **Paso 2: capturar** todo antes de tocar nada y anotar en una lista cada criterio que falla. **Solo se
  arregla lo de la lista.**
- [ ] **Paso 3: arreglar,** pasar los textos a `Copy/Panels.luau` y repetir las capturas. Un arreglo que sirve
  a dos paneles va a la pieza y no se copia. Expected: el `grep` de R001-T116 sobre `UI/Panels` y
  `UI/Primitives` solo devuelve cadenas vacías.
- [ ] **Paso 4:** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5: commit** `feat(001): repaso de los paneles y sus estados (R001-T095)`.

---

### R001-T118 · Herramientas: lo que la puerta aún deja pasar

- **Línea:** B · **Depende de:** R001-T085 · **Recorte:** la primera en salir
- **Conducta:** un error de los que solo se ven tras publicar se ve antes, en la puerta o al publicar.
- **Verificación:** `lune run tools/check` completo y `lune run tools/publish -- staging --dry-run`. **Nunca sin
  `--dry-run`**

**Archivos:** `tools/lib/{Publish,Checks,GameProject}.luau`, `tools/{arch,check,publish}.luau`,
`tools/tests/cases/`, `tests/server/Services/DevToolsWiring.spec.luau`; crear
`tools/lib/ReleaseGuard.luau`.

**Interfaces:** `ReleaseGuard.problems(environment: "staging" | "production", project: string, shop: string):
{ string }`, con el texto de los dos archivos: no hay red ni claves.

- [ ] **Paso 1: pruebas que fallan** en `tools/tests/cases`: rechaza en los dos entornos un proyecto con
  `LoadStringEnabled = true`; rechaza en `production` un `Id = 0` de `Config/Shop`, y lo acepta en `staging`;
  rechaza publicar en `production` si `docs/entorno.md` no tiene su universo; la regla de 50 líneas por
  función avisa también en `tests/` y `State/`; la puerta comprueba formato y linter de `docs/plantillas/` y
  `jest.config`. En `DevToolsWiring.spec`: `it("hands no shortcuts to a published server of any other
  universe")`; `it("gives every prompt its own keys")`.
- [ ] **Paso 2: correr** `lune run tools/tests/arch.test`. Expected: FAIL.
- [ ] **Paso 3: implementar.** Una regla nueva que encuentre más de diez avisos viejos entra como aviso, no como
  error, y se anota la cuenta.
- [ ] **Paso 4:** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5: commit** `chore(001): guardas de publicación y de la puerta (R001-T118)`.

---

### R001-T097 · Evidencia de aceptación E01 a E18

- **Línea:** C · **Depende de:** R001-T089, R001-T090, R001-T093, R001-T095, R001-T113, R001-T116 ·
  **Recorte:** no · **Escenarios:** E01 a E18
- **Conducta:** para cada escenario, qué se vio, dónde y qué falta. Lo que pide personas, un teléfono o un
  lugar publicado queda **PARCIAL** y dice qué hacer; no se simula ni se da por pasado.
- **Archivos:** `acceptance-evidence.md` (entrada «Sprint 7»), `docs/lanzamiento.md` (lista del usuario)

| Escenario | Lo que se comprueba sin nadie | Lo que queda para personas |
|---|---|---|
| E01 | Perfil nuevo en Play, cronometrado, y `Tutorial.spec` | Un niño, en teléfono |
| E02, E03, E04, E13, E14, E15, E16, E17 | Prueba automática **y** jugado en Play, con captura | — |
| E05, E06 | Pruebas con dos sesiones; dos clientes en Studio si «Local Server» arranca sin tocar otros Studio | Dos personas |
| E07, E08 | Pruebas de sesión y ausencia; salir y entrar en Play con el almacén de Studio | Un servidor publicado |
| E09 | `tests/security/` entera | — |
| E10, E18 | `Twice` y una `Rare` salvada con la compra de prueba | Una compra real |
| E11 | Las cifras de Studio de R001-T090 | Android de gama baja con 8 jugadores |
| E12 | Prueba de `Persistence` y dos sesiones de Play | Dos servidores publicados |

- [ ] **Paso 1:** `lune run tools/check` en la rama integrada. Expected: `check: 6 steps passed`; anotar archivos
  y pruebas.
- [ ] **Paso 2: invariantes 1 a 8,** cada uno con el nombre de la prueba que lo cubre; si uno no la tiene, se
  escribe.
- [ ] **Paso 3: recorrido completo en Play,** de perfil nuevo a primer renacimiento sin atajos, y de ahí al
  carro, `Swamp`, `Canyon`, `Legendary` y colección con `DevTools`. Consola de cliente y servidor sin
  errores. Cada fallo se arregla si es de una tarde o se anota con su gravedad.
- [ ] **Paso 4:** la entrada, con PASA, PARCIAL o FALLA y su evidencia por escenario; los de un bloque
  recortado, «fuera del alcance». Copiar la lista de abajo a `docs/lanzamiento.md`.
- [ ] **Paso 5: commit** `docs(001): evidencia de aceptación E01 a E18 (R001-T097)`.

---

### R001-T086, R001-T096 y R001-T098 · Lo que hace el usuario

Nada de esto se hace de noche. En orden; cada punto dice qué lo desbloquea.

**Antes de publicar en pruebas:**
- [ ] Leer D85 a D107 y decir qué cambia.
- [ ] Mirar las láminas de pantallas y las bestias en brazos y en el corral.
- [ ] Aprobar los precios de `docs/precios.md`, con el tope de los paquetes (R001-T072).
- [ ] Dar a la clave de staging permiso de lectura de `DataStore` y hacer los ensayos D64, D74, D79, D92 y D97,
  en ese orden y **antes** de publicar.
- [ ] Crear pases y productos de prueba (R001-T074) y subir iconos y sonidos de la lista (R001-T083).
- [ ] Decir cuál es el teléfono de referencia; medir en él E11 con `docs/rendimiento.md`.
- [ ] Jugar con otra persona E05, E06 y E07, y el control del viaje de cinco viajes cada uno.
- [ ] Probar un mando de verdad.

**R001-T086 · Universo de producción:**
- [ ] Crear la experiencia bajo el grupo, privada, y anotar sus ids en `docs/entorno.md`.
- [ ] Clave de Open Cloud solo para ese universo, guardada como secreto del entorno `production` de GitHub;
  nunca en un archivo ni en el chat.
- [ ] Cuestionario de madurez: sin sangre, sin apuestas; compras sí; objetos de pago al azar, **no**.
- [ ] Servidores de 8 jugadores. «Studio Access to API Services» **desactivado**.
- [ ] Solo horizontal; teléfono, tableta, PC y consola activados.

**R001-T096 · Página del juego:**
- [ ] Buscar otra vez «Don't Wake the Beast» en Roblox; si existe, decidir el nombre antes de seguir.
- [ ] Icono y tres miniaturas con escenas reales; descripción en inglés que nombre solo lo que hay.
- [ ] Traducción automática a español y portugués.

**R001-T098 · Publicar:**
- [ ] Crear los tres pases y los diez productos en producción, llevar los `Id` a `Config.Shop` y comprobar que
  ninguno queda a 0 (`ReleaseGuard`, R001-T118).
- [ ] Tener escrita la vuelta atrás (qué versión, quién y cómo) y dos horas libres después.
- [ ] Pedir la publicación en el chat, para esa ejecución. Después, hacerla pública.
- [ ] Mirar a los 15 min, a la hora y a las 24 h: errores, guardados fallidos (más de un 1 % de las sesiones:
  volver atrás), embudo de entrada y compras con error.

## Autorrevisión de writing-plans

1. **Cobertura.** «Colección»: anotar, premio y panel con probabilidades (T087, T088, T094); «completa con las
   doce» → `isComplete`. «Interfaz»: paneles, textura, estados y animación (T094, T095, T110, T116). «El
   final»: la colección completa la dice `isComplete`; décimo renacimiento y quinto carro son del sprint 5.
   Invariantes: 1 y 4 (T093), 2 (T111, tamaño que viaja con la bestia), 3 (T088), 5 (T087, migración), 6
   (sprint 6), 7 (T111 y T094), 8 (T111, generador propio). E01 a E18 → T097. Del encargo: ajustes (T110),
   paseo (T112), Zzz (T114), brazos (T113), tamaños (T111 y T114), pantalla por pantalla y estados (T095 y
   T116). Sin tarea: ninguna línea.
2. **Tipos entre tareas.** `DrawingSpec`, `Detail`, `setDetail` y `NearBeast.size` nacen en T114 y los usan
   T113, T112, T111 y T110. `Beast.Size`, `PenEntry.size`, `Obtained`, `ClaimState` y `Settings` nacen en T087.
   `SizeRules` (T111) lo usan T089 y sus pruebas. `packCoins` cambia de firma en T089, con sus llamadas de `Grants` y `ShopRows`.
   `Attacks.all` (T093) lo puede leer T116, que no lo espera.
3. **Pasos.** Cada uno nombra pruebas con valores, comando y resultado. Los de Studio dicen qué es bueno. La
   única incógnita, los brazos, tiene prueba previa, tope de tiempo y dos salidas.
4. **Tamaño.** T087 va en tres entregas; T091 y T095 se partieron, T093 soltó los defectos en T115. Ninguna
   tarea espera al usuario.
5. **Foco de revisión.** Cinco fallos, cada uno con su spec y su tarea.
6. **Lo que este plan no sabe:** cómo quedan de verdad los archivos del sprint 6 (paso 7 de R001-T085), si
   `IKControl` mueve los brazos de todos los avatares y si hay audio libre bueno para cada sonido.
