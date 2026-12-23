# 001 · Plan detallado del sprint 6: tienda y tutorial

> **Para agentes:** sub-skill obligatoria: `superpowers:subagent-driven-development` (recomendada)
> o `superpowers:executing-plans`. Los pasos usan casillas (`- [ ]`). Las tareas están en
> [tasks.json](tasks.json) (autoritativo) y [tasks.md](tasks.md); las fichas del sprint están en
> [plan.md](plan.md#sprint-6--tienda-y-tutorial) y este archivo las detalla y manda sobre ellas en
> archivos, dependencias y criterios.

**Objetivo:** comprar con Robux sin duplicados ni pérdidas, salvar una bestia valiosa con
`Second Chance`, aprender el juego en seis pasos y medirlo, con el perfil versión 5. Todo juega con
los identificadores de pases y productos vacíos: contra dobles en las pruebas y con compras de
prueba en Studio.

**Arquitectura:** tres reglas puras (`ShopRules`, `EscapeRules`, `TutorialRules`) y una tabla
(`AnalyticsMap`). `Services/Shop` es el único que habla con el mercado, a través de
`deps.marketplace`, un adaptador que trabaja **por clave** (`SpeedX2`, `DoubleCoins`) y no por
identificador; es dueño de `speedStep`, `secondChances` y `purchaseIds`. `Trip` sigue siendo dueño
de la carga: la ventana vive en `Trip/Escape.luau`, y `Carts` le pregunta antes de romper un carro.
La capa 5 nace aquí: `CrossCutting/Tutorial` y `CrossCutting/Analytics` escuchan señales del
dominio, que no los conoce.

**Stack:** el de los sprints anteriores (Luau estricto, Rojo, `jest-roblox` en Studio oculto,
luau-lsp, Selene, StyLua, Lune, Wally, ProfileStore, Trove, Signal, piezas propias de interfaz). La
norma es [docs/guia-de-ingenieria.md](../../docs/guia-de-ingenieria.md).

**Spec:** [spec.md](spec.md), «Escape», «Tienda de Robux», «Primera sesión y tutorial»,
«Guardado», «Interfaz», «Invariantes» 1, 3, 6 y 7, escenarios E01, E10, E17 y E18; y
[decisions.md](decisions.md): D15, D25, D27, D32, D40, D47, D53, D55, D58, D59, D61 a D64, D68,
D71 a D75, D77, D79 y D85 a D94, que escribió esta tarea.

## Restricciones globales

Valen las de [plan.md](plan.md#restricciones-globales) y las de los sprints 2 a 5. Además:

- **No se crea, sube, compra ni publica nada.** Ningún pase ni producto real, ningún recurso, ningún
  lugar. Todos los `Id` de `Config.Shop` quedan a 0 hasta R001-T074, que espera al usuario.
- **Con `Id` 0 el jugador lee `Coming soon`** y no hay botón que pulsar. Nunca un botón que falla.
- **El servidor decide.** El cliente pide por clave; no manda precios, cantidades ni progreso.
- **Lo pagado llega.** Un recibo pagado da siempre al jugador algo visible, exactamente una vez, o
  queda sin confirmar para que Roblox lo vuelva a entregar; nunca acaba en «nada para siempre». Roblox
  no devuelve el dinero de un recibo sin confirmar, así que esperar no es una salida por sí sola: al
  jugador se le dice que su compra espera, y se entrega en cuanto se puede. La prueba es
  `it("never takes a payment for nothing")`, en R001-T076.
- **Un recibo se confirma solo cuando el `PurchaseId` está en los datos que el almacén guardó.**
- **Las ramas de tarea salen de `noche-2026-12-22` y vuelven a ella.** Nada va a `main` ni se publica.
- **Ninguna tarea necesita otra integrada que no esté en sus dependencias,** ni para probarse ni para
  su Play. Lo que solo se ve con todo junto se mira en R001-T084.
- **Nada comprable tiene azar** (invariante 7). La cantidad de un paquete se ve antes de comprar.
- **Las monedas cambian solo en `Wallet.change`**, también las compradas (motivo `purchase`).
- **Los pases no se guardan** en el perfil: se consultan y se aplican en tiempo de ejecución.
- **Un único asignador de `ProcessReceipt`:** `Infra/ReceiptDesk.luau` (lo vigila `tools/arch`). Si nadie lo asigna, Roblox da
  por entregadas las compras, así que se asigna también con todos los `Id` a 0.
- **Ninguna rama con R001-T073 se publica en staging antes del paso 1 del ensayo D92.**
- **Solo horizontal (D51)**, texto del jugador corto y en inglés de EE. UU., documentación en
  español, código en inglés, ningún número suelto fuera de `Config` o `Theme`.
- Límites de `tools/arch`: archivo 400 líneas (aviso a 300), función y `describe` 50, 4 parámetros.

## Contexto que deja el sprint 5

Medido en `14e3225` (rama de la noche, con R001-T105). **R001-T064 a R001-T068, R001-T070 y
R001-T107 siguen en curso: cada tarea vuelve a medir sus archivos antes de empezar.**

1. **Archivos al borde** (`wc -l`): `Trip/init.luau` 324 (ya avisa), `Config/Validate.luau` 300,
   `Persistence.spec` 299, `App.spec` 298, `ValidateWorld.luau` 298, `Persistence/init.luau` 297,
   `Carts/init.luau` 294, `DevTools.spec` 291, `Trip/Meters.luau` y `DevTools.luau` 290,
   `FakeProfileStore.luau` 289, `Types/ClientContext.luau` 286, `ProfileRules.luau` 282,
   `Pen/init.luau` 276, `UI/Theme.luau` 275, `Types/Context.luau` 273, `ServerHarness.luau` 256,
   `Treadmill/init.luau` 253, `ClientHarness.luau` 248. Cada ficha dice qué sale de ellos.
2. **`ctx` opcional.** Un servicio que empieza a leer uno nuevo lo hace como `Trip` lee `ctx.Rebirth`:
   `local shop: Context.ShopService? = ctx.Shop`. Sin él: factores a 1, escape inmediato (D32) y
   ningún pase. Así las specs que arrancan su propia lista de módulos no cambian.
3. **Arnés.** `ServerHarness.boot{ modules, seed, world, devTools }`, `enter`, `moveTo`, `act`,
   `step`, `run`, `die`, `lastState`, `h.store`, `h.notices`, `h.clock` (empieza en 1000 y es también
   `serverTime`), `ServerHarness.WALL_START`. `PenSteps.profile/seeded/beasts/carry/home/saved`,
   `CartSteps`, `RebirthSteps`, `FakeTrip`. El jugador falso es una tabla con `UserId`, `Name`,
   `Character`, `CharacterAdded` y `Kick`: no tiene `Presence` ni `SetAttribute`.
4. **`NetRouter` avisa de cada acción declarada sin manejador.** Tras R001-T073 los avisos esperados
   son `BuyProduct`, `BuyPass` (hasta R001-T076) y `SecondChanceRequest` (hasta R001-T077).
5. **Signal llama primero a la conexión más nueva (D47)** y las señales van diferidas.
   `Trip.holdsCage` y `Trip.rescue` son llamadas directas por eso: el orden importa.
6. **`Persistence.saveNow` solo empieza un guardado.** No dice si terminó; ProfileStore lo cuenta con
   `OnAfterSave(lastSavedData)`. Un guardado normal que falla no dispara nada ni se repite; el último
   de una sesión se repite hasta lograrlo.
7. **`Meters`** guarda cada barra como función del tiempo; `Holds.hold(session, causa, true)` las
   detiene y `Holds.hold(session, causa, false)` las suelta sin cobrar los segundos.
8. **`Carts.breakCart`** es la única salida de una jaula a 0. `CartRules.emptyAt` de una jaula a 0
   devuelve su instante, así que el bucle vuelve a preguntar en cada fotograma: ahí entra la ventana.
9. **`Treadmill/Training.luau`** tiene `LADDER_STEP = 1` y `NO_VIP = false`; `Pen/init.luau`,
   `NO_BONUS = 1`. `Config.Treadmill` ya tiene `Ladder {1, 2, 4, 8, 16}` y `VipFactor` 1,1.
10. **Teclas de `DevTools` ocupadas:** B, N, M, J, K, L; cruceta, `ButtonR3` (antes `ButtonR1`), `ButtonL1`.
    Del juego: E, Q, R, `LeftShift`, `ButtonX`, `ButtonY`, `ButtonL2`, `ButtonR1`.

### Lo que dice Roblox hoy (documentación leída el 2026-12-22)

- **`ProcessReceipt`** se llama al completarse la compra, al mostrarse el aviso de éxito y al entrar
  el jugador. **No hay reintento por tiempo:** tras `NotProcessedYet` solo vuelve con otra compra o al
  volver a entrar. Puede esperar (yield) cuanto haga falta y su respuesta vale aunque el jugador se
  haya ido. Varios recibos pendientes llegan sin orden fijo; el mismo puede correr en dos servidores
  a la vez, y volver a llegar aun después de `PurchaseGranted`. **Un recibo sin confirmar ni se borra
  ni se reembolsa,** tampoco al vencer el plazo de retención: solo vuelve a llegar.
- **`PromptProductPurchaseFinished` no prueba una compra.** Solo sirve para saber que el aviso se
  cerró. Se puede comprar también fuera del juego si el producto está «Listed».
- **Pases:** `GetPassOwnershipAsync(player, passId)` devuelve `Owned`, `Active` y, en una prueba
  gratuita, `StartTime` y `EndTime` (guía de pases, 2026-12-18; no aparece en la referencia del
  motor, así que puede faltar en los tipos de luau-lsp: `cast` con `-- Reason:`). Roblox pide aplicar
  los beneficios desde una consulta viva, no guardarlos, y dar a quien prueba lo mismo que a quien
  compra: `Active` es ese dato. `PromptGamePassPurchaseFinished` también da `true` al empezar una
  prueba. Las pruebas gratuitas vienen apagadas. `UserOwnsGamePassAsync` guarda su respuesta y la
  pone al día al dispararse ese evento; de `GetPassOwnershipAsync` no se dice, y por eso se cronometra (D87).
- **Precios:** `GetProductInfoAsync` se llama **en el cliente**, para que cada jugador vea el suyo;
  espera y lanza con un id desconocido.
- **Studio:** un aviso de compra con un id real es simulado y no cobra. Con id 0 no hay aviso.
- **Analítica:** solo servidor; en Studio no llega. Límite 120 + 20 × jugadores llamadas por minuto;
  `amount` siempre positivo; hasta tres campos propios, de texto.
- **`Player.Presence`** pasa a `Connected` cuando el jugador ve el juego (tras un anuncio previo).
- **Chat:** `TextChatService.OnIncomingMessage` se asigna una sola vez, en el cliente, y no se llama
  si `PlatformIntegratedChat` está activo en la experiencia: la etiqueta se mira en Studio.

## Precondiciones y riesgos

| # | Lo que hace falta | Quién | Qué bloquea |
|---|---|---|---|
| 1 | Aprobar los [precios](#precios-provisionales-en-robux-d88) (R001-T072) | Usuario | R001-T074 |
| 2 | Crear pases y productos en el universo de pruebas (R001-T074) | Usuario | Compra real de R001-T084; ninguna tarea de código |
| 3 | Subir iconos y sonidos (R001-T083) | Usuario | Los iconos nuevos: hasta entonces `Icon` dibuja la letra |
| 4 | Ensayos D64, D74 y D79 en staging, y permisos de Open Cloud | Una persona | El ensayo D92 y toda publicación en staging |
| 5 | Teléfono de referencia y dos personas | Usuario | E01 cronometrado en teléfono y niveles 2 a 4 de R001-T084 |

Riesgos:

- **Un guardado lento.** El manejador del recibo espera hasta 45 s; mientras, el jugador ya tiene lo
  comprado. Si no se confirma, Roblox vuelve a entregar el recibo y solo se confirma.
- **La ventana toca lo más delicado del viaje** (escape, jaula, `Calm`, zona). R001-T077 no cambia
  ninguna prueba de `Escape.spec`: sin producto a la venta todo sigue como en D32.
- **`GetPassOwnershipAsync` es nueva.** Vive en una línea de `Infra/Marketplace.luau`; su reserva es
  `UserOwnsGamePassAsync(player.UserId, id)`, que devuelve lo mismo que `Active`.
- **Si falta tiempo** sale primero R001-T078 (`vip`, D28), luego la analítica de economía. Nunca los
  recibos, la ventana, la migración ni el tutorial.

## Conflictos

| # | Ficha | Conflicto | Resolución |
|---|---|---|---|
| C1 | Todas | Nombran `Services/Trip.luau`, `Pen.luau`, `Carts.luau`, `Persistence.luau`, `Config/Assets.luau` y fixtures JSON | Son carpetas con `init.luau`; los recursos están en `src/client/UI/Assets.luau` y los fixtures son Luau (`ProfileV4.luau`, que ya existe) |
| C2 | R001-T073 | Declara la acción `TutorialAdvance` | No existe: el servidor ve los hechos (invariante 1, D90) |
| C3 | R001-T073 | Acciones: solo `SecondChanceRequest` | Más `BuyProduct` y `BuyPass`: el servidor comprueba y abre el aviso (D85) |
| C4 | R001-T074 | `Config.Validate` falla el arranque con un id a 0 | Id 0 = no está a la venta, y arranca (D85). Que producción no salga con ids a 0 lo comprueba la lista de R001-T086 |
| C5 | R001-T076 | «Exigen `Owned`» | `Active`: ningún beneficio de un pase se guarda (D87); la guía pide `Owned` solo para lo permanente, y R001-T073 lo aclara en su regla 8 |
| C6 | R001-T076, guía 7 | «Con el perfil sin cargar responde `NotProcessedYet`» | Con el perfil **cargando** espera; responde `NotProcessedYet` si la carga falla o el jugador se va (D86): no hay reintento por tiempo. R001-T073 corrige la guía |
| C7 | R001-T081 | Migra al final del sprint; `saveNow` devuelve si terminó | El esquema versión 5 va en R001-T073, como en R001-T059. La espera es una función nueva, `Persistence.saveConfirmed`; `saveNow` no cambia |
| C8 | R001-T078, R001-T082 | Dependen de R001-T074 (usuario) | Ya no: trabajan con `Id` 0 y dobles |
| C9 | R001-T082 | Panel, botón, flecha e indicaciones en una tarea; capturas en vertical | Se parte: R001-T082 (tienda) y R001-T108 (botón, flecha e indicaciones). Solo horizontal (D51) |
| C10 | — | Nadie prueba una compra sin productos reales | R001-T109, nueva: mercado simulado y atajo de `DevTools` (D93) |
| C11 | R001-T084 | Depende de R001-T083 (usuario) | Cierra sin ella y anota la compra real y los recursos como pendientes |
| C12 | R001-T071 | Escribe `docs/precios.md` | Lo crea R001-T073 con la tabla de este plan |

## Decisiones de este plan

Escritas en `decisions.md`, todas provisionales: las tomó el agente la noche del 2026-12-22.

| Decisión | Regla en una línea | La implementa |
|---|---|---|
| D85 · Tienda por claves | Id 0 = `Coming soon`; el cliente pide, el servidor comprueba y abre el aviso | T073, T076, T082 |
| D86 · Recibos | Espera al perfil, entrega y anota sin esperas, confirma con el guardado; nada pagado se pierde | T076, T081 |
| D87 · Pases | `Active`, cada 60 s, factores que se multiplican, la ausencia también cuenta | T076, T078 |
| D88 · Precios y paquetes | Precios de partida; un paquete vale segundos de producción, con un mínimo y con el tope de D105 | T073, T075 |
| D89 · Ventana y `Second Chance` | Solo si se puede comprar o hay uno guardado; 5 s, 30 s como máximo | T077, T108 |
| D90 · Tutorial | Seis hechos que ve el servidor; no bloquea; quien ya jugó no lo ve | T079, T108 |
| D91 · Analítica | Embudo de siete marcas, cobros agrupados cada 60 s, tres eventos propios | T080 |
| D92 · Perfil versión 5 | `speedStep`, `secondChances`, `tutorialStep`, `purchaseIds` | T073, T081 |
| D93 · Compras de prueba | Mercado simulado solo donde existe `DevTools` | T109 |
| D94 · Reparto del sprint | Tareas T108 y T109; las que esperan al usuario no bloquean código | T071 |

## Preguntas abiertas para el equipo

Ninguna bloquea; cada una lleva la opción tomada.

1. **Precios en Robux** ([tabla](#precios-provisionales-en-robux-d88)): son la propuesta del
   constructor; la spec no da cifras.
2. **Paquetes de monedas que crecen con el corral** (5 min, 30 min y 2 h de producción, con un tope por
   renacimiento, D105), en vez de cantidades fijas que a los pocos renacimientos no valdrían nada. ¿Sirve?
3. **`Second Chance` sin producto a la venta:** el escape sigue siendo inmediato, sin ventana. ¿O se
   prefieren los 5 s aunque no haya nada que pulsar?
4. **El paso 5 del tutorial** se cumple al entregar una `Rare` o mejor; el juego enseña `Calm` pero
   no lo exige, para que nadie se quede atascado si la bestia llega dormida.
5. **Un producto sin nada que hacer** (`Calm Refill` con las cargas llenas) paga monedas.

## Foco de revisión

Los cinco fallos que más daño harían a un jugador. Cada uno tiene su prueba.

1. **Pagó y no recibió nada.** El recibo llega con el perfil cargando, el jugador se va entre la
   entrega y el guardado, el guardado falla, o paga un escalón que ya tiene. Pruebas en R001-T076
   (`ReceiptTiming.spec`, `Receipts.spec`) y R001-T081 (`PersistenceConfirm.spec`).
2. **Pagó una vez y recibió dos, o perdió lo que tenía.** El mismo recibo repetido en la misma sesión,
   en otra y a la vez. Prueba en R001-T076 (`Receipts.spec`).
3. **Pagó `Second Chance` y perdió la bestia igual,** porque la ventana se cerró antes, se desconectó
   o el carro se rompió debajo; o la ventana dejó parada para siempre la barra de la bestia siguiente.
   Pruebas en R001-T077 (`Window.spec`, `WindowCart.spec`).
4. **Un jugador con `2x Coins` vuelve y su ausencia se paga mal,** a la mitad o de más, porque los
   pases se leyeron después de abrir el corral, o de uno en uno. Prueba en R001-T076 (`Passes.spec`).
5. **Un jugador nuevo se atasca en el tutorial, o uno veterano lo sufre desde cero** tras la
   migración. Pruebas en R001-T079 (`Tutorial.spec`) y R001-T073 (`ProfileRulesV5.spec`).

## Valores de partida del sprint 6

«Spec» sale de la spec; «partida» es del constructor y puede cambiar.

### Tienda (`Config.Shop`)

| Valor | Número | Origen |
|---|---|---|
| Escalera | `Config.Treadmill.Ladder` (1, 2, 4, 8, 16); no se copia | Spec |
| `CoinsPass` (factor de `DoubleCoins`) | 2 | Spec |
| `VipCoinsBonus` | 0,10 | Spec |
| VIP en la caminadora | `Config.Treadmill.VipFactor` (1,1); no se copia | Spec |
| `AutoCollectSeconds` | 3 | Partida: pocas escrituras y se ve subir el saldo |
| `PassCheckSeconds`, `PassRetrySeconds` | 60, 10 | Partida |
| `PassReadSeconds` (una lectura de un pase que no contesta cuenta como fallida) | 30 | Partida |
| `PassPendingSeconds` (lo que espera un pase a que Roblox lo confirme), `PassConfirmSeconds` (cada cuánto se lee mientras), `PassStraySeconds` (entre lecturas por cierres sin aviso nuestro) | 60, 2, 5 | Partida |
| `PromptBusySeconds` (un aviso cuyo cierre no llega, o un producto pagado cuyo recibo no llega, deja de ocupar) | 60 | Partida |
| `JoinWaitSeconds` (recibo de un jugador que aún no tiene sesión) | 10 | Partida |
| `PriceWaitSeconds` (lo que espera el panel un precio antes de decir dónde verlo) | 4 | Partida |
| `MaxPurchaseIds` | 300 | Ficha de R001-T081 |
| `Packs.CoinsSmall` (`Seconds`, `Floor`, `Share`) | 300, 1.000, 0,1 | Partida. `Share` es el tope: la parte de las monedas del siguiente renacimiento que el paquete no pasa (D105) |
| `Packs.CoinsMedium` | 1.800, 8.000, 0,4 | Partida |
| `Packs.CoinsLarge` | 7.200, 40.000, 1 | Partida: sin renacimientos el tope deja 20.000 |
| `Unused` (`Seconds`, `Floor`: lo que paga un producto sin nada que hacer) | 120, 400 | Partida. Nunca más que `CoinsSmall` (D105) |
| `VipTagColor` | `#FFC43D` | Partida |

`Config.Persistence`: `ConfirmSeconds = 15`, `ConfirmAttempts = 3` (partida).

### Escape (`Config.Trip`)

| Valor | Número | Origen |
|---|---|---|
| `EscapeWindowSeconds`, `EscapeWindowMaxSeconds` | 5, 30 (desde que se abrió) | Spec |
| `SecondChanceSleep`, `SecondChanceCage` | 50, 50 | Spec |
| `ProtectedSleep` (la barra protegida no baja de aquí) | 15 | Partida: por debajo de `RestlessAt`, se ve el riesgo |

### Tutorial (`Config.Tutorial`)

| Valor | Número | Origen |
|---|---|---|
| `FirstSpecies`, `RareSpecies` | `meadow_common`, `meadow_rare` | Partida |
| `TrainSeconds` | 30 → 150 de `Speed` en el nivel 0 | Spec. `Snorehorn` pasa de `tight` a `reach` hacia 141 (balance.md) |
| `CheckSeconds` | 0,5 | Partida |

### Analítica (`Config.Analytics`)

`Currency = "Coins"`, `BatchSeconds = 60` (partida).

### Precios provisionales en Robux (D88)

Van en `Config.Shop` como `PlannedRobux` y en `docs/precios.md`. **El jugador nunca los ve en un
servidor publicado:** el panel lee el precio de Roblox. Sirven para R001-T074 y para la compra de
prueba.

| Clave | Nombre | Tipo | Robux | Por qué |
|---|---|---|---|---|
| `SpeedX2` | `x2 Speed` | Producto | 99 | La primera compra ha de ser fácil de decidir |
| `SpeedX4` | `x4 Speed` | Producto | 249 | Cada escalón dobla, y cuesta algo más del doble |
| `SpeedX8` | `x8 Speed` | Producto | 599 | Igual |
| `SpeedX16` | `x16 Speed` | Producto | 1.299 | Igual; la escalera entera son 2.246 |
| `DoubleCoins` | `2x Coins` | Pase | 299 | Permanente y siempre útil |
| `AutoCollect` | `Auto Collect` | Pase | 149 | Comodidad, no poder |
| `Vip` | `VIP` | Pase | 199 | Dos +10 % y la etiqueta |
| `CoinsSmall` | `Bag of Coins` | Producto | 49 | 5 min de producción |
| `CoinsMedium` | `Chest of Coins` | Producto | 199 | 30 min |
| `CoinsLarge` | `Vault of Coins` | Producto | 499 | 2 h |
| `CalmRefill` | `Calm Refill` | Producto | 19 | Impulso a mitad de viaje |
| `InstantRepair` | `Instant Repair` | Producto | 29 | Ahorra 20 s y la vuelta a casa |
| `SecondChance` | `Second Chance` | Producto | 39 | Vale menos que la bestia que salva |

### Red (R001-T073)

| Acción | Argumentos | `rate` | `mutating` | Rechazos, en orden |
|---|---|---|---|---|
| `BuyProduct` | `key` (enum de los productos menos `SecondChance`) | 3, 3 | sí | `not_ready`, `coming_soon`, `busy`, `needs_previous`, `already_owned`, `cart_fine`, `calm_full` |
| `BuyPass` | `key` (enum de los pases) | 3, 3 | sí | `not_ready`, `coming_soon`, `busy`, `already_owned` |
| `SecondChanceRequest` | — | 3, 3 | sí | `no_window`, `coming_soon`, `busy` |

Una respuesta `ok` quiere decir «el aviso se abrió», no «comprado».

| Código | Texto (toast `bad`) |
|---|---|
| `coming_soon` | `Coming soon!` |
| `busy` | `Finish your other purchase first.` |
| `needs_previous` | `Get the step before it first.` |
| `already_owned` | `You already have it!` |
| `cart_fine` | `Your cart is fine.` |
| `calm_full` | `Your Calm is already full.` |
| `not_ready` | `Still loading. Try again.` |
| `server_error` | `Something went wrong. Try again.` |
| `rate_limited`, `in_progress` | `Slow down! Try again.` |
| `no_window` | (sin texto: el botón ya se fue) |
| Cualquier otro | El de `server_error` |

### Claves de estado y avisos

| Clave | Valor | La escribe |
|---|---|---|
| `shop` | `Types/Shop.ShopView` | `Shop` |
| `escape` | `Types/Shop.EscapeView`; se borra al cerrarse la ventana | `Trip/Escape` |
| `tutorial` | `Types/Tutorial.TutorialView`; se borra al terminar | `Tutorial` |

Aviso `PurchaseNotice` (por `net.sendNotice`), que el cliente enseña como toast `good`:

| `outcome` | Texto |
|---|---|
| `granted` | `{nombre} is yours!`; en un paquete, `+{n} coins!` |
| `coins` | `Nothing to use it on, so you got {n} coins!` |
| `saved` | `Second Chance saved for your next escape!` |
| `rescued` | `Saved! Your beast is asleep again.` |
| `waiting` | `{nombre} is waiting! Get the step before it.` (el escalón está pagado y falta el anterior) |

### Interfaz

| Pieza | Lugar y tamaño (px de la pantalla de referencia) |
|---|---|
| `ShopButton` | `Glossy`, tema `robux`. **Se define por lo que no toca:** `SleepBar` con seis bestias, el contador de monedas y su icono, los demás botones de panel, `Sprint`, `Calm`, `Capture` y el joystick, en 667 × 375, en 844 × 390 con márgenes de 47 px a los lados y en 1024 × 768. Junto al contador no cabe: pisa las barras `Sleep` en los tres. El sitio y el tamaño (44 px reales como mínimo) los elige quien lo implementa, sobre la columna que deje R001-T064, y los prueba con capturas |
| `ShopPanel` | Ventana de siempre (640 × 470), lista con cuatro grupos: `Speed`, `Passes`, `Coins`, `Helpers`; filas de 72 como `UpgradesPanel`, botón de 190 × 52. `Second Chance` no tiene fila: se ofrece en la ventana |
| `SecondChanceButton` | 320 × 96, `Chunky`, arriba en el centro, bajo las barras `Sleep`, con cuenta atrás y una `X` igual de alta; fuera de los pulgares y del camino. Su borde inferior no pasa de la mitad de la capa: con el carro lleno sube y tapa las últimas barras, que están paradas mientras dura la ventana. En teléfono acaba siempre en la mitad, para dejar sitio a un aviso encima |
| `TutorialHint` | 440 × 56. En tableta y PC, arriba en el centro, bajo las barras; en teléfono, abajo en el centro, a 24 px del borde, porque arriba tapaba la flecha. Se aparta mientras hay ventana de escape o panel abierto y, en teléfono, mientras sale el cartel de una `Legendary` |
| Toasts (`TopToasts`) | Arriba en el centro, debajo de la frase o de la ventana si están. En teléfono, con la ventana, sale uno solo y encima de ella |

### Atajo de desarrollo (R001-T109)

| Atajo | Tecla | Mando | Qué hace |
|---|---|---|---|
| `Purchases: {mode}` | T | `ButtonR2` | Cambia lo que hará la siguiente compra de prueba: `Buy` → `Cancel` → `Late` → `Twice` → `Ahead` |

## Perfil versión 5 y su migración

| Campo | Tipo | Plantilla | Validez | Dueño |
|---|---|---|---|---|
| `speedStep` | entero | 0 | 0 a 4 (`#Ladder - 1`) | `Shop` |
| `secondChances` | entero | 0 | 0 o más | `Shop` |
| `tutorialStep` | entero | 0 | 0 a 6: pasos **cumplidos** | `Tutorial` |
| `purchaseIds` | lista de textos | `{}` | lista sin huecos de textos no vacíos | `Shop` |

- **Migración 4 → 5:** pone cada campo solo si falta. `tutorialStep` es 6 si el perfil ya jugó (alguna
  bestia, algún bioma, `rebirths > 0`, `speed > 0`, `coins > 0`, `uncollected > 0`, `drinkUntil > 0` o
  alguna mejora por encima de 0: quien lo vendió y lo gastó todo también jugó) y 0 si no.
- **Fixtures:** `ProfileV4.luau` (existe) y `ProfileV5.luau` (nuevo).
- **Renacer** conserva los cuatro sin tocar `RebirthRules`: `apply` copia lo que no conoce.
- **Ensayo D92,** encadenado con D79, D74 y D64: `trials/D92-migracion-perfil-v5.md`, con los mismos
  dos caminos. **Vuelta atrás:** un servidor con la versión 4 rechaza un perfil 5 y expulsa sin
  escribir; volver exige otra migración.

## Defectos de sprints anteriores: dónde cae cada uno

| Aplazado | Va a |
|---|---|
| `Instant Repair` y `Second Chance` con carro (plan-s5) | R001-T076 y R001-T077 |
| `UpgradesPanel` pasa `hasCart = false` | R001-T064 (en curso); si sigue, R001-T082 lo anota |
| `Upgrades.restore`, `SaveGapSeconds > 0`, muestreo de `Sprint` | Sprint 7 (R001-T093), sin cambio |

## Líneas y dependencias

| Línea | Tareas, en orden |
|---|---|
| A | R001-T073, R001-T075, R001-T076, R001-T077 |
| B | R001-T081, R001-T079, R001-T080, R001-T078 (`vip`) |
| C | R001-T109, R001-T082, R001-T108, R001-T084 |
| Usuario | R001-T072, R001-T074, R001-T083 (no bloquean a ninguna otra) |

| Tarea | Depende de | Cambio frente a plan.md |
|---|---|---|
| R001-T073 | T071, T064, T065, T113, T114 | Añade T064 y T065, y T114 y T113 del sprint 7 (D107): comparte sus archivos, y van antes |
| R001-T075 | T073 | — |
| R001-T081 | T073 | Antes T080: los recibos la necesitan |
| R001-T109 | T073 | Nueva. Va pronto: la espera T076 |
| R001-T079 | T073 | — |
| R001-T080 | T073 | Antes T079: escucha `Tutorial.StepDone`, que ya está en el contrato |
| R001-T076 | T075, T081, T109 | Añade T081 (guardado confirmado) y T109 (sus compras de prueba en Play) |
| R001-T077 | T076, T079 | Añade T079: completa su prueba con la protección real |
| R001-T078 | T076 | Quita T074 y T077 |
| R001-T082 | T075 | Quita T074 |
| R001-T108 | T082 | Nueva; usa `ShopControls`. Se ve con estados sembrados; el recorrido entero es de T084 |
| R001-T074 | T072, T073 | — |
| R001-T083 | T108 | Antes T082 |
| R001-T084 | T077, T078, T079, T080, T081, T082, T108, T109 | Quita T083 |

**Dueño de cada archivo tras R001-T073.** Ninguna pareja que pueda correr a la vez comparte uno.

- **T073 (antes que todas):** los contratos y `docs/guia-de-ingenieria.md`.
- **T075:** `Rules/ShopRules.luau`, `docs/balance.md`.
- **T081:** `Rules/ProfileRules.luau`, `Services/Persistence/`, `Types/ProfileStore.luau`,
  `Config/Persistence.luau`, `tests/fakes/FakeProfileStore.luau`.
- **T109:** `Infra/MarketplaceSim.luau`, `Services/DevTools/`, `Config/DevTools.luau`,
  `Main.server.luau`.
- **T079:** `Rules/TutorialRules.luau`, `Config/Tutorial.luau`, `CrossCutting/Tutorial.luau`.
- **T080:** `Rules/AnalyticsMap.luau`, `CrossCutting/Analytics.luau`, `Infra/AnalyticsSink.luau`.
- **T076:** `Services/Shop/`, `Infra/Marketplace.luau`, `Services/Pen/`, `Services/Treadmill/`,
  `Services/Carts/`, `Trip/Calm.luau`, `Trip/init.luau`.
- **T077:** `Rules/EscapeRules.luau`, `Services/Trip/`, `Services/Carts/` (después de T076, misma
  línea) y `tests/server/CrossCutting/Tutorial.spec.luau` (después de T079).
- **T078:** `Config/Shop.luau`, `Services/Vip.luau`, `Controllers/ChatTags.luau`.
- **T082:** `Controllers/ShopControls.luau`, `UI/Panels/Shop*.luau`, `UI/Hud/ShopButton.luau`,
  `UI/ThemeShop.luau`, `UI/Assets.luau`, `assets/ui/`.
- **T108:** `Controllers/TutorialView.luau`, `UI/Hud/SecondChanceButton.luau`,
  `UI/Hud/TutorialHint.luau`, `UI/ThemeGuide.luau`.

R001-T073 no empieza hasta que R001-T064, R001-T065, R001-T114 y R001-T113 estén integradas: comparte con ellas
`App.luau`, `Theme.luau`, `Assets.luau` y `ClientContext.luau`. **R001-T073 escribe cada `Id` de `Config/Shop`
como número (`Id = 0`) y no cambia de forma la línea `devTools =` de `Main`:** los leen las guardas de
R001-T118.

---

### R001-T071 · Plan detallado del sprint 6

- **Línea:** A · **Depende de:** R001-T070 (se adelanta, de noche)

- [x] **Paso 1:** leer el código, la spec y la documentación de Roblox; escribir este plan.
- [x] **Paso 2:** escribir D85 a D94 y corregir `tasks.json` y `tasks.md`.
- [x] **Paso 3:** autorrevisión de writing-plans.
- [x] **Paso 4: commit** `docs(001): plan detallado del sprint 6 (R001-T071)`.
- [x] **Paso 5:** revisión con contexto limpio (1 crítico, 11 importantes, 14 menores), y sus
  correcciones: commit `docs(001): el plan del sprint 6, corregido tras su revisión (R001-T071)`.
- [x] **Paso 6:** subir el plan a Linear (hito `001·S6`), 2026-12-22, en Backlog y sin asignar: T071 =
  DESA-314, T072 = DESA-315, T073 = DESA-316, T074 = DESA-317, T075 = DESA-318, T076 = DESA-320,
  T077 = DESA-323, T078 = DESA-326, T079 = DESA-319, T080 = DESA-321, T081 = DESA-324, T082 =
  DESA-322, T083 = DESA-325, T084 = DESA-327; nuevas, T108 = DESA-409 y T109 = DESA-410. DESA-314 en
  In Progress hasta el paso 7.
- [ ] **Paso 7:** el equipo lee el plan. **Pendiente: solo pueden hacerlo ellos.**

---

### R001-T073 · Contratos del sprint 6: acciones, claves de estado, tipos y módulos

- **Línea:** A · **Depende de:** R001-T071, R001-T064, R001-T065, R001-T113, R001-T114 · **Recorte:** no
- **Conducta:** declara todo lo que comparten las tareas del sprint: tipos, `Config`, acciones,
  claves, esquema del perfil versión 5, dobles del arnés y un esqueleto registrado de cada módulo y
  pantalla. Al terminar, el juego se comporta igual que antes.
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores, salvo los tres avisos
  esperados de acciones sin manejador
- **Entregas:** tres commits, cada uno con la puerta completa y su revisión: (1) tipos, `Config`,
  acciones, claves y perfil; (2) servidor, dobles y arnés; (3) cliente y su arnés.

**Archivos:**
- Crear, entrega 1: `src/shared/Types/Shop.luau`, `Types/Tutorial.luau`, `Types/Analytics.luau`,
  `src/shared/Config/Shop.luau`, `Config/ValidateShop.luau`, `Config/Tutorial.luau`,
  `Config/Analytics.luau`, `docs/precios.md`, `tests/fixtures/ProfileV5.luau`,
  `tests/shared/Config/ValidateShop.spec.luau`, `tests/shared/Rules/ProfileRulesV5.spec.luau`
- Crear, entrega 2: `src/shared/Infra/Marketplace.luau`, `Infra/AnalyticsSink.luau`,
  `Infra/PlayerPresence.luau`, `Infra/ChatPrefix.luau`, `src/server/Services/Shop/init.luau`,
  `Services/Vip.luau`, `Services/Trip/Escape.luau`, `Services/Trip/Release.luau`,
  `Services/Persistence/Confirm.luau`, `src/server/CrossCutting/Tutorial.luau`,
  `CrossCutting/Analytics.luau`, `tests/fakes/FakeMarketplace.luau`, `tests/fakes/FakeAnalytics.luau`,
  `tests/server/Services/ShopContracts.spec.luau`
- Crear, entrega 3: `src/client/Controllers/ShopControls.luau`, `Controllers/TutorialView.luau`,
  `Controllers/ChatTags.luau`, `src/client/UI/Hud/ShopButton.luau`, `Hud/SecondChanceButton.luau`,
  `Hud/TutorialHint.luau`, `UI/Panels/ShopPanel.luau`, `UI/ThemeShop.luau`, `UI/ThemeGuide.luau`,
  `tests/client/Controllers/ShopContracts.spec.luau`
- Modificar: `Types/{Profile,Economy,Trip,Cart,Progress,Deps,Context,ClientContext}.luau`,
  `Config/Trip.luau`, `Config/ValidateProgress.luau`, `Infra/Net/Actions.luau`,
  `Infra/StateKeys.luau`, `Rules/ProfileRules.luau` (solo plantilla, versión y migración),
  `Services/Trip/init.luau`, `Services/Carts/init.luau`, `Services/Persistence/{init,SaveGap}.luau`,
  `Services/DevTools.luau`, `Main.server.luau`, `Main.client.luau`, `Controllers/NetClient.luau`,
  `UI/App.luau`, `UI/Theme.luau`, `UI/Assets.luau` (claves vacías),
  `tests/server/{HarnessModules,ServerHarness}.luau`, `tests/client/ClientHarness.luau`,
  `tests/fakes/FakeTrip.luau`, `tests/client/UI/AppScreens.spec.luau`,
  `tests/server/Services/WorldContracts.spec.luau` (cuenta los módulos del servidor: hoy 20, y son
  cuatro más), y las pruebas que dan por hecha la versión 4 (`grep -rn "version = 4\|ProfileV4" tests`)
- Modificar, entrega 1: `docs/guia-de-ingenieria.md`, «Datos y compras»:
  - regla 7, la última frase pasa a: «Con el perfil cargando, espera; con el jugador ausente o la carga
    fallida responde `NotProcessedYet` (D86, provisional)»;
  - regla 8, al final: «En este juego ningún beneficio de un pase es permanente: vale `Active` (D87,
    provisional)».

**Presupuesto de líneas:** las funciones de `TripService` pasan de `Types/Context.luau` a
`Types/Trip.luau` como `TripApi<S>`, y las de `ProgressControls` de `Types/ClientContext.luau` a
`Types/Progress.luau` como `ProgressControlsApi`; ambos contextos quedan por debajo de 290.
`ValidateShop.all()` se llama desde `ValidateProgress.all` (194 líneas), porque `Validate.luau` está
en 300. De `Trip/init.luau` salen `dropPoint`, `flightOf` y `letGo` a `Trip/Release.luau` sin cambiar
conducta: queda bajo 300. De `Persistence/init.luau` (297) sale `savePending` a `SaveGap.luau`.

**Los dos `Main` quedan cableados enteros** (todas las dependencias nuevas y el orden de arranque):
después solo R001-T109 vuelve a tocar `Main.server.luau`, en una línea.

**Interfaces.** Produce `Types/Shop.luau`:

```luau
export type ProductKey = "SpeedX2" | "SpeedX4" | "SpeedX8" | "SpeedX16"
	| "CoinsSmall" | "CoinsMedium" | "CoinsLarge" | "CalmRefill" | "InstantRepair" | "SecondChance"
export type PassKey = "DoubleCoins" | "AutoCollect" | "Vip"
export type CoinPack = "CoinsSmall" | "CoinsMedium" | "CoinsLarge"
-- State key `shop`. `forSale` holds every key a player can buy now, products and passes.
export type ShopView = {
	read step: number, read passes: { string }, read forSale: { string }, read secondChances: number,
	-- Passes paid and not confirmed yet, and passes not read yet; nil when there is none.
	read pending: { string }?, read unread: { string }?,
}
-- State key `escape`: the window. Both instants are server time.
export type EscapeView = { read endsAt: number, read openedAt: number, read requested: boolean }
-- `waiting`: paid, and not granted until the player has the step before it.
export type Outcome = "granted" | "coins" | "saved" | "rescued" | "waiting"
export type PurchaseNotice =
	{ read kind: "purchase", read key: string, read outcome: Outcome, read coins: number? }
-- `key` is nil for a product id that Config/Shop does not have.
export type Receipt = { read purchaseId: string, read userId: number, read key: ProductKey? }
-- What Shop needs of Roblox's marketplace, by key and never by id.
export type Marketplace = {
	read isForSale: (key: string) -> boolean,
	read prompt: (player: Player, key: string) -> (),
	-- Yields and may throw.
	read ownsPass: (player: Player, key: PassKey) -> boolean,
	-- `handler` may yield; true tells Roblox the purchase was granted.
	read onReceipt: (handler: (receipt: Receipt) -> boolean) -> (),
	-- The prompt closed: only that, never a proof of purchase of a product.
	read PromptClosed: Signal<Player, string, boolean>,
}
export type ShopApi<S> = {
	read speedStep: (session: S) -> number,          -- 0 without a profile
	read speedMultiplier: (session: S) -> number,    -- 1, 2, 4, 8 or 16
	read coinsFactor: (session: S) -> number,        -- 1 without passes
	read hasPass: (session: S, key: PassKey) -> boolean,
	-- Whether every pass of the session was read at least once.
	read passesKnown: (session: S) -> boolean,
	read isForSale: (key: string) -> boolean,
	-- Opens the prompt of `key`; fails with coming_soon or busy.
	read prompt: (session: S, key: string) -> Result.Result<boolean>,
	-- Spends one saved Second Chance; false when there is none.
	read takeSecondChance: (session: S) -> boolean,
	read Purchased: Signal<S, ProductKey>,
	read PromptClosed: Signal<S, string, boolean>,
	-- The step or the passes of the session changed, or passesKnown just became true.
	read BonusChanged: Signal<S>,
}
export type ShopControlsApi = {
	read view: () -> ShopView,
	-- Whether the server already sent the shop: until then nothing says Coming soon.
	read isLoaded: () -> boolean,
	read escape: () -> EscapeView?,
	read isForSale: (key: string) -> boolean,
	-- The Robux price the player pays, or nil until Roblox answered.
	read priceOf: (key: string) -> number?,
	read isTest: (key: string) -> boolean,   -- for sale with an empty id: only a trial server
	read buy: (key: string) -> (),           -- product or pass; SecondChance goes to askSecondChance
	read askSecondChance: () -> (),
	read Changed: Signal<>, read EscapeChanged: Signal<EscapeView?>,
	read PriceChanged: Signal<string>, read Refused: Signal<string>,
}
local ProductKeys: { ProductKey }  -- in the order of the shop panel
local PassKeys: { PassKey }
```

`Types/Tutorial.luau`:

```luau
export type Fact = "captured" | "delivered" | "collected" | "trained" | "rare" | "upgraded"
export type Goal = "capture" | "deliver" | "collect" | "train" | "rare" | "bring" | "upgrade"
-- State key `tutorial`: the step in course, 1 to 6, and where to go; `at` is nil for a goal in the UI.
export type TutorialView = { read step: number, read goal: Goal, read at: { read x: number, read z: number }? }
export type TutorialApi<S> = {
	read stepOf: (session: S) -> number,        -- steps done, 0 to 6
	-- Fires with 0 once the player of a new profile sees the game, then with each step done.
	read StepDone: Signal<S, number>,
}
export type TutorialViewApi = { read view: () -> TutorialView?, read Changed: Signal<TutorialView?> }
```

`Types/Analytics.luau`:

```luau
export type Event =
	{ read kind: "step", read step: number, read name: string }
	| { read kind: "economy", read flow: "Source" | "Sink", read amount: number, read balance: number,
		read transaction: "Gameplay" | "Shop" | "IAP", read sku: string }
	| { read kind: "custom", read name: string, read value: number, read fields: { string } }
export type Sink = { read send: (player: Player, event: Event) -> () }
```

Otros:
- `Types/Profile.luau`: los cuatro campos de la [tabla](#perfil-versión-5-y-su-migración).
  `ProfileRules.CURRENT_VERSION = 5`, plantilla y `MIGRATIONS[4]`.
- `Economy.CoinReason` gana `"purchase"`.
- `TripApi<S>` gana, con relleno en `Trip` y en `FakeTrip`:
  `setEscapeProtection(session, on: boolean): ()`, `holdsCage(session): boolean` (relleno `false`),
  `rescue(session): boolean` (`false`), `refillCalm(session): boolean` (`false`).
- `CartsApi` gana `repairHere(session): boolean` (relleno `false`), `setCage(session, value: number)`
  y `isBroken(session): boolean` (real: `state ~= nil and state.mode == "broken"`).
- `ServerDeps` gana, opcionales: `marketplace: Shop.Marketplace?`, `analytics: Analytics.Sink?`,
  `whenConnected: ((player: Player, fn: () -> ()) -> () -> ())?` (sin ella se llama en el acto),
  `setChatTag: ((player: Player, tag: string?) -> ())?` (en `Main`, el atributo `ChatTag` del
  `Player`, que replica a todos). `ClientDeps`: `priceOf: ((id: number, isPass: boolean) ->
  number?)?` (espera), `chatTagOf: ((userId: number) -> string?)?` (lee ese atributo) y
  `setChatPrefix: ((prefixOf: (userId: number, prefix: string) -> string?) -> ())?`, que en `Main` es
  `Infra/ChatPrefix.set`, el único que asigna `TextChatService.OnIncomingMessage`.
- `PersistenceService` gana `saveConfirmed` (firma en R001-T081; relleno: `saveNow`).
  `DevToolsDeps` gana `purchases: { read nextMode: () -> string }?` y `DevToolsService`,
  `nextPurchase: (player: Player) -> Result.Result<string>` (relleno: `disabled`).
- `Infra/PlayerPresence.whenConnected`: mira `player.Presence` y, si no es `Connected`, espera a
  `GetPropertyChangedSignal("Presence")`; devuelve lo que deja de escuchar.
- `NetClient.PurchaseNoticed: Signal<PurchaseNotice>`: aparte de `Noticed`, para que `Audio` y
  `Effects` no cambien. Descarta un aviso cuya forma no cuadra.
- `PanelName` gana `"Shop"`.
- Orden de arranque del servidor: … `Carts`, **`Shop`**, `WildBeasts`, `Legendary`, **`Tutorial`**,
  **`Analytics`**, `DevTools`, con **`Vip`** tras `Shop` como esqueleto. Del cliente: … `BiomeControls`,
  **`ShopControls`**, `PanelControls`, …, `WildBeastView`, **`TutorialView`**, `Effects`, …
  y **`ChatTags`** tras `Audio`. `App.screens`: `ShopButton`, `SecondChanceButton` y `TutorialHint` tras
  `Announcement`; `ShopPanel` tras `BiomesPanel`. El esqueleto de una pantalla devuelve un `Frame`
  vacío e invisible.
- `Config.Shop`:
  ```luau
  export type Product = {
  	read Id: number, read DisplayName: string, read EffectText: string,
  	read Icon: string, read PlannedRobux: number,
  }
  read Products: { [string]: Product }   -- one per ProductKey
  read Passes: { [string]: Product }     -- DoubleCoins and AutoCollect; Vip arrives with R001-T078
  read Packs: { [string]: { read Seconds: number, read Floor: number, read Share: number } }
  read Unused: { read Seconds: number, read Floor: number }
  ```
  más los valores de la [tabla](#tienda-configshop). Textos de efecto: `Train 2x faster, forever`
  (y 4x, 8x, 16x), `Your pen makes double coins`, `Coins fly to you. No plate!`, `Fill your Calm right
  now`, `Your cart is back, right here`, `Save a beast that woke up`.
- `FakeMarketplace`:
  ```luau
  FakeMarketplace.new(): FakeMarketplace                      -- nothing for sale, no pass owned
  :sell(...: string)  :own(userId, passKey, owned: boolean)  :failOwns(count: number)
  :holdOwns() / :releaseOwns(key: string?)                   -- ownsPass yields until released; nil frees all
  :receipt(userId, key, purchaseId): Decision               -- { done: boolean, granted: boolean? }
  :closePrompt(player, key, purchased: boolean)
  .prompts: { { userId: number, key: string } }   :asMarketplace(): Shop.Marketplace
  ```
  `ServerHarness` lo crea siempre: `h.marketplace`,
  `h.analytics.sent: { { userId, event } }` y `h.chatTags: { [Player]: string? }`.
- `ValidateShop.all(): { string }`: `Id` entero de 0 o más; ningún `Id` mayor que 0 repetido entre productos ni
  entre pases; cada `ProductKey` tiene fila y no sobra ninguna; las filas de `Passes` son `PassKey`;
  `PassPendingSeconds` pasa de `PassConfirmSeconds`; `Seconds`, `Floor` y `Share` crecen de un paquete al
  siguiente, y `Share` va de más de 0 a 1; `0 < EscapeWindowSeconds < EscapeWindowMaxSeconds`;
  `SecondChanceSleep` entre `RestlessAt` y `SleepMax`; las especies de `Config.Tutorial` existen.

- [ ] **Paso 1: pruebas que fallan (entrega 1).**
  - `ValidateShop.spec`: `it("accepts the game's own config with every id empty")` → `ValidateShop.all()` es
    `{}`; `it("names two products that share an id")`; `it("names a negative id")`; `it("names a product without
    a row")`; `it("names a coin pack that gives less than the one before")`; `it("names a pack whose share is
    over 1")`.
  - `ProfileRulesV5.spec`: `it("brings a version 4 profile to version 5")` con `ProfileV4`: versión 5,
    `speedStep` 0, `secondChances` 0, `purchaseIds` `{}` y lo demás igual;
    `it("counts a player who already played as done with the tutorial")` → 6 con una bestia, con
    `rebirths = 1`, con `speed = 5`, con `coins = 1`, con `uncollected = 1` y con una mejora a 1, cada
    caso solo;
    `it("starts the tutorial for a profile that never played")` → 0;
    `it("changes nothing when it runs twice")`; `it("keeps the shop fields through a rebirth")` con
    `RebirthRules.apply`: `speedStep = 2`, `secondChances = 1`, `tutorialStep = 6`,
    `purchaseIds = { "a" }`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "ValidateShop|ProfileRulesV5"`.
  Expected: FAIL.
- [ ] **Paso 3: implementar la entrega 1,** `docs/precios.md` con la tabla de este plan y el rótulo
  «Provisionales: falta el visto bueno del usuario (R001-T072)», y `lune run tools/check`. Expected:
  `check: 6 steps passed`. **Commit** `feat(001): contratos de la tienda y perfil versión 5 (R001-T073)`.
- [ ] **Paso 4: pruebas que fallan (entrega 2).** `ShopContracts.spec` (servidor):
  `it("boots with every module of sprint 6")`; `it("changes nothing while nothing is for sale")` →
  `coinsFactor` 1, `speedMultiplier` 1, `isForSale("SpeedX2")` falso;
  `it("lets a beast go at once as before")` (E de D32: una `Rare` a 0 queda `Loose` al siguiente
  ciclo); `it("says a cart is broken only while it is")`.
- [ ] **Paso 5: implementar la entrega 2** y la puerta. Expected: `check: 6 steps passed`.
  **Commit** `feat(001): esqueletos del servidor del sprint 6 (R001-T073)`.
- [ ] **Paso 6: pruebas que fallan (entrega 3).** `ShopContracts.spec` (cliente):
  `it("boots every controller of sprint 6")`; `it("fires a purchase notice and drops a broken one")`;
  `AppScreens.spec`: la lista de pantallas con las cuatro nuevas en su sitio.
- [ ] **Paso 7: implementar la entrega 3,** la puerta y Play en Studio: «server started with …
  modules» y «client started with … modules», solo los tres avisos esperados.
- [ ] **Paso 8: commit** `feat(001): esqueletos del cliente del sprint 6 (R001-T073)`.

---

### R001-T075 · ShopRules: escalera de Speed y multiplicadores

- **Línea:** A · **Depende de:** R001-T073 · **Recorte:** no · **Escenarios:** E17
- **Conducta:** las reglas de la tienda, puras y sin azar. Ningún paquete paga más que lo que cuesta el
  siguiente renacimiento, y nada que sobre paga más que un paquete (D105).
- **Verificación:** `lune run tools/check` completo

**Archivos:** crear `src/shared/Rules/ShopRules.luau`, `tests/shared/Rules/ShopRules.spec.luau`;
modificar `docs/balance.md` (sección «Tienda»).

**Interfaces:**

```luau
ShopRules.stepOf(key: string): number?                 -- "SpeedX2" → 1 … "SpeedX16" → 4; nil for the rest
ShopRules.canBuyStep(currentStep: number, step: number): boolean  -- only currentStep + 1, up to 4
ShopRules.speedMultiplier(step: number): number        -- Config.Treadmill.Ladder[step + 1]
ShopRules.coinsMultiplier(has2x: boolean, hasVip: boolean): number
-- Whole coins, rounded down: the greater of Floor and coinsPerSecond × Seconds, and never more than
-- Share of what the next rebirth costs. `rebirths` is how many the player has; after the last, no cap.
ShopRules.packCoins(pack: Shop.CoinPack, coinsPerSecond: number, rebirths: number): number
-- What Config.Shop.Unused gives the same way, and never more than packCoins of CoinsSmall.
ShopRules.unusedCoins(coinsPerSecond: number, rebirths: number): number
-- The pack whose coins a step the player already has pays: 1 and 2 → CoinsMedium, 3 and 4 → CoinsLarge.
ShopRules.packForOwnedStep(step: number): Shop.CoinPack
-- A copy of `ids` with `id` last, without the oldest ones past MaxPurchaseIds.
ShopRules.remember(ids: { string }, id: string): { string }
```

- [ ] **Paso 1: pruebas que fallan** en `ShopRules.spec`:
  - `it("offers only the step after the one the player has")`: para `current` y `step` de 0 a 5,
    cierto solo en (0,1), (1,2), (2,3), (3,4) (E17);
  - `it("multiplies by the highest step")`: 0→1, 1→2, 2→4, 3→8, 4→16;
  - `it("throws on a step the ladder lacks")`: 5, −1 y 1,5;
  - `it("doubles with the pass and adds VIP on top")`: 1, 2, 1,1 y 2,2 (`toBeCloseTo`);
  - `it("never pays less than the floor of a pack")`, con 1 renacimiento: `CoinsSmall` a 0 → 1.000; a 3 → 1.000;
    a 25 → 7.500; `CoinsMedium` a 25 → 45.000;
  - `it("never pays more than its share of the next rebirth")`: sin renacimientos, a 25 → 2.000, 8.000 y 20.000;
    con 1, a 250 → 15.000, 60.000 y 150.000;
  - `it("pays a new player what fits")`: a 0 y sin renacimientos, 1.000, 8.000 y 20.000;
  - `it("has no cap after the last rebirth")`: con 10, `CoinsLarge` a 1.000.000 → 7.200.000.000;
  - `it("still pays more in a bigger pack")`: de 0 a 10 renacimientos, a 0, 25, 1.000 y 1.000.000;
  - `it("pays whole coins")`: `CoinsSmall` a 3,337 → 1.001;
  - `it("never pays more for a leftover than for a bag of coins")`: de 0 a 10 renacimientos, a las mismas
    producciones, `unusedCoins` ≤ `packCoins(CoinsSmall)`; a 0, 400; a 25 y sin renacimientos, 2.000;
  - `it("pays a repeated step with a pack")`: 1 y 2 → `CoinsMedium`; 3 y 4 → `CoinsLarge`;
  - `it("keeps the 300 latest purchase ids")`: con 300 y uno más, longitud 300, cae el primero, el
    nuevo va el último y la lista de entrada no cambia.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "ShopRules"`. Expected: FAIL.
- [ ] **Paso 3: implementar;** en `docs/balance.md`, los paquetes con su tope, la compensación y la nota «la
  simulación no compra nada: sus ritmos son los de quien no paga».
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5: commit** `feat(001): reglas de la tienda (R001-T075)`.

---

### R001-T081 · Perfil versión 5: validación, guardado confirmado y ensayo

- **Línea:** B · **Depende de:** R001-T073 · **Recorte:** no · **Escenarios:** E10
- **Conducta:** un perfil con campos de tienda rotos no entra; un servicio puede esperar a saber si
  lo que escribió quedó guardado. El ensayo en staging queda escrito y pendiente de una persona.
- **Verificación:** `lune run tools/check` completo; ensayo D92 anotado como pendiente

**Archivos:** llenar `src/server/Services/Persistence/Confirm.luau`; crear `tests/fakes/StoreData.luau`,
`tests/server/Services/PersistenceConfirm.spec.luau`,
`tests/shared/Rules/ProfileRulesShop.spec.luau`,
`specs/001-lanzamiento/trials/D92-migracion-perfil-v5.md`; modificar `Rules/ProfileRules.luau`,
`Services/Persistence/init.luau`, `Types/ProfileStore.luau`,
`Config/Persistence.luau`, `tests/fakes/FakeProfileStore.luau`, `FakeProfileStore.spec.luau`.

**Presupuesto:** `ProfileRules.luau` (282 más lo de T073) no pasa de 300: `checkBeasts`,
`checkNumbers` y `checkUpgrades` salen a `Rules/ProfileChecks.luau`, donde entra `checkShop`. `FakeProfileStore`
(289): `deepCopy` y `reconcile` pasan a `StoreData.luau`.

**Interfaces:**

```luau
-- Types/ProfileStore, StoredProfile gains:
read LastSavedData: any,
read OnAfterSave: ProfileSavedSignal,   -- Connect(self, listener: (lastSavedData: any) -> ())
-- PersistenceService. Yields. Saves, and returns true once the store says it
-- saved data that `isSaved` accepts; false when it did not in ConfirmAttempts × ConfirmSeconds, or
-- the session had no profile open when it was called. A player who leaves meanwhile does not end the
-- wait: the last save of the session counts too.
read saveConfirmed: (session: Session, isSaved: (saved: any) -> boolean) -> boolean,
```

- Orden de `saveConfirmed`: guarda la referencia al perfil abierto; conecta `OnAfterSave`; llama a
  `saveNow`; cada `ConfirmSeconds` sin confirmar, si sigue activo, guarda otra vez; espera con
  `task.wait()` contra `deps.clock`, como `waitToRetry`; desconecta siempre al salir.
- `FakeProfileStore` gana `:holdSaves()` (los guardados quedan en espera, cada uno con una copia de los
  datos **del momento en que se pidió**, como ProfileStore), `:finishSaves()` (los
  termina: escribe, `LastSavedData` y `OnAfterSave`) y `:failSaves(count)` (no escriben ni disparan).
  Por defecto `Save` escribe y dispara en el acto. `finish` con motivo dispara también `OnAfterSave`,
  después de `OnSessionEnd`.

- [ ] **Paso 1: pruebas que fallan.**
  - `ProfileRulesShop.spec`, con `ProfileRules.validate` sobre `ProfileV5` y un campo cambiado:
    `it("refuses a speed step past the ladder")` (5, −1, 1,5); `it("refuses a broken count of Second
    Chances")` (−1, 0,5, `0/0`); `it("refuses a tutorial step past the sixth")` (7);
    `it("refuses purchase ids that are not a list of texts")` (un hueco, un número, un texto vacío);
    `it("accepts a list of 300 ids")`.
  - `PersistenceConfirm.spec`: `it("answers true once the store saved the data")`: con `holdSaves` no
    ha vuelto; tras `finishSaves`, `true`; `it("saves again when a save fails")`: `failSaves(1)`, a los
    15 s segundo guardado y `true`; `it("answers false after three saves that fail")`: a los 45 s;
    `it("counts the last save of a player who leaves")`: `holdSaves`, el jugador sale, `true`;
    `it("answers false when another server took the profile")`: `store:loseSession`, y `false`;
    `it("answers false for a session without a profile")` sin esperar;
    `it("does not take an older save for the new one")`: `isSaved` exige el dato nuevo y el guardado
    en curso llevaba el viejo.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "ProfileRulesShop|PersistenceConfirm"`.
  Expected: FAIL.
- [ ] **Paso 3: implementar** y escribir el protocolo D92 (qué perfil se lee, qué se publica, qué se
  mira, vuelta atrás), copiando la forma de `D74-migracion-perfil-v3.md`.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`, con todas las specs
  de `Persistence` sin cambiar.
- [ ] **Paso 5: commit** `feat(001): validación del perfil 5 y guardado confirmado (R001-T081)`.
- [ ] **Paso 6:** ensayo en staging. **Pendiente: precondición 4; no se publica de noche.**

---

### R001-T076 · Compras: recibos sin duplicados y pases consultados en el servidor

- **Línea:** A · **Depende de:** R001-T075, R001-T081, R001-T109 · **Recorte:** no · **Escenarios:** E10, E17
- **Conducta:** cada compra pagada se entrega una vez, pase lo que pase con el jugador, el perfil o el
  guardado; los pases y la escalera multiplican lo que toca mientras duran.
- **Verificación:** `lune run tools/check` completo; las compras de prueba de R001-T109 en Play. La
  compra real queda pendiente de R001-T074
- **Entregas:** dos commits con su revisión: (1) recibos; (2) pases y factores.

**Archivos:** crear `Services/Shop/Receipts.luau`, `Shop/Grants.luau`, `Shop/Passes.luau`, `Shop/Prompts.luau`,
`Infra/ReceiptDesk.luau`, `tests/shared/Infra/{Marketplace,ReceiptDesk}.spec.luau`, `tools/lib/ReceiptGuard.luau`,
`Services/Carts/Repair.luau`, `tests/server/Services/Shop/ShopSteps.luau`, `Receipts.spec.luau`,
`ReceiptTiming.spec.luau`, `Grants.spec.luau`, `Prompts.spec.luau`, `Passes.spec.luau`, `Absence.spec.luau`,
`Bonus.spec.luau`; modificar `Services/Shop/init.luau`, `Infra/Marketplace.luau`,
`Services/Pen/{init,Plate,Ledger}.luau`, `Services/Treadmill/{init,Training}.luau`,
`Services/Carts/init.luau`, `Services/Trip/{init,Calm}.luau`.

**Presupuesto:** `Shop/init` ≤ 240, cada submódulo ≤ 200. `Carts/init` (294) suelta `repair` en
`Carts/Repair.luau`, donde entra `repairHere`. `Pen/init` (276) ≤ 300.

**Interfaces.** Llena `ShopApi`, `Trip.refillCalm` y `Carts.repairHere`. `Marketplace.live():
Shop.Marketplace` traduce clave ↔ `Id` de `Config.Shop`; `isForSale(key)` es `Id > 0`.

**Reglas del recibo** (`Receipts.process(receipt): boolean`), en orden:
1. `key` nil → `Log.count("Shop", "unknown_product")`, aviso, `false`: espera a un servidor que lo
   conozca. Por eso una fila de `Config.Shop.Products` no se borra mientras su producto exista.
2. El mismo `purchaseId` ya en curso en este servidor → espera su resultado y devuelve el mismo.
3. Busca la sesión del `userId`. Sin sesión pero con el jugador en `players:GetPlayers()`, espera
   hasta `JoinWaitSeconds`; con la sesión `loading`, espera a que cambie; ausente o `closing`, `false`.
4. `purchaseId` ya en `profile.purchaseIds` → no entrega nada; va al paso 6.
5. **Sin ninguna espera** (el id se anota antes de entregar y se quita si no se entregó nada: así ningún
   guardado que otro servicio pida a mitad lleva lo entregado sin su id, y `Carts.repairHere` no guarda por su
   cuenta)**:** `Grants.give(session, key)`; si devuelve nil, `false` sin anotar (y, si es un
   escalón al que le falta el anterior, lo de **Escalones que esperan**); si no,
   `profile.purchaseIds = ShopRules.remember(…)`, publica `shop`, manda el `PurchaseNotice` y dispara
   `Purchased`. Un error dentro de `give` se cuenta (`grant_failed`) y es `false` sin anotar: cada
   entrega comprueba todo antes de su primera escritura.
6. `Persistence.saveConfirmed(session, isSaved)`, con `isSaved(saved)` = `type(saved.purchaseIds) == "table"
   and table.find(saved.purchaseIds, id) ~= nil`: lo guardado antes de la versión 5 no tiene esa lista.

**Escalones que esperan:** `Receipts` guarda en memoria, por sesión, el recibo de un escalón al que le
falta el anterior, y manda una vez el aviso `waiting`. Al concederse un escalón pasa otra vez por la
regla 5 los guardados de esa sesión, del menor al mayor. Roblox reenvía después el recibo, su id ya
está anotado y solo se confirma. Al salir el jugador se olvidan: vuelven con su siguiente entrada.

**Entregas** (`Grants.give(session, key): (Outcome?, number?)`, sin esperas; el número son monedas):

| Clave | Qué hace | Si no hay nada que hacer |
|---|---|---|
| `SpeedX…` | Si `canBuyStep`: `speedStep = step`, `BonusChanged`, `granted` | Ya lo tiene (`step <= speedStep`): `packCoins(packForOwnedStep(step), Pen.rateOf, rebirths)`, `coins`. Falta el anterior: nil, y espera (E17) |
| Paquetes | `Wallet.change(max(cantidad mostrada al abrir el aviso, packCoins(pack, rateOf, rebirths)), "purchase")`, `granted`. La cantidad mostrada vive en la sesión: si el jugador sale, vale la de ese momento | — |
| `CalmRefill` | `Trip.refillCalm`, `granted` | `unusedCoins(Pen.rateOf, rebirths)`, `coins` |
| `InstantRepair` | `Carts.repairHere`, `granted` | Lo mismo que `CalmRefill` |
| `SecondChance` | `Trip.rescue` → `rescued`; si es falso, `secondChances += 1` → `saved` | — |

`rebirths` es `session.profile.rebirths` en el momento de entregar.

Un `Wallet.change` que falla, en cualquier fila, devuelve nil sin anotar el id.

**Avisos:** uno a la vez por jugador. **El recibo y el cierre llegan en cualquier orden:** Roblox llama a
`ProcessReceipt` al completarse la compra y dispara el cierre cuando el jugador pulsa OK, así que el recibo
puede haber terminado antes. Al abrir un aviso se olvida lo anterior de esa clave y se anota si un recibo
suyo termina de procesarse, con el resultado que sea. Al llegar `PromptClosed(key, true)` de un **producto**:
- si su recibo ya terminó, la clave queda libre en el acto;
- si no (no ha llegado, o sigue guardando), sigue en `busy` hasta que termine o pasen `PromptBusySeconds`
  desde el cierre: así no se vende dos veces el mismo escalón.

**Solo cuenta un recibo nuevo para este servidor.** Uno que ya pasó por aquí, o cuyo id ya está en el perfil,
puede volver con el aviso nuevo de su misma clave abierto: se entrega o se confirma por su propio id, y ni
libera la clave ni gasta la cantidad mostrada. Queda un hueco sin dinero en juego: una compra hecha fuera del
juego que llega por primera vez con ese aviso abierto libera la clave antes de tiempo, porque un recibo no
dice de qué aviso viene.

Las demás claves quedan libres con el cierre. La cantidad mostrada de un paquete se olvida al terminar su
recibo o al cerrarse el aviso sin compra, nunca por un cierre con `true`.

- `Carts.repairHere(session)`: como `repair`, pero el carro sale enganchado (`out`) esté donde esté.
- `Trip.refillCalm(session)`: `false` si ya están todas; si no, `Calm.refill` y `true`.

**Pases** (`Passes`): lee los de `Config.Shop.Passes` a la venta al abrirse la sesión (antes de que
cargue el perfil), en el acto al cerrarse con `true` el aviso que está abierto, y cada
`PassCheckSeconds`; una lectura que lanza, o que no contesta en `PassReadSeconds`, conserva lo último que se supo y se repite a los
`PassRetrySeconds`. Si algo cambia, publica `shop` y dispara `BonusChanged`; también lo dispara cuando
`passesKnown` pasa a cierto, aunque nada cambiara. No escribe en el perfil. Un pase con `Id` 0 y fuera
de la venta cuenta como leído y no propio.

**El cierre es una pista, no una prueba** (D87): lo manda el cliente. No hay préstamo: entrar otra vez lo
renovaba, y con él cualquier pase salía gratis. Con `true` y el aviso de esa clave abierto, el pase queda
pendiente: una lectura en el acto y otra cada `PassConfirmSeconds` hasta que Roblox lo confirme o pasen
`PassPendingSeconds`; todos los pendientes de un jugador comparten esa serie. `shop.pending` los nombra y
`BuyPass` responde `busy`; si el pase no se ha leído ni una vez, `not_ready`. Un cierre de otra clave no toca el aviso ni dispara `PromptClosed`; si es de un pase y
con `true` (el botón de la tienda de Roblox), pide una lectura, como mucho una cada `PassStraySeconds`.

**Factores:**
- `Pen.rateOf` usa `shop.coinsFactor(session)` en lugar de `NO_BONUS`; con `BonusChanged` llama a
  `Pen.settle`: lo ya producido se paga al ritmo de antes.
- **Ausencia:** `Ledger.open` ya la paga con el factor que se conozca al abrir. Si entonces
  `passesKnown` es falso, `Pen` recuerda `factorPagado` y `base = ausencia / factorPagado`. Con cada
  `BonusChanged` abona `base × (absenceFactor − factorPagado)` con `Pen.credit`, **solo si es mayor que 0**
  (`credit` lanza con 0), y sube `factorPagado`; con `passesKnown` cierto olvida la base. `absenceFactor` cuenta
  solo los pases que el jugador ya tenía al entrar. Si sale antes, `absence_incomplete` en el registro. No vuelve a publicar
  `offlineEarned`: `WelcomeBack` saluda una vez por sesión, y el abono se ve en la placa.
- `Plate`: con `AutoCollect`, cobra cada `AutoCollectSeconds` sin mirar la placa; pisarla sigue
  valiendo con su ritmo de siempre.
- `Training.trainingFrom` usa `shop.speedMultiplier` y `shop.hasPass(session, "Vip")`; con
  `BonusChanged`, `Training.refresh(session, Training.now())` de quien esté entrenando.

- [ ] **Paso 1: pruebas que fallan (entrega 1).**
  - `Receipts.spec`: `it("repairs once for a receipt that arrives twice")` (E10: el segundo devuelve
    concedido y el carro, roto otra vez entremedias, sigue roto); `it("grants once when both copies
    arrive together")` (`holdSaves`, dos recibos iguales, una subida de monedas, los dos concedidos);
    `it("grants once across two sessions")` (sale, vuelve, mismo id: monedas iguales y concedido);
    `it("keeps an x4 receipt pending without x2")` (E17: no concedido, `speedStep` 0, id sin anotar;
    un solo aviso `waiting` aunque llegue dos veces); `it("delivers a waiting x4 as soon as x2 arrives")`
    (sin reenviar el x4: `speedStep` 2; al reenviarlo, concedido y sin cambios); `it("pays coins for a
    step the player already has")` (dos recibos x2 con ids distintos y el corral vacío: `speedStep` 1,
    8.000 monedas, los dos concedidos); `it("never takes a payment for nothing")` (cada `ProductKey`
    con perfil nuevo, con todo comprado y sin nada que hacer: o concedido, con un solo
    `PurchaseNotice` y sin cambios al repetirlo, o no concedido y con el id sin anotar);
    `it("answers no for a product it does not know")`;
    `it("changes nothing when a grant throws")`.
  - `ReceiptTiming.spec`: `it("waits for a profile that is loading")` (el recibo antes de
    `store:answer`; después, concedido); `it("answers no when the load fails")`; `it("answers no for a
    player who is not here")`; `it("grants when the player leaves during the save")` (`holdSaves`,
    sale, concedido y el id en `store:saved`); `it("does not confirm a save that failed")`
    (`failSaves(3)`, no concedido; el mismo recibo otra vez: concedido y sin monedas de más).
  - `Grants.spec`: una por fila de la tabla, con sus valores: `it("pays a pack by what the pen makes")`,
    `it("never pays less than the pack showed")` (se vende una bestia con el aviso abierto; y otra vez, con un
    renacimiento en medio), `it("fills the Calm charges mid trip")`, `it("pays coins for a refill with nothing
    to fill")` (400 con el corral vacío), `it("brings the cart back beside a player far from home")` (en
    `Meadow`, `out`), `it("saves a Second Chance without a window")`.
  - `Prompts.spec`: cada rechazo de la tabla de red en su orden; `it("opens one prompt at a time")`;
    `it("does not sell the same product again before its receipt")` (cierre con `true` sin recibo:
    `SpeedX2` da `busy` y `CoinsSmall` abre; llega el recibo: `already_owned`);
    `it("sells a product again at once when its receipt came first and the close second")` (`CoinsSmall`, y
    `CalmRefill` tras gastar otra carga: recibo concedido con el aviso abierto, cierre con `true`, y la misma
    clave abre otra vez sin dejar pasar tiempo); `it("keeps it busy while a receipt that came first is still saving")` (`holdSaves`,
    recibo, cierre con `true`: `busy`; `finishSaves`: abre);
    `it("lets the player buy again after a prompt that never closed")` (60 s); `it("opens no prompt
    for an empty id")` → `coming_soon` y `prompts` vacío.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "Services/Shop"`. Expected: FAIL.
- [ ] **Paso 3: implementar la entrega 1;** puerta completa. **Commit**
  `feat(001): recibos y entregas de la tienda (R001-T076)`.
- [ ] **Paso 4: pruebas que fallan (entrega 2).**
  - `Passes.spec`: `it("reads the passes when the player joins")`; `it("doubles the pen from the
    purchase on")` (lo anterior, al ritmo de antes); `it("pays the absence doubled when the pass is
    read late")` (`holdOwns`, 1 h fuera con una bestia de 1/s: 3.600 y, tras `releaseOwns`, 7.200);
    `it("pays the absence doubled once")`; `it("pays the absence once when the passes are read one by
    one")` (1/s, 1 h; `DoubleCoins` leído antes de abrir el corral y `AutoCollect` después: 7.200 en total, no
    más; la pareja con `Vip` la prueba R001-T078);
    `it("adds nothing to the absence without passes")` (3.600 y ningún error); `it("pays what each
    pass adds to the absence as it is read")` (`DoubleCoins` cierto tarde: 7.200 ya, sin esperar a `AutoCollect`);
    `it("is pending and never owned, in this visit or the next")`; `it("start at once and go on every 2 s until
    Roblox confirms it")`; `it("go back to the usual ones after 60 s")`; `it("gives nothing for a close without a
    prompt")`; `it("asks Roblox once for a close from its own Shop button")`; `it("does not double the absence made before
    the purchase")`; `it("keeps the pass when a read fails")`; `it("takes the
    benefit away when Roblox says it is gone")` (a los 60 s); `it("never writes a pass in the
    profile")`.
  - `Bonus.spec`: `it("trains four times as fast with x4")` (E17: 5/s → 20/s); `it("credits what was
    trained before the purchase at the old rate")`; `it("collects every 3 s without the plate")`;
    `it("still collects on the plate without the pass")`.
- [ ] **Paso 5: correr** el mismo patrón. Expected: FAIL en las nuevas.
- [ ] **Paso 6: implementar la entrega 2;** `lune run tools/check`. Expected: `check: 6 steps passed`;
  `tests/balance` igual que antes. Play con las compras de prueba de R001-T109: una de cada clave, y
  `Twice` y `Ahead`. Sin panel todavía, la petición se manda desde el cliente con `execute_luau`:
  `InvokeServer("BuyProduct", { key = "SpeedX2" }, <GUID>)` sobre la `RemoteFunction` `Action` de
  `Infra/Net`.
- [ ] **Paso 7: commit** `feat(001): pases y multiplicadores de la tienda (R001-T076)`.

---

### R001-T077 · Ventana de escape y Second Chance

- **Línea:** A · **Depende de:** R001-T076, R001-T079 · **Recorte:** no · **Escenarios:** E18, E01
- **Conducta:** cuando escapa algo valioso y hay forma de salvarlo, la carga espera al jugador; si
  compra, sigue dormida en sus brazos; si no, queda suelta como hasta ahora.
- **Verificación:** `lune run tools/check` completo; recorrido en Play con una bestia valiosa y la compra
  de prueba en `Buy`, `Cancel`, `Late` y `Twice`, sin el botón (es de R001-T108)

**Archivos:** crear `Rules/EscapeRules.luau`, `tests/shared/Rules/EscapeRules.spec.luau`,
`tests/server/Services/Trip/{Window,WindowReceipts,WindowCart,WindowRepair,Rescued,Protection}.spec.luau`,
`tests/server/Services/Trip/EscapeSteps.luau` (pasos compartidos) y
`tests/server/CrossCutting/TutorialTrip.spec.luau` (la prueba del tutorial con el `Trip` real, en su
propio archivo porque R001-T079 cambiaba `Tutorial.spec.luau` a la vez); modificar una línea de
`TutorialGoals.spec.luau` (la `Snorehorn` protegida ya solo se pierde al morir),
`Services/Trip/{Escape,init,Meters,MeterViews,Calm,Cage,Release}.luau` y `Services/Carts/init.luau`.

**Presupuesto:** `Meters.luau` (290) une `bump` y `drain` en un ayudante local antes de ganar
`raiseTo` y `keep`; `Escape.luau` ≤ 225; `Trip/init` ≤ 300.

**Interfaces:**

```luau
type Cargo = { { read species: string, read mutation: Beast.Mutation? } }
EscapeRules.isValuable(cargo: Cargo): boolean                    -- any Rare or better, or mutated
EscapeRules.opensWindow(cargo: Cargo, usedThisTrip: boolean): boolean
Meters.raiseTo(session: Session, value: number): ()              -- every bar below `value`, to it
Meters.keep(session: Session, floor: number?): ()                -- what is carried now stops there
Escape.onEmpty(session: Session): boolean                        -- true: the cargo stays for now
Escape.isOpen(session: Session): boolean
Escape.isInArms(session: Session): boolean                       -- no cart, or one repaired meanwhile
Escape.placeOf(session: Session): Vector3?                       -- where the window opened
Escape.check(session: Session): ()                               -- each check of Trip: ends a window
Escape.promptClosed(session: Session, key: string, isPurchased: boolean): ()  -- Shop.PromptClosed
Escape.rescue(session: Session): boolean
Escape.request(session: Session, args: ActionArgs): ActionResult -- SecondChanceRequest
Escape.ended(session: Session): ()                               -- the trip ended, however it did
```

**Reglas:**
1. `onEmpty` se llama cuando una barra llega a 0 en brazos y cuando la jaula de un carro está a 0
   (`Trip.holdsCage`, que `Carts.checkOne` consulta **antes** de `breakCart`). En este orden: ventana abierta → `true`; tutorial sin terminar (D109:
   `profile.tutorialStep < TutorialRules.STEPS`), carga sin valor o `used` → `false`;
   `shop.takeSecondChance` → salva en el acto, aviso `rescued`, `true`; producto no a la venta →
   `false`; si no, abre la ventana y `true`. Sin `ctx.Shop`, siempre `false`.
2. **Abierta:** `Holds.hold(session, "escape", true)`; daño de la jaula a 0; `escape` publicado; los
   tropiezos no quitan `Sleep`; no se entrega (`Delivery.check` recibe `nil`), no se captura (sin
   huecos) y no se empieza ningún `Calm` sobre esa carga (`not_available`); el que hubiera se suelta.
   La carga sigue `Carried`: nadie más puede tocarla.
3. **Pedir:** `SecondChanceRequest` llama a `shop.prompt(session, "SecondChance")`; solo si abre el
   aviso, `requested = true` y `endsAt = openedAt + EscapeWindowMaxSeconds`.
4. **Salvar** (`rescue`, desde la entrega del recibo o con uno guardado): `Meters.raiseTo(50)` (una
   bestia dormida a 80 no pierde nada), `Meters.keep(15)` sobre lo que va en la carga en ese momento (D114),
   `Carts.setCage(session, 50)` solo si la jaula está a 0, suelta la causa `escape`, borra `escape`, `used = true`.
   Devuelve `false` si no hay ventana: entonces la compra se guarda.
5. **Cerrar sin compra:** a la hora de `endsAt`, o en cuanto el aviso pedido se cierra sin compra
   (`Shop.PromptClosed` con `false`; con `true` se sigue esperando el recibo, y si este llegó antes ya no hay
   ventana y el cierre no hace nada). Queda marcada como
   perdida y suelta la causa `escape` **antes** de dejar ir la carga: en brazos escapa como hoy; en el
   carro, `holdsCage` pasa a `false` y `Carts` lo rompe. Morir, salir o `Trip.cancel` cierran la
   ventana sin salvar. `Trip.cancel` con la ventana abierta deja antes la jaula en `SecondChanceCage`:
   el carro queda entero (spec, «Viaje cancelado»), y a 0 se rompería en el fotograma siguiente.
   Sin compra, la carga queda suelta donde se abrió la ventana, también al morir o salir con ella abierta;
   si ese sitio está fuera del mapa, donde está el jugador (D114).
6. **Protección** (`setEscapeProtection`): `Meters.keep(15)`. Cada bestia lleva su propio suelo y lo pierde al
   salir de la carga; una cargada después no lo tiene.
7. **Al terminar el viaje,** los tres sitios que disparan `TripEnded` pasan por una función local que
   llama a `Escape.ended`. Suelta **siempre** la causa `escape` (`Holds` es por sesión, no
   por viaje: una causa olvidada para la barra de la bestia siguiente), borra la clave `escape` y olvida
   la ventana, su sitio y `used`. Al salir el jugador se borra su estado.
8. **Con el tutorial sin terminar** no se ofrece `Second Chance` con ninguna bestia, ni se gasta el
   guardado (D109).
9. **Un carro que se rompe** dispara `BeastEscaped` por cada bestia que iba despierta en él, antes de
   `TripEnded` (revisión de R001-T080). Morir o salir, no.
10. **La mejora `Cage`** comprada con la ventana abierta sube el máximo y no rellena una jaula a 0.
11. **Un carro que vuelve reparado** con una ventana de los brazos abierta no salva la bestia: hasta que se
    paga o se suelta, `Trip` la trata como en los brazos y no le quita vida a la jaula.

- [ ] **Paso 1: pruebas que fallan.**
  - `EscapeRules.spec`: `it("opens for a Rare, an Epic and a Legendary")`; `it("opens for a mutated
    Common")`; `it("does not open for a plain Common and Uncommon")`; `it("does not open twice in a
    trip")`; `it("opens when any beast of a cart is valuable")`.
  - `Window.spec` (con `h.marketplace:sell("SecondChance")`): `it("offers Second Chance and keeps the
    beast")` (E18: `escape` con `endsAt = openedAt + 5`, la bestia `Carried`, y la captura de otro
    jugador rechazada); `it("puts the beast back to sleep at 50")` (E18: recibo a los 3 s; barra 50, no
    hay `escape`, concedido); `it("waits up to 30 s once asked")` (a los 29,8 s sigue, a los 30,2 s
    suelta); `it("lets go at 5 s without a request")`; `it("lets go as soon as the prompt is
    cancelled")`; `it("saves a receipt that comes late and uses it on the next escape")`
    (`secondChances` 1; siguiente `Rare` a 0: barra 50 sin ventana, 0 guardados, y ya no baja
    de 15 en ese viaje); `it("lets go and saves the purchase of a player who leaves")`
    (sale con la ventana pedida, la bestia queda `Loose`; vuelve, llega el recibo: `secondChances` 1);
    `it("does nothing when the prompt closes after the receipt saved the beast")` (recibo y luego cierre con
    `true`: sigue `Carried` a 50 o menos, sin `escape` y con `secondChances` 0);
    `it("lets go at once when nothing is for sale")`; `it("takes no bump, Calm, delivery or capture
    while it is open")`; `it("drops the cargo of a player who dies")`; `it("lets the bar of the next
    beast fall after a window")` (tras cerrarse por tiempo, por una muerte y por `Trip.cancel`: la barra
    baja y no queda clave `escape`).
  - `WindowCart.spec`: `it("holds a cage at 0 while the window is open")`; `it("leaves the cage at 50
    and every beast asleep")` (barras 0 y 80 → 50 y 80); `it("breaks the cart when the window closes")`; `it("leaves the cart whole when
    the trip is cancelled")` (jaula a 50 y carro sin romper dos ciclos después); `it("does not fill the
    cage on the own zone while it is open")`.
  - `WindowRepair.spec`: carro reparado con la ventana de los brazos abierta, y luego cancelar, dejar pasar el
    tiempo o pagar. `Rescued.spec`: lo salvado para en 15, una bestia cargada después no, y dónde queda suelto lo
    que nadie pagó.
  - `Protection.spec`: `it("stops a protected bar at 15")`; `it("survives a pothole that would empty
    it")`; `it("ends with the trip")`; `it("lets the bar of the next beast fall")` (tras un viaje
    protegido).
  - `TutorialTrip.spec`: `it("never lets the first Common wake up")`, con el `Trip` real: una `Common` cargada
    por un jugador nuevo que no se mueve no baja de `ProtectedSleep` y sigue `Carried`; tras entregarla,
    la siguiente sí puede escapar.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "EscapeRules|Trip/Window|Trip/Protection|TutorialTrip"`.
  Expected: FAIL.
- [ ] **Paso 3: implementar.** `Escape.spec`, `CartCargo.spec` y `Carts.spec` siguen verdes **sin
  tocarlas**.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5:** Play en Studio, sin el botón: una `Thundernap` con `Speed` 0 despierta de camino; la
  petición se manda desde el cliente con `execute_luau`, `InvokeServer("SecondChanceRequest", {}, <GUID>)`
  sobre la `RemoteFunction` `Action` de `Infra/Net`. Una vuelta en cada modo, `Buy`, `Cancel`, `Late` y
  `Twice`. Expected: salvada, suelta, guardada para la siguiente, salvada una vez. El recorrido con el
  botón es de R001-T084.
- [ ] **Paso 6: commit** `feat(001): ventana de escape y Second Chance (R001-T077)`.

---

### R001-T078 · Pase VIP: etiqueta en el chat y +10 % de Speed y de producción

- **Línea:** B · **Depende de:** R001-T076 · **Recorte:** `vip`
- **Conducta:** con el pase, `[VIP]` ante el nombre en el chat y los dos +10 %. Recortarlo es no añadir
  (o quitar) la fila `Vip` de `Config.Shop.Passes`: los dos módulos se quedan como esqueletos que no
  hacen nada, porque los nombran los dos `Main`, los contextos y los arneses.
- **Verificación:** `lune run tools/check` completo; la etiqueta vista en el chat de Studio

**Archivos:** llenar `src/server/Services/Vip.luau` y `src/client/Controllers/ChatTags.luau`; crear
`tests/server/Services/Vip.spec.luau` y `tests/client/Controllers/ChatTags.spec.luau`; modificar
`Config/Shop.luau` (fila `Vip`).

**Interfaces:**
- `Vip` (servidor): con `Shop.BonusChanged` y `SessionReady`, `deps.setChatTag(player, if
  shop.hasPass(session, "Vip") then "VIP" else nil)`.
- `ChatTags` (cliente): `deps.setChatPrefix(prefixOf)`; `prefixOf(userId, prefix)` devuelve
  `<font color="{Config.Shop.VipTagColor}">[VIP]</font> ` más `prefix` para quien lleva la etiqueta, y nil si no.
  La etiqueta la da `deps.chatTagOf`.

- [ ] **Paso 1: pruebas que fallan.** `Vip.spec`: `it("tags the owner of the pass and nobody else")`;
  `it("takes the tag away with the pass")`; `it("gains 10% more Speed")` (5 → 5,5 por segundo);
  `it("makes 10% more coins, on top of 2x")` (×2,2); `it("completes the absence when VIP is read after
  2x Coins")` (1/s, 1 h, `DoubleCoins` antes de abrir el corral y `Vip` después: 7.920 en total); `it("leaves the shop working without its
  module")` (arranque sin `Vip`). `ChatTags.spec`: `it("puts VIP before the name")`; `it("leaves other
  messages alone")`; `it("leaves a system message alone")` (sin `userId`).
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "Vip|ChatTags"`. Expected: FAIL.
- [ ] **Paso 3: implementar;** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 4:** Play en Studio con el pase de prueba y un mensaje en el chat. Si la etiqueta no sale,
  mirar `PlatformIntegratedChat` y anotarlo: no se rodea.
- [ ] **Paso 5: commit** `feat(001): pase VIP (R001-T078)`.

---

### R001-T079 · Tutorial de seis pasos (servidor)

- **Línea:** B · **Depende de:** R001-T073 · **Recorte:** no · **Escenarios:** E01
- **Conducta:** el servidor sigue los hechos del jugador nuevo y le dice a su cliente qué toca y dónde.
  No bloquea nada: quien hace otra cosa sigue jugando y el paso lo espera.
- **Verificación:** `lune run tools/check` completo; los seis pasos en Play con perfil nuevo, leyendo la
  clave `tutorial` (la flecha y los textos son de R001-T108). El recorrido cronometrado de E01 es de
  R001-T084; los tres en teléfono, pendientes (precondición 5)

**Archivos:** crear `Rules/TutorialRules.luau`, `tests/shared/Rules/TutorialRules.spec.luau`,
`tests/server/CrossCutting/{Tutorial,TutorialGoals,TutorialStart}.spec.luau` y
`tests/server/CrossCutting/TutorialSteps.luau` (pasos compartidos); llenar `CrossCutting/Tutorial.luau`.
`Config/Tutorial.luau` no cambia.

**Interfaces:**

```luau
export type Facts = { read speed: number, read upgrades: number, read rares: number }
TutorialRules.STEPS = 6
-- The steps done after `fact`: one more when it is the fact of the step in course, the same if not.
TutorialRules.next(done: number, fact: Tutorial.Fact): number
-- Skips the steps whose result the player already has (4 train, 5 rare, 6 upgrade).
TutorialRules.settle(done: number, facts: Facts): number
TutorialRules.goalOf(done: number, carrying: boolean): Tutorial.Goal?   -- nil once done
-- The species that may not wake up in the arms with `done` steps done.
TutorialRules.protectedSpecies(done: number): string?
-- The sleeping beast of `species` with the shortest way to `home`, not in `taken` if there is one.
TutorialRules.nearest(beasts: { Beast.Record }, species: string, home: Point, taken: { [string]: true }): Beast.Record?
TutorialRules.trainSpeed(): number   -- gainPerSecond(0, 1, false, false) × TrainSeconds = 150
```

| Cumplidos | Hecho que avanza | Lo oye en | Meta sin carga / con carga | Adónde señala |
|---|---|---|---|---|
| 0 | `captured` | `Trip.BeastLoaded` | `capture` | La `Common` dormida con el camino más corto a su zona |
| 1 | `delivered` | `Trip.BeastDelivered` | `capture` / `deliver` | Igual / su zona de entrega |
| 2 | `collected` | `Pen.Collected` | `collect` | Su placa |
| 3 | `trained` | `speedOf ≥ trainSpeed()` | `train` / `deliver` | Su caminadora / su zona: con una bestia en brazos no deja subir (D109) |
| 4 | `rare` | `Trip.BeastDelivered` de `Rare` o mejor | `rare` / `bring` | La `Snorehorn` dormida con el camino más corto a su zona / su zona |
| 5 | `upgraded` | `Upgrades.UpgradeBought` | `upgrade`, o `collect` si `UpgradeRules.canBuy` no acepta ninguna con el saldo | nil: la mejora es del panel / su placa |

- Empieza con el perfil listo **y** `whenConnected`; entonces, con 0 cumplidos, `StepDone(session, 0)`.
  Un hecho ocurrido antes no se pierde: al empezar se mira la carga y se aplica `settle`.
- Un bucle cada `CheckSeconds` sobre las sesiones con el tutorial sin acabar: `settle`, meta y destino;
  publica solo si cambian. La bestia señalada se mantiene mientras siga `Sleeping`; la siguiente es la
  más cercana a la zona de entrega, no al jugador: lo que vacía la barra es el camino a casa.
- Con menos de 2 cumplidos y una `Common` cargada, o en el paso 5 (4 cumplidos) y una `Snorehorn` cargada,
  `Trip.setEscapeProtection(session, true)`, en cada intento hasta entregarla (D109). Vale también para la que ya iba
  en brazos al empezar el paso.
- Dos vecinos van a bestias distintas mientras haya bastantes; si no, comparten.
- **R001-T077:** no se ofrece `Second Chance` de pago durante el tutorial. `Trip` lo sabe sin nombrar a este módulo:
  `session.profile.tutorialStep < TutorialRules.STEPS`.
- **R001-T108:** sin monedas para una mejora, el paso 6 llega como `collect` con la placa. Volver a casa sin cargas de
  `Calm` lo decide el cliente: `TripControls.calmCharges()` y `UI/OwnPlot.layout(ctx).delivery`.
- Cada paso cumplido escribe `profile.tutorialStep`, pide `saveSoon` y dispara `StepDone`. Si `settle`
  salta varios, `StepDone` se dispara **una vez por paso y en orden**: sin eso el embudo tendría huecos.
- Sin parcela, o sin ninguna bestia dormida de esa especie, la meta va sin `at`. Un error en una sesión se cuenta y no para a las demás.

- [ ] **Paso 1: pruebas que fallan.**
  - `TutorialRules.spec`: `it("moves only with the fact of its step")` (los seis hechos contra los siete
    valores: avanza solo en la diagonal); `it("skips what the player already did")` (`settle(3, {150,
    1, 1})` → 6; `settle(3, {149, 1, 1})` → 3; `settle(0, {150, 1, 1})` → 0); `it("asks for 150
    Speed")`; `it("sends a player who dropped the beast back to capture")` (`goalOf(1, false)`);
    `it("has no goal once done")`.
  - `Tutorial.spec`: `it("walks a new player through the six steps")` (acciones reales, `StepDone` de 0
    a 6, `tutorial` borrado al final); `it("brings the first beast home in under two minutes")` (E01:
    andando a `BaseWalkSpeed`, menos de 120 s de reloj); `it("asks Trip to protect the first
    Common")` (con `FakeTrip`: `setEscapeProtection(session, true)` al cargarla y ninguna más tras la
    primera entrega); `it("fires each skipped step in order")` (3 cumplidos, 150 de `Speed`, una `Rare`
    entregada y una mejora: 4, 5 y 6); `it("does not show it to a player who finished")`; `it("goes on where the player left it")` (sale
    en el 3, vuelve); `it("waits until the player sees the game")` (`whenConnected` retenido);
    `it("does not get stuck on an Epic captured first")` (escapa; la meta vuelve a `capture`);
    `it("keeps the step through a rebirth")`.
  - `TutorialGoals.spec`: `it("points to the nearest sleeping Common")`; `it("points to another when
    someone takes it")`; `it("points home while carrying")`; `it("sends the goal only when it
    changes")` (`stateCount` 1 tras 5 s quieto).
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "Tutorial"`. Expected: FAIL.
- [ ] **Paso 3: implementar.** `Common` siempre `meadow_common`; ningún servicio importa ni nombra al
  tutorial.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`. Aquí
  `setEscapeProtection` es todavía un relleno: que la `Common` no despierte de verdad lo prueba R001-T077,
  que va después.
- [ ] **Paso 5: commit** `feat(001): tutorial de seis pasos (R001-T079)`.

---

### R001-T080 · Analítica: embudo de la primera sesión, economía y eventos del viaje

- **Línea:** B · **Depende de:** R001-T073 · **Recorte:** no
- **Conducta:** cuenta lo que hay que mirar desde el primer día, sin pasarse del límite de Roblox y sin
  un solo dato personal.
- **Verificación:** `lune run tools/check` completo; el registro local en Play con un cobro, una venta y
  un viaje (el embudo entero, en R001-T084). El panel de Roblox,
  pendiente de un lugar publicado

**Archivos:** crear `Rules/AnalyticsMap.luau`, `tests/shared/Rules/AnalyticsMap.spec.luau`,
`tests/server/CrossCutting/{Analytics,AnalyticsBatch}.spec.luau`; llenar `CrossCutting/Analytics.luau`
y `Infra/AnalyticsSink.luau`.

**Interfaces:**

```luau
AnalyticsMap.step(done: number): Analytics.Event        -- 0 → step 1 "Start" … 6 → step 7 "Upgrade"
-- nil for a reason that is not logged ("dev").
AnalyticsMap.economy(reason: Economy.CoinReason, delta: number, balance: number): Analytics.Event?
AnalyticsMap.tripEnd(reason: Trip.EndReason, biome: string): Analytics.Event
AnalyticsMap.breakout(biome: string): Analytics.Event
AnalyticsMap.rebirth(number: number): Analytics.Event
AnalyticsSink.live(): Analytics.Sink    -- AnalyticsService; a call that throws is counted, never raised
AnalyticsSink.studio(): Analytics.Sink  -- Log.info, one line per event
```

- Embudo: 1 `Start`, 2 `Capture`, 3 `Deliver`, 4 `Collect`, 5 `Train`, 6 `Rare`, 7 `Upgrade`.

| Motivo | Flujo | Transacción | `sku` |
|---|---|---|---|
| `collect` | `Source` | `Gameplay` | `Collect` |
| `sell` | `Source` | `Gameplay` | `SellBeast` |
| `purchase` | `Source` | `IAP` | `CoinPack` |
| `upgrade` | `Sink` | `Shop` | `Upgrade` |
| `drink` | `Sink` | `Shop` | `EnergyDrink` |
| `biome` | `Sink` | `Shop` | `Biome` |
| `repair` | `Sink` | `Shop` | `CartRepair` |
| `rebirth` | `Sink` | `Gameplay` | `Rebirth` |

- Propios: `TripEnd` (valor 1; campos resultado y bioma), `Breakout` (1; bioma) y `Rebirth` (valor y
  campo: el número). El bioma es el de la especie cargada en último lugar.
- `amount` es `math.abs(delta)`; un cambio de 0 no se manda.
- `collect` se junta por sesión y sale cada `BatchSeconds` y al cerrarse la sesión, con el saldo del
  último cobro. Lo demás sale en el acto.
- `Main`: `live()` si no es Studio; `studio()` si lo es. Sin `deps.analytics`, nada.

- [ ] **Paso 1: pruebas que fallan.** `AnalyticsMap.spec`: `it("maps every coin reason")` (recorre los
  motivos: todos menos `dev` dan evento, con la tabla); `it("never sends a negative amount")`;
  `it("numbers the funnel from Start to Upgrade")`; `it("sends every field as text")`.
  `Analytics.spec`: `it("logs each step of the tutorial once")`; `it("logs how a trip ended and
  where")`; `it("logs a breakout with its biome")`; `it("logs a rebirth with its number")`; `it("sends
  nothing that names the player")` (ningún evento contiene `Name` ni `UserId`); `it("keeps going when
  the sink throws")`. `AnalyticsBatch.spec`: `it("adds a minute of collects into one event")`;
  `it("sends what is left when the player leaves")`; `it("stays under the limit on the plate")`
  (8 jugadores sobre su placa, que cobra dos veces por segundo, 60 s: 960 cobros y exactamente 8
  eventos `Collect`).
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "Analytics"`. Expected: FAIL.
- [ ] **Paso 3: implementar;** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 4: commit** `feat(001): analítica del tutorial, la economía y el viaje (R001-T080)`.

---

### R001-T109 · Compras de prueba en Studio sin productos reales

- **Línea:** C · **Depende de:** R001-T073 · **Recorte:** no
- **Conducta:** en Studio y en el universo de pruebas, lo que tiene `Id` 0 se puede «comprar»: el
  recibo falso recorre el mismo camino que uno de verdad. En cualquier otro universo no existe.
- **Verificación:** `lune run tools/check` completo; el atajo visto en Play dando la vuelta a los cinco
  modos (las compras se ven en R001-T076, que va después)

**Archivos:** crear `src/shared/Infra/MarketplaceSim.luau`,
`tests/shared/Infra/{MarketplaceSim,MarketplaceSimGuard}.spec.luau`,
`tests/server/Services/DevToolsShop.spec.luau`; mover
`Services/DevTools.luau` a `Services/DevTools/init.luau` + `DevTools/Stage.luau` (pedestal, tablero y
avisos; ambos ≤ 250); modificar `Config/DevTools.luau` y `Main.server.luau` (el mercado y
`devTools.purchases`), `tools/lib/DevToolsGuard.luau` y `tools/tests/cases/DevToolsCases.luau`.

**Interfaces:**

```luau
export type Mode = "Buy" | "Cancel" | "Late" | "Twice" | "Ahead"
export type Sim = Shop.Marketplace & { read mode: () -> Mode, read nextMode: () -> Mode }
-- Wraps `live`: a key with an id goes through it untouched; one with an empty id is simulated.
MarketplaceSim.new(live: Shop.Marketplace, delay: (seconds: number, fn: () -> ()) -> ()): Sim
DevTools.nextPurchase(player: Player): Result<string>    -- the new mode
```

- **Lo real pasa entero:** `onReceipt` entrega el mismo manejador a `live` y al simulador (si no, nadie
  asigna `ProcessReceipt` en el universo de pruebas y Roblox da por entregadas las compras reales);
  `PromptClosed` reenvía el de `live`; `isForSale`, `prompt` y `ownsPass` de una clave con `Id` son los de
  `live`.
- **Orden, como en Roblox** (`MarketplaceService`, leído el 2026-12-22): el recibo llega al completarse la
  compra y mostrarse el aviso de éxito; `PromptClosed(key, true)`, cuando el jugador pulsa OK. El recibo
  puede haber terminado antes del cierre. Tras `prompt` de una clave simulada, el recibo llega a los
  `PaySeconds` y el aviso se cierra a los `CloseSeconds` (`PromptClosed`, falso solo en `Cancel`, que no da
  recibo). `Late` es el orden contrario: primero el cierre y, `LateSeconds` después (pasados los 30 de la
  ventana), el recibo. `Twice` lo manda dos veces a la vez, con el mismo `purchaseId`. `Ahead`, con un
  escalón de `Speed`, manda en su lugar un recibo del escalón **siguiente** y `AheadSeconds` después, ya
  cerrado el aviso, el del comprado: es la única forma de ver en Play un x4 pagado sin x2 (E17), porque ni
  el panel ni `BuyProduct` lo dejan pedir. Con lo demás, `Ahead` es `Buy`. Los cuatro números van en
  `Config.DevTools.Purchases`: 0,5, 1,5, 40 y 5. Un pase no da recibo: `ownsPass` pasa a `true`, justo antes
  del cierre, hasta que el servidor cierre. El `purchaseId` es `sim-` más un GUID: nunca coincide con uno guardado.
- Un recibo simulado que recibe `false` se vuelve a entregar con la siguiente compra del mismo
  jugador, como hace Roblox.
- `Main` crea el simulador en un solo sitio, justo detrás de `if DevToolsRules.isEnabled(game.GameId,
  RunService:IsStudio()) then`, y si no, usa `live`. Lo comprueba `tools/arch`
  (`DevToolsGuard.checkWiring`). `MarketplaceSim.new` vuelve a preguntar la misma regla y lanza en cualquier
  otro servidor (`MarketplaceSimGuard.spec`).
- El atajo cambia su propio texto al pulsarlo (`Purchases: Late`).

**Cómo prueba una compra un desarrollador:** Play; abrir `Shop` (las filas dicen `TEST`); pulsar una;
en 0,5 s llegan el efecto y su texto. Con `T` junto al pedestal elige el modo. Con un `Id` real en
`Config.Shop`, Studio enseña su propio aviso simulado, que tampoco cobra.

- [ ] **Paso 1: pruebas que fallan.** `MarketplaceSim.spec`: `it("sells every key with an empty id")`;
  `it("leaves a key with an id to the real marketplace")`; `it("sends one receipt on Buy")`;
  `it("sends none on Cancel")`; `it("sends it after 40 s on Late")`; `it("sends the same id twice on
  Twice")`; `it("starts the second copy while the first one waits on Twice")`; `it("has the receipt processed
  before the prompt closes on Buy")`; `it("closes the prompt before the receipt on Late")`; `it("sends the next
  step first on Ahead")` (comprar `SpeedX2`: recibo de `SpeedX4` y, a los
  5 s, el de `SpeedX2`); `it("hands the receipt handler to the real marketplace")`; `it("passes on a real
  prompt that closed")`; `it("sends a refused receipt again with the next purchase")`; `it("owns a pass after
  buying it")`. `DevToolsShop.spec`: `it("goes round the five modes")`; `it("answers disabled without
  the shortcuts")`. Las specs de `DevTools` siguen verdes sin tocarlas.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "MarketplaceSim|DevTools"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar;** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 4: commit** `feat(001): compras de prueba en Studio (R001-T109)`.

---

### R001-T082 · Panel de tienda

- **Línea:** C · **Depende de:** R001-T075 (trabaja contra `ShopControls` y estados sembrados)
- **Recorte:** no · **Escenarios:** E17
- **Conducta:** el jugador ve qué hay, qué hace, cuánto cuesta y qué tiene ya, y compra con un toque.
- **Verificación:** `lune run tools/check` completo; capturas en teléfono pequeño, tableta y PC, solo
  horizontal, de los estados: cargando (`Loading…`), vacío (todo `Coming soon`), a la venta, precio
  cargando, con x2, con pases activos, con un `Second Chance` guardado, rechazo y error del servidor

**Archivos:** llenar `Controllers/ShopControls.luau`, `UI/Panels/ShopPanel.luau`,
`UI/Hud/ShopButton.luau`, `UI/ThemeShop.luau`; crear `UI/Panels/ShopRows.luau`,
`tests/client/Controllers/ShopControls.spec.luau`, `tests/client/UI/Panels/ShopPanel.spec.luau`,
`tests/client/UI/Hud/ShopButton.spec.luau`; modificar `UI/Assets.luau` (claves), `assets/ui/` (dibujos
con `make-icons.ps1`, **sin subir**).

**Estados de una fila** (el primero que se cumple):

| Estado | Botón | Aspecto |
|---|---|---|
| Sin estado del servidor (`isLoaded()` falso) | `Loading…`, gris, sin acción | Fila entera legible |
| Pase propio o escalón ya comprado | `Active` / `Owned`, sin acción | `Check` sobre el icono |
| Pase en `pending` (D87) | `Confirming…`, gris, sin acción ni precio | Nota dorada: `Roblox is checking. Hang on!` |
| No está en `forSale` | `Coming soon`, gris, sin acción | Fila entera legible |
| Pase en `unread`: Roblox aún no dijo si es suyo | `Loading…`, gris, sin acción ni precio | Fila entera legible |
| Escalón más allá del siguiente | `Get x{anterior} first`, gris | `Lock` sobre el icono |
| `isTest(key)` | `TEST` | `Chunky`, tema `yellow`: no se confunde con un precio |
| Precio sin responder | `Buy` | Pulsa igual: Roblox enseña el precio en su aviso. Pasados `PriceWaitSeconds`, o si Roblox no lo da, nota dorada: `Tap Buy to see the price!` |
| A la venta | `{icono de Robux} {precio}` (U+E002) | `Glossy`, tema `robux` (`cash` es pagar con monedas), con brillo |

- La escalera es una fila por escalón con el actual resaltado; un paquete enseña
  `+{Format.thousands(packCoins(pack, uncollected.rate, ProgressControls.rebirths()))} coins`, y se repinta con
  `RebirthsChanged`: lo que se lee es lo que llega, o menos de lo que llega. Bajo `Coins`: `Coins reset when you
  rebirth.` (spec, «Renacimiento»). Bajo `Helpers`, solo si `secondChances > 0`: `Second Chance saved: {n}`.
- `ShopControls` pide cada precio una vez, en su hilo, con `pcall`, al abrirse el panel por primera
  vez, y repite los que fallaron al volver a abrirlo. El de `SecondChance` no espera al panel: lo pide en
  cuanto aparece en `forSale`, y lo repite al abrirse una ventana si falló. Un botón pulsado no repite la petición mientras
  espera (`waiting`, como `ProgressControls`).
- `ShopPanel` enseña `PurchaseNoticed` como toast `good` y los rechazos con los textos de la
  [tabla](#red-r001-t073), también con el panel cerrado.
- Nada plano: `Window`, `Button`, `Icon` y `Motion` que ya existen; el botón del HUD late cuando el
  jugador puede comprar el siguiente escalón, hasta que abre el panel una vez.

- [ ] **Paso 1: pruebas que fallan.** `ShopControls.spec`: `it("reads the shop state")`; `it("ignores a broken
  shop state")`; `it("is not loaded until the state arrives")`; `it("asks for each price once")`; `it("asks for
  the Second Chance price before any window")`; `it("asks again when a window opens without a price")`;
  `it("survives a price that throws")`; `it("sends one request for a double tap")`; `it("fires Refused with the
  code")`. `ShopPanel.spec`: `it("says Loading until the shop arrives")` (ningún `Coming soon`); `it("shows
  Coming soon and no action while nothing is for sale")` (ninguna petición al pulsar); `it("offers only the next
  step of the ladder")` (E17: con `step = 1`, `SpeedX2` `Owned`, `SpeedX4` a la venta, `SpeedX8` bloqueado);
  `it("shows an owned pass as active")`; `it("shows what a pack pays now")` (a 25/s: sin renacimientos, `+2,000
  coins`; con uno, `+7,500 coins`); `it("tells the player what they got")`; `it("says why a purchase was
  refused")` (cada código de la tabla, `server_error`, `rate_limited` y uno inventado); `it("shows the saved
  Second Chances")` (con 2; con 0, nada). `ShopButton.spec`: `it("opens the shop")`; `it("is at least 44 px at
  the smallest scale")`; `it("touches no other piece of the HUD at any size")` (rectángulos contra `SleepBar`
  con seis bestias, contador e icono, botones de panel, `Sprint`, `Calm` y `Capture`, en los tres tamaños de
  [Interfaz](#interfaz)).
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "ShopControls|ShopPanel|ShopButton"`.
  Expected: FAIL.
- [ ] **Paso 3: implementar;** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 4:** capturas de los estados, miradas una a una, y del HUD con el botón en 667 × 375,
  844 × 390 con márgenes de 47 px y 1024 × 768, con el joystick a la vista: son la evidencia del sitio
  elegido.
- [ ] **Paso 5: commit** `feat(001): panel de tienda (R001-T082)`.

---

### R001-T108 · Botón Second Chance, flecha e indicaciones del tutorial

- **Línea:** C · **Depende de:** R001-T082 (trabaja con estados sembrados; el recorrido, en R001-T084)
- **Recorte:** no · **Escenarios:** E18, E01
- **Conducta:** en el segundo en que se pierde una bestia, un botón imposible de no ver; en la primera
  sesión, una flecha y una frase corta, sin tapar ni parar nada.
- **Verificación:** `lune run tools/check` completo; capturas en teléfono pequeño, tableta y PC de la
  ventana abierta (con precio, sin precio, `TEST` y con seis bestias en el carro), pedida, rechazada, y
  de las siete metas

**Archivos:** llenar `UI/Hud/SecondChanceButton.luau`, `UI/Hud/TutorialHint.luau`,
`Controllers/TutorialView/` (`init`, `Arrow` y `Trail`), `UI/ThemeGuide.luau`; crear sus tres specs en
`tests/client/UI/Hud/` y `tests/client/Controllers/`. Además: `Types/Tutorial.luau` (`isRefilling` en la
vista del cliente), `UI/Hud/ShopButton.luau` (`widthBeside`), `UI/Primitives/Toast.luau` (`setWidth`),
`UI/Theme.luau` y `UI/App.luau`.

**Interfaz:**
- `SecondChanceButton`: visible con `ShopControls.escape()`. Título `Save your beast!`, botón
  `Second Chance` con su precio (o `TEST`), barra de cuenta atrás de `endsAt` con `serverTime`. Pedida:
  `Waiting…` y botón apagado, sin cuenta atrás que apremie. Sin precio funciona igual: dice solo
  `Second Chance` y Roblox lo enseña en su aviso. Una petición rechazada lo deja otra vez pulsable, con el
  texto del rechazo. Entra con rebote y late; se va al borrarse
  `escape`. A su lado, una `X` igual de alta la cierra en este cliente: la ventana del servidor sigue
  hasta `endsAt` y la siguiente vuelve a salir. Al empezar una ventana se cierra el panel abierto, una vez;
  los primeros 0,4 s el botón no hace caso, y sin tiempo o tras la `X` no se puede comprar.
- **Sin dedo:** la acción `SaveBeast` de `Config/Input` (`R`, `ButtonR1`) pide lo mismo que el botón, que la
  enseña con `UI/Primitives/KeyHint`. El foco nunca va solo al botón: `ButtonA`, que salta, lo pulsaría.
- `TutorialView`: flecha de neón que sube y baja sobre `at` y una guía (`Beam`) desde el personaje;
  piezas locales, ancladas, sin colisión; se quitan sin `at`. Para `upgrade`, `TutorialHint` hace latir
  el botón `Upgrades` (busca `UpgradesButton` en la capa; si no está, solo el texto).
- **Sin Calm:** con la meta `rare` y 0 usos de `Calm`, el cliente manda antes a casa: `Out of Calm! Go home
  to refill it.` y la flecha sobre la zona de entrega (`TutorialView.isRefilling()`). La meta del
  servidor no cambia; al recargar vuelve a la `Rare`.
- **Sitio:** en teléfono la frase va abajo al centro, entre los pulgares, y deja libre la altura de la
  flecha; cede ese sitio al cartel de una `Legendary`. En tableta y PC va arriba al centro. Lo que comparte
  el centro de arriba (frase, ventana y toasts) mide lo que diga `ShopButton.widthBeside`, para no tapar
  `Shop`.
- Textos: `capture` `Hold Capture next to the sleeping beast!` · `deliver` `Carry it home before it
  wakes up!` · `collect` `Step on the plate to grab your coins!` · `train` `Hop on your treadmill to
  get faster!` · `rare` `You're faster now! Go get a Snorehorn!` · `bring` `Bar low? Stop and press
  Calm!` · `upgrade` `Open Upgrades and buy one!`. Al terminar, toast `good`: `You're ready! Fill that
  pen!`

- [ ] **Paso 1: pruebas que fallan.** `SecondChanceButton.spec`: `it("shows while the window is open")`;
  `it("counts down to the end of the window")` (5 → 3 a los 2 s); `it("asks once")` (dos toques, un
  `SecondChanceRequest`); `it("waits quietly once asked")`; `it("works without a price")`;
  `it("can be pressed again after a refusal")`; `it("stays in the top half with six beasts")`;
  `it("goes away when the window closes")`.
  `TutorialHint.spec`: `it("has a text for every goal")` (recorre las siete); `it("hides behind a panel
  and an escape window")`; `it("says goodbye when the tutorial ends")` (solo si antes hubo paso; no al
  entrar un veterano). `TutorialView.spec`: `it("puts the arrow over the target")`; `it("moves it when
  the target changes")`; `it("takes it away without a target")`; `it("ignores a broken tutorial
  state")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "SecondChanceButton|TutorialHint|TutorialView"`.
  Expected: FAIL.
- [ ] **Paso 3: implementar;** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 4:** capturas con estados sembrados, miradas una a una.
- [ ] **Paso 5: commit** `feat(001): botón Second Chance e indicaciones del tutorial (R001-T108)`.

---

### R001-T072, R001-T074 y R001-T083 · Lo que espera al usuario

- [ ] **R001-T072:** el usuario aprueba o corrige `docs/precios.md`.
- [ ] **R001-T074,** con los precios aprobados: crear los tres pases y los diez productos en el universo
  de pruebas; **sin «Listed»** (un escalón comprado fuera del juego podría saltarse el anterior) y con
  las pruebas gratuitas apagadas; llevar los `Id` a `Config.Shop`; leer la lista de vuelta. Los nombres
  y textos son los de `Config.Shop`; la descripción de un paquete dice `Coins based on your pen. See
  the exact amount in game.`
- [ ] **R001-T083:** subir los iconos de `assets/ui/` y los sonidos que falten, y llevar sus ids a
  `UI/Assets.luau`. De noche solo se deja la lista.

---

### R001-T084 · Cierre del sprint 6

- **Línea:** C · **Depende de:** R001-T077, R001-T078, R001-T079, R001-T080, R001-T081, R001-T082,
  R001-T108, R001-T109 · **Recorte:** no · **Escenarios:** E01, E10, E17, E18
- **Archivos:** `acceptance-evidence.md`, `docs/rendimiento.md`

- [ ] **Paso 1:** `lune run tools/check` en la rama de la noche, `noche-2026-12-22`. Expected: `check: 6
  steps passed`; anotar archivos y pruebas. Comprobar que `Tutorial.spec`
  `it("never lets the first Common wake up")` corre con el `Trip` real.
- [ ] **Paso 2:** Studio, perfil nuevo: los seis pasos (E01, cronometrado, con flecha y textos, y el
  embudo entero en el registro local); una compra de prueba de cada clave; `Twice` con `Instant Repair`
  (E10); una `Rare` salvada con el botón (E18), con y sin carro. E17: el panel enseña x4 bloqueado y
  `InvokeServer("BuyProduct", { key = "SpeedX4" }, <GUID>)` responde `needs_previous`; con otro perfil y el
  modo `Ahead`, comprar x2 trae antes el recibo de x4: el jugador lee que espera, y a los 5 s tiene x2 y
  x4 y entrena a ×4.
- [ ] **Paso 3:** capturas finales de cada pantalla en los tres tamaños.
- [ ] **Paso 4:** entrada en `acceptance-evidence.md`. **Pendiente y anotado, no simulado:** compra real,
  publicación en staging, ensayo D92, panel de analítica, dos clientes, teléfono y recursos subidos.
- [ ] **Paso 5: commit** `docs(001): cierre del sprint 6 (R001-T084)`.

## Aplazados que no entran

| Aplazado | Va a | Motivo |
|---|---|---|
| `BindReceiptHandler` en lugar de `ProcessReceipt` | Tras el lanzamiento | Lo dice la guía |
| Comprobar que producción no sale con ids a 0 | Sprint 7 (R001-T086) | Ahí se crean los de producción |
| Regalar pases, ordenar la tienda por jugador | Fuera de la spec | — |
| Sonidos de compra y de rescate | R001-T091 | Piden recursos subidos |

## Autorrevisión de writing-plans

1. **Cobertura de la spec.** «Tienda»: escalera (T075, T076, T082), pases (T076, T078), paquetes,
   `Calm Refill` e `Instant Repair` (T076), `Second Chance` (T077, T108). «Escape» 1 a 5: T077, una
   prueba por punto. «Tutorial» 1 a 6: T079 y T108, con su embudo en T080. «Guardado»: T073 y T081.
   «Interfaz»: panel de tienda en T082; colección, en el sprint 7. Invariantes: 1 (los clientes solo
   piden), 3 (`Wallet`), 6 (T076) y 7 (nada con azar; la cantidad se ve antes). E01 → T079; E10 →
   T076; E17 → T075, T076 y T082; E18 → T077 y T108. Sin tarea: ninguna línea de esas secciones.
2. **Tipos entre tareas.** Todo tipo compartido nace en T073; `ShopRules.remember` (T075) lo usa T076;
   `Persistence.saveConfirmed` (T081), T076; `Trip.rescue` lo llama `Grants` (T076, relleno `false`:
   guarda siempre) y lo llena T077; `Shop.prompt`, `takeSecondChance` y `PromptClosed` (T076) los usa
   T077; `Tutorial.StepDone` (T073) lo llena T079 y lo oye T080. `Mode` es solo de T109. `ShopRules.packForOwnedStep` (T075) lo usa T076;
   `isLoaded` (T073) lo llena T082.
3. **Pasos.** Cada uno nombra archivos, pruebas con valores y comando. Lo que pide personas dice qué se
   anota si no las hay.
4. **Tamaño.** T073 y T076 son las grandes y van en entregas con revisión propia; T082 se partió.
5. **Foco de revisión.** Cinco fallos, cada uno con su spec y su tarea.
6. **Orden.** Se recorrió cada paso de Play y cada prueba: solo usan tareas de su «Depende de» o de las
   de estas. T076 espera a T109, T077 a T079, y los recorridos con todo junto son de T084.
