# 001 · Plan detallado del sprint 3: corral y monedas

> **Para agentes:** sub-skill obligatoria: `superpowers:subagent-driven-development` (recomendada)
> o `superpowers:executing-plans`. Los pasos usan casillas (`- [ ]`). Las tareas están en
> [tasks.json](tasks.json) (autoritativo) y [tasks.md](tasks.md); las fichas de tarea del sprint
> están en [plan.md](plan.md#sprint-3--corral-y-monedas) y este archivo las detalla y manda sobre
> ellas en archivos, dependencias y criterios.

**Objetivo:** cobrar monedas en la placa del corral, comprar mejoras con ellas (`Pen`, `Feeder`,
`Calm Kit`, `Soft Grip`) y conservar el progreso entre sesiones con el perfil versión 2, con la
primera mejora antes de 3 min en la simulación.

**Arquitectura:** dos reglas puras nuevas (`EconomyRules`, `UpgradeRules`) más `CoinPileRules`, con
sus números en `Config.Economy`, `Config.Mutations` y `Config.Upgrades`. Tres servicios nuevos:
`Wallet` (único punto que cambia el saldo), `Upgrades` (niveles y efectos) y `Pen` (el corral del
perfil, sus monedas sin cobrar y la placa). Las monedas sin cobrar son, como la barra `Sleep`, una
función del tiempo: valor, instante y ritmo, que el servidor reescribe solo en eventos y el cliente
dibuja con la misma regla y `serverTime` (D53). El perfil guarda la pareja «monedas sin cobrar e
instante de la última liquidación» con la hora Unix (D63). `Trip` delega la entrega en `Pen`. El
cliente lee el estado con `EconomyControls`, dibuja el corral de cada parcela con `PenView` y monta
los paneles con las piezas base.

**Stack:** el de los sprints 1 y 2 (Luau estricto, Rojo 7.7.1, `jest-roblox` en Studio oculto,
luau-lsp, Selene, StyLua, Lune, Wally, ProfileStore, Trove, Signal, piezas propias de interfaz). La
norma es [docs/guia-de-ingenieria.md](../../docs/guia-de-ingenieria.md).

**Spec:** [spec.md](spec.md), «Corral y monedas», «Qué se compra con monedas», «Bestias y
mutaciones», «Volver otro día», «Guardado», escenarios E08, E09, E12 (en su forma general) y E16, y
[decisions.md](decisions.md) (D01–D67; para este sprint pesan D12, D14, D20, D26, D29, D35, D41,
D47, D48, D53, D55, D58, D59 y D62–D67, que escribió esta tarea).

## Restricciones globales

Valen las de [plan.md](plan.md#restricciones-globales) y las del sprint 2. Además, en este sprint:

- **Las monedas cambian solo en `Wallet.change`** (guía, «Datos y compras», 5). Ningún otro módulo
  escribe `profile.coins`, tampoco `DevTools`.
- **El perfil cambia de versión** (1 → 2): migración lineal con su prueba y su fixture, y ensayo en
  el universo de pruebas antes de cerrar el sprint (guía, «Datos y compras», 1, y definición de
  terminado de sprint). Ver [Perfil versión 2 y su migración](#perfil-versión-2-y-su-migración).
- **Nada comprable con monedas tiene azar** (invariante 7). La mutación sale solo al aparecer una
  bestia en el mundo; ninguna compra la toca.
- **Solo horizontal (D51):** pantallas diseñadas, probadas y capturadas en horizontal.
- **Ningún número suelto:** cada número viene de la spec o está en la tabla de
  [valores de partida](#valores-de-partida-del-sprint-3) y vive en `Config`.
- **Texto del jugador en inglés de EE. UU.**; documentación en español; código en inglés.
- **Un `Dnn` por decisión** que cambie código, datos o balance. D62 a D67 ya están escritas; una
  decisión nueva toma la siguiente libre (hoy D68).

## Contexto que deja el sprint 2

Lo que cambia cómo se escriben las tareas. Vale también el [contexto del sprint 1](plan-s2.md#contexto-que-deja-el-sprint-1).

1. **Archivos al borde del límite** (aviso a 300, error a 400): `Trip/init.luau` (299),
   `tests/client/UI/App.spec.luau` (295), `Delivery.spec` (287), `World.spec` (286),
   `Movement.spec` (282), `Carry.spec` (282), `Carry/init.luau` (291), `Trip/Meters.luau` (276),
   `NetRouterChecks.spec` (276), `PlayerStateSyncSend.spec` (276), `Trip/Loose.spec` (265),
   `Types/Context.luau` (256), `TripControls.luau` (255). Una tarea que crece uno de ellos empieza
   partiéndolo o pone sus pruebas en un archivo nuevo; los pasos lo dicen.
2. **La integración continua corre Jest en Open Cloud, sin física ni eventos del `Humanoid`**
   (corridas rojas de `3b6c869` a `b5cc8a7`). Todo evento del motor que use una regla pasa por una
   costura de `deps`, como `deps.humanoidEvents`. Por eso la placa de cobro se detecta por la
   posición que ve el servidor (D62) y no con `Touched`.
3. **El arnés del servidor** (`tests/server/ServerHarness.luau`) arranca los servicios en el orden de
   `Main`; `h.store:seed("Player_<UserId>", data)` deja un perfil guardado antes de `enter`, y el
   `FakeClock` empieza en 1000 y da `clock` y `serverTime`. Desde R001-T035 da también `wallTime`,
   que es `WALL_START + h.clock:now()` con `WALL_START = 1765000000`: una hora Unix realista, para
   que un `settledAt` de horas atrás siga siendo positivo y pase `ProfileRules.validate`. Se expone
   como `h.wallNow(): number`.
9. **Specs que arrancan su propia lista de módulos** (`modules = { … }`): `DevTools.spec` (con
   `FakeTrip`), `Movement.spec` y `Movement/Watch.spec` (con `FakeTrip`), `World.spec`,
   `World/Map.spec`, `Beasts.spec`, `Beasts/Population.spec`, `NetRouter.spec` y
   `NetRouterChecks.spec`. Una tarea que hace que un módulo de esa lista llame a uno nuevo por `ctx`
   añade a la lista lo que hace falta; los pasos lo dicen.
4. **`NetRouter` avisa de cada acción declarada sin manejador** un instante después de arrancar.
   Entre R001-T035 y las tareas que registran `SellBeast`, `ResolveFullPen` y `BuyUpgrade`, el
   servidor escribe esos tres avisos: es lo esperado.
5. **En Studio, el agente mueve personajes desde el servidor** con `Movement.teleport` (el vigía no
   lo cuenta, D57). Pisar la placa en Studio es un `Movement.teleport` al centro de la placa.
6. **Las acciones del juego las crea el servidor (D61).** Este sprint no añade ninguna
   `InputAction`: los paneles se abren con botones.
7. **Iconos y sonidos** se dibujan con `assets/ui/make-icons.ps1` y se suben con `upload_image` del
   MCP de Roblox Studio (R001-T031); un identificador vacío deja la inicial y la tarea no se
   bloquea.
8. **Signal llama primero a la conexión más nueva (D47):** un servicio puede enterarse de una sesión
   lista antes que otro. Cada consulta por sesión (`Upgrades.levelOf`, `Wallet.balanceOf`) lee el
   perfil y no depende de que otro servicio haya preparado algo.

## Precondiciones y riesgos

Siguen abiertos los bloqueantes del cierre del sprint 2 (`acceptance-evidence.md`): teléfono de
referencia, firmas de D40, kit FOLK (R001-T009), protocolo de varios clientes del sprint 2,
recorrido táctil de `Capture`, salto con carga en un personaje real y control del viaje. Son
trabajo de personas y no tareas de este plan; el control del viaje decide si los números de `Meadow`
cambian, y los precios de este plan se ajustan con ellos en `docs/balance.md`.

| # | Lo que hace falta | Quién | Qué bloquea en el sprint 3 |
|---|---|---|---|
| 1 | Añadir a la clave `dwtb-staging` los permisos `universe-datastores.objects:read` y `universe-datastores.versions:list` (aplazado del sprint 1, «Repetir el ensayo de guardado…») | Usuario, una sola vez | Leer el perfil por Open Cloud en el ensayo de la migración (R001-T039) |
| 2 | Una cuenta de prueba con un perfil versión 1 en staging (el del usuario tiene 9 bestias, D41) | Usuario | Ensayo de la migración |
| 3 | Dos personas con Studio para el protocolo de varios clientes | Equipo | Visitar un corral ajeno y E09 con dos clientes (R001-T044) |
| 4 | Aprobar el texto nuevo de sesión movida (pregunta 3) | Usuario | R001-T102 usa la propuesta hasta entonces |

Riesgos del sprint:

- **Una versión anterior no lee un perfil versión 2.** `ProfileRules` rechaza una versión más nueva
  que la del servidor y expulsa al jugador con su perfil intacto. Tras el ensayo de R001-T039 no se
  publica en staging ninguna versión anterior a R001-T035. Y al revés: ninguna rama con R001-T035
  se publica en staging antes del paso 6.1 de R001-T039 (la lectura del perfil versión 1), o el
  ensayo pierde su perfil de partida.
- **Publicar no reinicia los servidores que ya corren.** En el ensayo, un jugador puede caer en un
  servidor viejo que no lee la versión 2 y lo echa con «We couldn't load your data». R001-T039
  reinicia los servidores del universo tras publicar.
- **Ocho corrales llenos a la vista.** `PenView` dibuja solo los corrales a `PenViewDistance` de la
  cámara, y R001-T044 mide el peor caso (ver [rendimiento](#mundo-worldlayout-y-configworld)).
- **Los precios son de partida.** La simulación de R001-T043 solo fija la primera mejora; el ritmo
  hacia el primer renacimiento lo mide el sprint 4 con estos mismos precios.
- **Tres días para catorce tareas.** Si el tiempo no alcanza, sale primero el pulido visual de
  R001-T041 (escala de la pila y destello del cobro) y R001-T103; nunca reglas ni guardado.

## Conflictos

Lo que una ficha de `plan.md` dice y choca con la spec, con una decisión o con el código real. Las
fichas de `plan.md` y `tasks.json` ya están corregidas; la columna «Resolución» es lo que se hizo.

| # | Ficha | Conflicto | Resolución |
|---|---|---|---|
| C1 | R001-T037, R001-T038 | Nombran `src/server/Services/Trip.luau`; desde R001-T027 el servicio es la carpeta `Services/Trip/` | Las fichas apuntan a `Trip/init.luau`, `Trip/Delivery.luau` (nuevo), `Trip/Meters.luau` y `Trip/Calm.luau` |
| C2 | R001-T040 | Nombra `Services/Beasts.luau`; desde R001-T028 es la carpeta `Services/Beasts/` | La ficha apunta a `Beasts/init.luau`, `Beasts/Models.luau` y `Beasts/Population.luau` |
| C3 | R001-T041 | Nombra `Services/World.luau`; desde R001-T029 es la carpeta `Services/World/` | La ficha apunta a `World/init.luau`, `World/Map.luau` y `World/PenShow.luau` (nuevo) |
| C4 | R001-T039 | Nombra `tests/fixtures/profile-v1.json`; el fixture de la versión 1 existe desde el sprint 1 como `tests/fixtures/ProfileV1.luau` (Luau, porque Jest corre en Roblox) | Se usa `ProfileV1.luau` sin tocarlo y se añade `ProfileV2.luau` |
| C5 | R001-T035, R001-T037 | Declaran la acción `CollectCoins` y piden rechazarla «desde lejos de la placa»; la spec dice «las cobra pasando por una placa» | El servidor detecta la placa con la posición que ve, como la zona de entrega, y no hay acción (D62). El rechazo por distancia (E09) lo cubren `ResolveFullPen` y la entrega, y la repetición por `opId` (foco 2 de `plan.md`), `SellBeast`, `ResolveFullPen` y `BuyUpgrade`: la entrega no es una acción y no lleva `opId` |
| C6 | R001-T035, R001-T036, R001-T038 | `Config.Economy` y `Config.Mutations` son de R001-T036 y `Config.Upgrades` de R001-T038, pero R001-T037 (Pen) y R001-T040 (línea B) los leen antes | R001-T035 escribe los tres `Config` con todos los valores del sprint, como hizo R001-T023 (C3 del sprint 2); R001-T036 y R001-T038 solo escriben reglas |
| C7 | R001-T035, R001-T039 | R001-T035 pide el tipo `Profile` versión 2, pero un tipo nuevo obliga a cambiar la plantilla y la versión, que eran de R001-T039 | R001-T035 hace el esquema entero de la versión 2: tipo, plantilla, `CURRENT_VERSION = 2`, la migración 1 → 2 con su prueba y el fixture `ProfileV2`. R001-T039 valida el perfil en profundidad, ensaya la migración en staging y cierra los huecos de guardado |
| C8 | R001-T039 | «Al cargar, las monedas sin cobrar suman lo producido en la ausencia» y «Al cerrarse el servidor… las monedas sin cobrar se guardan» son conducta de `Pen`, de la línea A | Pasan a R001-T037 (Pen). «Comprar una mejora y vender una bestia piden un guardado» pasa a R001-T038 y R001-T037. El recorrido publicado de E08 pasa a R001-T044, que tiene las dos líneas integradas |
| C9 | R001-T035 | La ficha lista las claves `coins`, `pen`, `uncollected` y `upgrades` | Se añaden `penCapacity`, `fullPen` y `offlineEarned` (corral lleno y aviso de regreso) |
| C10 | R001-T036 | Firmas `rate(beasts, feederLevel, multipliers)` y `accrued(stored, rate, last, now)` | `rate(entries, feederLevel, bonus)` con `bonus` un único factor (pases en el sprint 6) y `accrued(state, now)` sobre un `Uncollected`, como `SleepRules.meterAt` |
| C11 | R001-T040 | Depende de R001-T036 por `Config.Mutations`, que ahora escribe R001-T035 (C6) | Depende de R001-T035 y R001-T039 |
| C12 | R001-T041 | Necesita la señal `Pen.PenChanged` y lo que `Pen` publica, de R001-T037 (línea A) | Depende también de R001-T037 |
| C13 | R001-T042 | «Capturas en teléfono vertical y horizontal»; D51 fija solo horizontal | Capturas solo en horizontal |
| C14 | R001-T037, R001-T041, R001-T044 | E16 y la captura de R001-T041 piden 10.000 monedas sin cobrar; nada las da en Studio sin esperar casi una hora | `DevTools` añade un segundo aviso, «Add 10,000 coins», que suma monedas sin cobrar por `Pen.credit`: R001-T035 declara `DevTools.addCoins` y R001-T037 la llena |
| C15 | R001-T044 | No depende de las tareas nuevas | Depende también de R001-T103, que cierra la línea C antes de la simulación |
| C16 | R001-T042 | Depende solo de R001-T035, pero muestra `{rate}/s`, `Sell for {value}` y el precio del nivel siguiente, que calculan `EconomyRules` (R001-T036) y `UpgradeRules` (R001-T038) | Depende también de R001-T036 y R001-T038. Su entrega 1 (estado, contador, botones, aviso) no los usa y puede adelantarse sin commit |
| C17 | R001-T043 | La simulación tira mutaciones con `SpawnRules.rollMutation` (R001-T040) | Depende también de R001-T040 |
| C18 | R001-T039 | La ficha pide guardar sin esperar al periódico y el cierre con 30 s; R001-T102 cambia además los plazos de carga y el texto de sesión terminada, que fijaban D47 y D41 | Se anota como D68 |

## Decisiones de este plan

Escritas en `decisions.md` con este archivo (R001-T034): D62 a D67 en su primer commit y D68 en el
de los hallazgos de su revisión. Las tareas las cumplen.

| Decisión | Regla en una línea | La implementa |
|---|---|---|
| D62 · El cobro lo detecta el servidor en la placa | Sin acción `CollectCoins`; el dueño cobra la parte entera de lo acumulado al entrar en su placa y, mientras sigue en ella, como mucho cada 0,5 s; nada si la parte entera es 0; placa junto a la zona de entrega | R001-T035 (placa), R001-T037 (cobro) |
| D63 · Monedas sin cobrar como función del tiempo | En la sesión, `{ value, at, rate }` con `serverTime`; en el perfil, `uncollected` y `settledAt` con `deps.wallTime` (hora Unix, obligatoria); la pareja del perfil se pone al día cada 60 s, así que lo hecho en línea no se pierde al cerrar; ausencia con tope de 7.200 s; venta = 60 s de la producción de la bestia, entera | R001-T035, R001-T036, R001-T037 |
| D64 · Perfil versión 2 y su migración | Campos `coins`, `uncollected`, `settledAt` y `upgrades`; la migración 1 → 2 solo rellena lo que falta; `migrate` rellena lo anidado antes de validar; especie y mutación conocidas; un corral por encima de su capacidad conserva todas sus bestias | R001-T035, R001-T039 |
| D65 · Mejoras: precios, efectos y reglas de compra | Tabla de precios de partida; orden de rechazo `max_level`, `needs_cart`, `no_coins`; `Calm Kit` da su carga al momento; `Soft Grip` vale para lo que se carga después | R001-T035, R001-T038 |
| D66 · Corral lleno y venta | La bestia que no cabe espera en brazos en la zona; `ResolveFullPen` con índice 0 vende la que llega y con otro índice solo si, vendida esa, la que llega cabe (si no, `still_full`); `SellBeast` desde cualquier sitio, con especie y mutación como guarda | R001-T037 |
| D67 · Mutaciones al aparecer | La tira `Population` al poblar un punto, de la más rara a la más común; `Beasts.spawn` no tira; la mutación se ve en el mundo, en brazos y en el corral | R001-T040 |
| D68 · Carga del perfil: plazos y mensajes por causa | 90 s por intento, 5 s entre intentos que fallan al momento, sin reintento con el almacén cerrándose; mensaje de cierre (el de D41) y de sesión movida (pendiente del visto bueno del usuario). Modifica D47 y D41 | R001-T102 |

## Preguntas abiertas para el equipo

Ninguna bloquea empezar; cada una tiene la opción que el plan toma mientras tanto.

1. **Precios de partida de las mejoras** ([tabla](#mejoras-r001-t035-y-r001-t038)). El plan los fija
   para que la primera mejora llegue hacia los 90 s; el ritmo hacia el primer renacimiento lo mide
   el sprint 4. ¿Sirven como punto de partida?
2. **Vender desde el panel en cualquier sitio** (D66). El plan lo permite: el corral es del perfil y
   vender lejos no da ventaja. ¿O se pide estar en el propio corral?
3. **Texto de sesión movida.** D41 fijó «Your session on this server ended. Your progress is safe.
   Please rejoin.» para todo fin de sesión. Cuando otro servidor toma el perfil, lo hecho desde el
   último guardado se pierde, así que R001-T102 propone «Your game was opened on another server.
   Please rejoin.» y deja el texto de D41 para el cierre del servidor. Hace falta el visto bueno del
   usuario.
4. **Monedas de otros corrales a la vista.** El plan dibuja la pila y el rótulo de todos los
   corrales, como las bestias (spec: «cualquiera puede acercarse a ver»). ¿Se prefiere ver solo la
   propia?
5. **¿El valor de venta incluye `Feeder`, `2x Coins` y `VIP`?** El plan paga solo la producción de
   la bestia (especie por mutación, D63).
6. **Perfiles por encima de la capacidad.** El plan los conserva enteros y, con el corral lleno,
   solo deja vender si la que llega cabe después (`still_full`, D66). ¿Se prefiere dejar vender para
   hacer sitio aunque la que llega no quepa todavía, o recortar el corral en la migración?
7. **Cobro único al pisar la placa o continuo mientras se está en ella**, y si el destello del cobro
   lo ven también los demás jugadores. El plan cobra al entrar y cada 0,5 s mientras se sigue en
   ella (D62), y el destello lo dibuja cada cliente que ve la parcela.
8. **Aspecto de las mutaciones** (D67: acento de color en `Neon`): pendiente del visto bueno, como
   las demás decisiones de identidad visual.
9. **Cierre del sprint sin teléfono de referencia.** Si el teléfono sigue sin elegir, el nivel 3 y
   la medición de R001-T044 quedan pendientes otra vez. ¿Se cierra el sprint así, como el 2?

## Foco de revisión

Fallos que la spec implica y que ningún escenario ejerce. Cada uno tiene su prueba en la tarea
indicada.

1. **Un perfil con más bestias que su capacidad** (la versión 1 no tenía tope y `DevTools` añadía
   sin límite): carga con todas, el corral no acepta otra hasta bajar de la capacidad, y con 12 de
   10 vender una del corral para la que llega se rechaza con `still_full` sin tocar nada, porque
   seguiría sin caber; vender la que llega sí se puede. Pruebas en R001-T037.
2. **El reloj de pared va hacia atrás o `settledAt` está en el futuro** (otro servidor con la hora
   adelantada): lo producido en la ausencia es 0 y el saldo nunca baja. Pruebas en R001-T036 y
   R001-T037.
3. **Comprar `Feeder` con monedas sin cobrar acumulándose:** lo producido antes de la compra cuenta
   al ritmo viejo y lo de después al nuevo. Prueba en R001-T038.
4. **El jugador sale con una bestia esperando en el corral lleno:** la bestia queda suelta como
   cualquier carga, `fullPen` se borra y no se vende nada. Prueba en R001-T037.
5. **Dos compras seguidas con `opId` distinto y saldo para una sola:** la segunda se rechaza con
   `no_coins` y el saldo nunca es negativo. Prueba en R001-T038.

## Valores de partida del sprint 3

«Spec» quiere decir que el número sale de la spec o de la guía; «partida» es un valor de partida del
constructor, que `docs/balance.md` recoge y el balance puede cambiar. Todos viven en `Config` y los
escribe R001-T035 (C6).

### Corral y monedas (`Config.Economy`)

| Valor | Número | Origen |
|---|---|---|
| `PenStart`, `PenMax` | 10, 30 | Spec |
| `OfflineCapSeconds` | 7.200 | Spec |
| `SellSeconds` | 60 | Spec |
| `MaxDrawnCoins` | 20 | Spec |
| `CoinsPerDrawnCoin` (monedas que vale cada moneda dibujada hasta llegar a 20) | 10 | Partida |
| `CoinScaleStep`, `MaxCoinScale` (cuánto crece cada moneda dibujada por cada potencia de 10 por encima de 200, y su tope) | 0,5, 3 | Partida |
| `CollectEverySeconds` (cada cuánto cobra como mucho quien sigue sobre su placa, D62) | 0,5 | Partida |
| `CheckpointSeconds` (cada cuánto `Pen` pone al día la pareja `uncollected`/`settledAt` del perfil, D63) | 60 | Partida: lo que se pierde, como mucho, si el servidor se cae sin cerrar |

Fórmulas (R001-T036, R001-T041):

- `beastRate(entry) = coinsPerSecond(especie) × Coins(mutación)` (1 sin mutación).
- `rate(entries, feederLevel, bonus) = Σ beastRate × (1 + Feeder.Step × feederLevel) × bonus`.
- `accrued({ value, at, rate }, now) = value + rate × max(0, now − at)`, sin tope.
- `offline(rate, last, now) = rate × clamp(now − last, 0, OfflineCapSeconds)`; con `last = 0`
  (nunca liquidado), 0.
- `sellValue(entry) = math.floor(SellSeconds × beastRate(entry))`: ni `Feeder` ni pases (D63). El
  saldo es siempre entero; `Validate` comprueba además que `coinsPerSecond` de cada especie es
  entero.
- Pila: `count = 0` con menos de 1 moneda; si no, `min(MaxDrawnCoins, ceil(value / CoinsPerDrawnCoin))`.
  `scale = clamp(1 + CoinScaleStep × log10(max(1, value / (MaxDrawnCoins × CoinsPerDrawnCoin))), 1, MaxCoinScale)`:
  1 hasta 200 monedas, 1,85 con 10.000 y 3 desde unos 2.000.000.

Lo que producen las cuatro especies de `Meadow` (D54) y lo que vale venderlas:

| Especie | `coinsPerSecond` | Venta | Con `Golden` (×2) | Con `Crystal` (×4) | Con `Shadow` (×8) |
|---|---|---|---|---|---|
| `meadow_common` | 1 | 60 | 120 | 240 | 480 |
| `meadow_uncommon` | 3 | 180 | 360 | 720 | 1.440 |
| `meadow_rare` | 8 | 480 | 960 | 1.920 | 3.840 |
| `meadow_epic` | 20 | 1.200 | 2.400 | 4.800 | 9.600 |

### Mutaciones (`Config.Mutations`)

| Mutación | `Chance` | `Coins` | Origen | Color de acento (`Config.BeastLook.Mutations`, partida) |
|---|---|---|---|---|
| `Golden` | 0,05 | 2 | Spec | `Color3.fromRGB(255, 200, 40)` |
| `Crystal` | 0,01 | 4 | Spec | `Color3.fromRGB(120, 230, 255)` |
| `Shadow` | 0,002 | 8 | Spec | `Color3.fromRGB(90, 40, 140)` |

La tirada (R001-T040) usa un número `r` de `Random:NextNumber()`: `Shadow` si `r < 0,002`;
`Crystal` si `r < 0,012`; `Golden` si `r < 0,062`; nada en otro caso (D67).

### Mejoras (R001-T035 y R001-T038)

Niveles máximos y efectos: spec. Precios: partida (D65), para que la primera mejora llegue hacia los
90 s (R001-T043) y el precio crezca con el nivel. `Cage` y `Suspension` existen ya, bloqueadas hasta
tener carro; sus precios se revisan en el plan del sprint 5.

| Mejora (`Name`) | En pantalla | Niveles | `Step` por nivel | Efecto (texto en pantalla) | Precios en monedas, nivel 1 a máximo |
|---|---|---|---|---|---|
| `Pen` | Pen | 4 | 5 | `+5 pen space` | 400, 1.200, 3.600, 10.000 |
| `Feeder` | Feeder | 5 | 0,10 | `+10% coins` | 100, 300, 900, 2.700, 8.000 |
| `CalmKit` | Calm Kit | 3 | 1 | `+1 Calm charge` | 150, 600, 2.400 |
| `SoftGrip` | Soft Grip | 5 | 0,05 | `Sleep drains 5% slower` | 120, 360, 1.080, 3.240, 9.720 |
| `Cage` | Cage | 5 | 25 | `+25 cage health` | 800, 2.400, 7.200, 21.600, 64.800 |
| `Suspension` | Suspension | 5 | 0,10 | `Bumps hurt 10% less` | 600, 1.800, 5.400, 16.200, 48.600 |

- `Config.Economy.CalmChargesMax = 5` (spec: «hasta 5»; fuera de `Config.Upgrades`, que solo tiene
  las seis mejoras): `calmCharges(nivel) = min(CalmCharges + Step × nivel, CalmChargesMax)`, 2 a 5.
- Capacidad del corral: `PenStart + Pen.Step × nivel`, 10 a 30, y `Validate` comprueba que el
  máximo da `PenMax`.
- `Feeder` suma: 5 niveles dan +50 %. `Soft Grip` suma: 5 niveles dan −25 % de ritmo de barra.

### Mundo (`WorldLayout` y `Config.World`)

| Valor | Número | Origen |
|---|---|---|
| Placa de cobro: centro | `x = origin.x + 0,4 × PlotWidth` (+16 studs), `z = 0,5 × PlotDepth` (25) | Partida (D62): a la derecha de la zona de entrega, que ocupa ±12 studs |
| Placa de cobro: tamaño | `0,15 × PlotWidth` por `0,12 × PlotDepth` (6 × 6 studs) | Partida |
| `PenColumns`, `PenRows` (rejilla de sitios del corral a la vista) | 6, 5 (30 sitios, a 4,3 × 3,6 studs) | Partida |
| `PenViewDistance` (studs de la cámara al centro de un corral para dibujar sus bestias y su pila; el propio se dibuja siempre) | 120 | Partida: tres anchos de parcela (`PlotWidth` = 40) |

Rendimiento: con 8 jugadores, 8 corrales de 30 bestias son 240 modelos, más que lo que el mundo
pinta hoy. `PenView` dibuja solo los corrales a menos de `PenViewDistance` y el propio, y quita el
modelo de un corral que se aleja. R001-T044 mide en Studio el peor caso que puede ver un jugador
(los corrales a su alcance llenos y con 10.000 monedas cada uno) con el MicroProfiler, con la
rutina y las metas del informe 05 (guía, «Rendimiento»); el dispositivo base sigue pendiente. Si
no alcanza, baja `PenViewDistance` antes de cerrar.

### Guardado (`Config.Persistence`, R001-T102)

| Valor | Número | Origen |
|---|---|---|
| `LoadAttempts` | 3 | Ya en `Config` (D47) |
| `LoadAttemptSeconds` | 90 (antes 60) | Partida: 45 s del robo de sesión de ProfileStore más 45 de margen |
| `LoadRetrySeconds` (espera entre dos intentos que fallan al momento) | 5 | Partida |

### Interfaz (`Theme.Panels`, R001-T042)

| Valor | Número | Origen |
|---|---|---|
| `ConfirmSeconds` (cuánto espera la confirmación de vender) | 3 | Partida |
| `CountSeconds` (cuánto tarda el contador en llegar al saldo nuevo) | 0,4 | Partida |

### Red (R001-T035)

| Acción | Argumentos | `rate` | `mutating` |
|---|---|---|---|
| `SellBeast` | `index` entero de 1 a `PenMax`; `species` id; `mutation` opcional, una de `Golden`, `Crystal`, `Shadow` | `{ 4, 2 }` (partida) | sí |
| `ResolveFullPen` | `index` entero de 0 a `PenMax` (0 = la que llega); `species`; `mutation` opcional | `{ 4, 2 }` (partida) | sí |
| `BuyUpgrade` | `name`, una de las seis mejoras | `{ 4, 2 }` (partida) | sí |

Códigos de rechazo: `SellBeast` → `no_such_beast`; `ResolveFullPen` → `too_far`,
`nothing_waiting`, `no_such_beast`, `still_full` (con índice ≥ 1, si vendida esa bestia el corral
sigue sin sitio para la que llega: `#beasts − 1 ≥ capacidad`); `BuyUpgrade` → `max_level`,
`needs_cart`, `no_coins`.

### Claves de estado (R001-T035)

| Clave | Valor | La escribe |
|---|---|---|
| `coins` | número, el saldo | `Wallet` |
| `pen` | `{ PenEntry }` (ya existía; ahora se publica también al estar lista la sesión) | `Pen` |
| `penCapacity` | número | `Pen` |
| `uncollected` | `Uncollected` = `{ value, at, rate }`, `at` en `serverTime` | `Pen` |
| `upgrades` | `UpgradeLevels`, un nivel por mejora | `Upgrades` |
| `fullPen` | `PenEntry` de la bestia que espera; borrada si no espera ninguna | `Trip` |
| `offlineEarned` | número: lo que el corral produjo en la ausencia, una vez al cargar | `Pen` |

## Perfil versión 2 y su migración

La guía pide versión, migraciones lineales con prueba y fixture, y ensayo antes de cerrar el sprint.
Este sprint hace la primera migración real.

| Campo | Versión 1 | Versión 2 | Valor nuevo |
|---|---|---|---|
| `version` | 1 | 2 | — |
| `createdAt` | sí | sí | — |
| `beasts` (`{ species, mutation? }`) | sí | sí, el corral | — |
| `coins` | — | número ≥ 0 | 0 |
| `uncollected` | — | número ≥ 0 | 0 |
| `settledAt` | — | hora Unix de la última liquidación; 0 = nunca | 0 |
| `upgrades` | — | `{ Pen, Feeder, CalmKit, SoftGrip, Cage, Suspension }`, enteros de 0 a su máximo | todos 0 |

- **Migración 1 → 2** (`ProfileRules` `MIGRATIONS[1]`, R001-T035): pone cada campo nuevo solo si
  falta y nunca toca `beasts`. Así es idempotente: un perfil que ya tuviera alguno de esos campos lo
  conserva. `migrate` ya trabaja sobre una copia y solo la vuelca si todo terminó (D47). Hoy
  `migrate` solo rellena los campos de primer nivel desde la plantilla; desde R001-T039 rellena
  también lo anidado que falte (por ejemplo `upgrades.Cage` en un perfil con `upgrades` a medias),
  igual que `Reconcile`, y valida después: un perfil sin un nivel no se rechaza, se completa.
- **Fixtures:** `tests/fixtures/ProfileV1.luau` no se toca (lo que guardaba la versión 1);
  `tests/fixtures/ProfileV2.luau` es lo que guarda la versión 2, para la migración 2 → 3 del sprint 4.
- **Validación** (R001-T039): `ProfileRules.validate(profile)` comprueba lo anidado, que hoy nadie
  mira: niveles enteros en su rango, `coins`, `uncollected` y `settledAt` finitos y no negativos,
  cada bestia con una `species` que `BeastRegistry.has` conoce y una `mutation` ausente o de
  `Config.Mutations`. Un perfil que no pasa no se carga: el jugador sale con su perfil intacto,
  como con una versión que no se lee. Así ninguna regla (`EconomyRules.beastRate` lanza con una
  especie desconocida) recibe un perfil roto.
- **Corral por encima de su capacidad:** un perfil versión 1 puede tener más de 10 bestias. Se
  conservan todas (D64); el corral no acepta otra hasta bajar de la capacidad.
- **Ensayo** (R001-T039, con una persona): leer por Open Cloud el perfil versión 1 de la cuenta de
  prueba en staging, publicar la rama con `lune run tools/publish -- staging`, reiniciar los
  servidores del universo (Open Cloud; la llamada se comprueba antes en la documentación con la
  skill `rbx-open-cloud-usage`, y si no hay ninguna, se espera a que no quede ningún servidor viejo
  en la lista del lugar), entrar, comprobar
  que el perfil pasa a versión 2 con las mismas bestias y todo lo nuevo a 0, entregar y cobrar,
  salir, volver en otro servidor y comprobar que el saldo sigue. Se anotan los conteos de cada
  recorrido en `trials/D64-migracion-perfil-v2.md` (aplazado «Repetir el ensayo de guardado con
  conteos…»).
- **Vuelta atrás:** un servidor de la versión 23 del lugar de staging o anterior (la que publicó el
  sprint 2) rechaza un perfil versión 2 y lo deja intacto. No se publica en staging una versión
  anterior a R001-T035 después del ensayo, ni una con R001-T035 antes de su paso 6.1.

## Líneas y dependencias

| Línea | Tareas, en orden |
|---|---|
| A | R001-T034, R001-T035, R001-T036, R001-T037, R001-T038 |
| B | R001-T102, R001-T039, R001-T040, R001-T041 |
| C | R001-T101, R001-T042, R001-T103, R001-T043, R001-T044 |

| Tarea | Depende de | Cambio frente a `plan.md` |
|---|---|---|
| R001-T035 | R001-T034 | — |
| R001-T101 (nueva) | R001-T035 | Nueva: declara `Movement.PutBack` en R001-T035 |
| R001-T102 (nueva) | R001-T034 | Nueva |
| R001-T036 | R001-T035 | — |
| R001-T037 | R001-T036 | — |
| R001-T038 | R001-T037 | — |
| R001-T039 | R001-T035, R001-T102 | + R001-T102 (los dos tocan `Persistence`) |
| R001-T040 | R001-T035, R001-T039 | − R001-T036, + R001-T035 (C11) |
| R001-T041 | R001-T040, R001-T037 | + R001-T037 (C12) |
| R001-T042 | R001-T035, R001-T036, R001-T038 | + R001-T036, + R001-T038 (C16) |
| R001-T103 (nueva) | R001-T035, R001-T101 | Nueva |
| R001-T043 | R001-T042, R001-T038, R001-T040 | + R001-T040 (C17) |
| R001-T044 | R001-T043, R001-T041, R001-T038, R001-T103 | + R001-T103 (C15) |

El primer día arrancan R001-T035 (línea A) y R001-T102 (línea B), que no comparten archivos; la
línea C empieza con R001-T101 en cuanto la entrega 2 de R001-T035 está en la rama. R001-T042 puede
preparar su entrega 1 con R001-T035, pero su ficha espera a R001-T036 y R001-T038 (C16).

Archivos que dos líneas podrían tocar a la vez, y quién los toca:

- `src/shared/Types/Context.luau` y `Types/Deps.luau`: R001-T035 y después R001-T039 (añade
  `PlayerSession.markEnded` en `Context` y `ServerDeps.profileStoreEvents` en `Deps`). Ninguna otra
  tarea del sprint cambia esos tipos.
- `src/server/Main.server.luau` y `tests/server/ServerHarness.luau`: R001-T035 y después R001-T039.
- `src/server/Services/PlayerSession.luau`: R001-T102 y después R001-T039, los dos en la línea B.
- `src/server/Services/Persistence.luau`: R001-T102 y después R001-T039 (línea B).
- `src/server/Services/Trip/`: R001-T037 y después R001-T038 (línea A; R001-T038 parte `Meters` en
  `Meters` y `Holds`).
- `src/server/Services/Beasts/` y `Controllers/BeastView/`: R001-T035 (firma con `mutation`) y
  después R001-T040.
- `src/server/Services/World/` y `Rules/WorldLayout.luau`: R001-T035 (placa) y después R001-T041.
- `src/server/Services/Movement/` y `Hazards.luau`: R001-T035 (señal `PutBack`) y después R001-T101.
- `src/shared/Infra/StateKeys.luau`: R001-T035; R001-T103 no lo toca.
- `src/server/Services/DevTools.luau`: R001-T035 (relleno de `addCoins`) y después R001-T037.
- `docs/balance.md`: solo R001-T043.

---

### R001-T034 · Plan detallado del sprint 3

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T033 · **Recorte:** no
- **Conducta:** este documento.
- **Verificación:** autorrevisión de writing-plans hecha (al final de este archivo)

**Archivos:**
- Crear: `specs/001-lanzamiento/plan-s3.md`
- Modificar: `specs/001-lanzamiento/tasks.json`, `specs/001-lanzamiento/tasks.md`,
  `specs/001-lanzamiento/plan.md` (tabla de líneas y fichas del sprint 3) y
  `specs/001-lanzamiento/decisions.md` (D62 a D68)

- [x] **Paso 1:** leer el sprint 2 (código de `main` en `78be3e1`, decisiones, evidencia) y escribir
  este plan.
- [x] **Paso 2:** registrar R001-T101, R001-T102 y R001-T103, corregir fichas y dependencias en
  `tasks.json`, `tasks.md` y `plan.md`, y escribir D62 a D67.
- [x] **Paso 3:** autorrevisión de writing-plans.
- [x] **Paso 4:** `lune run tools/check -- --fast` y `lune run tools/check`. Expected:
  `check: 6 steps passed`.
- [x] **Paso 5: commit** `docs(001): plan detallado del sprint 3 (R001-T034)`.
- [x] **Paso 6:** revisión con contexto limpio y commit de sus correcciones
  (`docs(001): hallazgos de la revisión del plan del sprint 3 (R001-T034)`: D68, C16 a C18 y las
  fichas de R001-T035 a R001-T044).
- [ ] **Paso 7:** subir el plan a Linear (hito `001·S3`, R001-T101 a R001-T103 nuevas, bloqueos
  nuevos) como pide `AGENTS.md`, y anotar aquí los identificadores de las tres issues nuevas.
- [ ] **Paso 8:** los tres desarrolladores leen este plan; con eso el alcance del sprint queda
  fijado. **Pendiente: solo pueden hacerlo ellos.**

---

### R001-T035 · Contratos del sprint 3: acciones, claves de estado, tipos y módulos

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T034 · **Recorte:** no
- **Conducta:** declara todo lo que las tareas del sprint comparten, para que cada una toque solo sus
  archivos, y hace el esquema del perfil versión 2 entero (C7). Lo que crece de un servicio existe
  como función de relleno que cumple su tipo.
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores en la consola, salvo
  los tres avisos esperados de acciones sin manejador
- **Entregas:** tres commits, cada uno con la puerta completa y su revisión con contexto limpio
  antes del siguiente: (1) tipos, `Config`, acciones, claves y perfil versión 2 (pasos 1 a 5 sobre
  esos archivos); (2) esqueletos de servicios, placa, `Main` del servidor y su arnés; (3)
  esqueletos de cliente, `App.screens`, `Main` del cliente y su arnés. Las otras líneas esperan a la
  entrega que necesitan: R001-T102 a ninguna; R001-T036 a la 1; R001-T101, R001-T037 y R001-T039 a
  la 2; R001-T042 a la 3.

**Archivos:**
- Crear: `src/shared/Types/Session.luau`, `src/shared/Types/Deps.luau`, `src/shared/Types/Economy.luau`,
  `src/shared/Config/Economy.luau`, `src/shared/Config/Mutations.luau`,
  `src/shared/Config/Upgrades.luau`, `src/shared/Infra/Format.luau`,
  `src/server/Services/Wallet.luau`, `src/server/Services/Upgrades.luau`,
  `src/server/Services/Pen/init.luau`, `src/client/Controllers/EconomyControls.luau`,
  `src/client/Controllers/PanelControls.luau`, `src/client/Controllers/PenView/init.luau`,
  `src/client/UI/Hud/CoinsCounter.luau`, `src/client/UI/Hud/PanelButtons.luau`,
  `src/client/UI/Hud/WelcomeBack.luau`, `src/client/UI/Panels/PenPanel.luau`,
  `src/client/UI/Panels/UpgradesPanel.luau`, `src/client/UI/Panels/FullPenPrompt.luau`,
  `tests/fixtures/ProfileV2.luau`, `tests/shared/Infra/Format.spec.luau`,
  `tests/server/Services/World/Plate.spec.luau`, `tests/client/UI/AppScreens.spec.luau`
- Modificar: `src/shared/Types/Context.luau`, `src/shared/Types/ClientContext.luau`,
  `src/shared/Types/Profile.luau`, `src/shared/Types/Beast.luau`,
  `src/shared/Infra/Net/Actions.luau`, `src/shared/Infra/StateKeys.luau`,
  `src/shared/Rules/ProfileRules.luau`, `src/shared/Rules/WorldLayout.luau`,
  `src/server/Services/World/init.luau`, `src/server/Services/Movement/init.luau`,
  `src/server/Services/Beasts/init.luau`, `src/server/Services/DevTools.luau`,
  `src/client/Controllers/BeastView/init.luau`,
  `src/server/Main.server.luau`, `src/client/Main.client.luau`, `src/client/UI/App.luau`,
  `tests/server/ServerHarness.luau`, `tests/client/ClientHarness.luau`,
  `tests/shared/Infra/Net.spec.luau`, `tests/shared/Rules/ProfileRules.spec.luau`,
  `tests/shared/Rules/WorldLayout.spec.luau`

**Interfaces:**
- Produce `Types/Session.luau` con `SessionState` y `Session`, y `Types/Deps.luau` con
  `ServerDeps`, `DevToolsDeps`, `HumanoidListen` y `HumanoidEvents`, movidos tal cual de
  `Context.luau`, que los reexporta con el mismo nombre (`export type Session = SessionTypes.Session`),
  como hizo R001-T023 con `ProfileStore` y `Wire`: ningún archivo que los usa cambia. `ServerDeps`
  solo depende de `Wire`, `ProfileStore` y paquetes, así que sale sin ciclo. Los tipos de servicio
  (`WalletService`, `PenService`…) se quedan en `Context.luau`: su `init` recibe `ServerContext`, y
  llevarlos a otro archivo que `Context` reexporta haría un `require` circular. Con las dos
  salidas, `Context.luau` baja de 256 a unas 180 líneas y queda sitio para los tres servicios
  nuevos y lo que R001-T039 añade.
- Produce en `Types/Beast.luau`: `export type Mutation = "Golden" | "Crystal" | "Shadow"`,
  `Beast.Mutations: { Mutation }` (de la más común a la más rara, congelada) y
  `Record.mutation: Mutation?`.
- Produce `Types/Economy.luau`:
  ```luau
  -- One beast of a pen, as the profile keeps it and the clients see it.
  export type PenEntry = { read species: string, read mutation: Beast.Mutation? }
  -- The coins on a pen as a function of time: `at` is server time (decision D63).
  export type Uncollected = { read value: number, read at: number, read rate: number }
  export type UpgradeName = "Pen" | "Feeder" | "CalmKit" | "SoftGrip" | "Cage" | "Suspension"
  export type UpgradeLevels = {
      Pen: number, Feeder: number, CalmKit: number, SoftGrip: number, Cage: number, Suspension: number,
  }
  -- Why the coins changed: what the economy event of Wallet carries.
  export type CoinReason = "collect" | "sell" | "upgrade" | "dev"
  local UpgradeNames: { UpgradeName } -- the six, in the order of the table above; frozen
  ```
  `Beast.Mutations` y `Economy.UpgradeNames` son listas de tipos literales; `Schema.enum` recibe
  `{ string }`, así que `Actions` las pasa con un molde (`Beast.Mutations :: { string }`), y el
  manejador que lee `mutation` de la red la moldea de vuelta a `Beast.Mutation?` después de que el
  esquema la aceptó. Si el analizador nuevo rechaza el molde, `Types` exporta además la lista como
  `{ string }`.
- Produce en `Types/Profile.luau` el `Profile` versión 2 de la [tabla](#perfil-versión-2-y-su-migración):
  `coins: number`, `uncollected: number`, `settledAt: number`, `upgrades: Economy.UpgradeLevels`;
  `beasts` sigue `{ { species: string, mutation: string? } }` (datos guardados).
- Produce en `ProfileRules`: `CURRENT_VERSION = 2`, la plantilla versión 2 y `MIGRATIONS[1]`
  ([migración](#perfil-versión-2-y-su-migración)).
- Produce `Config.Economy`, `Config.Mutations` (`{ [Beast.Mutation]: { read Chance: number, read Coins: number } }`)
  y `Config.Upgrades` con los valores de las [tablas de partida](#valores-de-partida-del-sprint-3):
  ```luau
  export type UpgradeConfig = {
      read DisplayName: string, read EffectText: string, read MaxLevel: number, read Step: number,
      read Prices: { number }, read NeedsCart: boolean,
  }
  export type UpgradesConfig = {
      read Pen: UpgradeConfig, read Feeder: UpgradeConfig, read CalmKit: UpgradeConfig,
      read SoftGrip: UpgradeConfig, read Cage: UpgradeConfig, read Suspension: UpgradeConfig,
  }
  ```
  `Config.Upgrades` tiene solo las seis mejoras, para recorrerla con `Economy.UpgradeNames` sin
  saltar nada; el tope `CalmChargesMax = 5` vive en `Config.Economy`.
- Produce `Infra/Format.thousands(value: number, decimals: number?): string`: separa los miles con
  comas (en-US), quita decimales hacia abajo salvo los `decimals` pedidos y lanza con un número
  negativo, NaN o infinito.
- Produce en `Actions` las tres de la [tabla de red](#red-r001-t035), con
  `Schema.int(1, Config.Economy.PenMax)`, `Schema.int(0, Config.Economy.PenMax)`, `Schema.id()`,
  `Schema.optional(Schema.enum(Beast.Mutations))` y `Schema.enum(Economy.UpgradeNames)`. No existe
  `CollectCoins` (D62).
- Produce en `StateKeys` las siete claves de la [tabla](#claves-de-estado-r001-t035) (`pen` ya está).
- Produce en `WorldLayout.Plot` el campo `plate: Zone` ([mundo](#mundo-worldlayout-y-configworld)).
- Produce en `Types/Context.luau` (firmas exactas; los rellenos entre paréntesis):
  - `ServerDeps.wallTime: (() -> number)?` (en `Types/Deps.luau`): segundos desde la época Unix.
    Es opcional en el tipo porque las specs que arrancan su propia lista sin `Pen` no lo pasan, pero
    no tiene sustituto: `Pen.init` hace `assert(deps.wallTime, "Pen needs deps.wallTime")`. Caer en
    `serverTime` o `clock` daría un `settledAt` que no es hora Unix y rompería la ausencia en el
    siguiente servidor.
  - `WalletService = { name, init, start, balanceOf: (session: Session) -> number, change: (session: Session, delta: number, reason: Economy.CoinReason) -> Result.Result<number>, CoinsChanged: Signal<Session, number, Economy.CoinReason, number> }`
    (rellenos: 0 y `Result.fail("not_ready")`; la señal lleva `delta`, motivo y saldo nuevo).
  - `UpgradesService = { name, init, start, levelOf: (session: Session, name: Economy.UpgradeName) -> number, effect: (session: Session, name: Economy.UpgradeName) -> number, UpgradeBought: Signal<Session, Economy.UpgradeName, number> }`
    (rellenos: 0 y 0).
  - `PenService = { name, init, start, entriesOf: (session: Session) -> { Economy.PenEntry }, capacityOf: (session: Session) -> number, admit: (session: Session, entry: Economy.PenEntry) -> boolean, sell: (session: Session, index: number, expected: Economy.PenEntry) -> Result.Result<number>, settle: (session: Session) -> (), uncollectedOf: (session: Session) -> Economy.Uncollected, rateOf: (session: Session) -> number, collect: (session: Session) -> number, credit: (session: Session, amount: number) -> (), PenChanged: Signal<Session>, Collected: Signal<Session, number> }`
    (rellenos: `{}`, `PenStart`, `false`, `Result.fail("not_ready")`, nada,
    `{ value = 0, at = 0, rate = 0 }`, 0, 0 y nada; señales reales).
  - `WorldService` + `isOnCollectPlate: (session: Session, position: Vector3) -> boolean`
    (implementada aquí: la placa de la parcela propia, como `isInDeliveryZone`).
  - `MovementService` + `PutBack: Signal<Session>` (la señal existe; la dispara R001-T101).
  - `BeastsService.spawn: (speciesId: string, position: Vector3, mutation: Beast.Mutation?) -> string`
    (guarda la mutación en el registro; no tira ninguna, D67).
  - `DevToolsService` + `addCoins: (player: Player) -> Result.Result<number>` (relleno:
    `Result.fail("disabled")`; lo llena R001-T037, C14).
  - `ServerContext.Wallet`, `.Upgrades` y `.Pen`.
- Produce en `Types/ClientContext.luau`:
  - `ClientDeps.setTouchControls: ((on: boolean) -> ())?`. Main la cablea a
    `GuiService.TouchControlsEnabled`; **comprobar en la documentación de Roblox que esa propiedad
    existe y oculta los controles táctiles antes de usarla**; si no, la función queda sin cablear y
    se anota en la nota de la tarea.
  - `EconomyControlsController = { name, init, start, coins: () -> number, pen: () -> { Economy.PenEntry }, penCapacity: () -> number, uncollected: () -> Economy.Uncollected?, upgrades: () -> Economy.UpgradeLevels, fullPen: () -> Economy.PenEntry?, offlineEarned: () -> number, sell: (index: number, entry: Economy.PenEntry) -> (), resolveFullPen: (index: number, entry: Economy.PenEntry) -> (), buy: (name: Economy.UpgradeName) -> (), CoinsChanged: Signal<number>, PenChanged: Signal<>, UpgradesChanged: Signal<>, FullPenChanged: Signal<Economy.PenEntry?>, Refused: Signal<string> }`
    (rellenos: 0, `{}`, `PenStart`, `nil`, todo a 0, `nil`, 0 y nada; señales reales).
  - `PanelName = "Pen" | "Upgrades" | "FullPen"`;
    `PanelControlsController = { name, init, start, open: (name: PanelName) -> (), close: () -> (), current: () -> PanelName?, Changed: Signal<PanelName?> }`
    (rellenos: nada, nada, `nil`; señal real).
  - `PenViewController = ClientModule`.
  - `BeastViewController.buildDrawing: (name: string, species: string?, mutation: string?) -> Model`
    (la mutación se ignora hasta R001-T040).
  - `ClientContext.EconomyControls`, `.PanelControls` y `.PenView`.
- Produce el orden de arranque. Servidor: `PlayerSession`, `PlayerInput`, `NetRouter`,
  `PlayerStateSync`, `Persistence`, `Wallet`, `Upgrades`, `Movement`, `World`, `Hazards`, `Beasts`,
  `Pen`, `Trip`, `DevTools` (14). Cliente: `NetClient`, `ClientState`, `Input`, `BeastView`, `Carry`,
  `TripControls`, `EconomyControls`, `PanelControls`, `PenView`, `Effects`, `Audio`, `App` (12).
  `Main` del servidor pasa `wallTime = os.time` (**comprobar en la documentación de Roblox que
  `os.time()` sin argumentos da segundos Unix en UTC**); el del cliente, `setTouchControls`.
  `ServerHarness` añade `Wallet`, `Upgrades` y `Pen` a su `BOOT_ORDER` y a su catálogo, en ese orden,
  y `wallTime = function() return WALL_START + clock:now() end` con
  `ServerHarness.WALL_START = 1765000000` y `h.wallNow()`; `ClientHarness`, los tres controladores nuevos y un
  `setTouchControls` que guarda cada llamada en `h.touchControls: { boolean }`.
- Produce en `App.screens`, capa `hud`, después de `WeightIndicator`: `CoinsCounter`,
  `PanelButtons` y `WelcomeBack`; capa `panel`, antes de `Toasts`: `PenPanel`, `UpgradesPanel` y
  `FullPenPrompt`. Cada `build` monta hoy un `Frame` vacío con su nombre (`Layers.frame`).

- [ ] **Paso 1: partir `Types/Context.luau`:** `Session` y `SessionState` a `Types/Session.luau`, y
  `ServerDeps`, `DevToolsDeps`, `HumanoidListen` y `HumanoidEvents` a `Types/Deps.luau`,
  reexportados. Correr `lune run tools/check`. Expected: `check: 6 steps passed`, sin cambios de
  conducta.
- [ ] **Paso 2: pruebas que fallan.**
  - `Net.spec`: `it("declares SellBeast, ResolveFullPen and BuyUpgrade with their schema and rate")`:
    `{ index = 1, species = "meadow_common" }` y `{ index = 30, species = "meadow_rare", mutation = "Golden" }`
    pasan en `SellBeast`; `{ index = 0, … }`, `{ index = 31, … }`, `{ index = 1.5, … }` y
    `mutation = "Rainbow"` no; `ResolveFullPen` acepta `index = 0`; `BuyUpgrade` acepta
    `{ name = "Feeder" }` y no `{ name = "Speed" }`; las tres con `mutating == true` y `rate` `{ 4, 2 }`;
    `it("declares no CollectCoins: the server sees the plate itself (D62)")`: `Actions.CollectCoins == nil`.
  - `ProfileRules.spec`: `it("template is version 2 with no beasts, no coins and every upgrade at 0")`
    (sustituye a «template is version 1 with no beasts»);
    `it("migrates a version 1 profile to version 2 and keeps its beasts")`: con `ProfileV1()`,
    `version == 2`, las dos bestias iguales (la segunda con `Golden`), `coins == 0`,
    `uncollected == 0`, `settledAt == 0` y los seis niveles a 0;
    `it("keeps a version 2 field that a version 1 profile already had")`: `ProfileV1()` con
    `coins = 50` migra con `coins == 50`;
    `it("returns a version 2 profile as it was saved, in the same table")` con `ProfileV2()`
    (sustituye a la prueba de versión 1).
    Con `CURRENT_VERSION = 2` se rompen también las pruebas que pasan sus propias migraciones desde
    la versión 0 (hoy líneas 137 a 180: «leaves the table as it came when a migration throws…» y
    «returns what the migration made…»): su tabla solo tiene el paso `[0]` y esperan `version = 1`.
    Se reescriben con el perfil en `version = 1` y el paso propio en `[1]`, esperando `version = 2`;
    lo que prueban no cambia.
  - `WorldLayout.spec`: `it("puts the collect plate beside the delivery zone, inside its plot")`: en
    la parcela 1, `plate.center == { x = origin.x + 16, z = 25 }`, `plate.size == { x = 6, z = 6 }`,
    la placa no se solapa con `delivery` ni con la caminadora y cabe en la parcela.
  - `World/Plate.spec`: `it("isOnCollectPlate is true on the own plate and false on another player's or beside it")`.
  - `Format.spec`: `it("separates thousands with commas")` (`thousands(0) == "0"`,
    `thousands(999) == "999"`, `thousands(10000) == "10,000"`, `thousands(1234567) == "1,234,567"`);
    `it("drops decimals unless asked for them")` (`thousands(999.9) == "999"`,
    `thousands(3.35, 1) == "3.3"`); `it("throws on a negative number, NaN or infinity")`.
  - `AppScreens.spec` (archivo nuevo: `App.spec` está en 295 líneas):
    `it("registers the economy HUD after the trip HUD and the panels before the toasts")`: los
    nombres de `App.screens` contienen en este orden `WeightIndicator`, `CoinsCounter`,
    `PanelButtons`, `WelcomeBack`, `PenPanel`, `UpgradesPanel`, `FullPenPrompt` y `Toasts`.
- [ ] **Paso 3: correr** `jest-roblox --backend studio-cli --testPathPattern "Net.spec|ProfileRules|WorldLayout|Plate.spec|Format|AppScreens"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 4: implementar** tipos, `Config`, acciones, claves, la plantilla y la migración, la
  placa, los esqueletos con sus rellenos, `Beasts.spawn` con mutación, `PutBack`, el parámetro de
  `buildDrawing`, `Format`, los dos `Main`, `App.screens` y los dos arneses.
- [ ] **Paso 5: correr** `lune run tools/check`. Expected: `check: 6 steps passed`;
  `Types/Context.luau` por debajo de 300 líneas (sin aviso de tamaño en la salida de `tools/arch`).
  Los pasos 2 a 5 se hacen una vez por entrega, con las pruebas y los archivos de esa entrega.
- [ ] **Paso 6:** Play en Studio con un cliente. Expected: `server started with 14 modules`,
  `client started with 12 modules` y, como únicos avisos, uno de `NetRouter` por cada una de
  `SellBeast`, `ResolveFullPen` y `BuyUpgrade` sin manejador.
- [ ] **Paso 7: commits**, uno por entrega, cada uno revisado antes del siguiente:
  `feat(001): tipos, configuración y perfil versión 2 del sprint 3 (R001-T035)`,
  `feat(001): esqueletos de servicios y placa de cobro (R001-T035)` y
  `feat(001): esqueletos de cliente y pantallas de economía (R001-T035)`.
  Ninguna de estas ramas se publica en staging antes del paso 6.1 de R001-T039.

---

### R001-T101 · Vigía y Hazards: devolución sin bache, bucles robustos y cancelaciones tras teletransporte

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T035 · **Recorte:** no
- **Conducta:** recoge dos aplazados del sprint 2: «Investigar cancelaciones del vigía tras
  teletransportes del servidor» y «Vigía y Hazards: devolución y robustez del bucle». Una carga que
  se pierde por un falso vigía estropearía los recorridos de E08 y E16 del cierre.
- **Verificación:** `lune run tools/check` completo; cinco intentos de reproducir la cancelación en
  Studio, anotados

**Archivos:**
- Modificar: `src/server/Services/Movement/init.luau`, `src/server/Services/Movement/Watch.luau`,
  `src/server/Services/Hazards.luau`, `tests/server/Services/Movement/Watch.spec.luau`,
  `tests/server/Services/Hazards.spec.luau`, `tests/fakes/FakeTrip.luau`

**Interfaces:**
- Consume `Movement.PutBack` (R001-T035).
- `Watch` dispara `PutBack(session)` cada vez que devuelve a un jugador a su última posición
  válida. `Hazards` lo escucha y toma la posición devuelta como el origen del paso siguiente: una
  devolución nunca cruza un bache.
- El bucle de `Movement` y el de `Hazards` envuelven el trabajo de cada sesión en `pcall`: una sesión
  que lanza se cuenta (`Log.count("Movement", "check_failed")`, `Log.count("Hazards", "scan_failed")`)
  y avisa una vez por sesión con `Log.warn`, y las demás siguen.
- Al cancelar un viaje, el aviso de `Watch` dice los tres desplazamientos en studs, los segundos de
  cada uno y si la sesión venía de un `Movement.teleport`.

- [ ] **Paso 1: reproducir la cancelación** (`superpowers:systematic-debugging`): Play en Studio con
  un cliente, `Movement.teleport` desde el servidor nada más arrancar, captura y espera de 10 s;
  cinco veces, y una con `PivotTo` directo en vez de `teleport`. Anotar qué pasó en cada intento. Si
  se reproduce, escribir primero su prueba en `Watch.spec` y seguir el paso 2 con ella.
- [ ] **Paso 2: pruebas que fallan.**
  - `Watch.spec`: `it("fires PutBack when it puts a player back")`;
    `it("a teleport right before a capture never counts as a warning")` (teleport de 60 studs,
    captura en el ciclo siguiente y 10 s de ciclos: `Log.counter("Movement", "impossible_move")`
    sin cambio); `it("skips and counts a session whose load cannot be read, and still checks the others")`
    (`FakeTrip` lanza en `loadOf` para el jugador 1; el jugador 2, empujado 60 studs, vuelve atrás).
  - `Hazards.spec`: `it("a put-back across a row of potholes is not a step and bumps nothing")`
    (jugador con carga pasado el pasillo; `PivotTo` 22 studs atrás cruzando una fila y
    `Movement.PutBack:Fire(session)`; el siguiente escaneo no dispara `Bumped`);
    `it("skips and counts a session whose scan throws, and still scans the others")`.
- [ ] **Paso 3: correr** `jest-roblox --backend studio-cli --testPathPattern "Watch|Hazards"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 4: implementar** la señal, la escucha de `Hazards`, los `pcall` por sesión y el aviso
  detallado de la cancelación.
- [ ] **Paso 5: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 6:** si el paso 1 no reprodujo nada, la nota de la tarea lo dice con los cinco intentos,
  y el aviso detallado queda para cazarlo en el cierre.
- [ ] **Paso 7: commit** `fix(001): el vigía y Hazards no cuentan una devolución y aíslan cada sesión (R001-T101)`.

---

### R001-T102 · Guardado endurecido: almacén falso fiel, reintentos con espera y mensajes por causa

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T034 · **Recorte:** no
- **Conducta:** antes de que el perfil guarde monedas, el guardado y su doble se parecen más al real.
  Recoge cinco aplazados del sprint 1: «Spec y fidelidad de FakeProfileStore», «Reintentos de carga
  con espera y más margen», «Mensajes de fin de sesión según la causa», «Registrar la limpieza del
  perfil antes de markReady» y «Corregir comentarios de cierre del servidor» (los de
  `Persistence`; el de `Main` lo corrige R001-T039), más la parte mínima de «Limpieza de sesión
  tolerante a fallos». Cumple D68, que modifica los plazos de D47 y el texto único de D41.
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Crear: `tests/fakes/FakeProfileStore.spec.luau`
- Modificar: `src/server/Services/Persistence.luau`, `src/server/Services/PlayerSession.luau`,
  `src/shared/Config/Persistence.luau`, `src/shared/Types/ProfileStore.luau`,
  `tests/fakes/FakeProfileStore.luau`, `tests/server/Services/Persistence.spec.luau`,
  `tests/server/Services/PersistenceSessionEnd.spec.luau`,
  `tests/server/Services/PlayerSession.spec.luau`

**Interfaces:**
- Produce en `Types/ProfileStore.StoredProfile`: `OnLastSave: ProfileReasonSignal`, con
  `ProfileReasonSignal = { read Connect: (self, listener: (reason: "Manual" | "External" | "Shutdown") -> ()) -> ProfileConnection }`
  (es la señal de `vendor/ProfileStore.luau`, líneas 118 a 123 y 983).
- `FakeProfileStore` dispara `OnLastSave` antes de `OnSessionEnd`: `"Manual"` con `EndSession`,
  `"External"` con `stealSession` y `"Shutdown"` con `close`.
- `Config.Persistence`: `LoadAttemptSeconds = 90`, `LoadRetrySeconds = 5` (partida),
  `ServerClosingMessage` = el texto de D41, `SessionMovedMessage = "Your game was opened on another server. Please rejoin."`
  (pendiente del visto bueno del usuario, pregunta 3). `SessionEndedMessage` desaparece.
- `Persistence`: entre dos intentos que vuelven sin perfil antes de su plazo, espera
  `LoadRetrySeconds` cediendo con `task.wait()` hasta que `deps.clock()` pasa la hora del reintento,
  de modo que una prueba la avanza con el `FakeClock`; no reintenta con el almacén cerrándose. Al
  terminar la sesión sin pedirlo, expulsa con `ServerClosingMessage` si la última razón fue
  `"Shutdown"` y con `SessionMovedMessage` en otro caso (el almacén real no siempre avisa del
  robo). Registra la limpieza del perfil en el `trove` de la sesión antes de `markReady`.
- `PlayerSession`: si vaciar el `trove` de una sesión lanza, lo cuenta
  (`Log.count("PlayerSession", "cleanup_failed")`), avisa y la sesión se cierra igual. Hacer que las
  demás limpiezas sigan tras una que lanza queda aplazado (ver [aplazados](#aplazados-que-no-entran-en-el-sprint-3)).

- [ ] **Paso 1:** leer en `vendor/ProfileStore.luau` cómo se comportan `StartSessionAsync` con dos
  llamadas a la misma clave, `IsClosing` y el robo de sesión, y anotar en `FakeProfileStore.luau`
  dónde difiere el doble.
- [ ] **Paso 2: pruebas que fallan.**
  - `FakeProfileStore.spec`: `it("throws for a key whose session is already open in this server")`;
    `it("returns nil to every start once the server is closing")`;
    `it("failNext(2) makes the next two starts come back nil and the third one load")`;
    `it("stealSession saves, fires OnLastSave with External and then OnSessionEnd, once")`;
    `it("close fires OnLastSave with Shutdown for every active session")`.
  - `Persistence.spec`: `it("waits 5 s before trying again when the store answers nil at once")`
    (tras el primer fallo, `starts == 1` hasta avanzar 5 s y un `task.wait()`; después, 2);
    `it("does not try again once the store is closing")`; la prueba «gives up a load that outlasts
    its time» pasa a 90 s.
  - `PersistenceSessionEnd.spec`: `it("kicks with the moved message when another server takes the session")`;
    `it("kicks with the closing message when this server closes")`;
    `it("ends the profile session of a player who leaves inside a SessionReady listener")`.
  - `PlayerSession.spec`: `it("counts and warns a cleanup that throws, and the player still leaves")`.
- [ ] **Paso 3: correr** `jest-roblox --backend studio-cli --testPathPattern "FakeProfileStore|Persistence|PlayerSession"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 4: implementar** el doble, la espera, los mensajes, el orden de la limpieza, el conteo
  de `PlayerSession` y los comentarios de cierre de `Persistence`.
- [ ] **Paso 5: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 6: commit** `fix(001): guardado endurecido y almacén falso fiel (R001-T102)`.

---

### R001-T036 · EconomyRules: producción, liquidación por tiempo, tope sin conexión y venta

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T035 · **Recorte:** no
- **Conducta:** las cuentas del corral como funciones puras, por marca de tiempo (guía, «Ingreso por
  marca de tiempo»).
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Crear: `src/shared/Rules/EconomyRules.luau`, `tests/shared/Rules/EconomyRules.spec.luau`
- Modificar: `src/shared/Config/Validate.luau`, `tests/shared/Config/Validate.spec.luau`

**Interfaces:**
- Consume `Config.Economy`, `Config.Mutations`, `Config.Upgrades.Feeder`, `BeastRegistry`,
  `Types/Economy`.
- Produce, todas puras, con las [fórmulas](#corral-y-monedas-configeconomy):
  ```luau
  EconomyRules.beastRate(entry: PenEntry): number
  EconomyRules.rate(entries: { PenEntry }, feederLevel: number, bonus: number): number
  EconomyRules.accrued(state: Uncollected, now: number): number
  EconomyRules.settle(state: Uncollected, now: number, rate: number): Uncollected  -- { accrued, now, rate }
  EconomyRules.offline(rate: number, last: number, now: number): number
  EconomyRules.collect(state: Uncollected, now: number): (number, Uncollected)     -- parte entera y el resto
  EconomyRules.sellValue(entry: PenEntry): number
  ```
  `rate` lanza con `feederLevel` fuera de `0..Feeder.MaxLevel` o no entero y con `bonus <= 0`;
  `beastRate` lanza con una especie desconocida (`BeastRegistry.get`).
- Produce en `Validate`, con la forma de `Validate.species` (devuelven la lista de problemas):
  ```luau
  Validate.mutations(mutations: MutationsConfig): { string }  -- las tres; Chance en (0, 1), suma < 1; Coins > 1
  Validate.economy(economy: EconomyConfig): { string }        -- finitos y positivos; PenStart <= PenMax
  ```
  (`MutationsConfig` y `EconomyConfig` son los tipos que exportan `Config/Mutations.luau` y
  `Config/Economy.luau`, como `DevToolsConfig` en `Config/DevTools.luau`.)
  `Validate.species` comprueba además que `coinsPerSecond` es entero (la venta da enteros).
  `Validate.all` las concatena a `Validate.species(Beasts)`, así que `Validate.assert` del arranque
  las corre.

- [ ] **Paso 1: pruebas que fallan.**
  - `it("a beast makes its species' coins per second, times its mutation")`: `beastRate` de
    `meadow_common` 1, con `Golden` 2; `meadow_rare` con `Shadow` 64.
  - `it("a pen makes the sum of its beasts, plus 10% per Feeder level, times the bonus")`:
    `rate({ common, uncommon Golden }, 0, 1) == 7`; con `feederLevel = 2`, ≈ 8,4; con `bonus = 2`,
    ≈ 16,8; `rate({}, 5, 1) == 0`.
  - `it("refuses a Feeder level out of range and a bonus of 0")`: `feederLevel` 6, −1 y 1,5, y
    `bonus = 0`, lanzan.
  - `it("accrues without a cap while the player is here")`: `accrued({ value = 10, at = 100, rate = 3 }, 110) == 40`;
    tras 3 h, `10 + 3 × 10.800`; con `now < at`, 10.
  - `it("settles what accrued and moves the instant and the rate")`:
    `settle({ value = 10, at = 100, rate = 3 }, 110, 5)` es `{ value = 40, at = 110, rate = 5 }`.
  - `it("counts 10 minutes away with 3 Commons as 1,800 coins (E08)")`: `offline(3, 400, 1000) == 1800`.
  - `it("counts at most 2 hours away")`: `offline(3, 1000, 1000 + 3 * 3600) == 21600`.
  - `it("counts nothing for a clock that went back, or a profile never settled")`:
    `offline(3, 1000, 900) == 0` y `offline(3, 0, 5000) == 0` (foco 2).
  - `it("collects exactly 10,000 and leaves 0 (E16)")`:
    `collect({ value = 10000, at = 50, rate = 0 }, 60)` da `10000` y `{ value = 0, at = 60, rate = 0 }`.
  - `it("collects the whole coins and keeps the fraction on the pen")`:
    `collect({ value = 10.75, at = 0, rate = 0 }, 0)` da `10` y un valor de 0,75.
  - `it("sells a beast for 60 s of its own coins, without Feeder")`: `sellValue` de `meadow_common` 60
    y de `meadow_rare` con `Crystal` 1.920.
  - `it("returns new states and leaves the given one untouched")` (estado de entrada congelado).
  - `Validate.spec`: `it("passes the game's own Economy and Mutations")`;
    `it("refuses mutation chances that add up to 1 or more")`;
    `it("refuses a species whose coins per second is not a whole number")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "EconomyRules|Validate"`.
  Expected: FAIL, el módulo no existe.
- [ ] **Paso 3: implementar** `EconomyRules` y las comprobaciones de `Validate`.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`, con la prueba
  por módulo de `Rules` cumplida.
- [ ] **Paso 5: commit** `feat(001): EconomyRules (R001-T036)`.

---

### R001-T037 · Wallet y servicio del corral: entregar, cobrar y vender

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T036 · **Recorte:** no
- **Conducta:** el único punto que cambia monedas, y el corral que las produce, se cobra en la placa
  y se vende. Recoge los aplazados «DevTools añade bestias por la misma función que la entrega»
  (sprint 1), la mitad «publicación de pen» de «Barras con varias causas y publicación de pen» y la
  prueba de servicio de «dentro de la zona de entrega propia las barras se detienen» (C11 del
  sprint 2), que el corral lleno hace posible.
- **Verificación:** `lune run tools/check` completo; Play con dos clientes (una persona) o un
  cliente y teletransportes desde el servidor: entregar, cobrar en la placa, vender, corral lleno

**Archivos:**
- Mover y partir: `src/server/Services/Trip/init.luau` (299 líneas) → la entrega (`deliver`,
  `checkZone`) pasa a `src/server/Services/Trip/Delivery.luau`, sin cambiar conducta. `publishPen`
  no se mueve: desaparece en el paso 4, cuando `Pen` pasa a ser el único que escribe la clave `pen`
- Crear: `src/server/Services/Pen/Ledger.luau` (monedas sin cobrar por sesión: liquidar, cobrar,
  publicar), `tests/server/Services/Wallet.spec.luau`, `tests/server/Services/Pen/Coins.spec.luau`,
  `tests/server/Services/Pen/Entries.spec.luau`, `tests/server/Services/Trip/FullPen.spec.luau`
- Modificar: `src/server/Services/Wallet.luau`, `src/server/Services/Pen/init.luau`,
  `src/server/Services/Trip/init.luau`, `src/server/Services/DevTools.luau`,
  `src/shared/Config/DevTools.luau`, `tests/server/Services/Trip/Delivery.spec.luau`,
  `tests/server/Services/DevTools.spec.luau`, y cada spec de la lista de «Contexto», 9, que
  arranque `Trip` o `DevTools` sin `Pen`
- Listas de módulos de las specs (contexto, 9): desde este cambio `Trip` y `DevTools` llaman a
  `ctx.Pen`, y `Pen` a `ctx.Wallet`, `ctx.Upgrades`, `ctx.World`, `ctx.Movement` y
  `ctx.Persistence`. `DevTools.spec` (hoy `{ "PlayerSession", "Persistence", trip, "DevTools" }`,
  con un `trip` de relleno que solo da `BeastDelivered`) pasa a
  `{ "PlayerSession", "NetRouter", "PlayerStateSync", "Persistence", "Wallet", "Upgrades", "Movement", "World", "Pen", trip, "DevTools" }`,
  porque `addBeast` y `addCoins` pasan por `Pen`. `Movement.spec` y `Watch.spec` arrancan
  `FakeTrip`, que no llama a `Pen`: no cambian. El paso 1 corre todas las specs del servidor y el
  paso 4 encuentra así la que falte.

**Interfaces:**
- Consume `EconomyRules`, `ctx.Upgrades.levelOf` (relleno 0 hasta R001-T038),
  `ctx.World.isOnCollectPlate`, `ctx.World.isInDeliveryZone`, `ctx.Movement.positionOf`,
  `ctx.Persistence.saveNow`, `ctx.deps.wallTime` y `ctx.deps.serverTime`. Hasta R001-T038, la
  capacidad es `Config.Economy.PenStart + Config.Upgrades.Pen.Step × ctx.Upgrades.levelOf(session, "Pen")`;
  R001-T038 la pasa a `UpgradeRules.penCapacity`.
- Produce `Wallet` (tipos de R001-T035): `change` exige una sesión `ready` con perfil
  (`not_ready` si no), lanza con un `delta` que no es entero o no es finito (uso inválido), rechaza
  con `insufficient` un cambio que dejaría el saldo negativo sin tocar nada, y si no escribe
  `profile.coins`, publica `coins`, dispara `CoinsChanged(session, delta, reason, saldo)` y devuelve
  el saldo. No guarda: decide quien llama. Publica `coins` al estar lista cada sesión.
- Produce `Pen` (tipos de R001-T035):
  - `init` hace `assert(ctx.deps.wallTime, "Pen needs deps.wallTime")`: sin hora Unix no hay
    `settledAt` válido (D63).
  - Al estar lista una sesión (`PlayerSession.observe` más `SessionReady`, y las que ya lo estaban):
    `offline = EconomyRules.offline(rate, profile.settledAt, wallTime())`; suma `offline` a
    `profile.uncollected`, pone `profile.settledAt = wallTime()`, crea el `Uncollected` de la sesión
    con `at = serverTime()` y publica `pen`, `penCapacity`, `uncollected` y `offlineEarned`.
  - `settle(session)`: liquida con el ritmo guardado hasta ahora y recalcula el ritmo desde el
    perfil (D63); escribe `profile.uncollected` y `profile.settledAt`; publica `uncollected` y
    dispara `PenChanged`. Se llama al entregar, cobrar, vender, comprar (R001-T038), en `credit` y al
    salir el jugador, en `PlayerSession.SessionClosing`, que corre antes de que el `trove` de la
    sesión deje a `Persistence` cerrar el perfil.
  - `admit(session, entry)`: `false` si `#profile.beasts >= capacityOf(session)`; si no, liquida,
    añade la entrada, publica `pen` y devuelve `true`.
  - `collect(session)`: liquida, pasa la parte entera por `Wallet.change(session, n, "collect")`,
    deja la fracción, dispara `Collected(session, n)` y devuelve `n`.
  - `sell(session, index, expected)`: `no_such_beast` si `index` no existe o su entrada no tiene la
    misma especie y mutación que `expected`; si no, liquida, quita la entrada, paga
    `EconomyRules.sellValue` por `Wallet.change(…, "sell")`, publica, pide `Persistence.saveNow` y
    devuelve el saldo.
  - `credit(session, amount)`: suma monedas sin cobrar (para `DevTools`).
  - `Pen` es el único que escribe la clave `pen`: la publica al estar lista la sesión y en cada
    `admit` y `sell`. `Trip` deja de publicarla (se borra `publishPen`).
  - Su bucle, cada `Config.Movement.CheckSeconds`, trabaja cada sesión dentro de un `pcall`: una que
    lanza se cuenta (`Log.count("Pen", "tick_failed")`), avisa una vez y las demás siguen. En cada
    sesión:
    - Cobro (D62): al pasar de fuera a dentro de su placa cobra en ese mismo ciclo; mientras sigue
      dentro, como mucho cada `Config.Economy.CollectEverySeconds` (0,5 s). Si la parte entera es 0
      no hace nada: ni `Wallet.change`, ni `Collected`, ni publicación.
    - Punto de control (D63): si pasaron `Config.Economy.CheckpointSeconds` (60) desde la última
      vez que escribió la pareja, pone `profile.uncollected = accrued(now)` y
      `profile.settledAt = wallTime()` sin tocar el `Uncollected` de la sesión ni publicar nada.
      Un cierre del servidor no avisa a `Pen` (el `BindToClose` de ProfileStore cierra los perfiles
      por su cuenta): sin el punto de control, `settledAt` sería la hora de carga, y 3 h en línea
      volverían como 3 h de ausencia con tope de 2 h. Con él, lo guardado está como mucho 60 s
      por detrás, y esos segundos cuentan al volver como ausencia, dentro del tope.
  - Registra el manejador de `SellBeast`.
- Produce `Trip/Delivery.luau`: en la zona de entrega propia, cada bestia dormida o inquieta pasa
  por `ctx.Pen.admit` con su especie y su mutación; la que no cabe se queda en brazos (la zona
  detiene su barra), `Trip` publica `fullPen` con su entrada una vez y la recuerda. Al salir de la
  zona, `fullPen` se borra. `ResolveFullPen { index, species, mutation }`: `too_far` fuera de la
  zona propia; `nothing_waiting` sin bestia esperando; con `index = 0` y la entrada de la que espera,
  la vende (`Wallet.change(sellValue, "sell")`, `Delivered`, fuera de los brazos, guardado) y cuenta
  como entregada; con `index >= 1`, primero `still_full` sin tocar nada si
  `#entriesOf(session) − 1 >= capacityOf(session)` (un corral cargado por encima de su capacidad,
  foco 1: vender una no haría sitio), y si no, `Pen.sell` y después `Pen.admit` de la que espera.
  El guardado de la entrega sigue como hoy (`saveNow` y `save_failed`).
- `DevTools.addBeast` usa `Pen.admit` (`pen_full` si no cabe). Un segundo aviso del escenario,
  «Add 10,000 coins» (`Config.DevTools`: `CoinsPromptText = "Add 10,000 coins"`, `TrialCoins = 10000`,
  `CoinsPromptKey = Enum.KeyCode.N`, `CoinsPromptGamepadKey = Enum.KeyCode.DPadDown`, partida;
  ninguna es tecla de `Config/Input`), llama a `DevTools.addCoins(player)` (declarada en R001-T035),
  que usa `Pen.credit` y devuelve las monedas sin cobrar que quedan.

**Entrega 1 (Wallet, Pen, cobro y entrega):**

- [ ] **Paso 1:** mover la entrega a `Trip/Delivery.luau` sin cambiar conducta. Correr
  `jest-roblox --backend studio-cli --testPathPattern "Trip/"` y después todas las specs del
  servidor (`--testPathPattern "tests/server"`). Expected: PASS.
- [ ] **Paso 2: pruebas que fallan**, con `ServerHarness`, `describe` de 5 pruebas como mucho e `it`
  de unas 8 líneas. Las horas de pared se escriben respecto a `h.wallNow()` (contexto, 3), nunca
  como números sueltos. Helpers locales con nombre: `seeded(h, userId, data)` (llama a
  `h.store:seed("Player_<userId>", data)` con un perfil versión 2 completo y entra al jugador en su
  parcela) y `onPlate(h, player)` (lo pone en el centro de `WorldLayout.plot(plot).plate` y corre
  0,2 s). Lo que el corral produce mientras corre el arnés deja fracciones: las pruebas que esperan
  «0 sin cobrar» comprueban `uncollected.value < 1`, y las que esperan lo acumulado lo calculan con
  `EconomyRules.accrued(state, h.clock:now())` y comparan con `toBeCloseTo`.
  - `Wallet.spec`: `it("changes the balance, publishes coins and fires CoinsChanged with delta, reason and balance")`;
    `it("refuses a change that would go below 0 and changes nothing")`;
    `it("throws on a delta that is not a whole number")` (1,5 y NaN);
    `it("refuses a session that is not ready with not_ready")`.
  - `Pen/Coins.spec`:
    `it("a new player has coins 0, an empty pen of 10 and nothing uncollected")`;
    `it("finds the coins of 10 minutes away with 3 Commons and collects them on the plate (E08)")`
    (perfil con 3 `meadow_common` y `settledAt = h.wallNow() − 600`: `uncollected.value == 1800`,
    `offlineEarned == 1800`; tras `onPlate`, `coins >= 1800` y `uncollected.value < 1`);
    `it("counts at most 2 hours away")` (21.600 con `settledAt = h.wallNow() − 3 × 3600`);
    `it("collects exactly 10,000 on the plate (E16)")` (perfil sin bestias, `uncollected = 10000` y
    `settledAt = h.wallNow()`: `coins == 10000` y `uncollected.value == 0`);
    `it("collects nothing on another player's plate")`;
    `it("counts nothing for a settledAt in the future")` (foco 2);
    `it("collects when stepping on the plate and then at most every 0.5 s")` (con 1 `meadow_common`:
    un `Collected` al entrar; 0,2 s después ninguno más; a los 0,5 s, otro);
    `it("does nothing on the plate while there is less than one whole coin")` (ningún
    `CoinsChanged` ni `Collected`).
  - `Pen/Entries.spec`:
    `it("a delivered beast goes into the pen and the pen makes its coins per second")` (`rate` 1);
    `it("publishes the pen when the session gets ready, not only on a delivery")`;
    `it("a pen loaded above its capacity keeps every beast and refuses the next one")` (12 bestias:
    `entriesOf` 12 y `admit` `false`; foco 1);
    `it("settles when the player leaves, so the saved pair keeps every coin")` (tras salir, lo
    guardado tiene `settledAt` = la hora de salida y `uncollected` = lo acumulado);
    `it("a server that closes keeps the uncollected coins and not the cargo")` (entregar una, cargar
    otra, `run(h, 100)`, `h.store:close()`; en un arnés nuevo con lo guardado y 100 s después,
    `uncollected.value` está a `toBeCloseTo` de lo guardado más lo de la ausencia, como mucho 60 s
    por detrás de lo acumulado al cerrar, y el corral tiene 1 bestia);
    `it("3 hours online and a server close keep the 3 hours")` (1 `meadow_common`, `step(h, 10800)`
    sin pisar la placa, `h.store:close()`; lo guardado tiene `uncollected >= 10800 − 60`: el punto
    de control, no el tope de ausencia, decide lo que se conserva);
    `it("a pen loop that throws for one player still collects for the others")` (`pcall` por sesión;
    `Log.counter("Pen", "tick_failed")` sube en 1).
  - `DevTools.spec`: `it("adds a beast through the pen and refuses it when the pen is full")`;
    `it("adds 10,000 uncollected coins")`.
- [ ] **Paso 3: correr** `jest-roblox --backend studio-cli --testPathPattern "Wallet|Pen/|DevTools|Trip/Delivery"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 4: implementar** `Wallet`, `Pen` (`init`, `Ledger`, cobro, punto de control y `pcall`),
  la entrega por `Pen.admit` sin `publishPen`, `DevTools` y las listas de módulos de las specs.
- [ ] **Paso 5: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 6: commit** `feat(001): Wallet, corral y cobro en la placa (R001-T037)`, y revisión con
  contexto limpio de este commit.

**Entrega 2 (venta y corral lleno):**

- [ ] **Paso 7: pruebas que fallan.** Helpers locales: `seeded` y `onPlate` (los de la entrega 1),
  `carryHome(h, session)` (carga una `meadow_common` nueva junto al jugador y lo lleva al centro de
  su zona de entrega) y `dispatchTwice(h, session, name, args)` (dos `NetRouter.dispatch` con el
  mismo `opId`).
  - `Pen/Entries.spec` (o `Pen/Sell.spec` si pasa de 300 líneas):
    `it("SellBeast pays 60 s of the beast's coins, removes it and saves")` (perfil con una
    `meadow_rare` `Crystal`: `coins == 1920`, corral vacío, un `Save` más en el perfil falso);
    `it("refuses a sale whose index no longer holds that beast with no_such_beast")`;
    `it("the same SellBeast twice with one opId sells once")` (foco 2 de `plan.md`).
  - `Trip/FullPen.spec`:
    `it("with a full pen the arriving beast waits in the arms with its bar stopped")` (10 bestias;
    en la zona, `fullPen` es `{ species = "meadow_common" }` y la barra vale lo mismo 10 s después:
    la prueba de servicio de C11 del sprint 2);
    `it("ResolveFullPen 0 sells the arriving beast and ends the trip as delivered")` (`coins == 60`,
    carga vacía, corral con 10, `TripEnded("delivered")`);
    `it("ResolveFullPen 3 sells that pen beast and lets the arriving one in")`;
    `it("refuses ResolveFullPen outside the own delivery zone with too_far (E09)")`;
    `it("refuses ResolveFullPen with nothing waiting with nothing_waiting")`.
  - `Trip/FullPen.spec`, segundo `describe`:
    `it("leaving the zone clears fullPen and the bar falls again")`;
    `it("a player who leaves with a beast waiting drops it loose and sells nothing")` (foco 4);
    `it("ResolveFullPen twice with one opId changes coins and pen once")` (la entrega no es una
    acción: la detecta el servidor; solo `ResolveFullPen` lleva `opId`);
    `it("with 12 beasts in a pen of 10, selling a pen beast for the arriving one is still_full and changes nothing")`
    (foco 1: corral, saldo y brazos sin cambios; `ResolveFullPen 0` sí vende la que llega).
- [ ] **Paso 8: correr** `jest-roblox --backend studio-cli --testPathPattern "Pen/|Trip/FullPen"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 9: implementar** `Pen.sell`, el manejador de `SellBeast`, el corral lleno en
  `Trip/Delivery.luau` y el manejador de `ResolveFullPen`.
- [ ] **Paso 10: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 11:** Play en Studio con un cliente: el agente lleva al jugador desde el servidor con
  `Movement.teleport`, entrega, cobra en la placa (el estado `coins` sube), vende por
  `SellBeast` y llena el corral con «Add a beast» hasta ver `fullPen`. Una persona repite con dos
  clientes que el visitante no cobra en la placa ajena (E09).
- [ ] **Paso 12: commit** `feat(001): venta y corral lleno (R001-T037)`, y su revisión.

---

### R001-T038 · Mejoras con monedas: Pen, Feeder, Calm Kit y Soft Grip

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T037 · **Recorte:** no
- **Conducta:** la compra de mejoras, con precios y efectos en datos. `Cage` y `Suspension` quedan
  definidas y bloqueadas hasta tener carro. Recoge la mitad «barras con varias causas» del aplazado
  «Barras con varias causas y publicación de pen»: con el corral lleno, un `Calm` en la zona propia
  ya es posible.
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Crear: `src/shared/Rules/UpgradeRules.luau`, `tests/shared/Rules/UpgradeRules.spec.luau`,
  `tests/server/Services/Upgrades.spec.luau`, `src/server/Services/Trip/Holds.luau`,
  `tests/server/Services/Trip/Holds.spec.luau`
- Modificar: `src/server/Services/Upgrades.luau`, `src/server/Services/Pen/init.luau` (capacidad por
  `UpgradeRules`), `src/server/Services/Trip/init.luau`, `src/server/Services/Trip/Calm.luau`,
  `src/server/Services/Trip/Meters.luau`, `src/shared/Config/Validate.luau`,
  `tests/shared/Config/Validate.spec.luau`
- Partir: `Trip/Meters.luau` tiene 276 líneas y las causas con nombre no caben. Antes de cambiar
  conducta, `Meters.hold` y lo que lleva la cuenta de las detenciones pasan a `Trip/Holds.luau`
  (`Holds.hold`, `Holds.release`, `Holds.isHeld`); `Meters` lo usa. La firma de `hold` cambia de
  `hold(session, delta)` a `hold(session, cause, on)`: sus llamadas son `Calm.start`, la función local `stop` de `Calm` y
  `Meters.setZone`, y se cambian en el mismo commit.

**Interfaces:**
- Produce `UpgradeRules`:
  ```luau
  export type BuyInput = { read name: UpgradeName, read level: number, read coins: number, read hasCart: boolean }
  UpgradeRules.price(name: UpgradeName, level: number): number?   -- precio del nivel level + 1; nil en el máximo
  UpgradeRules.effect(name: UpgradeName, level: number): number   -- Step × level
  UpgradeRules.canBuy(input: BuyInput): (boolean, string?)        -- max_level, needs_cart, no_coins, en ese orden
  UpgradeRules.penCapacity(penLevel: number): number              -- PenStart + Pen.Step × nivel
  UpgradeRules.calmCharges(calmKitLevel: number): number          -- min(CalmCharges + Step × nivel, CalmChargesMax)
  ```
  Todas lanzan con un nivel fuera de `0..MaxLevel` o no entero.
- Produce `Upgrades` (tipos de R001-T035): `levelOf` lee `profile.upgrades` (0 sin perfil);
  `effect` = `UpgradeRules.effect(name, levelOf)`. `BuyUpgrade { name }`: `UpgradeRules.canBuy` con
  `hasCart = false` (los carros llegan en el sprint 4; R001-T062 lo cambia), cobra
  `Wallet.change(−price, "upgrade")`, sube el nivel, llama a `Pen.settle` (lo acumulado antes cuenta
  al ritmo viejo, foco 3), publica `upgrades`, dispara `UpgradeBought(session, name, nivel)`, pide
  `Persistence.saveNow` y devuelve el nivel. Publica `upgrades` al estar lista cada sesión.
- `Pen.capacityOf` = `UpgradeRules.penCapacity(levelOf(session, "Pen"))`; con un `Pen` comprado,
  la bestia que esperaba entra en la comprobación siguiente.
- `Trip/Calm`: las cargas de una sesión lista son `UpgradeRules.calmCharges(levelOf(session, "CalmKit"))`,
  también al rellenar en el corral; al comprar `Calm Kit`, una carga más al momento sin pasar del
  máximo nuevo (D65). Las cargas siguen sin guardarse (D55).
- `Trip/Meters.add` usa `SleepRules.rateFor(drain, ctx.Upgrades.effect(session, "SoftGrip"))`: vale
  para lo que se carga después de comprar (D65).
- `Trip/Holds` (partido de `Meters`): cada causa que detiene una carga tiene nombre (`"zone"`,
  `"calm:<userId>"`); un `Calm` cancelado resta solo el tiempo en que él fue la única causa (cierra
  el hueco de D59):
  ```luau
  Holds.hold(session: Session, cause: string, on: boolean)
  Holds.release(session: Session, cause: string): number  -- segundos en que esa causa detuvo sola la carga
  ```
  La carga guarda, por causa, los segundos acumulados en solitario, y el instante desde el que hay
  una sola causa; cada cambio del conjunto de causas suma al acumulador de la que estaba sola.
- `Validate`: por mejora, `#Prices == MaxLevel` y precios enteros, positivos y crecientes;
  `PenStart + Pen.Step × Pen.MaxLevel == PenMax`; `CalmCharges + CalmKit.Step × CalmKit.MaxLevel <= Economy.CalmChargesMax`.
  Firma `Validate.upgrades(upgrades: UpgradesConfig, economy: EconomyConfig): { string }`, y
  `Validate.all` la concatena.

- [ ] **Paso 0: partir `Trip/Meters.luau`** en `Meters` y `Holds` con la firma nueva de `hold` y sus
  tres llamadas, sin cambiar conducta todavía (una sola causa por carga). Correr
  `jest-roblox --backend studio-cli --testPathPattern "Trip/"`. Expected: PASS.
- [ ] **Paso 1: pruebas que fallan.**
  - `UpgradeRules.spec`: `it("has the maximum levels of the spec")` (Pen 4, Feeder 5, CalmKit 3,
    SoftGrip 5, Cage 5, Suspension 5); `it("prices the next level, and nothing at the top")`
    (`price("Feeder", 0) == 100`, `price("Feeder", 4) == 8000`, `price("Feeder", 5) == nil`,
    `price("Pen", 3) == 10000`); `it("raises every price with the level")`;
    `it("gives 5 pen space, 10% coins, one Calm charge and 5% slower Sleep per level")`
    (`penCapacity(0) == 10`, `penCapacity(4) == 30`, `effect("Feeder", 3)` ≈ 0,3,
    `effect("SoftGrip", 5)` ≈ 0,25, `calmCharges(0) == 2`, `calmCharges(3) == 5`);
    `it("refuses in the order max_level, needs_cart, no_coins")` (`Cage` en 5 sin carro ni monedas
    da `max_level`; `Cage` en 0 con monedas da `needs_cart`; `Feeder` en 0 con 99 da `no_coins` y con
    100, `true`); `it("throws on a level out of range")`.
  - `Upgrades.spec` (helpers `seeded` y `onPlate` de R001-T037):
    `it("buys Feeder with 100 coins: level 1, balance 0, saved and the pen makes 10% more")`;
    `it("counts the coins made before a Feeder at the old rate")` (foco 3: 3 `meadow_common`, 100 s,
    comprar, 100 s más: `uncollected.value == 300 + 330`);
    `it("refuses no_coins, max_level and needs_cart, and changes nothing")`;
    `it("two buys with coins for one: the second is no_coins and the balance never goes below 0")`
    (foco 5: 150 monedas, `Feeder` y otra vez `Feeder`);
    `it("the same BuyUpgrade twice with one opId buys once")`;
    `it("a Pen bought lets the beast waiting on a full pen in")`;
    `it("Calm Kit gives one more charge at once, and the refill fills to the new maximum")`.
  - `Trip/Holds.spec`: `it("a beast loaded after buying Soft Grip 2 drains 10% slower")`;
    `it("a Calm cancelled in the own delivery zone takes nothing from the bar")`;
    `it("a Calm cancelled after leaving the zone takes only the seconds after leaving")`;
    `it("cancelling one of two Calms on a cargo takes nothing while the other goes on")`.
  - `Validate.spec`: `it("passes the game's own Upgrades")`;
    `it("refuses prices that do not grow with the level")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "UpgradeRules|Upgrades|Trip/|Validate"`.
  Expected: FAIL en las nuevas; las de D59 de `Trip/CalmCancel.spec` siguen en verde.
- [ ] **Paso 3: implementar** `UpgradeRules`, `Upgrades`, la capacidad de `Pen`, las cargas y la
  compra de `Calm Kit`, `Soft Grip` y las causas con nombre de `Meters`.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5: commit** `feat(001): mejoras con monedas (R001-T038)`.

---

### R001-T039 · Perfil del corral: guardado, cierre y vuelta tras una desconexión

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T035, R001-T102 · **Recorte:** no
- **Conducta:** el perfil versión 2 (R001-T035) se valida entero, un perfil que se cierra deja de
  aceptar escrituras, los avisos de ProfileStore llegan al registro y la migración se ensaya en el
  universo de pruebas. Recoge los aplazados del sprint 1 «La sesión deja de estar lista al terminar
  su perfil», «Conectar los avisos de ProfileStore a Log y tipar el perfil» (salvo el cast de
  `ProfileStore.New`, ver aplazados), el comentario de cierre de `Main` y «Repetir el ensayo de
  guardado con conteos y permiso de revisiones».
- **Verificación:** `lune run tools/check` completo; ensayo de la migración en staging anotado en
  `trials/D64-migracion-perfil-v2.md`

**Archivos:**
- Crear: `tests/server/Services/PersistenceProfile.spec.luau`,
  `specs/001-lanzamiento/trials/D64-migracion-perfil-v2.md`
- Modificar: `src/shared/Rules/ProfileRules.luau`, `src/server/Services/Persistence.luau`,
  `src/server/Services/PlayerSession.luau`, `src/shared/Types/Context.luau`,
  `src/shared/Types/Deps.luau`, `src/shared/Types/ProfileStore.luau`, `src/server/Main.server.luau`,
  `tests/server/ServerHarness.luau`, `tests/shared/Rules/ProfileRules.spec.luau`,
  `tests/server/Services/PlayerSession.spec.luau`

**Interfaces:**
- Produce `ProfileRules.validate(profile: Profile): { string }` (un problema por línea, vacío si
  pasa), con las reglas de [validación](#perfil-versión-2-y-su-migración): especie con
  `BeastRegistry.has`, mutación ausente o de `Beast.Mutations`. `ProfileRules` y `BeastRegistry` están en
  `Rules`, y un módulo de `Rules` ya requiere otro (`LooseRules` a `WorldLayout`).
  `migrate`, tras las migraciones, rellena en la copia lo anidado que falte desde la plantilla
  (recursivo, como `Reconcile` de `FakeProfileStore`: solo claves ausentes, nunca sobrescribe), la
  valida y lanza `ProfileRules: the profile is invalid:` con los problemas; el perfil queda como
  llegó.
- Produce `PlayerSessionService.markEnded: (session: Session) -> ()`: una sesión `ready` pasa a
  `closing` sin cerrarse (el jugador sigue hasta que la expulsión llega); con otro estado no hace
  nada. `Persistence` la llama cuando el almacén termina la sesión del perfil sin pedirlo,
  **después** de expulsar: `Persistence.kick` no hace nada con una sesión `closing` (hoy, para no
  expulsar dos veces al jugador que ya se va), así que marcarla antes dejaría al jugador dentro sin
  perfil. Tras `markEnded`, `Wallet.change` responde `not_ready` y `PlayerStateSync` deja de enviar
  a ese jugador.
- Produce `Types/ProfileStore.ProfileStoreEvents = { read OnError: …, read OnOverwrite: …, read OnCriticalToggle: … }`
  con las firmas de `vendor/ProfileStore.luau` (líneas 1023 a 1025) y
  `ServerDeps.profileStoreEvents: ProfileStoreEvents?`. `Main` pasa `ProfileStore.OnError`,
  `ProfileStore.OnOverwrite` y `ProfileStore.OnCriticalToggle`; `Persistence.start` los conecta:
  `OnError` → `Log.count("Persistence", "store_error")` y `Log.warn` con el mensaje y la clave;
  `OnOverwrite` → `store_overwrite`; `OnCriticalToggle(true)` → `Log.warn("store is in critical state")`.
  `ServerHarness` pasa tres `Signal` de prueba en `h.storeEvents`.
- El comentario de `Main` sobre el cierre dice que lo hace el `BindToClose` del propio ProfileStore
  (D41) en el juego publicado, y que en Studio depende de que Studio llame a `BindToClose`.

- [ ] **Paso 1: pruebas que fallan.**
  - `ProfileRules.spec`: `it("refuses an upgrade level that is not a whole number in its range")`
    (`Feeder = 6`, `Pen = 1.5`, `CalmKit = -1`); `it("refuses negative or infinite coins and uncollected")`;
    `it("refuses a beast without a species")`;
    `it("refuses a beast of an unknown species or mutation")` (`"meadow_dragon"`, `mutation = "Rainbow"`);
    `it("fills a missing upgrade level instead of refusing the profile")` (`upgrades` sin `Cage`:
    migra con `Cage == 0` y los demás niveles intactos);
    `it("leaves an invalid profile as it came")`.
  - `PersistenceProfile.spec`:
    `it("a player who leaves and joins again keeps coins, upgrades and pen")` (forma general de E12);
    `it("ends every session on close and saves each one's coins")` (tres jugadores con monedas
    distintas, `h.store:close()`: tres perfiles guardados con sus monedas);
    `it("a session whose profile session ended is kicked and then refuses coin changes with not_ready")`
    (`h.store:stealSession`: el jugador falso recibe `Kick` con el mensaje de sesión movida,
    `Wallet.change` da `not_ready` y `session.state == "closing"`);
    `it("counts and warns what ProfileStore reports")` (los tres eventos de `h.storeEvents`).
  - `PlayerSession.spec`: `it("markEnded moves a ready session to closing and leaves the others")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "ProfileRules|PersistenceProfile|PlayerSession"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar** `validate`, `markEnded`, los eventos del almacén, `Main` y el arnés.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5: commit** `feat(001): perfil versión 2 validado y sesión que termina (R001-T039)`.
- [ ] **Paso 6: ensayo de la migración** (con la precondición 1 hecha; una persona entra):
  1. leer por Open Cloud la entrada `Player_<UserId>` del almacén `PlayerProfiles` de la cuenta de
     prueba (skills `rbx-open-cloud-usage` y `rbx-permissions` del MCP de Roblox Studio, con
     `open_cloud_invoke`); anotar versión, número de bestias y sus especies y mutaciones;
  2. publicar la rama con `lune run tools/publish -- staging` (D52); anotar la versión del lugar;
     reiniciar los servidores del universo para que nadie caiga en uno de la versión 23, que no lee
     la versión 2. La llamada de Open Cloud para reiniciar se busca antes en la documentación (skill
     `rbx-open-cloud-usage`) y no se da por supuesta; si no existe o la clave no tiene el permiso, se
     espera a que la lista de servidores del lugar quede vacía y la nota lo dice;
  3. la persona entra, entrega una bestia, cobra en la placa y sale;
  4. leer otra vez: `version == 2`, las mismas bestias más la entregada, `coins` > 0, los niveles a
     0 y `settledAt` distinto de 0;
  5. la persona vuelve a entrar en otro servidor: el saldo es el mismo;
  6. anotar cada lectura, las sesiones que cuenta el almacén y las revisiones de la entrada
     (`universe-datastores.versions:list`) en `trials/D64-migracion-perfil-v2.md`.
  Si la precondición 1 falta, el ensayo se hace con el tablero de `DevTools` y la nota lo dice.
- [ ] **Paso 7: commit** `docs(001): ensayo de la migración del perfil versión 2 (R001-T039)`.

---

### R001-T040 · Mutaciones al aparecer

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T035, R001-T039 · **Recorte:** no
- **Conducta:** cada bestia que puebla un punto tira su mutación con el azar sembrado del servidor y
  la lleva a la vista: en el mundo, en brazos y en el corral (D67). Recoge el aplazado «Pruebas
  pendientes de Population y Loose» y, de «Bordes de bestias sueltas y muerte», el punto que queda
  vacío si `respawnPoint` lanza.
- **Verificación:** `lune run tools/check` completo; Play en Studio: una bestia con mutación se
  distingue en el mundo y en brazos

**Archivos:**
- Modificar: `src/shared/Rules/SpawnRules.luau`, `src/server/Services/Beasts/init.luau`,
  `src/server/Services/Beasts/Models.luau`, `src/server/Services/Beasts/Population.luau`,
  `src/shared/Config/BeastLook.luau`, `src/client/Controllers/BeastView/BeastBlocks.luau`,
  `src/client/Controllers/BeastView/init.luau`, `src/client/Controllers/Carry/Follow.luau`,
  `tests/shared/Rules/SpawnRules.spec.luau`, `tests/server/Services/Beasts/Population.spec.luau`,
  `tests/server/Services/Beasts/Loose.spec.luau`, `tests/client/Controllers/BeastView/Looks.spec.luau`
- Crear: `tests/server/Services/Trip/Mutation.spec.luau`

**Interfaces:**
- Produce `SpawnRules.mutationFor(roll: number): Beast.Mutation?` (los umbrales de la
  [tirada](#mutaciones-configmutations), de la más rara a la más común) y
  `SpawnRules.rollMutation(rng: Random): Beast.Mutation?` = `mutationFor(rng:NextNumber())`.
- `Population` tira con su `Random` sembrado al poblar cada punto, al arrancar y al reponer, y
  llama a `hooks.spawn(species, point, mutation)`. `Beasts.spawn` no tira (D67). `Models` pone el
  atributo `Mutation` en el modelo. Si `respawnPoint` lanza, el punto lo vuelve a intentar en la
  comprobación siguiente y se cuenta `Log.count("Beasts", "respawn_failed")`.
- `Config.BeastLook.Mutations: { [string]: { read Accent: Color3 } }` con los colores de partida;
  `BeastBlocks.build(name, species, mutation)` pinta el acento con ese color y material `Neon`;
  `BeastView` pasa el atributo `Mutation`; `Carry/Follow` pasa la del modelo cargado.

- [ ] **Paso 1: pruebas que fallan.**
  - `SpawnRules.spec`: `it("rolls Shadow below 0.002, Crystal below 0.012, Golden below 0.062 and nothing above")`
    (`mutationFor(0.0019) == "Shadow"`, `(0.002) == "Crystal"`, `(0.0119) == "Crystal"`,
    `(0.012) == "Golden"`, `(0.0619) == "Golden"`, `(0.062) == nil`);
    `it("lands near 5%, 1% and 0.2% in 10,000 rolls of a fixed seed")` (`Random.new(42)`;
    tolerancia, anotada en la prueba: `Golden` entre 400 y 600, `Crystal` entre 60 y 140, `Shadow`
    entre 5 y 35).
  - `Beasts/Population.spec`: `it("rolls each beast's mutation from the server's seed when it fills a spot")`
    (dos arranques con `seed = 7` dan las mismas mutaciones); `it("drops a Gone record 60 s later")`;
    `it("refills a spot once per capture")`; `it("tries a spot again when its new point cannot be drawn")`.
  - `Beasts/Loose.spec`: `it("a sprinting player at 13 studs is not noticed")`;
    `it("a frame after a capture at the instant of expiry leaves the beast carried")`.
  - `Trip/Mutation.spec`: `it("a Golden beast keeps Golden in the arms and in the pen")`
    (`Beasts.spawn("meadow_common", pos, "Golden")`, captura y entrega: la entrada del corral tiene
    `mutation == "Golden"`); `it("a caught loose beast keeps its mutation")`;
    `it("a beast that escapes and expires takes its mutation with it")`.
  - `BeastView/Looks.spec`: `it("paints a Golden beast's accent gold, in Neon")`;
    `it("draws a beast without mutation as before")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "SpawnRules|Beasts/|Trip/Mutation|Looks"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar** la tirada, `Population`, el atributo, el acento y el reintento.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5:** Play en Studio: buscar una bestia con atributo `Mutation` (o crearla con
  `Beasts.spawn` desde `execute_luau`), capturarla y entregarla; captura PNG en horizontal.
- [ ] **Paso 6: commit** `feat(001): mutaciones al aparecer (R001-T040)`.

---

### R001-T041 · Corral en el mundo: bestias a la vista, monedas dibujadas, placa y cartel

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T040, R001-T037 · **Recorte:** no
- **Conducta:** lo que se ve de un corral, propio o ajeno, con un número limitado de monedas
  dibujadas (D14).
- **Verificación:** `lune run tools/check` completo; captura con 10.000 monedas acumuladas (aviso
  «Add 10,000 coins»)

**Archivos:**
- Crear: `src/shared/Rules/CoinPileRules.luau`, `tests/shared/Rules/CoinPileRules.spec.luau`,
  `src/server/Services/World/PenShow.luau`, `tests/server/Services/World/PenShow.spec.luau`,
  `src/client/Controllers/PenView/CoinPile.luau`, `tests/client/Controllers/PenView.spec.luau`
- Modificar: `src/shared/Rules/WorldLayout.luau`, `src/shared/Config/World.luau`,
  `src/server/Services/World/init.luau`, `src/server/Services/World/Map.luau`,
  `src/client/Controllers/PenView/init.luau`, `tests/shared/Rules/WorldLayout.spec.luau`

**Interfaces:**
- Produce `CoinPileRules.pile(value: number): { read count: number, read scale: number }` con la
  [fórmula](#corral-y-monedas-configeconomy).
- Produce `WorldLayout.penSpots(index: number): { Point }`: `PenColumns × PenRows` puntos dentro del
  corral de la parcela, en rejilla, por orden de fila.
- `Map`: cada parcela lleva la etiqueta `Plot` y el atributo `PlotIndex`; su placa es una marca
  plana `Plate` de material `Neon` (dorada) en `WorldLayout.plot(index).plate`.
- `World/PenShow.luau` (lo usa `World`, que escucha `ctx.Pen.PenChanged` y la salida de cada
  sesión): por parcela con dueño, atributos `OwnerUserId`, `CoinsValue`, `CoinsAt`, `CoinsRate` en el
  modelo `Plot<n>`; una carpeta `PenBeasts` con una `Part` invisible, anclada y sin colisión ni
  consulta por bestia, en `penSpots`, con atributos `Species` y `Mutation`; el cartel dice el nombre
  y `{Format.thousands(rate, 1)}/s`. Al salir el dueño, todo eso se borra antes de que la parcela
  quede libre (foco 4 de `plan.md`). Los atributos cambian solo en eventos (guía, «Red», 9).
- `PenView` (cliente): sigue las parcelas con `CollectionService` (`Plot`, también las que llegan
  por streaming); dibuja cada `PenBeast` con `ctx.BeastView.buildDrawing(name, species, mutation)`;
  sobre el corral, `CoinPileRules.pile` de `EconomyRules.accrued` con `serverTime` cada
  `BeastLook.ViewCheckSeconds`, con sus monedas sacadas de una reserva de `MaxDrawnCoins` y un
  `BillboardGui` con `Format.thousands`; cuando el `CoinsValue` de la parcela propia baja (un cobro
  deja la fracción, casi nunca 0 exacto), un destello sobre la placa.
- `PenView` dibuja solo la parcela propia y las que tienen el centro de su corral a menos de
  `Config.World.PenViewDistance` (120 studs) de la cámara, comprobado cada
  `BeastLook.ViewCheckSeconds`; al salir de esa distancia devuelve sus modelos y sus monedas a la
  reserva ([rendimiento](#mundo-worldlayout-y-configworld)).

**Entregas:** (1) servidor: `CoinPileRules`, `penSpots`, `Map` y `PenShow` (pasos 1 a 4 con sus
pruebas), commit `feat(001): corral del servidor a la vista (R001-T041)` y revisión; (2) cliente:
`PenView` y `CoinPile` (pasos 1 a 6 con las suyas), commit del paso 6 y revisión.

- [ ] **Paso 1: pruebas que fallan.**
  - `CoinPileRules.spec`: `it("draws nothing for less than one coin")` (`pile(0)`, `pile(0.5)`:
    `count == 0`, `scale == 1`); `it("draws one coin per 10 up to 20")` (`pile(1).count == 1`,
    `pile(95).count == 10`, `pile(200).count == 20`); `it("draws 20 coins at most, 1.85 times as big, for 10,000 (E16)")`
    (`pile(10000)`: `count == 20`, `scale` ≈ 1,849); `it("never grows a coin past 3 times")`
    (`pile(1e9).scale == 3`); `it("never shrinks as the value grows")` (de 0 a 10^6 en pasos de ×1,5).
  - `WorldLayout.spec`: `it("lays out 30 pen spots inside the pen, no two closer than 3 studs")`.
  - `World/PenShow.spec`: `it("shows each beast of the owner's pen on the plot with its species and mutation")`;
    `it("writes the coins on the plot as value, instant and rate")`;
    `it("writes the owner's name and coins per second on the sign")`;
    `it("empties the plot to view when its owner leaves, before another player gets it")`.
  - `PenView.spec` (con `ClientHarness`, `describe` de 5 pruebas como mucho, helpers
    `plotWith(harness, index, attributes, beasts): Model` y `pileOf(harness, index): { BasePart }`):
    `it("draws the beasts of a pen with their mutation")`;
    `it("draws 20 coins at most and the label 10,000 for 10,000 coins (E16)")`;
    `it("grows the pile as the coins accrue on the shared clock")`;
    `it("reuses its coins instead of making new ones")`;
    `it("drops what it drew for a plot that emptied")`;
    `it("draws a far plot only when the camera comes within 120 studs, and always the own one")`;
    `it("flashes the own plate when its CoinsValue goes down")` (de 10.000 a 0,4).
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "CoinPileRules|WorldLayout|PenShow|PenView"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar** `CoinPileRules`, `penSpots`, la placa y la etiqueta de `Map`,
  `PenShow` y `PenView`.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5:** Play en Studio en horizontal: pulsar «Add 10,000 coins», ver 20 monedas y el rótulo
  `10,000`, pisar la placa (por `Movement.teleport`) y ver el destello y el saldo. Captura PNG.
- [ ] **Paso 6: commit** `feat(001): corral en el mundo, monedas dibujadas y placa (R001-T041)`.

---

### R001-T042 · Paneles de corral y de mejoras, contador de monedas y aviso de regreso

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T035, R001-T036, R001-T038 · **Recorte:** no
- **Nota de dependencias (C16):** los paneles muestran `{rate}/s` y `Sell for {value}` con
  `EconomyRules` (R001-T036) y el precio y el efecto siguientes con `UpgradeRules` (R001-T038). La
  entrega 1 no los usa: puede empezar con R001-T035 y esperar a las otras dos para su commit.
- **Conducta:** las pantallas de la economía, montadas con las piezas base y con su acabado. Recoge
  el aplazado del sprint 1 «Ocultar o apartar los controles táctiles con una ventana abierta».
- **Verificación:** `lune run tools/check` completo; capturas en horizontal (D51, C13) en el Galaxy
  A06 simulado

**Archivos:**
- Crear: `tests/client/Controllers/EconomyControls.spec.luau`,
  `tests/client/Controllers/PanelControls.spec.luau`, `tests/client/UI/Hud/CoinsCounter.spec.luau`,
  `tests/client/UI/Hud/WelcomeBack.spec.luau`, `tests/client/UI/Panels/PenPanel.spec.luau`,
  `tests/client/UI/Panels/UpgradesPanel.spec.luau`, `tests/client/UI/Panels/FullPenPrompt.spec.luau`
- Modificar: `src/client/Controllers/EconomyControls.luau`, `src/client/Controllers/PanelControls.luau`,
  `src/client/UI/Hud/CoinsCounter.luau`, `src/client/UI/Hud/PanelButtons.luau`,
  `src/client/UI/Hud/WelcomeBack.luau`, `src/client/UI/Panels/PenPanel.luau`,
  `src/client/UI/Panels/UpgradesPanel.luau`, `src/client/UI/Panels/FullPenPrompt.luau`,
  `src/client/UI/Theme.luau` (`Theme.Panels`), `src/client/UI/Assets.luau`,
  `assets/ui/make-icons.ps1`, `assets/ui/README.md`
- Crear también: los `assets/ui/icon-*.png` nuevos que dibuja el script

**Interfaces:**
- Produce `EconomyControls` (tipos de R001-T035): lee y valida `coins`, `pen`, `penCapacity`,
  `uncollected`, `upgrades`, `fullPen` y `offlineEarned` de `ClientState` (un valor que no tiene la
  forma se ignora con `Log.warn`); `sell`, `resolveFullPen` y `buy` mandan `SellBeast`,
  `ResolveFullPen` y `BuyUpgrade` con `task.spawn` y `NetClient.request`, y un rechazo dispara
  `Refused(code)`.
- Produce `PanelControls`: un panel abierto a la vez; abrir llama a `deps.setTouchControls(false)` y
  cerrar el último, a `setTouchControls(true)`; `fullPen` abre `FullPen` y su borrado lo cierra.
- Produce las pantallas (cada una con `build(parent, ctx): ScreenHandle`, piezas base, estados de
  reposo, pulsación y foco, y animación de `Motion`; textos de pantalla como constantes de su
  módulo, como `CaptureButton`; nombres y efectos de las mejoras de `Config.Upgrades`):
  - `CoinsCounter`, arriba a la derecha: icono `Coin` y `Format.thousands(coins)`; con cada cambio
    cuenta hasta el saldo nuevo en `Theme.Panels.CountSeconds` y late con `Motion.pulse`.
  - `PanelButtons`, a la izquierda: dos `Button`, `Pen` (icono `Paw`) y `Upgrades` (icono
    `Upgrades`), que abren su panel.
  - `WelcomeBack`: con `offlineEarned > 0`, una vez por sesión,
    `Toast.show("Welcome back! Your pen made {n} coins while you were away.", "good")`.
  - `PenPanel`: `Window` «My Pen» con `{n}/{capacity}`; una `ItemSlot` por bestia con su nombre
    (con la mutación delante, `Golden Meadow Snoozer`) y `{rate}/s`; al elegir una, `Sell for {value}`;
    la primera pulsación cambia el texto a `Sure? Sell for {value}` durante
    `Theme.Panels.ConfirmSeconds` y la segunda dentro de ese plazo manda `sell`. Vacío:
    `Your pen is empty. Bring a beast home!`.
  - `UpgradesPanel`: `Window` «Upgrades» con una fila por mejora: nombre, `Lv {n}/{max}`, efecto
    del nivel siguiente y un `Button` `Buy {price}`; apagado sin monedas; `MAX` en el máximo;
    `Needs a cart` en `Cage` y `Suspension`.
  - `FullPenPrompt`: `Window` «Your pen is full!» con `Sell one to make room. The new beast can go too.`;
    primero la que llega (etiqueta `New`) y después las del corral, cada una con `Sell for {value}`;
    elegir manda `resolveFullPen(index, entry)` (0 la que llega).
  - Los rechazos se muestran con `Toast.show(…, "bad")`: `no_coins` → `Not enough coins!`;
    `max_level` → `Already maxed out!`; `needs_cart` → `You need a cart for that.`;
    `no_such_beast` → `That beast is gone. Try again.`; `too_far` → `Go to your pen to choose.`;
    `still_full` → `Still no room. Sell the new beast instead.`.
- Produce en `Assets.Icons` los identificadores de `Coin`, `Paw`, `Upgrades`, `Feeder`, `SoftGrip`,
  `Lock` y `Check`; `CalmKit` usa `Calm`, y `Cage` y `Suspension`, `Cart`.

**Entrega 1 (estado, contador, botones y aviso):**

- [ ] **Paso 1: pruebas que fallan** (con `ClientHarness`; helpers `pushState(harness, values)` y
  `sentArgs(harness, name)` como en `TripControls.spec`):
  - `EconomyControls.spec`: `it("reads coins, pen, capacity and upgrades from the state")`;
    `it("ignores a pen state that is not a list of entries")`;
    `it("sell sends SellBeast with index, species and mutation")`;
    `it("buy sends BuyUpgrade with the name")`; `it("fires Refused with the code of a refused buy")`.
  - `PanelControls.spec`: `it("opening a panel hides the touch controls and closing it shows them again")`
    (`h.touchControls` es `{ false, true }`); `it("opening another panel closes the first")`;
    `it("fullPen opens the full pen prompt and clearing it closes it")`.
  - `CoinsCounter.spec`: `it("shows 3,500 with the coin icon")`;
    `it("counts up to the new balance over 0.4 s")` (a 0,2 s, un valor intermedio; a 0,4 s, el
    final).
  - `WelcomeBack.spec`: `it("shows the coins made while away once")`;
    `it("shows nothing when nothing was made")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "EconomyControls|PanelControls|CoinsCounter|WelcomeBack"`.
  Expected: FAIL.
- [ ] **Paso 3: implementar** los dos controladores, `CoinsCounter`, `PanelButtons`, `WelcomeBack` y
  `Theme.Panels`.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5: commit** `feat(001): monedas en pantalla y control de paneles (R001-T042)`, y su
  revisión.

**Entrega 2 (paneles e iconos):**

- [ ] **Paso 6: pruebas que fallan.**
  - `PenPanel.spec`: `it("lists each beast with its name and coins per second, and the pen as 3/10")`;
    `it("sells only on a second press within 3 s")`;
    `it("goes back to Sell after 3 s without the second press")`.
  - `UpgradesPanel.spec`: `it("shows level, next effect and price of each upgrade")`;
    `it("greys out what the player cannot pay and shows MAX at the top level")`;
    `it("shows Needs a cart for Cage and Suspension")`; `it("Buy sends BuyUpgrade")`.
  - `FullPenPrompt.spec`: `it("lists the arriving beast first and the pen after, each with its sell value")`;
    `it("choosing one sends ResolveFullPen with its index, 0 for the arriving one")`;
    `it("closes when fullPen is cleared")`.
- [ ] **Paso 7: correr** `jest-roblox --backend studio-cli --testPathPattern "Panels/"`. Expected: FAIL.
- [ ] **Paso 8: implementar** los tres paneles y los textos de rechazo.
- [ ] **Paso 9: iconos**, como en R001-T031: ampliar `assets/ui/make-icons.ps1` con `icon-coin.png`,
  `icon-paw.png`, `icon-upgrades.png`, `icon-feeder.png`, `icon-softgrip.png`, `icon-lock.png` e
  `icon-check.png`; correr `powershell -File assets/ui/make-icons.ps1 -OutDir assets/ui` (Expected:
  los siete PNG); subirlos con `upload_image` del MCP de Roblox Studio; anotar cada identificador en
  `Assets.Icons` y en `assets/ui/README.md`. Si la subida falla, el identificador queda vacío y la
  nota lo dice.
- [ ] **Paso 10: correr** `lune run tools/check`. Expected: `check: 6 steps passed`; con
  `grep -rn "rbxassetid" src/`, todo identificador sale de `Assets.luau`.
- [ ] **Paso 11:** Play en el Galaxy A06 simulado en horizontal: abrir los dos paneles (el salto de
  Roblox desaparece con un panel abierto), vender con confirmación, comprar `Feeder`, llenar el
  corral con «Add a beast» y resolverlo. Capturas PNG en horizontal, enviadas al usuario como
  archivo.
- [ ] **Paso 12: commit** `feat(001): paneles de corral y de mejoras (R001-T042)`, y su revisión.

---

### R001-T103 · Infra: arranque con guardas, envío de estado que no pierde claves y casos límite del cliente

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T035, R001-T101 · **Recorte:** no
- **Conducta:** el saldo y el corral viajan por `PlayerStateSync`; una clave que no llega deja el
  contador mal hasta el cambio siguiente (hueco de D48). Recoge los aplazados del sprint 1
  «Reenviar las claves no entregadas», «Casos límite de PlayerStateSync en el cliente», «Guardas de
  Lifecycle contra init que cede y start bloqueante» y, de «Quitar duplicación de Infra y de los
  dobles de prueba», el `xpcall` común de `Lifecycle` y `NetRouter`.
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Crear: `src/shared/Infra/Failure.luau`, `tests/shared/Infra/Failure.spec.luau`,
  `tests/shared/Infra/PlayerStateSyncResend.spec.luau`
- Modificar: `src/shared/Infra/Lifecycle.luau`, `src/server/Services/NetRouter.luau`,
  `src/shared/Infra/PlayerStateSync.luau`, `src/client/State/ClientState.luau`,
  `tests/shared/Infra/Lifecycle.spec.luau`, `tests/client/State/ClientState.spec.luau`

**Interfaces:**
- Produce `Failure.of(step: () -> ()): string?`: corre `step` con `xpcall` y devuelve lo que lanzó
  con su traza, o `nil`. `Lifecycle` y `NetRouter` lo usan en vez de su copia.
- `Lifecycle.run`: corre cada `init` en un hilo propio y lanza
  `Lifecycle: <nombre>.init yielded` si el hilo no terminó al volver; corre cada `start` en un hilo
  propio y, si cede, cuenta `start_yielded`, avisa y sigue con el siguiente.
- `PlayerStateSync`: si enviar el mensaje lanza, envía cada clave en un mensaje propio; las que
  pasan llegan, y cada una que falla se cuenta (`send_failed`), se avisa con su nombre y sigue
  marcada como cambiada, para que el envío siguiente la intente otra vez (cierra el hueco de D48).
- `ClientState`: una clave en `cleared` que no tenía valor no dispara `changed`; una tabla vacía
  llega como tabla vacía.

- [ ] **Paso 1: pruebas que fallan.**
  - `Failure.spec`: `it("returns nil for a step that runs clean")`;
    `it("returns what the step raised with its traceback")`.
  - `Lifecycle.spec`: `it("throws naming a module whose init yields")`;
    `it("a start that yields does not hold back the next module's start, and is counted")`.
  - `PlayerStateSyncResend.spec`: `it("when one key cannot be sent, the others still reach the client in the same flush")`
    (el transporte lanza con cualquier mensaje que lleve la clave `fullPen`; `coins` llega);
    `it("counts and names the key that could not be sent")`;
    `it("sends a key that failed again on the next flush")` (el transporte deja de lanzar: `fullPen`
    llega en el envío siguiente sin que nadie la vuelva a escribir).
  - `ClientState.spec`: `it("a key cleared before it ever had a value fires nothing")`;
    `it("keeps an empty pen as an empty table")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "Failure|Lifecycle|PlayerStateSyncResend|ClientState"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar** `Failure`, las guardas, el envío por clave y `ClientState`.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5:** Play en Studio: con el corral vacío, el estado `pen` llega al cliente como tabla
  vacía (se comprueba la serialización real, que la prueba con el transporte doble no ve).
- [ ] **Paso 6: commit** `fix(001): arranque con guardas y estado que no pierde claves (R001-T103)`.

---

### R001-T043 · Simulación de balance: primera mejora antes de 3 minutos

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T042, R001-T038, R001-T040 · **Recorte:** no
- **Conducta:** una simulación determinista del jugador nuevo que convierte la meta de ritmo en una
  prueba. Depende de R001-T040 por `SpawnRules.rollMutation` (C17).
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Crear: `tests/balance/BalanceSim.luau`, `tests/balance/FirstUpgrade.spec.luau`
- Modificar: `docs/balance.md`

**Interfaces:**
- Consume solo reglas y `Config`: `MovementRules`, `EconomyRules`, `UpgradeRules`, `SpawnRules`,
  `WorldLayout`, `BeastRegistry`, `Config.Trip`, `Config.Movement.FixedSpeed`.
- Produce:
  ```luau
  export type Options = { read seed: number, read plot: number, read seconds: number }
  export type Event = { read at: number, read kind: "delivered" | "collected" | "bought", read detail: string, read coins: number }
  BalanceSim.run(options: Options): { Event }
  BalanceSim.firstPurchaseAt(events: { Event }): number?
  ```
- El jugador simulado, con `FixedSpeed` (0): elige la especie de más `coinsPerSecond` cuyo
  indicador desde el centro de su banda (`x = 0`) a la zona de entrega de su parcela es `reach`;
  anda hasta allí a `walkSpeed`, captura en `CaptureHoldSeconds`, vuelve a `walkSpeed × loadFactor`
  sin baches ni `Sprint`, entrega, va a la placa (`PlotWidth × 0,4` studs andando) y cobra, y compra
  la mejora más barata que puede pagar, sin las que piden carro. `run` crea un único
  `local rng = Random.new(options.seed)` al empezar, y la mutación de cada bestia sale de
  `SpawnRules.rollMutation(rng)`: un `Random.new(seed)` por bestia daría siempre la misma tirada.

- [ ] **Paso 1: pruebas que fallan.**
  - `it("buys the first upgrade before 180 s")`: `firstPurchaseAt(run({ seed = 1, plot = 4, seconds = 600 })) < 180`.
    Con los valores de este plan, la primera compra es `Feeder` hacia los 85 s (dos `Dandy Dozer`
    entregadas a los ~41 y ~83 s).
  - `it("never has a negative balance")`: el campo `coins` de cada evento es ≥ 0.
  - `it("pays more for each next level of every upgrade")` (sobre `Config.Upgrades`).
  - `it("gives the same events for the same seed")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "balance/"`.
  Expected: FAIL, el módulo no existe.
- [ ] **Paso 3: implementar** `BalanceSim`.
- [ ] **Paso 4:** añadir a `docs/balance.md` la sección «Corral y monedas» con las tablas de
  producción, venta, mutaciones y mejoras de este plan y el resultado de la simulación: la hora de
  cada compra en los 600 s y cuándo se llena el corral.
- [ ] **Paso 5: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 6: commit** `test(001): simulación de la primera mejora (R001-T043)`.

---

### R001-T044 · Cierre del sprint 3

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T043, R001-T041, R001-T038, R001-T103 · **Recorte:** no
- **Conducta:** aplica la definición de terminado de sprint de la guía.
- **Verificación:** entrada del sprint 3 en `acceptance-evidence.md` con la salida real de
  `lune run tools/check` completo y el recorrido de los cuatro niveles

**Archivos:**
- Modificar: `specs/001-lanzamiento/acceptance-evidence.md`, `docs/rendimiento.md`

- [ ] **Paso 1:** con todo el sprint en `main` (el usuario pide integrar), correr
  `lune run tools/check` y pegar la salida. Expected: `check: 6 steps passed`.
- [ ] **Paso 2: protocolo de cuatro niveles**, anotando qué se probó y qué pasó:
  1. solo en Studio (agente, teletransportes desde el servidor): entregar, cobrar en la placa,
     vender, comprar cada mejora, corral lleno y E16 con «Add 10,000 coins»;
  2. dos clientes en Studio (una persona): el visitante ve las bestias y las monedas del otro
     corral y no cobra en su placa (E09); el dueño sale y su corral se vacía a la vista; un jugador
     intenta `ResolveFullPen` fuera de su zona; la prueba de Server Authority con varios jugadores
     que pedía D40 («se revisa si… muestra saltos»);
  3. teléfono de referencia (una persona): paneles, contador y cobro con toques reales;
  4. lugar de pruebas publicado con `lune run tools/publish -- staging`: E08 (3 bestias, salir
     10 min, volver, pisar la placa) y el corral conservado en otro servidor.
- [ ] **Paso 3:** comprobar que el ensayo de la migración de R001-T039 está anotado y que staging
  sirve la versión 2; si no, hacerlo aquí.
- [ ] **Paso 4:** probar a publicar con el lugar abierto por otro desarrollador en Studio y con una
  partida de prueba en marcha, y anotar qué pasa (aplazado del sprint 1 «Probar la publicación con
  el lugar abierto por otro»).
- [ ] **Paso 5:** medir el peor caso a la vista ([rendimiento](#mundo-worldlayout-y-configworld)):
  en Studio con el MicroProfiler (skill `rbx-perf-profiling`), los corrales al alcance de
  `PenViewDistance` llenos con «Add a beast» y con 10.000 monedas cada uno; si pasa de las metas
  del informe 05, bajar `PenViewDistance` y repetir. Después, en el teléfono con el lugar publicado
  si ya hay teléfono de referencia (pregunta 9). Añadir la fila del sprint 3 a `docs/rendimiento.md`
  con los dos casos.
- [ ] **Paso 6:** capturas PNG en horizontal de las pantallas nuevas (contador, paneles, corral
  lleno, aviso de regreso, pila de monedas), enviadas al usuario como archivo.
- [ ] **Paso 7:** clasificar los defectos abiertos como bloqueantes o aplazados; los aplazados,
  como tareas para el plan del sprint 4.
- [ ] **Paso 8:** en Linear, pasar a Done las issues terminadas de `001·S3`.
- [ ] **Paso 9: commit** `docs(001): cierre del sprint 3 (R001-T044)`.

---

## Aplazados que no entran en el sprint 3

Del cierre de los sprints 1 y 2; ninguna tarea de este sprint toca su código o depende de él. Una
línea cada uno, con el motivo y dónde encaja.

Del sprint 2:

- «Bordes de bestias sueltas y muerte», salvo el punto vacío (R001-T040): el muestreo del aviso por
  `Sprint` cada 0,2 s, el respaldo si un personaje reaparece sin `Died` y `Calm.start` con un muerto.
  El corral no los toca; sprint 5, cuando `Beasts` y `Trip` crecen con los carros.
- «Pruebas de la costura del Humanoid»: ninguna tarea toca `HumanoidEvents`; sprint 5, con el salto
  del carro.
- «Robustez del HUD del viaje» (NaN en la validación, `Sprint` que se queda activo, marcas
  repintadas) y el NaN de `SleepRules.lowest`, que no es alcanzable: el HUD del viaje no cambia;
  sprint 4, con el HUD de `Speed` (R001-T055).
- «Pulido de efectos del viaje»: estético; sprint 7 (R001-T091).
- «Limpieza de Config/Input y de la llegada de GameActions»: este sprint no añade acciones; con la
  próxima acción de `Config/Input`.
- Vigilar «Unknown action nil» en el registro del servidor en el teléfono: no es una tarea; se
  mira en el nivel 3 de R001-T044.

Del sprint 1, de los que el plan del sprint 2 situaba en el sprint 3:

- «Limpieza de sesión tolerante a fallos», salvo el conteo de R001-T102: que las demás limpiezas
  sigan tras una que lanza pide leer cómo vacía Trove su lista y cambiar cómo cada servicio
  registra la suya; sprint 7 (R001-T093, repaso de autoridad y robustez).
- «Quitar duplicación de Infra y de los dobles de prueba», salvo el `xpcall` común (R001-T103):
  `StateKeys` en dos módulos y el `PROFILE` de prueba en tres specs no cambian conducta; cuando se
  toquen esos archivos por otra causa.
- «Conectar los avisos de ProfileStore a Log y tipar el perfil», parte del cast de
  `ProfileStore.New` en `Main`: `vendor/` queda fuera del análisis de tipos (D47), así que quitar el
  cast no comprobaría nada; se revisa si `vendor/` entra en el análisis.
- «Pruebas del cableado de DevTools» (aviso y puerta `deps.devTools`): `DevTools` no llega a
  producción y su cableado se ve en cada partida de Studio; sprint 7.
- «Ajustar tamaño de función en specs y capa de State»: la forma de los `describe` ya lo esquiva;
  sprint 7, con las demás reglas de `tools/arch`.
- «Aislar los DataStores de la CI»: ninguna prueba de este sprint escribe en un DataStore real (todas
  usan `FakeProfileStore`); antes de la primera que lo haga.

## Autorrevisión de writing-plans

Hecha el 2026-12-13 sobre este archivo, con la spec y el código de `main` (`78be3e1`) delante.

1. **Cobertura de la spec.** Entrega al corral de cada bestia dormida o inquieta y barras detenidas
   en la zona → R001-T037. Producción por especie y mutación → R001-T036, R001-T037. Monedas sobre
   el corral, cobro en la placa y saldo que sube en ese momento → R001-T037 (D62), R001-T041. 20
   monedas dibujadas que crecen y rótulo con el total → R001-T041. Sin tope conectado y 2 h sin
   conexión → R001-T036, R001-T037. Corral de 10 a 30, corral lleno con venta que puede ser la que
   llega, venta por 60 s de producción → R001-T037, R001-T038. `Pen`, `Feeder`, `Calm Kit` y
   `Soft Grip` con sus niveles y efectos; `Cage` y `Suspension` definidas y bloqueadas → R001-T038.
   Nada comprable con azar → mutación solo al aparecer, R001-T040. Mutaciones al 5 %, 1 % y 0,2 %
   con ×2, ×4 y ×8, visibles y perdidas con la bestia → R001-T040. Cartel con nombre y producción
   (los renacimientos, en el sprint 4) → R001-T041. Ver el corral de otro sin llevarse nada →
   R001-T041, R001-T037. Volver otro día → R001-T037, R001-T042. Guardado de monedas, monedas sin
   cobrar e instante, corral y niveles → R001-T035, R001-T039. Panel de mejoras y de corral →
   R001-T042. Primera mejora antes de 3 min → R001-T043. Escenarios: E08 (R001-T036, R001-T037,
   R001-T044), E09 (R001-T037, R001-T044), E12 en su forma general (R001-T039; `Swamp` llega en el
   sprint 5), E16 (R001-T036, R001-T037, R001-T041). Invariantes 3 (Wallet), 5 (sesión que termina,
   R001-T039) y 6 (opId repetido, R001-T037 y R001-T038). Sin hueco.
2. **Pasos sin ambigüedad.** Cada paso de prueba tiene su nombre y sus valores; cada paso de
   código, su firma y sus números de la tabla; cada comando, su `Expected:`. Donde un paso toca una
   API del motor de la que el plan no está seguro (`GuiService.TouchControlsEnabled`, `os.time`),
   dice que se compruebe en la documentación antes. El algoritmo de las causas con nombre de
   `Meters`, que las pruebas no fijan del todo, está descrito en su interfaz.
3. **Nombres coherentes con el código de los sprints 1 y 2.** `Trip.cargoOf/cancel/loadOf/metersOf`,
   `Trip/Meters.add/hold/drain`, `Trip/Calm.track/refill/start`, `Beasts.spawn/get/apply`,
   `Beasts/Population`, `Movement.positionOf/teleport`, `World.plotOf/isInDeliveryZone`,
   `WorldLayout.plot/inRectangle`, `PlayerSession.observe/markReady/SessionReady`,
   `Persistence.saveNow`, `PlayerStateSync.set`, `NetRouter.handle/dispatch`, `NetClient.request`,
   `BeastView.buildDrawing`, `Toast.show`, `Window`, `Button`, `ItemSlot`, `Motion.pulse`,
   `ServerHarness.boot/enter/act/run/lastState`, `FakeProfileStore.seed/saved/close/stealSession`,
   `Schema.int/id/enum/optional` existen con esas firmas. Los nombres nuevos se declaran una vez en
   R001-T035 y las tareas siguientes los usan igual (`PenEntry`, `Uncollected`, `UpgradeName`,
   `Wallet.change`, `Pen.admit/settle/collect/sell/credit`, `Upgrades.levelOf/effect`,
   `World.isOnCollectPlate`, `Movement.PutBack`, `EconomyControls`, `PanelControls`).
4. **Foco de revisión.** Cinco casos, cada uno con su prueba en la tarea dueña.
5. **Proporción.** El plan fija firmas, valores y nombres de prueba; ningún cuerpo de función,
   salvo los tipos compartidos de R001-T035, que son el contrato.
6. **Tras la revisión con contexto limpio** (`78be3e1..353f5d3`, 2026-12-13): cada hallazgo se
   comprobó contra el código antes de aplicarlo. Cambiaron la expulsión antes de `markEnded`
   (R001-T039), `still_full` (D66, R001-T037), el punto de control de 60 s en vez de escuchar
   `OnLastSave` (D63; evita que R001-T037 dependa de la línea B), el cobro al entrar y cada 0,5 s
   (D62), la validación de especie y mutación y el relleno anidado de `migrate` (D64), `wallTime`
   realista y obligatorio, `Types/Deps.luau` en vez de un archivo de tipos de servicio (que haría un
   `require` circular), `Trip/Holds.luau`, las entregas de R001-T035 y R001-T041, las listas de
   módulos de las specs, D68, el reinicio de servidores del ensayo, `PenViewDistance` y las
   dependencias C16 y C17.
