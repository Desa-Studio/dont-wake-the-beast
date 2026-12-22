# 001 · Plan detallado del sprint 5: carros y biomas

> **Para agentes:** sub-skill obligatoria: `superpowers:subagent-driven-development` (recomendada)
> o `superpowers:executing-plans`. Los pasos usan casillas (`- [ ]`). Las tareas están en
> [tasks.json](tasks.json) (autoritativo) y [tasks.md](tasks.md); las fichas de tarea del sprint
> están en [plan.md](plan.md#sprint-5--carros-y-biomas) y este archivo las detalla y manda sobre
> ellas en archivos, dependencias y criterios.

**Objetivo:** tirar de un carro (huecos, jaula que pierde vida con una bestia despierta, rotura y
reparación) y jugar los tres biomas en línea, con barro, rocas y bestias salvajes, la `Legendary`
cada 10 a 15 min y el perfil versión 4; la simulación sitúa `Swamp` tras el primer renacimiento y
`Canyon` tras el tercero.

**Arquitectura:** dos reglas puras nuevas (`CartRules`, `BiomeRules`) y dos de recorte
(`PatrolRules`, `LegendaryRules`), con sus números en `Config.Carts`, `Config.CartLooks`,
`Config.BiomePrices`, `Config.Legendary` y las entradas nuevas de `Config.Biomes` y `Config.Beasts`.
Cuatro servicios nuevos: `Carts` (dueño del carro y de `profile.cartBroken`; la jaula es, como la
barra `Sleep`, una función del tiempo), `Biomes` (dueño de `profile.biomes`), `WildBeasts` y
`Legendary`. `Trip` sigue siendo dueño de la carga: pide a `Carts` los huecos y le dice cuánto daño
hace lo que lleva despierto. El carro es un ensamble físico del servidor enganchado con un
`RodConstraint`, como el de la prueba D40, y cada cliente dibuja su aspecto encima (D50, D77). Las
barreras de los biomas son paredes que solo chocan con los personajes que no los abrieron (grupos
de colisión, D78). Los biomas se recorren en el orden de `Config.World.BiomeOrder`, y uno que falta
en `Config.Biomes` no existe para nadie (así sale `Canyon` si se recorta).

**Stack:** el de los sprints anteriores (Luau estricto, Rojo 7.7.1, `jest-roblox` en Studio oculto,
luau-lsp, Selene, StyLua, Lune, Wally, ProfileStore, Trove, Signal, piezas propias de interfaz). La
norma es [docs/guia-de-ingenieria.md](../../docs/guia-de-ingenieria.md).

**Spec:** [spec.md](spec.md), «Carros», «Despertar» (columna «En un carro»), «Escape» (la carga de
un carro), «Biomas y obstáculos», «Viaje» (barro, rocas, embestidas), «Bestias y mutaciones» (las
especies nuevas y la `Legendary`), «Qué se compra con monedas» (`Cage`, `Suspension`, acceso a
biomas, reparación), «Guardado» (biomas abiertos), «Mundo y servidor», escenarios E11, E12 y E15, y
[decisions.md](decisions.md) (D01–D82; para este sprint pesan D02, D11, D13, D19, D22–D24, D28,
D35, D40, D47, D49, D50, D53, D57, D65–D67, D73–D76 y D77–D82, que escribió esta tarea).

## Restricciones globales

Valen las de [plan.md](plan.md#restricciones-globales) y las de los sprints 2 a 4. Además, en este
sprint:

- **Las monedas cambian solo en `Wallet.change`**, también al abrir un bioma (motivo `biome`) y al
  reparar el carro (motivo `repair`).
- **Cada dato tiene un único dueño:** `Carts` escribe `profile.cartBroken` y el estado del carro;
  `Biomes`, `profile.biomes`; `Trip`, la carga (también la que va en un carro); `Hazards`, el
  barro, las rocas y el `Bumped` de las embestidas. `Trip` no toca la jaula: se la pide a `Carts`.
- **El perfil cambia de versión** (3 → 4): migración con su prueba y su fixture, y ensayo en staging
  encadenado con D64 y D74 ([perfil versión 4](#perfil-versión-4-y-su-migración)). **Ninguna rama
  con R001-T059 se publica en staging antes del paso 1 del ensayo** (la lectura del perfil de
  partida), igual que en el sprint 4.
- **Ninguna acción de un jugador perjudica a otro:** nadie toca la jaula, el carro ni la barrera de
  otro; los carros no chocan con personajes ni con otros carros (spec, D31).
- **Nada comprable tiene azar** (invariante 7): biomas, reparación, `Cage` y `Suspension` tienen
  precio fijo; la `Legendary` y su mutación salen solo jugando.
- **Solo horizontal (D51):** pantallas diseñadas, probadas y capturadas en horizontal.
- **Ningún número suelto:** cada número viene de la spec o está en los
  [valores de partida](#valores-de-partida-del-sprint-5) y vive en `Config`.
- **Texto del jugador en inglés de EE. UU.**; documentación en español; código en inglés.
- **Un `Dnn` por decisión** que cambie código, datos o balance. D77 a D82 ya están escritas; una
  decisión nueva toma la siguiente libre (hoy D83).

## Contexto que deja el sprint 4

Lo que cambia cómo se escriben las tareas. Vale también el contexto de los sprints anteriores
([plan-s4.md](plan-s4.md#contexto-que-deja-el-sprint-3)).

1. **Archivos al borde del límite** (aviso a 300, error a 400): `Persistence.spec` (299),
   `ServerHarness.luau` (298), `App.spec` (298), `Validate.luau` (297), `ProfileRules.spec` (295),
   `PenView/init.luau` y `PenView.spec` (293), `Carry/init.luau` (291), `Types/ClientContext.luau`
   (290), `Persistence/init.luau` (289), `DevTools.spec`, `NetRouterChecks.spec` y `Delivery.spec`
   (287), `World.spec` (286), `Types/Context.luau` (282), `Movement.spec` y `Carry.spec` (282),
   `Trip/Meters.luau` (279), `Pen/init.luau` (276), `World/Map.luau` (274), `Trip/init.luau` (273).
   Una tarea que crece uno de ellos pone sus pruebas en un archivo nuevo o lo compacta antes; los
   pasos lo dicen.
2. **Specs que arrancan su propia lista de módulos** (`modules = { … }`): las de sprint 4 más
   `MovementSpeed.spec`, `ProgressContracts.spec` y las de `Treadmill`. Un módulo que pasa a leer
   un servicio nuevo lo hace como `World` lee `ctx.Pen`: `local carts: Context.CartsService? =
   ctx.Carts`. Sin él: sin carro (brazos, `ArmSlots` 1), solo `Meadow` abierto, sin barro y sin
   `Legendary`. Así esas specs no cambian.
3. **`ServerHarness`** da `h.clock` (empieza en 1000; también es `serverTime`), `h.wallNow()`,
   `h.store:seed("Player_<UserId>", data)`, `h.store:active(key).saves`, `enter/moveTo/jump/die/
   act/step/run/lastState`, y `PenSteps.seeded(h, userId, fields)` y `RebirthSteps.enter` para
   perfiles sembrados. Parcela `i`: centro en `x = (i − 4,5) × 46`; zona de entrega centrada en
   `z = 25` (24 × 6); placa en `x + 16`; caminadora en `z = 15`; aparición en `z = 5`. Desde
   R001-T063: `Meadow` de `z = −60` a `−460`, `Swamp` de `−460` a `−860`, `Canyon` de `−860` a
   `−1260`.
4. **`NetRouter` avisa de cada acción declarada sin manejador.** Entre R001-T059 y las tareas que
   registran `CartTakeOut`, `CartPark`, `CartRepair` (R001-T062) y `BuyBiome` (R001-T065), esos
   cuatro avisos son lo esperado.
5. **Los dos cierres anteriores se hicieron con la pantalla bloqueada:** sin fotogramas del
   cliente, sin capturas y sin `ProximityPrompt`. Los recorridos de este sprint usan
   `execute_luau` sobre los servicios (`DevTools.addRebirth/openBiomes/spawnLegendary/addCoins/
   addSpeed`, `NetRouter.dispatch`) y lo que dibuja el cliente se mira con la pantalla
   desbloqueada (precondición 3).
6. **Las acciones del juego las crea el servidor (D61).** Este sprint no añade ninguna
   `InputAction`: aparcar, sacar, reparar y comprar un bioma son botones.
7. **Signal llama primero a la conexión más nueva (D47).** Por eso `Carts`, al romperse un carro,
   cambia su estado y lo publica antes de disparar `CartBroke`, y solo `Trip` actúa sobre la carga
   al oírla; lo demás que se ve lee atributos y claves.
8. **`Types/Context.luau` y `Types/ClientContext.luau` no caben** con cuatro servicios y cuatro
   controladores más. R001-T059 los compacta: las funciones de los servicios nuevos viven en su
   archivo de tipos de dominio (`Types/Cart.luau`, `Types/Biome.luau`) como `CartsApi`, etc., y el
   contexto escribe `CartsService = ServerModule & CartTypes.CartsApi`.
9. **Cada renacimiento devuelve el `Speed` a 0** (D21): en cada ciclo el jugador vuelve a empezar
   cerca y avanza hacia `Swamp` y `Canyon` según entrena. Las especies nuevas se miden por el
   `Speed` desde el que llegan dormidas ([tabla](#las-ocho-especies-nuevas-y-las-tres-legendary)).

## Precondiciones y riesgos

Siguen abiertos los bloqueantes del cierre del sprint 4 (`acceptance-evidence.md`): ensayos D64 y
D74, recorrido con pantalla y capturas de los sprints 3 y 4, niveles 2 a 4 del protocolo y
medición; y los de los sprints 1 a 3 (teléfono de referencia, firmas de D40, kit FOLK, control del
viaje, varios clientes). Son trabajo de personas y no tareas de este plan; varios condicionan
tareas del sprint:

| # | Lo que hace falta | Quién | Qué bloquea en el sprint 5 |
|---|---|---|---|
| 1 | Conceder `universe-datastores.objects:read` y `universe-datastores.versions:list` a la herramienta de Open Cloud del MCP (Studio, ajustes del Assistant, «MCP Permissions») | Usuario, una sola vez | El paso 1 de D64, D74 y D79: leer el perfil de partida |
| 2 | Hacer el ensayo D74 (con D64) con una build del sprint 4 **antes** de que llegue a staging una build con R001-T059. Si no se hizo, D79 lo absorbe: el perfil pasa de 1 o 2 a 4 en una carga (camino B o A de [D79](#perfil-versión-4-y-su-migración)) | Una persona | El ensayo de R001-T065 elige su camino según esto |
| 3 | Una persona con la pantalla desbloqueada para recorridos, vídeos y capturas | Equipo | Vídeo de R001-T061, capturas de R001-T064 y R001-T069, recorridos con pantalla de R001-T062, R001-T063 y R001-T066, nivel 1 de R001-T070 |
| 4 | Ocho clientes a la vez: un PC con Studio que aguante «Clients and Servers» con 8, y dos personas para el nivel 2 | Equipo | E11 en Studio (R001-T066, R001-T070) y nivel 2 de R001-T070 |
| 5 | Teléfono de referencia elegido (R001-T001) | Usuario | Vídeo del carro de R001-T061, E11 y nivel 3 de R001-T070 |
| 6 | Visto bueno de los valores de partida, nombres y aspectos ([preguntas](#preguntas-abiertas-para-el-equipo)) | Usuario | Nada: el plan usa los valores de partida mientras tanto |

Riesgos del sprint:

- **El carro físico con varios jugadores y teletransportes** (D77). D40 lo probó con un jugador y un
  carro de prueba. Si en Studio con dos clientes o en el teléfono salta o vuela tras un
  teletransporte, el camino de reserva de D77 es un cuerpo anclado que el servidor mueve por la
  estela del jugador: es `Carts/Rig.luau` y su prueba.
- **Los grupos de colisión por jugador** (D78) no se han visto con Server Authority. Si el cliente
  predice mal el cambio de grupo al abrir un bioma, el camino de reserva es que el servidor devuelva
  con `Movement.teleport` a quien cruza una barrera cerrada.
- **Un perfil versión 4 sobre un staging que sirve la versión 2.** `ProfileRules` rechaza una
  versión más nueva y expulsa con el perfil intacto. Ninguna rama con R001-T059 se publica en
  staging antes del paso 1 del ensayo D79, y después no se publica ninguna anterior.
- **La simulación es optimista**: no cuenta barro, baches, bestias despiertas, embestidas ni la
  `Legendary`. Un viaje real a `Swamp` o `Canyon` es más lento que el del jugador simulado; las
  metas de D82 son de ritmo, no de sensación, y la sensación la mide el control del viaje.
- **Dieciséis tareas en tres días.** Si el tiempo no alcanza, sale primero R001-T067 (`legendary`),
  después R001-T066 (`canyon`) y después R001-T068 junto con R001-T051 (`progresion-tardia`, D28);
  luego los sonidos de R001-T069. Nunca las reglas del carro, `Swamp`, el guardado ni la jaula.
- **E11 con ocho jugadores en `Canyon`**: tres franjas, 24 rocas, barro, cuatro bestias salvajes y
  hasta ocho carros físicos. R001-T070 lo mide; si no llega a 30 fotogramas, lo primero que se
  mira es el número de piezas de las franjas y el bucle de `Hazards`.

## Conflictos

Lo que una ficha de `plan.md` dice y choca con la spec, con una decisión o con el código real. Las
fichas de `plan.md` y `tasks.json` ya están corregidas; la columna «Resolución» es lo que se hizo.

| # | Ficha | Conflicto | Resolución |
|---|---|---|---|
| C1 | R001-T059 | Lista solo acciones, claves, tipos, los dos `Main` y `App` | Como C3 y C4 del sprint 4: hace el perfil versión 4 entero, todos los `Config` nuevos salvo las especies y las entradas de `Swamp` y `Canyon`, su validación (`Config/ValidateWorld.luau`) y los esqueletos; y deja reales las piezas pequeñas que otras tareas necesitan antes de su dueño (`Biomes.isOpen/open`, `Rebirth.grant`, `World.isInOwnPlot`, `Beasts.setSlot`, `Hazards.bump`, `Movement.Teleported` y tres atajos de `DevTools`) |
| C2 | R001-T059 | «Tipo Trip.Cargo ampliado a varios huecos»: no existe un tipo `Trip.Cargo`; la carga ya es una lista (`cargo`, `trip`) | No cambia ningún tipo del viaje. La capacidad sale de `Carts.slotsOf` y el hueco de cada bestia, del atributo `CartSlot` de su modelo (`Beasts.setSlot`) |
| C3 | R001-T060 | Pone `Config.Carts` en la tarea de reglas; `bestCart(profile)`; `cageDamage(awakeBeasts, dt)` | `Config.Carts` lo escribe R001-T059 (como C4 del sprint 4). Los carros salen de los renacimientos (D74): `CartRules.cartFor(carts)`. La jaula es función del tiempo (D77): `cageRate`, `cageAt`, `cageSet`, `emptyAt`. «Calm sobre una bestia despierta la deja a 35» ya es `SleepRules.calm` (0 + 35): lo prueba R001-T062 con el carro |
| C4 | R001-T061 | Nombra `Services/Movement.luau` y `Movement.spec`; «el peso frena según CartRules.loadWeight» | El peso de la carga es de `Trip.loadOf` (R001-T062) y `Movement` no cambia. R001-T061 toca `Carts/Rig.luau`, `CartView`, `Carry`, `World/Characters` (grupo `Carts`) y `WorldLayout` (sitio del carro). `Config.CartLooks` lo escribe R001-T059 |
| C5 | R001-T062 | Nombra `Services/Carts.luau` y `Services/Trip.luau` | `Carts/init.luau` y `Trip/` (`init`, `Meters`, `Delivery`, `Calm` y `Cage`, nuevo). No toca `Trip/Capture.luau`, que es de R001-T065. Depende también de R001-T061 (el `Rig` real) y recoge aplazados de los sprints 2 y 3 |
| C6 | R001-T063 | Nombra `Services/World.luau`; el barro en la misma tarea | `World/init.luau`, `World/Map.luau`, `World/Strips.luau` (nuevo) y `World/Characters.luau`; `Beasts/Population.luau` puebla todos los biomas. El barro pasa a R001-T105, nueva, para que el bioma y su obstáculo se revisen por separado. `Config.World.MeadowLength` desaparece: la longitud va en cada bioma |
| C7 | R001-T064 | Capturas «en vertical y horizontal»; lista solo tres pantallas | Solo horizontal (D51). Toca además `SleepBar`, `CalmButton`, `WeightIndicator`, `TripControls`, `PanelButtons`, `Theme`, `Assets`, `CartControls` y recoge «Robustez del HUD del viaje» (sprint 2) y «Robustez de las pantallas de progreso» (sprint 4) |
| C8 | R001-T065 | Hace la migración 3 → 4 y nombra `tests/fixtures/profile-v3.json`; «el estado del carro aparcado o roto no se guarda» | El esquema versión 4 es de R001-T059 (como C3 del sprint 4) y los fixtures son Luau (`ProfileV3.luau`, `ProfileV4.luau`). D79: el carro roto **sí** se guarda (`cartBroken`); el aparcado no. R001-T065 valida los campos nuevos, prueba la vuelta del perfil, bloquea la captura en un bioma cerrado (`Trip/Capture.luau`) y escribe el ensayo D79 |
| C9 | R001-T066 | Nombra `Services/World.luau`; las embestidas sin dueño claro | `World/Strips.luau`; `WildBeasts` embiste con `Hazards.bump` (el `Bumped` sigue siendo de `Hazards`) y el cliente dibuja las bestias salvajes (`WildBeastView`). Depende también de R001-T105 (barro en `Canyon`) |
| C10 | R001-T067 | Pone las especies `Legendary` en `Config.Beasts`, que tocan a la vez R001-T066 (línea B) y esta (línea A) | Van en `Config/Legendary.luau`, que `BeastRegistry` lee junto a `Config.Beasts` desde R001-T059. El aviso es la clave `legendary` (no un aviso de red). `BeastFsm` gana `Sleeping → Vanished → Gone`. Depende también de R001-T062 por el orden de la línea |
| C11 | R001-T068 | «Carros cuarto y quinto» frente a R001-T051, que ya concede carros en los renacimientos 8 y 10 | `RebirthRules.cartsFor` ya cuenta cinco carros. Sin las filas 4 y 5, `CartRules.cartFor` usa la última fila que haya (el tercer carro): el juego funciona con tres carros. R001-T068 solo añade filas a `Config.Carts` y `Config.CartLooks` |
| C12 | R001-T069 | Nombra `Config/BeastLooks.luau` y `BeastView.luau` | `Config/BeastLook.luau` tiene 245 líneas: los aspectos de las especies se mudan a `Config/SpeciesLooks.luau`, nuevo, con los once nuevos (las tres `Legendary` incluidas). `BeastView` no cambia: ya dibuja desde `BeastLook.Species` |
| C13 | R001-T070 | Depende solo de R001-T068, R001-T066 y R001-T069 | Depende también de R001-T062 y R001-T067 (R001-T106 y R001-T107 le llegan por la línea C); comprueba el ensayo D79 |
| C17 | R001-T064, R001-T065 | Dependen solo de la tarea anterior de su línea | R001-T064 depende también de R001-T060 (`CartRules.cageAt`) y R001-T063 (`WorldLayout.gate`, `Swamp` en `Config`); la línea C empieza por R001-T106 mientras tanto |
| C14 | `plan.md`, «Valores de partida» | `CartWeightFactor` y `AwakeNeighborDrain` en `Config.Movement` | Van en `Config.Carts` (`WeightFactor`, `AwakeDrainFactor`): todo lo del carro en un sitio |
| C15 | — | Aplazados de los sprints 2 a 4 sin tarea | Tres tareas nuevas: R001-T105 (barro), R001-T106 (bordes de la caminadora, del renacimiento y del guardado agrupado) y R001-T107 (balance de biomas y carros). Ver [defectos](#defectos-del-sprint-4-dónde-cae-cada-uno) |
| C16 | R001-T064, R001-T065 | Las acciones y la red no tienen códigos de rechazo ni ritmo | Tabla de [red](#red-r001-t059) |

## Decisiones de este plan

Escritas en `decisions.md` con este archivo (R001-T058). Las tareas las cumplen.

| Decisión | Regla en una línea | La implementa |
|---|---|---|
| D77 · El carro: enganche físico, estados y jaula como función del tiempo | Ensamble del servidor con `RodConstraint` (D40) y grupo `Carts`; estados `parked`, `out` y `broken`; huecos con el carro fuera; peso × 0,5; despierta en el carro: jaula `{ value, at, rate }`, barras ×1,5; jaula llena en la zona propia; rotura; reparación a los 20 s de llegar o pagando | R001-T059, R001-T060, R001-T061, R001-T062, R001-T068 |
| D78 · Tres biomas en línea, barreras por jugador y precios | `BiomeOrder`, 400 studs cada uno; barrera = grupo de colisión por bioma abierto; `Swamp` 40.000, `Canyon` 750.000 y exige `Swamp`; capturar en un bioma cerrado se rechaza con `locked` | R001-T059, R001-T063, R001-T065, R001-T066 |
| D79 · Perfil versión 4 | `biomes` y `cartBroken`; migración 3 → 4; lo aparcado no se guarda; ensayo encadenado con D64 y D74 | R001-T059, R001-T062, R001-T065 |
| D80 · Obstáculos de `Swamp` y `Canyon` | Barro ×0,6 a cualquiera; rocas sólidas con tropiezo al entrar en su borde; bestias salvajes como función del tiempo que embisten a 6 studs a quien lleva carga, cada 5 s; paso máximo por fotograma | R001-T059, R001-T063, R001-T105, R001-T066 |
| D81 · Especies de `Swamp` y `Canyon`, y la `Legendary` | Ocho especies y tres `Legendary` de partida; una `Legendary` viva a la vez, cada 600 a 900 s en un bioma al azar, que desaparece si sigue dormida cuando toca la siguiente | R001-T063, R001-T066, R001-T067, R001-T069 |
| D82 · Ritmo con biomas y carros | Política de la simulación ampliada; metas de biomas y renacimientos; `Cage` y `Suspension` × 2,5; renacimiento 9 con 600.000 de `Speed`; las ventanas se miden con 30 s por viaje y el ritmo de 15 s queda como pregunta | R001-T107 |

## Preguntas abiertas para el equipo

Ninguna bloquea empezar; cada una tiene la opción que el plan toma mientras tanto.

1. **Precios de los biomas y especies nuevas** ([tablas](#valores-de-partida-del-sprint-5)): `Swamp`
   40.000 y `Canyon` 750.000, puestos para que la simulación los compre tras el 1.er y el 3.er
   renacimiento. ¿Sirven como punto de partida? Las especies de `Canyon` bajan su barra más despacio
   que la `Epic` de `Meadow` (de 1,6 a 2,2 por segundo) porque están a más de 1.000 studs: la regla
   «a más rareza, barra más rápida» se cumple dentro de cada bioma (`Validate`), no entre biomas.
2. **Ritmo de un jugador menos activo** (aplazado del sprint 4). Con 15 s de caminadora por viaje,
   el 1.er renacimiento cae justo en el borde (1.080 s) y el 2.º a los 2.864 s, fuera de su ventana
   (2.700). D82 mide las metas con el jugador de D73 (30 s) y anota 15 s y 60 s. ¿Debe cumplirlas
   también quien entrena 15 s? Si es que sí, lo que más acerca es bajar el `Speed` del 2.º
   renacimiento (9.000), que es lo que lo frena.
3. **El carro roto se guarda; el aparcado no** (D79). ¿Se prefiere que salir y volver deje el carro
   entero, como decía la ficha? Guardarlo evita que volver a entrar sea una reparación gratis.
4. **La jaula vuelve a su vida máxima en la zona de entrega propia** (D77), como las cargas de
   `Calm`; la spec no dice cuándo se repara. ¿O debería quedar dañada hasta pagar?
5. **El carro roto reaparece enganchado** si su dueño está en su parcela, y aparcado si no (D77).
6. **`Cage` y `Suspension` a 2,5 veces los precios de D65** (D82): cuestan entre 1.500 y 162.000;
   con la producción del 2.º renacimiento (unas 450 monedas por segundo) la línea entera de las dos
   es unos 16 min (423.500 monedas). ¿Más caras, o tal cual estaban?
7. **Renacimiento 9 a 600.000 de `Speed`** (D82): con 550.000 tardaba menos que el 8.º y rompía
   «cada uno tarda más que el anterior».
8. **Las bestias salvajes embisten por cercanía** (6 studs) y como mucho una vez cada 5 s a cada
   jugador; la spec dice «embisten a quien entra en él (el tramo) con carga». ¿Basta así?
9. **La `Legendary` que nadie captura desaparece al aparecer la siguiente** (D81), salvo que alguien
   la lleve o esté suelta. ¿Se prefiere que dure un tiempo fijo?
10. **Nombres** de las ocho especies, las tres `Legendary` y los cinco carros
    ([tablas](#valores-de-partida-del-sprint-5)), y **aspectos** (R001-T069 y `Config.CartLooks`):
    pendientes del visto bueno, como las demás decisiones de identidad visual.
11. **Cierre sin teléfono de referencia.** E11 es de este sprint; si sigue sin elegir, el nivel 3 y
    E11 quedan pendientes otra vez. ¿Se cierra así, como los sprints 2 a 4?
12. **Siguen abiertas** la pregunta 3 del sprint 3 (texto de sesión movida, D68), la 8 (banda de las
    mutaciones, D69) y las 1 a 8 del sprint 4.

**Pendiente de personas:** los tres desarrolladores leen este plan; con eso el alcance del sprint
queda fijado (criterio de R001-T058 que solo pueden cerrar ellos).

## Foco de revisión

Fallos que la spec implica y que ningún escenario ejerce. Cada uno tiene su prueba en la tarea
indicada.

1. **La jaula se acaba en el mismo instante en que el carro entra en la zona de entrega propia.**
   Si `emptyAt` ya pasó, el carro se rompe y la carga queda suelta; si llega con vida, entra lo
   dormido y la jaula vuelve al máximo. Prueba en R001-T062.
2. **Dos bestias despiertas y un solo `Calm`.** El `Calm` sube a 35 la primera (la más baja, la
   primera de las iguales); la jaula sigue perdiendo el daño de la otra y las demás barras siguen a
   ×1,5. Prueba en R001-T062.
3. **El jugador sale con el carro roto y vuelve.** Vuelve roto; los 20 s empiezan al aparecer en su
   parcela. Prueba en R001-T062 (servicio) y en R001-T065 (vuelta del perfil).
4. **Un perfil con `Canyon` abierto en un servidor sin `Canyon`** (recortado): carga, `BuyBiome`
   de `Canyon` responde `not_available` y nada más cambia. Prueba en R001-T065.
5. **Alguien termina de capturar la `Legendary` en el instante en que toca la siguiente.** La
   capturada sigue su camino (no desaparece) y la nueva aparece igual. Prueba en R001-T067.

## Valores de partida del sprint 5

«Spec» quiere decir que el número sale de la spec o de la guía; «partida» es un valor de partida del
constructor, que `docs/balance.md` recoge (R001-T107) y el balance puede cambiar. Todos viven en
`Config`. R001-T059 escribe todos menos las especies (R001-T063, R001-T066, R001-T067) y las entradas
de `Swamp` y `Canyon` en `Config.Biomes` (R001-T063, R001-T105, R001-T066).

### Carros (`Config.Carts`, D77)

| # | Renacimiento | `Slots` | `Cage` | `RepairPrice` | Nombre (`Config.CartLooks`) | Lo escribe |
|---|---|---|---|---|---|---|
| 1 | 2 | 2 | 100 | 7.500 | `Rickety Wagon` | R001-T059 |
| 2 | 4 | 3 | 150 | 60.000 | `Farm Cart` | R001-T059 |
| 3 | 6 | 4 | 200 | 180.000 | `Iron Hauler` | R001-T059 |
| 4 | 8 | 5 | 250 | 450.000 | `Neon Cruiser` | R001-T068 |
| 5 | 10 | 6 | 300 | 600.000 | `Beast Barge` | R001-T068 |

Renacimiento, huecos y jaula: spec. `RepairPrice`: partida, unos 15 s de lo que produce el jugador
simulado al recibir ese carro (450, 4.100, 11.900, 31.000 y unas 40.000 monedas por segundo en el
modelo de [ritmo](#ritmo-esperado-d82)), para que pagar ahorre los 20 s de espera sin regalarlos.

| Valor | Número | Origen |
|---|---|---|
| `WeightFactor` (lo que cuenta el peso de la carga del carro) | 0,5 | Spec |
| `AwakeDrainFactor` (ritmo de las demás barras con una despierta en el carro) | 1,5 | Spec |
| `RespawnSeconds` (el roto reaparece tras la llegada de su dueño) | 20 | Spec |
| `CheckSeconds` (bucle de `Carts`) | 0,2 | Partida, el `CHECK_SECONDS` de `Trip/init.luau` |
| `HitchLength` (studs del `RodConstraint`) | 4 | Prueba D40 |
| `CollisionGroup` | `"Carts"` | Partida |
| `Cage` por nivel de la mejora | +25 | Spec (`Config.Upgrades.Cage.Step`, ya escrito) |

### Aspecto de los carros (`Config.CartLooks`, D77)

Bloques con acentos de neón (D17), dibujados por cada cliente sobre el cuerpo físico. Partida,
pendiente del visto bueno (pregunta 10).

| # | `Body` (RGB) | `Accent` (RGB, `Neon`) | `Size` (x, y, z) | `Wheels` |
|---|---|---|---|---|
| 1 | 120, 86, 60 | 255, 200, 60 | 5, 1,2, 7 | 4 |
| 2 | 90, 110, 70 | 120, 255, 120 | 5,5, 1,2, 8 | 4 |
| 3 | 70, 75, 85 | 80, 200, 255 | 6, 1,4, 9 | 6 |
| 4 (R001-T068) | 40, 40, 60 | 255, 60, 220 | 6,5, 1,4, 10 | 6 |
| 5 (R001-T068) | 30, 30, 30 | 255, 160, 0 | 7, 1,6, 11 | 8 |

Comunes: `ShakeStuds = 0,15`, `ShakeSpeed = 30` (radianes por segundo) mientras el carro está
inquieto, `WheelSize = 1,6`. Cuerpo del servidor: `CustomPhysicalProperties(densidad, 0.08, 0.1, 1, 1)`,
con la densidad que deja cada carro en 21 de masa (nota de D77)
(prueba D40), `Transparency = 1`; enganche en la raíz a `(0, −1,2, 0,6)` y en el carro a
`(0, 0,2, −Size.Z / 2)`.

### Mundo y biomas (`Config.World`, `Config.Biomes`, `Config.BiomePrices`, D78)

| Bioma | `Length` | Va de `z` | `Color` del suelo | Precio | Obstáculos | Lo escribe |
|---|---|---|---|---|---|---|
| `Meadow` | 400 | −60 a −460 | 150, 160, 150 | gratis | baches (8 filas) | R001-T059 (`Length`, `Color`) |
| `Swamp` | 400 | −460 a −860 | 95, 120, 90 | 40.000 | baches (4 filas), barro (16 charcos) | R001-T063, R001-T105 |
| `Canyon` | 400 | −860 a −1.260 | 180, 140, 100 | 750.000 | baches (4 filas), barro (8), rocas (24), bestias salvajes (4) | R001-T066 |

- `Config.World.BiomeOrder = { "Meadow", "Swamp", "Canyon" }` (spec) y
  `Config.World.StepSlackStuds = 2` (partida, D80), que sustituye a `MaxStepStuds` desde
  R001-T063. El grupo de colisión del carro vive en `Config.Carts.CollisionGroup`.
- Bandas de especies de `Swamp` y `Canyon`: las de `Meadow` (0,2–0,4, 0,4–0,6, 0,6–0,8 y 0,8–0,97),
  con 5, 3, 2 y 1 bestias; `EdgeMargin = 8`, `RespawnShift = 20`. Partida, como `Meadow` (D54).
- Baches de `Swamp` y `Canyon`: `Rows = 4`, `From = 0,45`, `To = 0,55`, `Width = 10`, `Depth = 4`,
  `Gap = 6`. Partida: cada bioma conserva los obstáculos de los anteriores (spec).
- Precios: partida, puestos con el [modelo](#ritmo-esperado-d82) para que el jugador simulado no
  pueda comprar `Swamp` antes del 1.er renacimiento (pide 20.000 y se lleva el saldo entero) ni
  `Canyon` antes del 3.º (pide 500.000): cada precio supera el pago del renacimiento anterior.
- Barreras: una pared de neón translúcida (`Transparency = 0,5`) al borde cercano de cada bioma tras
  el primero, de lado a lado y `EdgeHeight` de alto; grupos `GateSwamp` y `GateCanyon`.

### Obstáculos (`Config.Biomes`, `Config.Trip`, D80)

| Valor | Número | Origen |
|---|---|---|
| `Trip.MudSlow` (velocidad que quita el barro) | 0,40 | Spec |
| `Swamp.Mud` (`Count`, `From`, `To`, `Width`, `Depth`) | 16, 0,05, 0,95, 30, 14 | Partida: un camino recto cruza de media algo más de un charco |
| `Canyon.Mud` | 8, 0,05, 0,95, 30, 14 | Partida |
| `Canyon.Rocks` (`Count`, `From`, `To`, `MinSize`, `MaxSize`, `Height`) | 24, 0,05, 0,95, 6, 12, 8 | Partida: ninguna roca cierra el paso (12 de 368 studs de ancho) |
| `Trip.RockMargin` (studs que se amplía cada roca para contar el choque) | 1,5 | Partida |
| `Trip.RockRepeatSeconds` (una misma roca no cuenta dos veces) | 1 | Partida |
| `Canyon.Wild` (`Count`, `From`, `To`, `Species`, `Length`, `Seconds`) | 4, 0,2, 0,9, `canyon_rare`, 80, 10 | Partida: tramo de 80 studs a lo ancho, ida y vuelta en 10 s (16 studs/s) |
| `Trip.RamReach` (studs a los que embiste) | 6 | Partida |
| `Trip.RamCooldownSeconds` (por jugador, D80) | 5 | Partida |
| Tropiezos `rock` y `ram` | −12, −20 | Spec (`Trip.Bumps`, ya escrito) |

### Las ocho especies nuevas y las tres `Legendary`

Valores de partida (D81). Dentro de cada bioma, cada rareza tiene más de los cuatro números que las
anteriores (`Validate`, D54); cada especie de `Swamp` vale y pesa más que la `Epic` de `Meadow`, y
cada una de `Canyon`, más que la `Epic` de `Swamp`. «Llega dormida desde» es el `Speed` desde el que
`MovementRules.indicator` marca `reach` desde el centro de su banda hasta la zona de entrega de la
parcela 4, sin carro (con carro el peso cuenta la mitad).

| id | Nombre | Rareza | `weight` | `sleepDrain` | `cageDamage` | `coinsPerSecond` | `tight` desde | `reach` desde | Lo escribe |
|---|---|---|---|---|---|---|---|---|---|
| `swamp_common` | Mudnapper | Common | 80 | 2,0 | 8 | 35 | 700 | 1.150 | R001-T063 |
| `swamp_uncommon` | Bogsnore | Uncommon | 110 | 2,3 | 11 | 60 | 1.500 | 2.400 | R001-T063 |
| `swamp_rare` | Mossy Mumbler | Rare | 150 | 2,6 | 15 | 100 | 2.800 | 4.750 | R001-T063 |
| `swamp_epic` | Gloomgator | Epic | 220 | 3,0 | 20 | 170 | 5.600 | 11.900 | R001-T063 |
| `canyon_common` | Pebble Puff | Common | 300 | 1,6 | 10 | 300 | 4.400 | 6.050 | R001-T066 |
| `canyon_uncommon` | Dusty Drowse | Uncommon | 400 | 1,8 | 14 | 450 | 7.050 | 10.500 | R001-T066 |
| `canyon_rare` | Cliffsnorer | Rare | 550 | 2,0 | 19 | 700 | 11.650 | 20.050 | R001-T066 |
| `canyon_epic` | Boulderdream | Epic | 800 | 2,2 | 25 | 1.100 | 20.750 | 47.200 | R001-T066 |
| `meadow_legendary` | Dawnmane | Legendary | 400 | 3,2 | 25 | 250 | 5.500 | 7.050 | R001-T067 |
| `swamp_legendary` | Mire Monarch | Legendary | 600 | 3,1 | 30 | 1.500 | 14.950 | 31.650 | R001-T067 |
| `canyon_legendary` | Snoozelord | Legendary | 1.500 | 2,3 | 40 | 6.000 | 41.450 | 110.450 | R001-T067 |

Las de las `Legendary` se miden desde el centro de su banda de aparición (0,85–0,97). Con los
requisitos de D73, el jugador llega a esos `Speed` en el ciclo del 2.º renacimiento (`Dawnmane`),
del 4.º (`Mire Monarch`) y del 6.º (`Snoozelord`): «su peso pide varios renacimientos» (spec).

### `Legendary` (`Config.Legendary`, D81)

| Valor | Número | Origen |
|---|---|---|
| `SpawnEverySeconds` | { 600, 900 } | Spec |
| `Band` (`From`, `To`) | 0,85, 0,97 | Partida: lo más valioso, lo más lejos (spec) |
| `Species` | las tres de la tabla | Partida (R001-T067; vacía hasta entonces) |
| `AnnounceSeconds` (lo que dura el cartel en pantalla) | 6 | Partida |

### Mejoras con carro y renacimiento 9 (D82, R001-T107)

| Mejora | Precios de D65 | Precios de partida del sprint 5 (× 2,5) |
|---|---|---|
| `Cage` | 800, 2.400, 7.200, 21.600, 64.800 | 2.000, 6.000, 18.000, 54.000, 162.000 |
| `Suspension` | 600, 1.800, 5.400, 16.200, 48.600 | 1.500, 4.500, 13.500, 40.500, 121.500 |

Renacimiento 9: `Speed` 550.000 → **600.000** (monedas igual, 140 M). Partida, D82.

### Ritmo esperado (D82)

Modelo del plan: el de plan-s4 (bucle de `BalanceSim` y `ProgressSim`, 30 s de caminadora por viaje,
parcela 4, sin mutaciones), con la política de D82: tras cobrar, renace si puede; si no, compra el
bioma siguiente si le llega; después la mejora más barata; con el corral lleno caza la especie que
más da si da más que la peor del corral y vende la peor (D66); con carro trae tantas como caben
mientras la primera llega dormida. Reproduce exactamente las cifras del modelo del sprint 4 cuando
se le quitan los biomas y los carros (918, 1.515, 1.952, 2.717, 7.089 y 17.585 s).

| Política | 1.º | 2.º | 3.º | 4.º | 5.º | 6.º | `Swamp` | `Canyon` |
|---|---|---|---|---|---|---|---|---|
| **30 s, parcela 4** | **918** | **2.506** | **4.830** | **7.786** | **11.073** | **14.982** | **1.242** | **5.497** |
| 30 s, parcela 1 (la 8, ±3 s) | 973 | 2.561 | 4.948 | 7.859 | 11.190 | 15.106 | 1.315 | 5.544 |
| 15 s, parcela 4 | 1.080 | 2.864 | 5.310 | 8.458 | 11.910 | 15.999 | 1.462 | 6.010 |
| 60 s, parcela 4 | 824 | 2.338 | 4.509 | 7.211 | 10.392 | 14.153 | 1.256 | 5.156 |
| 30 s, sin `Canyon` | 918 | 2.506 | 4.830 | 7.635 | 11.158 | 15.201 | 1.242 | — |
| Sprint 4 (solo `Meadow`) | 918 | 2.433 | 4.385 | 7.103 | 14.191 | 31.776 | — | — |

- **Lo que tarda cada renacimiento** (30 s, parcela 4): 918, 1.587, 2.324, 2.956, 3.287, 3.909,
  4.597, 5.193, 5.318 y 6.498 s; con el `Speed` de 550.000 en el 9.º tardaba 4.948 s, menos que el
  8.º. Sin `Canyon` el 7.º tarda menos que el 6.º: sin el tercer bioma la meta se mide solo del 1.º
  al 6.º.
- **`Swamp` llega tras el 1.º y antes del 2.º** (1.242 s), y la primera bestia de `Swamp` se
  entrega a los 1.330 s; **`Canyon`, tras el 3.º y antes del 4.º** (5.497 s), y la primera de
  `Canyon` a los 5.588 s. El primer viaje con dos bestias en el carro, a los 2.635 s.
- **La primera mejora no cambia** (124,4 s) ni el 1.er renacimiento (918 s). El 2.º se retrasa 73 s
  respecto al sprint 4 (pagar `Swamp`), dentro de su ventana; sigue frenado por el `Speed` (pregunta
  2).
- **Con 15 s por viaje el 2.º cae a los 2.864 s**, fuera de la ventana de 2.700: el hallazgo del
  sprint 4 sigue (D82, pregunta 2).

### Interfaz (`Theme.Cart`, R001-T064, R001-T065, R001-T067)

| Valor | Número | Origen |
|---|---|---|
| `CageBar` (barra de la jaula) | el tamaño de `Theme.Sizes.Bar`, debajo de la última fila de `SleepBar` con 6 px de hueco | Partida |
| `ButtonsBottom` (px del borde inferior a los botones del carro, a la izquierda) | 140 | Partida, la altura de `Train` |
| `HintDistance` (studs a la barrera desde los que se ve su precio) | 30 | Partida |

Textos (inglés de EE. UU.): `Cage {n}/{max}`, `Park cart`, `Take cart`, `Repair ({price})`,
`Back in {s}s`, `Your cart broke!`, `Awake!` en la fila de una bestia despierta; panel `Biomes` con
`Open`, `Unlock`, `{price} coins`, `Needs Swamp`, y los obstáculos `Potholes`, `Potholes and mud`,
`Potholes, mud, rocks and charging beasts`; barrera `Unlock {Biome} for {price} coins`; cartel
`A Legendary {name} appeared in {Biome}!`. Rechazos: `no_cart` «You don't have a cart yet.»,
`broken` «Your cart is broken.», `not_broken` «Your cart is fine.», `too_far` «Go to your plot
first.», `already_open` «Already open!», `needs_previous` «Unlock Swamp first.», `not_available`
«Coming soon!», `locked` «Unlock this biome first.»; `carrying` y `no_coins` ya tienen texto.

### Red (R001-T059)

| Acción | Argumentos | `rate` | `mutating` | Rechazos, en ese orden |
|---|---|---|---|---|
| `CartTakeOut` | ninguno | `{ 4, 2 }` | no | `no_cart`, `broken`, `carrying`, `too_far` (fuera de la parcela propia); fuera ya, `ok` |
| `CartPark` | ninguno | `{ 4, 2 }` | no | `no_cart`, `broken`, `carrying`, `too_far`; aparcado ya, `ok` |
| `CartRepair` | ninguno | `{ 4, 2 }` | sí | `no_cart`, `not_broken`, `too_far`, `no_coins` |
| `BuyBiome` | `name = Schema.enum({ "Swamp", "Canyon" })` | `{ 4, 2 }` | sí | `not_available` (no está en `Config.Biomes`), `already_open`, `needs_previous`, `no_coins` |

Todos responden `not_ready` sin perfil cargado (D48). Ritmos: partida. `CaptureStart` y
`CaptureFinish` ganan el rechazo `locked` (R001-T065).

### Claves de estado (R001-T059)

| Clave | Valor | La escribe |
|---|---|---|
| `cart` | `Cart.CartView`; borrada sin carro | `Carts` |
| `biomes` | lista de los biomas abiertos, `Meadow` incluido, en el orden de `BiomeOrder` | `Biomes` |
| `legendary` | `Biome.LegendaryView` (`species`, `biome`); borrada sin `Legendary` viva | `Legendary` |

Atributos nuevos: en el modelo de una bestia, `CartSlot` (número; solo cargada en un carro); en el
modelo `Cart`, `OwnerUserId`, `Index`, `Slots`, `Mode`, `Restless` y `Awake`; en cada parcela,
nada nuevo.

### Atajos de desarrollo (`Config.DevTools`, R001-T059)

| Aviso | Hace | Teclas | Origen |
|---|---|---|---|
| `Add a rebirth` | `Rebirth.grant`: un renacimiento más, sin pagar ni reiniciar nada (para tener carro) | `J`, `ButtonR3` (R001-T108) | Partida |
| `Open every biome` | `Biomes.open` de cada bioma de `Config.Biomes`, sin pagar | `K`, `ButtonL1` | Partida |
| `Spawn a Legendary` | `Legendary.spawnNow` | `L`, `DPadLeft` | Partida |

Fuera de `Config/Input` (E, Q, LeftShift, ButtonX, ButtonY, ButtonL2) y de los otros avisos (B, N, M,
DPadUp, DPadDown, DPadRight).

## Perfil versión 4 y su migración

| Campo | Versión 3 | Versión 4 | Valor nuevo |
|---|---|---|---|
| `version` | 3 | 4 | — |
| los de la versión 3 | sí | sí | — |
| `biomes` | — | lista de los biomas comprados: nombres de `Biome.Names` salvo el primero, sin repetir | `{}` |
| `cartBroken` | — | `true` si el carro quedó roto | `false` |

- **Migración 3 → 4** (`ProfileRules` `MIGRATIONS[3]`, R001-T059): pone cada campo nuevo solo si
  falta, así que repetirla no cambia nada. Lo aparcado no se guarda: al entrar, el carro sale
  enganchado (D79).
- **Fixtures:** `ProfileV1` a `ProfileV3` no se tocan; `ProfileV4.luau` (R001-T059) es el
  `ProfileV3` con `version = 4`, `biomes = { "Swamp" }` y `cartBroken = true`.
- **Validación** (R001-T065): `biomes` es una lista (sin huecos ni otras claves) de nombres de
  `Types/Biome.Names` salvo `Meadow`, sin repetir; `cartBroken` es un booleano (ya lo exige el tipo
  en `migrate`). Un nombre de `Biome.Names` que no está en `Config.Biomes` (un `Canyon` recortado)
  **vale**: el perfil carga y no abre nada (foco 4).
- **Ensayo** (R001-T065, `trials/D79-migracion-perfil-v4.md`, con la precondición 1): el paso 1 lee
  el perfil de partida de la cuenta de D41 (`Player_148009906`) y el camino sale de su `version`:
  - **A**, versión 2 (D64 hecho): 2 → 4 en una carga; **B**, versión 1 (D64 sin hacer): 1 → 4;
  - **C**, versión 3 (D74 hecho con una build del sprint 4): 3 → 4, lo esperado si se cumplió la
    precondición 2.

  En los caminos A y B, el paso 1 de D79 cuenta también como el de D74 (y, en el B, como el de D64)
  y se anota en los tres archivos. La persona entra, usa `Add 10,000 coins` hasta tener 40.000 en
  el saldo y compra `Swamp` en el panel, usa `Add a rebirth` dos veces (carro), saca y aparca el
  carro, y sale. Lectura: `version == 4`, lo de los ensayos anteriores intacto, `biomes ==
  { "Swamp" }`, `cartBroken == false` y `rebirths` dos más. Vuelve en otro servidor: `Swamp`
  abierto (E12) y el carro enganchado.
- **Vuelta atrás:** un servidor de una versión sin R001-T059 rechaza un perfil versión 4 y lo deja
  intacto. Desde que se publica la versión 4 no se publica en staging ninguna build sin R001-T059.

## Defectos del sprint 4: dónde cae cada uno

| Defecto (clase · origen) | Cae en | Motivo |
|---|---|---|
| bloqueante · T053 · ensayos D64 y D74 sin hacer | Precondiciones 1 y 2; R001-T065 encadena D79 detrás | Lo hace una persona |
| bloqueante · T048, T054, T055 · caminadora, bebida, panel y carrera sin ver con pantalla | Precondición 3; nivel 1 con pantalla de R001-T070 | Pide pantalla desbloqueada |
| bloqueante · T057 · niveles 2 a 4, MicroProfiler, publicar con el lugar abierto | Precondiciones 3 a 5; protocolo de R001-T070 | Personas |
| aplazado · T056 · margen del ritmo de renacimiento (15 s por viaje; el 2.º lo frena el `Speed`) | **D82**, **R001-T107** (prueba de las parcelas 1, 4 y 8) y pregunta 2 | El sprint cambia el ritmo con los biomas; la decisión de qué jugador mide la meta es del equipo |
| aplazado · T050 · `Upgrades.restore` solo conoce seis nombres | Sprint 7 (R001-T093) | Este sprint no añade mejoras: con seis nombres no hay caso |
| aplazado · T050 · pruebas de `Trip` sin `ctx.Rebirth`, publicación a sesiones listas, `Calm` de un ayudante al renacer | **R001-T106** | Pruebas sueltas en un archivo nuevo |
| aplazado · T048, T052 · montar muerto, ciclo que lanza deja montado, `WalkSpeed` 0 al reaparecer, `stand()` sin guarda de cierre | **R001-T106** | Toca `Treadmill` y `Movement`; abre la línea C mientras R001-T064 espera, y va antes de R001-T105, que también toca `Movement` |
| aplazado · T104 · `savePending` sin `pcall` por guardado; `lastSaves` con una entrada de más | **R001-T106** | Toca `Persistence` |
| aplazado · T104 · D68 y D47 sin la nota de la caminadora | **R001-T106** | Una nota en `decisions.md` |
| aplazado · T104 · `Validate` no exige `SaveGapSeconds > 0` | Sprint 7 (R001-T093) | `Validate.luau` está a 297 líneas y el valor es una constante (6) |
| aplazado · T055 · bloqueo de doble pulsación sin prueba tras un rechazo; `setPulse` copiado en tres pantallas; confirmación que sobrevive a cerrar y abrir | **R001-T064** | Monta dos pantallas más con pulso: el pulso pasa a `UI/Motion/Pulse.luau` antes de copiarse otra vez |
| aplazado · T054 · cinta quieta 0,25 s, piezas colocadas una a una en el mundo, corral reescrito dos veces al renacer | Sprint 7 (R001-T095) | Pulido visual y de rendimiento menor; el sprint no toca `TreadmillShow` |
| aplazado · T053 · ¿se conserva la guarda de `Treadmill.ready` ante una bebida no finita? | **R001-T106** | Se conserva (defensa barata si la validación cambia) y se anota el porqué |
| aplazado · varios · menores `Final: minor (deferred)` de T046, T047, T049, T051, T053 y T056 | La tarea de este sprint que toque su archivo los lee y los cierra si caben; los demás siguen | — |

Aplazados de sprints anteriores que el sprint 4 dejó para este:

| Defecto (clase · origen) | Cae en | Motivo |
|---|---|---|
| aplazado · sprint 3, T038 · `Pen.settle` tras el cobro | **R001-T062** | `Upgrades.buy` calcula el ritmo del corral (`Pen.rateOf`, que es lo que puede lanzar) antes del cobro, como `Rebirth`; toca `Upgrades` por el carro |
| aplazado · sprint 3, T038 · ayudante que sale a mitad del `Calm` | **R001-T062** | Prueba en `Trip/CalmCancel.spec`; el `Calm` crece con la jaula |
| aplazado · sprint 3, T101 · `Hazards` cuenta un empujón ≤ 25 studs | **R001-T063** (D80: paso máximo por fotograma) | `Hazards` crece con los biomas |
| aplazado · sprint 2 · «Robustez del HUD del viaje» y el NaN de `SleepRules.lowest` | **R001-T064** | El HUD del viaje cambia con el carro |
| aplazado · sprint 2 · «Pruebas de la costura del Humanoid» | **R001-T063** | `Hazards` es quien escucha los saltos; su prueba de corte al reaparecer y al cerrar |
| aplazado · sprint 2 · «Pruebas de entrega múltiple» | **R001-T062** | El carro trae varias |
| aplazado · sprint 2 · «Bordes de bestias sueltas y muerte»: `Calm.start` con un muerto | **R001-T062** | Toca `Trip/Calm` |
| aplazado · sprint 2 · «Bordes de bestias sueltas y muerte»: muestreo del aviso por `Sprint` cada 0,2 s y respaldo si reaparece sin `Died` | Sprint 7 (R001-T093) | `Beasts/Loose` no cambia en este sprint y nadie lo ha visto fallar |
| aplazado · sprint 2 · «Limpieza de `Config/Input` y de la llegada de `GameActions`» | Sigue fuera | Este sprint no añade acciones de entrada |
| aplazado · sprint 1 · los que el plan del sprint 3 situó en el sprint 7 | Sprint 7 | Sin cambio |

## Líneas y dependencias

| Línea | Tareas, en orden |
|---|---|
| A | R001-T058, R001-T059, R001-T060, R001-T062, R001-T067 (`legendary`), R001-T068 (`progresion-tardia`) |
| B | R001-T061, R001-T063, R001-T105, R001-T066 (`canyon`) |
| C | R001-T106, R001-T064, R001-T065, R001-T107, R001-T069, R001-T070 |

| Tarea | Depende de | Cambio frente a `plan.md` |
|---|---|---|
| R001-T059 | R001-T058 | — |
| R001-T060 | R001-T059 | — |
| R001-T061 | R001-T059 | — |
| R001-T062 | R001-T060, R001-T061 | + R001-T061 (C5) |
| R001-T063 | R001-T061 | — |
| R001-T106 (nueva) | R001-T059 | Nueva |
| R001-T105 (nueva) | R001-T063, R001-T106 | Nueva (C6); tras R001-T106 por `Movement/init.luau` |
| R001-T066 | R001-T105, R001-T063 | + R001-T105 (C9) |
| R001-T064 | R001-T106, R001-T060, R001-T063 | + R001-T060 (`CartRules.cageAt`), + R001-T063 (`WorldLayout.gate`, `Swamp` en `Config`) |
| R001-T065 | R001-T064 | — (llega a R001-T063 por R001-T064) |
| R001-T107 (nueva) | R001-T065, R001-T066, R001-T060 | Nueva. Si `canyon` sale, deja de depender de R001-T066 y mide sin `Canyon` |
| R001-T067 | R001-T065, R001-T063, R001-T062 | + R001-T062 (C10) |
| R001-T068 | R001-T062, R001-T061 | — |
| R001-T069 | R001-T107, R001-T064, R001-T063 | + R001-T107 (orden de la línea) |
| R001-T070 | R001-T069, R001-T062, R001-T066, R001-T067, R001-T068 | + R001-T062, + R001-T067 (C13) |

R001-T059 entrega en tres commits; las líneas esperan a la entrega que necesitan: R001-T060 a la 1;
R001-T061, R001-T062, R001-T063 y R001-T106 a la 2. La línea C empieza por R001-T106 porque
R001-T064 espera a `CartRules` (R001-T060) y a la franja de `Swamp` (R001-T063).

**Un bioma ausente se prueba con tablas.** `Config` está congelado y no se puede quitar `Canyon` en
una prueba de servicio. Recortar `Canyon` es no hacer R001-T066: el estado de dos biomas es el que
prueban R001-T063, R001-T105 y R001-T106 con el juego entero. Las reglas que dependen de qué biomas
hay toman la tabla como parámetro opcional (`WorldLayout`, `BiomeRules`), y sus pruebas pasan una
sin `Canyon`; los servicios y pantallas recorren `WorldLayout.biomes()` y no nombran un bioma salvo
`Meadow`, y la revisión de cada tarea lo comprueba.

Archivos que dos líneas podrían tocar, y quién los toca:

- `src/shared/Types/*.luau`, `Infra/Net/Actions.luau`, `Infra/StateKeys.luau`, los dos `Main`,
  `UI/App.luau`, los dos arneses, `Config/World.luau` (salvo lo de R001-T063), `Config/Carts.luau`,
  `Config/CartLooks.luau`, `Config/BiomePrices.luau`, `Config/Legendary.luau`,
  `Config/ValidateWorld.luau`, `Config/Validate.luau`, `Config/DevTools.luau`, `DevTools.luau`,
  `Rebirth.luau`, `Rules/BeastRegistry.luau`, `Rules/ProfileRules.luau` (salvo la validación de
  R001-T065), `Carry/init.luau` (salvo R001-T061) y `tests/balance/BalanceSim.luau` (salvo
  R001-T107): R001-T059 primero.
- `Config/Carts.luau` y `Config/CartLooks.luau`: R001-T059 y después R001-T068 (línea A, que espera
  a R001-T061).
- `Config/Biomes.luau`, `Config/Beasts.luau`, `Rules/WorldLayout.luau`,
  `Rules/SpawnRules.luau`, `Hazards.luau`, `World/`, `Beasts/Population.luau`, `Movement/init.luau`:
  solo la línea B (R001-T061, R001-T063, R001-T105, R001-T066, en ese orden), después de
  R001-T059; `Movement/init.luau` también R001-T106 (línea C), antes de R001-T105.
- `Trip/init.luau`, `Trip/Meters.luau`, `Trip/Delivery.luau`, `Trip/Calm.luau`, `Trip/Cage.luau`,
  `Upgrades.luau`, `Carts/init.luau`: solo R001-T062. `Trip/Capture.luau`: solo R001-T065.
  `Carts/Rig.luau`: R001-T059 (esqueleto) y R001-T061.
- `Carry/init.luau`, `Carry/Follow.luau`, `CartView.luau`: solo R001-T061 (tras R001-T059). `WildBeastView.luau`:
  solo R001-T066. `UI/Hud/Announcement.luau`: solo R001-T067.
- `SleepBar`, `CalmButton`, `TripControls`, `WeightIndicator`, `PanelButtons`, `TreadmillPrompt`,
  `Theme`, `CartControls`, `CartHud`, `BarrierHint`, `BiomesPanel`, `UI/Motion/Pulse.luau`: solo
  R001-T064.
  `BiomeControls`, `CaptureButton`: solo R001-T065. `Audio`, `Config/SpeciesLooks.luau`,
  `Config/BeastLook.luau`: solo R001-T069.
- `Rules/SleepRules.luau`: solo R001-T064 (`lowest`). `Rules/MovementRules.luau`: solo R001-T105.
  `Rules/BeastFsm.luau`: solo R001-T067.
- `Persistence/`, `Treadmill/`: solo R001-T106. `BeastRegistry.spec`: R001-T059, R001-T063 y
  R001-T067, en ese orden. `Assets`: R001-T064 y después R001-T069. `Config/Upgrades.luau`, `Config/Rebirth.luau`,
  `Config/BiomePrices.luau` (tras R001-T059) y `tests/balance/`: solo R001-T107.
- `docs/balance.md`: solo R001-T107. `decisions.md`: cada tarea añade su `Dnn` al final; R001-T106
  anota D47 y D68.

---

### R001-T058 · Plan detallado del sprint 5

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T057 · **Recorte:** no
- **Conducta:** este documento.
- **Verificación:** autorrevisión de writing-plans hecha (al final de este archivo)

**Archivos:**
- Crear: `specs/001-lanzamiento/plan-s5.md`
- Modificar: `specs/001-lanzamiento/decisions.md` (D77 a D82), `specs/001-lanzamiento/plan.md`
  (líneas, fichas del sprint 5), `specs/001-lanzamiento/tasks.json` y
  `specs/001-lanzamiento/tasks.md` (R001-T105 a R001-T107 y fichas corregidas)

- [x] **Paso 1:** leer el sprint 4 (código de `main` en `fe982d8`, decisiones, evidencia, balance),
  modelar el ritmo con biomas y carros, y escribir este plan.
- [x] **Paso 2:** registrar R001-T105 a R001-T107 en `tasks.json` y `tasks.md` (en `plan.md`, en la
  tabla de líneas; sus fichas viven aquí, como R001-T104), corregir fichas y dependencias, y
  escribir D77 a D82.
- [x] **Paso 3:** autorrevisión de writing-plans.
- [x] **Paso 4: commit** `docs(001): plan del sprint 5 (R001-T058)` (el hook corre la puerta
  rápida).
- [x] **Paso 5:** revisión con contexto limpio y commit de sus correcciones
  (`docs(001): hallazgos de la revisión del plan del sprint 5 (R001-T058)`).
- [x] **Paso 6:** subir el plan a Linear (hito `001·S5`, R001-T105 a R001-T107 nuevas, bloqueos
  nuevos) como pide `AGENTS.md`, y anotar aquí los identificadores de las issues nuevas. Hecho el
  2026-12-13: DESA-301 a DESA-313 actualizadas (título, descripción y bloqueos) y creadas R001-T105
  = DESA-349, R001-T106 = DESA-348 y R001-T107 = DESA-350, en Backlog y sin asignar; DESA-301 en
  In Progress hasta el paso 7. Leídas de vuelta las relaciones de DESA-305, DESA-313 y DESA-349.
- [ ] **Paso 7:** los tres desarrolladores leen este plan; con eso el alcance del sprint queda
  fijado. **Pendiente: solo pueden hacerlo ellos.**

---

### R001-T059 · Contratos del sprint 5: acciones, claves de estado, tipos y módulos

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T058 · **Recorte:** no
- **Conducta:** declara todo lo que las tareas del sprint comparten, para que cada una toque solo
  sus archivos; hace el esquema del perfil versión 4 entero (C8) y escribe los `Config` nuevos con
  su validación (C1). Lo que crece de un servicio existe como relleno que cumple su tipo; las
  piezas pequeñas que otras tareas necesitan antes de su dueño son reales (C1).
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores en la consola, salvo
  los cuatro avisos esperados de acciones sin manejador
- **Entregas:** tres commits, cada uno con la puerta completa y su revisión con contexto limpio
  antes del siguiente: (1) tipos, `Config`, validación, acciones, claves y perfil versión 4;
  (2) esqueletos y piezas reales del servidor, atajos de `DevTools`, `Main` del servidor y su
  arnés; (3) esqueletos de cliente, `App.screens`, `Main` del cliente y su arnés.

**Archivos:**
- Crear: `src/shared/Types/Cart.luau`, `src/shared/Types/Biome.luau`,
  `src/shared/Config/Carts.luau`, `src/shared/Config/CartLooks.luau`,
  `src/shared/Config/BiomePrices.luau`, `src/shared/Config/Legendary.luau`,
  `src/shared/Config/ValidateWorld.luau`, `src/server/Services/Carts/init.luau`,
  `src/server/Services/Carts/Rig.luau`, `src/server/Services/Biomes.luau`,
  `src/server/Services/WildBeasts.luau`, `src/server/Services/Legendary.luau`,
  `src/client/Controllers/CartControls.luau`, `src/client/Controllers/BiomeControls.luau`,
  `src/client/Controllers/CartView.luau`, `src/client/Controllers/WildBeastView.luau`,
  `src/client/UI/Hud/CartHud.luau`, `src/client/UI/Hud/BarrierHint.luau`,
  `src/client/UI/Hud/Announcement.luau`, `src/client/UI/Panels/BiomesPanel.luau`,
  `tests/fixtures/ProfileV4.luau`, `tests/shared/Config/ValidateWorld.spec.luau`,
  `tests/shared/Rules/ProfileRulesMigrate.spec.luau`, `tests/server/HarnessModules.luau`, `tests/server/Services/WorldContracts.spec.luau`,
  `tests/server/Services/DevToolsWorld.spec.luau`, `tests/client/Controllers/WorldContracts.spec.luau`
- Modificar: `src/shared/Types/Context.luau`, `src/shared/Types/ClientContext.luau`,
  `src/shared/Types/Economy.luau`, `src/shared/Types/Profile.luau`, `src/shared/Types/Beast.luau`,
  `src/shared/Config/World.luau`, `src/shared/Config/Biomes.luau`, `src/shared/Config/Trip.luau`,
  `src/shared/Config/DevTools.luau`, `src/shared/Config/Validate.luau`,
  `src/shared/Rules/BeastRegistry.luau`, `src/shared/Rules/ProfileRules.luau`,
  `src/shared/Infra/Net/Actions.luau`, `src/shared/Infra/StateKeys.luau`,
  `src/server/Services/Rebirth.luau`, `src/server/Services/World/init.luau`,
  `src/server/Services/Beasts/init.luau`, `src/server/Services/Beasts/Models.luau`,
  `src/server/Services/Hazards.luau`, `src/server/Services/Movement/init.luau`,
  `src/server/Services/DevTools.luau`, `src/server/Main.server.luau`,
  `src/client/Controllers/Carry/init.luau`, `src/client/Main.client.luau`,
  `src/client/UI/App.luau`, `tests/server/ServerHarness.luau`, `tests/client/ClientHarness.luau`,
  `tests/balance/BalanceSim.luau`, `tests/shared/Infra/Net.spec.luau`,
  `tests/shared/Rules/ProfileRules.spec.luau`, `tests/shared/Rules/BeastRegistry.spec.luau`,
  `tests/client/UI/AppScreens.spec.luau`, y las pruebas que dan por hecho el perfil versión 3
  (`grep -rn "version = 3\|profileV3" tests`): el `PROFILE` de `NetRouter.spec`,
  `NetRouterChecks.spec`, `PlayerSession.spec`, `PlayerStateSync.spec`,
  `PlayerStateSyncResend.spec` y `PlayerStateSyncSend.spec`, `PersistenceMigration.spec` (versión
  3 en las líneas 56 a 75), `PersistenceProfile.spec` (líneas 102 y 165) y `ProgressContracts.spec`
  (línea 40)

**Interfaces:**
- Produce `Types/Biome.luau`:
  ```luau
  export type BiomeName = "Meadow" | "Swamp" | "Canyon"
  -- A Legendary alive somewhere: state key `legendary` (decision D81).
  export type LegendaryView = { read species: string, read biome: string }
  -- What a client's biomes and Legendary controller reads and asks for; ClientContext wraps it.
  export type BiomeControlsApi = {
      read owned: () -> { string }, read isOpen: (biome: string) -> boolean,
      read legendary: () -> LegendaryView?, read buy: (biome: string) -> (),
      read Changed: Signal<>, read LegendaryChanged: Signal<LegendaryView?>, read Refused: Signal<string>,
  }
  export type BiomesApi = {
      -- Meadow always; another one when the profile bought it. False without a loaded profile.
      read isOpen: (session: Session, biome: string) -> boolean,
      -- The open biomes, Meadow first, in the order of Config.World.BiomeOrder.
      read ownedOf: (session: Session) -> { string },
      -- Opens `biome` without charging (BuyBiome after Wallet, DevTools): adds it to the profile,
      -- publishes, fires BiomeOpened and asks for saveSoon. False, and no change, when it is open
      -- already, is not in Config.Biomes or the session is not ready.
      read open: (session: Session, biome: string) -> boolean,
      read BiomeOpened: Signal<Session, string>,
  }
  export type LegendaryApi = {
      read current: () -> string?,     -- the id of the Legendary alive, or nil
      read spawnNow: () -> string?,    -- spawns the next one now; nil when it cannot
  }
  -- Every biome a profile may name, in the order a player reaches them (spec).
  local Names: { BiomeName } = { "Meadow", "Swamp", "Canyon" }
  ```
  (`Session` y `Signal` llegan de `Types/Session` y `Types/Packages`.)
- Produce `Types/Cart.luau`:
  ```luau
  export type CartMode = "parked" | "out" | "broken"
  -- The cage of a cart as a function of time, like a sleep bar: `at` is server time (D77).
  export type CageState = { read value: number, read at: number, read rate: number }
  -- The player's cart as the server tells their client: state key `cart`.
  export type CartView = {
      read index: number, read slots: number, read mode: CartMode,
      read cage: CageState, read cageMax: number,
      -- When a broken cart comes back, in server time; nil until its owner reaches their plot.
      read repairAt: number?,
  }
  export type CartsApi = {
      read viewOf: (session: Session) -> CartView?,     -- nil without a cart
      -- The slots of the cart while it is out; Config.Trip.ArmSlots otherwise.
      read slotsOf: (session: Session) -> number,
      read isOut: (session: Session) -> boolean,
      -- What the awake beasts in the cart take from the cage each second, from now on.
      read setCageDamage: (session: Session, perSecond: number) -> (),
      -- Shows on the cart's model whether anything in it is restless and whether anything is awake.
      read setRestless: (session: Session, restless: boolean, awake: boolean) -> (),
      -- Brings a broken cart back now; false when it is not broken (CartRepair, Instant Repair).
      read repair: (session: Session) -> boolean,
      read CartBroke: Signal<Session>,
      read CartChanged: Signal<Session>,
  }
  export type CartControlsApi = {
      read view: () -> CartView?, read cageAt: (now: number) -> number?,
      read takeOut: () -> (), read park: () -> (), read repair: () -> (),
      read Changed: Signal<CartView?>, read Refused: Signal<string>,
  }
  ```
- Produce en `Types/Context.luau` (paso 1 primero: las funciones de `Wallet`, `Upgrades` y `Pen`
  pasan a `Types/Economy.luau` como `WalletApi`, `UpgradesApi` y `PenApi`, y el contexto escribe
  `WalletService = ServerModule & EconomyTypes.WalletApi`, etc.):
  - `CartsService = ServerModule & CartTypes.CartsApi`,
    `BiomesService = ServerModule & BiomeTypes.BiomesApi`, `WildBeastsService = ServerModule`,
    `LegendaryService = ServerModule & BiomeTypes.LegendaryApi`.
  - `HazardsService` + `read inMud: (session: Session) -> boolean` (relleno: `false`; lo llena
    R001-T105) y `read bump: (session: Session, kind: TripTypes.Hazard) -> ()` (real: dispara
    `Bumped` si la sesión lleva carga, como un tropiezo que ve el propio `Hazards`).
  - `MovementService` + `read Teleported: Signal<Session>` (real: `Movement.teleport` la dispara
    tras mover al personaje).
  - `BeastsService` + `read setSlot: (beastId: string, slot: number?) -> ()` (real: escribe el
    atributo `CartSlot` en el modelo; `Beasts.apply` lo borra al salir de `Carried`, como el
    portador).
  - `WorldService` + `read isInOwnPlot: (session: Session, position: Vector3) -> boolean` (real:
    dentro del rectángulo `PlotWidth × PlotDepth` de su parcela, como `isInDeliveryZone`).
  - `RebirthService` + `read grant: (session: Session) -> ()` (real, solo para `DevTools`: suma un
    renacimiento hasta el último, publica `rebirths` y `carts`, dispara `Rebirthed` y pide
    `saveSoon`; no cobra ni reinicia el `Speed`, las mejoras ni el corral; como todo `Rebirthed`,
    `Trip` recarga el `Calm`).
  - `DevToolsService` + `read addRebirth: (player: Player) -> Result.Result<number>`,
    `read openBiomes: (player: Player) -> Result.Result<number>` (cuántos abiertos) y
    `read spawnLegendary: (player: Player) -> Result.Result<string>` (falla con `none` mientras
    `Legendary.spawnNow` devuelve `nil`).
  - `ServerContext.Biomes`, `.Carts`, `.WildBeasts` y `.Legendary`, después de `Rebirth`.
- Produce en `Types/ClientContext.luau` (paso 1: cada controlador pasa a `ClientModule & { … }`
  sin sus tres campos de ciclo de vida):
  - `CartControlsController = ClientModule & CartTypes.CartControlsApi` (rellenos: `nil`, `nil` y
    nada; señales reales; lo llena R001-T064).
  - `BiomeControlsController = ClientModule & BiomeTypes.BiomeControlsApi` (rellenos: `{ "Meadow" }`,
    `biome == "Meadow"`, `nil` y nada; señales reales; lo llena R001-T065).
  - `CartViewController = ClientModule` (R001-T061), `WildBeastViewController = ClientModule`
    (R001-T066).
  - `PanelName = "Pen" | "Upgrades" | "FullPen" | "Rebirth" | "Biomes"`.
  - `ClientContext.CartControls` y `.BiomeControls` (después de `ProgressControls`), `.CartView` y
    `.WildBeastView` (después de `TreadmillView`).
- Produce en `Types/Economy.luau`: `CoinReason` + `"biome" | "repair"`. En `Types/Profile.luau`:
  `biomes: { string }` y `cartBroken: boolean`, con su línea de comentario. En `Types/Beast.luau`:
  `Event` + `"Vanished"` (la transición la añade R001-T067).
- Produce los `Config` de las [tablas](#valores-de-partida-del-sprint-5):
  ```luau
  -- Config/Carts.luau
  export type CartRow = { read Rebirth: number, read Slots: number, read Cage: number, read RepairPrice: number }
  export type CartsConfig = {
      read Carts: { CartRow }, -- Carts[n] is the n-th cart a player gets
      read WeightFactor: number, read AwakeDrainFactor: number, read RespawnSeconds: number,
      read CheckSeconds: number, read HitchLength: number, read CollisionGroup: string,
  }
  -- Config/CartLooks.luau
  export type CartLook = { read Name: string, read Body: Color3, read Accent: Color3, read Size: Vector3, read Wheels: number }
  export type CartLooksConfig = {
      read Looks: { CartLook }, read ShakeStuds: number, read ShakeSpeed: number, read WheelSize: number,
  }
  -- Config/BiomePrices.luau: the coins that open each biome after the first (decision D78).
  local BiomePrices: { [string]: number } = { Swamp = 40000, Canyon = 750000 }
  -- Config/Legendary.luau
  export type LegendaryConfig = {
      read SpawnEverySeconds: { number }, read From: number, read To: number,
      read AnnounceSeconds: number, read Species: { Beast.Species },
  }
  ```
  `Config.World` gana `read BiomeOrder: { string }` (`{ "Meadow", "Swamp", "Canyon" }`) y
  `read StepSlackStuds: number` (2); `MaxStepStuds` y `MeadowLength` siguen hasta R001-T063.
  `Config.Biomes`: `BiomeConfig` gana `read Length: number`, `read Color: Color3` y los opcionales
  `read Mud: MudConfig?`, `read Rocks: RockConfig?`, `read Wild: WildConfig?`, con estos tipos
  exportados:
  ```luau
  export type MudConfig = { read Count: number, read From: number, read To: number, read Width: number, read Depth: number }
  export type RockConfig = { read Count: number, read From: number, read To: number, read MinSize: number, read MaxSize: number, read Height: number }
  export type WildConfig = { read Count: number, read From: number, read To: number, read Species: string, read Length: number, read Seconds: number }
  ```
  y `Meadow` gana `Length = 400` y `Color = Color3.fromRGB(150, 160, 150)`. `Config.Trip` gana
  `MudSlow`, `RockMargin`, `RockRepeatSeconds`, `RamReach` y `RamCooldownSeconds`.
  `Config.DevTools` gana los tres avisos de la [tabla](#atajos-de-desarrollo-configdevtools-r001-t059)
  (`RebirthPromptText`, `RebirthPromptKey`, `RebirthPromptGamepadKey`, y lo mismo con `Biomes` y
  `Legendary`).
- Produce `Config/ValidateWorld.luau` (devuelven la lista de problemas, como `ValidateProgress`):
  ```luau
  ValidateWorld.biomes(order: { string }, biomes: { [string]: Biomes.BiomeConfig }, prices: { [string]: number }): { string }
  ValidateWorld.carts(config: Carts.CartsConfig, looks: CartLooks.CartLooksConfig, rebirth: Rebirth.RebirthConfig): { string }
  ValidateWorld.legendary(config: Legendary.LegendaryConfig): { string }
  ValidateWorld.hazards(trip: Trip.TripConfig): { string }
  ValidateWorld.allSpecies(): { Beast.Species } -- Config.Beasts, then Config.Legendary.Species
  ValidateWorld.all(): { string }
  ```
  `biomes`: `order` son nombres de `Biome.Names` sin repetir y empieza por `Meadow`; cada clave de
  `biomes` está en `order` y `Meadow` está; `Length`, `EdgeMargin` y `RespawnShift` > 0; cada banda
  con `0 ≤ from < to ≤ 1`, de una especie de `Config.Beasts` de ese bioma; `Mud`, `Rocks` y `Wild`,
  si están, con `Count` entero ≥ 1, `0 ≤ From < To ≤ 1`, tamaños > 0, `MinSize ≤ MaxSize` y una
  `Wild.Species` que existe; cada bioma de `biomes` salvo el primero tiene precio entero > 0 y los
  precios crecen en el orden de `order`. `carts`: al menos una fila; `Rebirth` crecientes y cada
  uno es un paso de `Config.Rebirth` con `Cart = true`; no más filas que esos pasos; `Slots` entero
  ≥ 2 y creciente; `Cage` y `RepairPrice` enteros > 0 y crecientes; `#looks.Looks >= #Carts`;
  `WeightFactor` en (0, 1]; `AwakeDrainFactor` ≥ 1; los demás números > 0. `legendary`:
  `SpawnEverySeconds = { a, b }` con `0 < a ≤ b`; `0 ≤ From < To ≤ 1`; cada especie de rareza
  `Legendary`, de un bioma de `Biome.Names`, una como mucho por bioma. `hazards`: `MudSlow` en (0, 1),
  los demás > 0 (`RockMargin` ≥ 0). `Validate.all` cambia `Validate.species(Beasts)` por
  `Validate.species(ValidateWorld.allSpecies())`, suma `ValidateWorld.all()`, y su constante
  `BIOMES` pasa a ser `Biome.Names`; `Validate.luau` no pasa de 300 líneas (se va el `require` de
  `Beasts`).
- Produce en `BeastRegistry`: el índice y `inBiome` recorren `Config.Beasts` y después
  `Config.Legendary.Species`. En `tests/balance/BalanceSim.luau`, `chooseTarget` salta las especies
  de rareza `Legendary` (una línea): no tienen banda.
- Produce en `ProfileRules`: `CURRENT_VERSION = 4`, la plantilla versión 4 y
  `MIGRATIONS[3] = toVersion4` (pone `biomes = {}` y `cartBroken = false` solo si faltan).
- Produce en `Actions` las cuatro de la [tabla de red](#red-r001-t059) y en `StateKeys` las tres
  [claves](#claves-de-estado-r001-t059). En `Carry/init.luau`, `TOLD` gana `locked = true`.
- Produce los esqueletos (cada uno con `name`, `init` y `start`, y los rellenos de su tipo):
  - `Carts/init.luau`: `viewOf → nil`, `slotsOf → Config.Trip.ArmSlots`, `isOut → false`, los
    demás nada o `false`; señales reales. `Carts/Rig.luau`: las [funciones de R001-T061](#r001-t061--carro-en-el-mundo-enganche-movimiento-y-tres-aspectos)
    que no hacen nada y un `build` que devuelve un `Model` vacío con la etiqueta `Cart`.
  - `Biomes.luau` real en lo de `BiomesApi` (lee y escribe `profile.biomes`, publica `biomes` al
    estar lista la sesión); `BuyBiome` lo registra R001-T065.
  - `WildBeasts.luau` vacío; `Legendary.luau` con `current → nil` y `spawnNow → nil`.
  - En el cliente, los cuatro controladores y las cuatro pantallas; cada pantalla con
    `build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle`, como `WelcomeBack`,
    que crea un `Frame` vacío e invisible con su nombre.
- Produce el orden de arranque. Servidor: `PlayerSession`, `PlayerInput`, `NetRouter`,
  `PlayerStateSync`, `Persistence`, `Wallet`, `Upgrades`, `Movement`, `World`, `Hazards`, `Beasts`,
  `Pen`, `Trip`, `Treadmill`, `Rebirth`, `Biomes`, `Carts`, `WildBeasts`, `Legendary`, `DevTools`
  (20). Cliente: `NetClient`, `ClientState`, `Input`, `BeastView`, `Carry`, `TripControls`,
  `EconomyControls`, `ProgressControls`, `CartControls`, `BiomeControls`, `PanelControls`,
  `PenView`, `TreadmillView`, `CartView`, `WildBeastView`, `Effects`, `Audio`, `App` (18).
  `ServerHarness` lee su `BOOT_ORDER` y su catálogo de `tests/server/HarnessModules.luau`, nuevo,
  que los cuatro servicios amplían (así `ServerHarness.luau` baja de 298 líneas); `ClientHarness`,
  los cuatro controladores nuevos.
- Produce en `App.screens`, capa `hud`, después de `EnergyDrinkButton`: `CartHud`, `BarrierHint` y
  `Announcement`; capa `panel`, después de `RebirthPanel` y antes de `Toasts`: `BiomesPanel`.

- [ ] **Paso 1: compactar los dos contextos:** en `Types/Context.luau`, las funciones de
  `Wallet`, `Upgrades` y `Pen` pasan a `Types/Economy.luau` (`WalletApi`, `UpgradesApi`, `PenApi`);
  en `Types/ClientContext.luau`, cada controlador pasa a `ClientModule & { … }`. Correr
  `lune run tools/check`. Expected: `check: 6 steps passed`, sin cambios de conducta, y los dos
  archivos por debajo de 260 líneas.
- [ ] **Paso 2: pruebas que fallan.**
  - `Net.spec`: `it("declares CartTakeOut, CartPark, CartRepair and BuyBiome with their rate")`: las
    tres del carro aceptan `{}` y rechazan `{ index = 1 }`; `BuyBiome` acepta `{ name = "Swamp" }` y
    rechaza `{ name = "Meadow" }` y `{}`; `CartTakeOut` y `CartPark` con `mutating == false`,
    `CartRepair` y `BuyBiome` con `mutating == true`, todas con `rate` `{ 4, 2 }`.
  - `ProfileRules.spec` (295 líneas: solo cambia la de la plantilla, `it("template is version 4 with
    no biome bought and the cart whole")`, que sustituye a la de la versión 3) y
    `ProfileRulesMigrate.spec`, nuevo, con las de la migración: `it("migrates a version 3 profile to version 4 and keeps everything it had")`
    (con `ProfileV3()`: `version == 4`, `speed == 1234.5`, `rebirths == 1`, `drinkUntil ==
    1765501500`, las mismas bestias, `biomes` vacío, `cartBroken == false`);
    `it("migrates a version 1 profile straight to version 4")`;
    `it("keeps a version 4 field that a version 3 profile already had")` (`ProfileV3()` con
    `biomes = { "Swamp" }`); `it("returns a version 4 profile as it was saved, in the same table")`
    con `ProfileV4()`. Las pruebas con migraciones propias pasan su perfil a `version = 3` y su paso
    a `[3]`, esperando `version = 4`.
  - Las pruebas que dan por hecho la versión 3 (lista de archivos): los `PROFILE` pasan a
    `version = 4` con `biomes = {}` y `cartBroken = false`; las que esperan `version` 3 tras migrar
    esperan 4; las que siembran `profileV3()` y comparan con lo guardado comparan con
    `ProfileRules.migrate(profileV3())`.
  - `ValidateWorld.spec`: `it("passes the game's own biomes, carts, Legendary and hazards")`;
    `it("refuses a biome order that does not start with Meadow or repeats one")`;
    `it("refuses prices that do not grow along the order")` (`Canyon = 30000`);
    `it("refuses a cart row on a rebirth without a cart")` (fila con `Rebirth = 3`);
    `it("refuses more cart rows than cart looks")`;
    `it("refuses slots or cage that do not grow")`;
    `it("refuses a Legendary that is not of rarity Legendary or two in one biome")`;
    `it("refuses a mud slow outside (0, 1)")`.
  - `BeastRegistry.spec`: `it("knows the Legendary species after the species of Config.Beasts")`
    (con una lista de `Config.Legendary` de prueba no se puede: la prueba comprueba que
    `BeastRegistry.inBiome("Meadow")` tiene tantas entradas como `Config.Beasts` y
    `Config.Legendary.Species` de `Meadow` juntas). La prueba que hoy espera exactamente las cuatro
    de `Meadow` filtra la rareza `Legendary`, para no romperse en R001-T067.
  - `WorldContracts.spec` (servidor):
    `it("opens Meadow to everyone and Swamp only to whoever has it in the profile")`;
    `it("opens nothing that is not in Config.Biomes")` (`Biomes.open(session, "Swamp")` da `false`
    mientras `Swamp` no está en `Config`: la clave `biomes` sigue `{ "Meadow" }`, sin `BiomeOpened`
    ni guardado; abrirlo de verdad lo prueba R001-T063);
    `it("grants a rebirth that charges and resets nothing but the Calm charges")` (con 500 monedas y `speed = 100`:
    `rebirths` 1, monedas y `Speed` iguales, `carts` 0; otro: `rebirths` 2 y `carts` 1);
    `it("knows whether a position is inside the own plot")` (parcela 1: centro en `(−161, 3, 25)`
    sí; `(−115, 3, 25)` no);
    `it("writes the cart slot of a carried beast and clears it when it leaves the arms")`;
    `it("fires Bumped for a bump only while the player carries")`;
    `it("fires Teleported after a teleport")`;
    `it("boots twenty modules with the four new ones as fillers")` (`Carts.slotsOf == 1`,
    `Carts.viewOf == nil`, `Legendary.current() == nil`).
  - `DevToolsWorld.spec`: `it("adds a rebirth, opens every biome and asks for a Legendary")`
    (`addRebirth` da `ok(1)`; `openBiomes` da `ok(0)` mientras solo hay `Meadow`; `spawnLegendary`
    falla con `none`); `it("builds three more prompts with keys clear of the game's")`.
  - `WorldContracts.spec` (cliente): `it("boots the four new controllers as fillers")`.
  - `AppScreens.spec`: `it("registers the cart HUD after the progress HUD and the biomes panel before the toasts")`:
    los nombres de `App.screens` contienen en este orden `EnergyDrinkButton`, `CartHud`,
    `BarrierHint`, `Announcement`, `RebirthPanel`, `BiomesPanel` y `Toasts`.
- [ ] **Paso 3: correr** `jest-roblox --backend studio-cli --testPathPattern "Net.spec|ProfileRules.spec|ValidateWorld|BeastRegistry|WorldContracts|DevToolsWorld|AppScreens"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 4: implementar** tipos, `Config`, validación, acciones, claves, plantilla y migración,
  `ProfileV4`, los esqueletos y las piezas reales, los atajos, los dos `Main`, `App.screens` y los
  dos arneses.
- [ ] **Paso 5: correr** `lune run tools/check`. Expected: `check: 6 steps passed`;
  `Types/Context.luau`, `Types/ClientContext.luau`, `Validate.luau` y `ServerHarness.luau` por
  debajo de 300 líneas. Los pasos 2 a 5 se hacen una vez por entrega, con las pruebas y los
  archivos de esa entrega.
- [ ] **Paso 6:** Play en Studio con un cliente. Expected: `server started with 20 modules`,
  `client started with 18 modules` y, como únicos avisos, uno de `NetRouter` por cada una de
  `CartTakeOut`, `CartPark`, `CartRepair` y `BuyBiome`.
- [ ] **Paso 7: commits**, uno por entrega, cada uno revisado antes del siguiente:
  `feat(001): tipos, configuración y perfil versión 4 del sprint 5 (R001-T059)`,
  `feat(001): esqueletos de carros, biomas y Legendary (R001-T059)` y
  `feat(001): esqueletos de cliente y pantallas del carro y los biomas (R001-T059)`.
  Ninguna de estas ramas se publica en staging antes del paso 1 del ensayo D79.

---

### R001-T060 · CartRules: huecos, jaula, peso a la mitad y bestia despierta

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T059 · **Recorte:** no
- **Conducta:** las reglas del carro como funciones puras (D77, C3).
- **Escenarios:** E15 (las reglas)
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Crear: `src/shared/Rules/CartRules.luau`, `tests/shared/Rules/CartRules.spec.luau`

**Interfaces:**
- Consume `Config.Carts`, `Types/Cart`, `UpgradeRules.effect`, `BeastRegistry.get`.
- Produce, todas puras:
  ```luau
  CartRules.cartFor(carts: number): Carts.CartRow?  -- Carts[min(carts, #Carts)]; nil for 0
  CartRules.indexFor(carts: number): number         -- 0 without a cart
  CartRules.cageMax(row: Carts.CartRow, cageLevel: number): number -- row.Cage + Cage effect
  CartRules.loadWeight(weight: number): number      -- weight × WeightFactor
  CartRules.drainFactor(awake: number): number      -- 1, or AwakeDrainFactor while awake ≥ 1
  CartRules.cageRate(awakeSpecies: { string }): number -- the sum of their cageDamage
  CartRules.cageStart(value: number, now: number, rate: number): Cart.CageState
  CartRules.cageAt(state: Cart.CageState, now: number): number  -- never below 0
  CartRules.cageSet(state: Cart.CageState, now: number, rate: number): Cart.CageState
  CartRules.emptyAt(state: Cart.CageState): number  -- math.huge while rate is 0
  CartRules.repairAt(arrivedAt: number): number     -- arrivedAt + RespawnSeconds
  ```
  Lanzan: `cartFor`/`indexFor` con un número que no es entero ≥ 0; `cageMax` con un nivel que
  `UpgradeRules` no admite; `loadWeight` con un peso que no es finito ≥ 0; `cageRate` con una
  especie que no existe; `cageStart`/`cageSet` con un ritmo negativo o no finito. Los estados son
  tablas congeladas, como en `SleepRules`; `cageSet` con el mismo ritmo devuelve el mismo estado.

- [ ] **Paso 1: pruebas que fallan.**
  - `it("uses the most advanced cart the player has, the last row past the table")`:
    `cartFor(0) == nil`, `cartFor(1).Slots == 2`, `cartFor(3).Cage == 200`, `cartFor(5).Slots ==
    cartFor(#Config.Carts.Carts).Slots`; `indexFor(9) == #Config.Carts.Carts`.
  - `it("adds 25 cage per Cage level")`: `cageMax(cartFor(1), 0) == 100`,
    `cageMax(cartFor(1), 5) == 225`.
  - `it("counts half the weight of a load in the cart")`: `loadWeight(70) == 35`.
  - `it("drains the other bars 50 % faster while any beast is awake")`: `drainFactor(0) == 1`,
    `drainFactor(1) == 1.5`, `drainFactor(2) == 1.5`.
  - `it("hurts the cage by the cageDamage of every awake beast")`:
    `cageRate({ "meadow_common", "meadow_epic" }) == 23`, `cageRate({}) == 0`.
  - `it("loses cage health as a function of time and never goes below 0")`:
    `cageAt(cageStart(100, 10, 5), 20) == 50`, `cageAt(cageStart(100, 10, 5), 40) == 0`,
    `cageAt(cageStart(100, 10, 5), 5) == 100`.
  - `it("rewrites the cage at the moment its rate changes")`:
    `cageAt(cageSet(cageStart(100, 0, 10), 4, 0), 100) == 60`; `emptyAt(cageStart(100, 0, 20)) ==
    5`; `emptyAt(cageStart(100, 0, 0)) == math.huge`.
  - `it("brings a broken cart back 20 s after its owner arrives")`: `repairAt(1000) == 1020`.
  - `it("refuses numbers a caller should never pass")` (`cartFor(-1)`, `cartFor(1.5)`,
    `loadWeight(0/0)`, `cageStart(100, 0, -1)` lanzan).
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "CartRules"`.
  Expected: FAIL, el módulo no existe.
- [ ] **Paso 3: implementar** `CartRules`.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`, con la prueba
  por módulo de `Rules` cumplida.
- [ ] **Paso 5: commit** `feat(001): CartRules (R001-T060)`.

---

### R001-T061 · Carro en el mundo: enganche, movimiento y tres aspectos

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T059 · **Recorte:** no
- **Conducta:** el carro físico del servidor, enganchado como el de la prueba D40, y su dibujo en
  cada cliente, con las bestias en sus huecos (D77, C4).
- **Escenarios:** E15 (lo que se ve), E11 (lo que pesa)
- **Verificación:** `lune run tools/check` completo; vídeo en el teléfono de referencia
  (precondición 5) o, sin él, en el Galaxy A06 simulado con 4G, andando, girando y con `Sprint`

**Archivos:**
- Modificar: `src/server/Services/Carts/Rig.luau`, `src/server/Services/World/Characters.luau`,
  `src/shared/Rules/WorldLayout.luau`, `src/client/Controllers/CartView.luau`,
  `src/client/Controllers/Carry/init.luau`, `src/client/Controllers/Carry/Follow.luau`,
  `tests/shared/Rules/WorldLayout.spec.luau`, `tests/client/Controllers/Carry/Follow.spec.luau`
- Crear: `tests/server/Services/Carts/Rig.spec.luau`, `tests/client/Controllers/CartView.spec.luau`,
  `tests/client/Controllers/CarryCart.spec.luau`

**Interfaces:**
- `Carts/Rig.luau` (lo usa R001-T062; ningún otro módulo):
  ```luau
  export type Rig = { read model: Model, read body: BasePart, hitchedTo: Model? }
  Rig.build(index: number, ownerUserId: number, parent: Instance): Rig
  Rig.hitch(rig: Rig, character: Model)        -- behind the root, unanchored, rod of HitchLength
  Rig.park(rig: Rig, at: CFrame)               -- rod off, anchored at `at`
  Rig.placeBehind(rig: Rig, character: Model)  -- after a teleport or a new character
  Rig.setFlags(rig: Rig, mode: Cart.CartMode, restless: boolean, awake: boolean)
  Rig.destroy(rig: Rig)
  ```
  `build`: un `Model` `Cart` con la etiqueta `Cart` y los atributos `OwnerUserId`, `Index`, `Slots`
  (`Config.Carts.Carts[index].Slots`) y `Mode`; un único `Body` de `Size` de
  `Config.CartLooks.Looks[index]`, invisible, con las propiedades físicas de la
  [tabla](#aspecto-de-los-carros-configcartlooks-d77); un `Attachment` `Hitch` y uno `Slot{k}` por
  hueco, repartidos a lo largo del cuerpo; todo en el grupo `Config.Carts.CollisionGroup`. Sin
  `SetNetworkOwner` (D40). `hitch`: crea en la raíz un `Attachment` `CartHitch` y un
  `RodConstraint` de `HitchLength`, coloca el cuerpo a `root.CFrame * CFrame.new(0, -1.6, 0.6 +
  HitchLength + Size.Z / 2)` (los dos enganches quedan a `HitchLength`, como en la prueba D40) y lo
  desancla. `park` ancla en `at` y quita la vara. `destroy` quita
  también el `CartHitch` del personaje.
- `World/Characters.luau`: `registerGroup` registra además `Config.Carts.CollisionGroup`, que no
  choca consigo ni con `Characters` (R001-T063 lo extiende a los grupos de personaje y barreras
  nuevos).
- `WorldLayout.plot(i)` gana `cart: Point` y `cartSize: Point`: el sitio del carro aparcado, a la
  altura de la caminadora y a su izquierda (`x − PlotWidth × 0,3`, `z = PlotDepth × 0,3`), de
  `PlotWidth × 0,2` por `PlotDepth × 0,25` (8 × 12,5, donde cabe el carro 5, de 7 × 11); no toca
  ninguna otra zona.
- `CartView` (cliente, D50): sigue los modelos con la etiqueta `Cart`; para cada uno construye bajo
  `deps.worldRoot` el dibujo de `Config.CartLooks.Looks[Index]` (cuerpo, barandillas de neón con
  `Accent`, `Wheels` ruedas de `WheelSize`) y en `deps.frame` lo coloca sobre `Body.CFrame`; con
  `Restless` le suma un temblor de `ShakeStuds` a `ShakeSpeed`; con `Awake` el acento late en el
  tono `danger` de `Palette`; las ruedas giran según lo que avanza el cuerpo. Solo el dibujo
  tiembla: el `Body` no se toca. Quita el dibujo al irse el modelo.
- `Carry/Follow`: una bestia cargada con atributo `CartSlot = k` cuyo portador tiene un modelo
  `Cart` (mismo `OwnerUserId`) se dibuja en `Body.CFrame * Slot{k}.CFrame`, sin retorcerse
  (el temblor es del carro); sin `CartSlot`, en brazos como hoy.
- `Carry.freeSlots()`: los huecos de la clave `cart` si su `mode` es `out`, y `ArmSlots` si no,
  menos lo que se lleva. `Carry/init.luau` no pasa de 300 líneas (291 hoy): la lectura de `cart`
  va en `Carry/Follow.luau` o se compacta.

- [ ] **Paso 1: pruebas que fallan.**
  - `Rig.spec`: `it("builds one invisible body that is the only part with mass")`;
    `it("gives the cart one slot attachment per slot of its row")` (índice 2: tres `Slot`);
    `it("hitches the cart behind the character with a rod of 4 studs")` (personaje del arnés en
    `(0, 3, 0)` mirando a −z: cuerpo en `z ≈ 8,1`, `RodConstraint.Length == 4`, `Anchored ==
    false`); `it("puts every part in the Carts group, which collides with no character nor other cart")`
    (`PhysicsService:CollisionGroupsAreCollidable("Carts", "Characters") == false`, y con `"Carts"`
    también `false`); `it("parks the cart anchored without its rod")`;
    `it("places the cart behind the character after a teleport")`;
    `it("destroys the cart and the hitch on the character")`.
  - `WorldLayout.spec`: `it("puts the cart spot beside the treadmill, inside the plot and clear of the other zones")`.
  - `CartView.spec`: `it("draws a cart with the look of its index and follows its body")`;
    `it("shakes the drawing while the cart is restless and leaves the body alone")`;
    `it("takes the drawing down when the cart goes")`.
  - `Follow.spec`: `it("draws a beast in its carrier's cart slot")`.
  - `CarryCart.spec`: `it("counts the free slots of the cart while it is out and the arms otherwise")`
    (clave `cart` con `slots = 2`, `mode = "out"` y una bestia cargada: 1; `mode = "parked"`: 0).
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "Rig|WorldLayout|CartView|Follow|CarryCart"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar** `Rig`, el grupo, el sitio del carro, `CartView`, `Follow` y
  `freeSlots`.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5:** Play en Studio con un cliente y 4G simulado (pantalla, precondición 3):
  `execute_luau` con `Rig.build(1, userId, workspace)` y `Rig.hitch` al personaje; andar, girar,
  `Sprint` y saltar 60 s. Expected: el carro sigue sin saltos (el marcador de saltos de
  `spikes/authority/Client.client.luau` en 0) y no choca con un segundo cliente. Vídeo en el
  teléfono de referencia si existe (precondición 5). Anotar qué se vio.
- [ ] **Paso 6: commit** `feat(001): carro en el mundo, enganchado y dibujado (R001-T061)`.

---

### R001-T062 · Servicio de carros: sacar, aparcar, cargar, jaula, rotura y reparación

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T060, R001-T061 · **Recorte:** no
- **Conducta:** el carro en el servidor, de la salida del corral a la rotura, y la carga que va en
  él (D77, D79, C5). Recoge del sprint 3 «`Pen.settle` tras el cobro» y «ayudante que sale a mitad
  del `Calm`», y del sprint 2 «Pruebas de entrega múltiple» y el `Calm.start` de un muerto.
- **Escenarios:** E15
- **Verificación:** `lune run tools/check` completo; recorrido en Play (agente): dos bestias en el
  carro, una despierta, la jaula baja, `Calm`, entrega

**Archivos:**
- Modificar: `src/server/Services/Carts/init.luau`, `src/server/Services/Trip/init.luau`,
  `src/server/Services/Trip/Meters.luau`, `src/server/Services/Trip/Delivery.luau`,
  `src/server/Services/Trip/Calm.luau`, `src/server/Services/Upgrades.luau`,
  `tests/server/Services/Trip/CalmCancel.spec.luau`, `tests/server/Services/Upgrades.spec.luau`
- Crear: `src/server/Services/Trip/Cage.luau` (y `Trip/MeterViews.luau` solo si `Meters.luau`
  pasa de 300 líneas), `tests/server/Services/Carts/CartSteps.luau`,
  `tests/server/Services/Carts/Carts.spec.luau`, `tests/server/Services/Carts/CartRepair.spec.luau`,
  `tests/server/Services/Trip/CartCargo.spec.luau`

**Interfaces:**
- Llena `CartsService` (R001-T059). Estado por sesión: la fila y el índice del carro
  (`CartRules.cartFor(ctx.Rebirth.cartsOf(session))`), el modo, la jaula (`CageState`), el máximo
  (`cageMax` con `Upgrades.levelOf(session, "Cage")`), `repairAt` y el `Rig` (solo con
  `deps.worldRoot`, bajo una carpeta `Carts`). Publica `cart` en cada cambio y dispara
  `CartChanged`.
  - **Sesión lista:** sin carro, nada; con `profile.cartBroken`, `broken` y, como el jugador aparece
    en su parcela, `repairAt = CartRules.repairAt(ahora)`; si no, `out`, enganchado al personaje
    (o al que llegue con `CharacterAdded`), jaula llena.
  - **Bucle** cada `CheckSeconds` por `deps.clock`, con `debug.profilebegin("Carts")`, una sesión
    que lanza se cuenta (`Log.count("Carts", "check_failed")`) y no para a las demás: `out` con
    `emptyAt ≤ ahora` → **rotura**; `out` en la zona de entrega propia → jaula llena (con el ritmo que
    tenga); `broken` sin `repairAt` y dentro de la parcela propia → `repairAt`; `broken` con
    `repairAt ≤ ahora` → `repair`. Los instantes de la jaula, en `serverTime` (D53).
  - **Rotura:** `broken`, jaula a 0 sin ritmo, `profile.cartBroken = true`, `Rig.destroy`, publica,
    `repairAt` si ya está en su parcela, dispara `CartBroke`, `saveSoon`. La rotura es la única
    salida de una jaula a 0 y vive en una función local `breakCart(session)`: el `Second Chance`
    del sprint 6 (spec, «Escape», la jaula vuelve a 50) se engancha ahí sin tocar `Trip`.
  - **`repair(session)`:** solo `broken`; jaula llena, `cartBroken = false`, `out` enganchado si su
    dueño está en su parcela y `parked` en `WorldLayout.plot(i).cart` si no; publica, `saveSoon`.
  - **Acciones:** `CartTakeOut`, `CartPark` y `CartRepair` con los rechazos de la
    [tabla](#red-r001-t059), en ese orden, tras `not_ready`. `carrying` = `#ctx.Trip.cargoOf > 0`;
    `too_far` = fuera de `World.isInOwnPlot`. `CartRepair` cobra `RepairPrice` con
    `Wallet.change(session, −precio, "repair")` (`no_coins` si no llega) y llama a `repair`.
  - **Escucha:** `Rebirth.Rebirthed` (otro carro: rehace el `Rig` si no está roto, jaula llena),
    `Upgrades.UpgradeBought` de `Cage` (máximo nuevo; si la jaula no pierde, llena),
    `Movement.Teleported` y `Movement.PutBack` (`Rig.placeBehind` si está fuera), `CharacterAdded`
    (engancha el nuevo), `SessionClosing` (`Rig.destroy`).
  - `setCageDamage(session, perSecond)`: `cageSet` en `ahora`, publica. `setRestless`:
    `Rig.setFlags`. `slotsOf`: `Slots` con el carro `out`, `Config.Trip.ArmSlots` si no.
- `Trip/Cage.luau` (nuevo, como `Calm` o `Delivery`):
  ```luau
  Cage.init(context: ServerContext)
  Cage.check(session: Session, awakeIds: { string }) -- each check of Trip, with the cart out
  Cage.reslot(session: Session)                      -- CartSlot 1..n in cargo order, or none
  Cage.forget(session: Session)
  ```
  `check` guarda el conjunto de despiertas; si cambia, `Meters.setFactor(session,
  CartRules.drainFactor(n))`, `ctx.Carts.setCageDamage(session, CartRules.cageRate(especies))` y
  `ctx.Carts.setRestless(session, algo inquieto o despierto, n > 0)`.
- `Trip`: `freeSlots` usa `ctx.Carts.slotsOf` (opcional, contexto 2); en el bucle, las despiertas
  de `Meters.update` van a `Cage.check` si el carro está fuera y escapan como hoy si no; `loadOf`
  devuelve `CartRules.loadWeight(peso)` con el carro fuera; un tropiezo con el carro fuera resta
  `Upgrades.effect(session, "Suspension")` (`HazardRules.loss(kind, sprinting, reducción)`); al
  cargar y al quitar una bestia, `Cage.reslot`; en `Carts.CartBroke`, toda la carga queda suelta
  (`letGo` con `awake = Meters.isAwake`) y el viaje termina `lost`; en `CartChanged`, `Cage.reslot`.
  `Trip/init.luau` no pasa de 300 líneas (273 hoy): lo nuevo va en `Trip/Cage.luau`.
- `Meters` gana `Meters.setFactor(session: Session, factor: number)` (las barras dormidas o
  inquietas bajan a `baseRate × factor`, con las causas que las detienen como hoy) y
  `Meters.isAwake(session: Session, beastId: string): boolean`; `update` escribe una vez el humor
  `Awake` en el modelo. Si `Meters.luau` pasa de 300 líneas, `views`, `load` y `belowMax` van a
  `Trip/MeterViews.luau` en el mismo commit, sin cambiar conducta.
- `Delivery`: una bestia despierta (`Meters.isAwake`) no entra; las demás sí.
- `Calm.start` rechaza con `not_available` a un jugador muerto (`Deaths.isDead`).
- `Upgrades`: `HAS_CART` pasa a `ctx.Rebirth.cartsOf(session) > 0` (sin `ctx.Rebirth`, `false`);
  `buy` llama a `ctx.Pen.rateOf(session)` antes de `Wallet.change`, como `Rebirth`, para que lo que
  puede lanzar lance antes del primer cambio.

- [ ] **Paso 1: pruebas que fallan.** `CartSteps` siembra un perfil con `rebirths = 2` (un carro)
  con `PenSteps.seeded`, pone bestias dormidas al lado con `Beasts.spawn` y las captura con
  `CaptureStart`/`CaptureFinish`.
  - `Carts.spec`:
    `it("takes the cart out when the session gets ready and gives it its two slots (E15)")`
    (`cart.mode == "out"`, `slots == 2`, `cageMax == 100`, `Trip` admite dos bestias y rechaza la
    tercera con `no_room`);
    `it("parks and takes the cart out only on the own plot and with nothing loaded")` (fuera:
    `too_far`; con carga: `carrying`; aparcado, los brazos llevan 1);
    `it("refuses a player without a cart")` (`no_cart`);
    `it("counts half the weight of what the cart carries")` (`Trip.loadOf(session).weight == 35`
    con una `meadow_epic`);
    `it("loses cage health while a beast is awake and drains the others 50 % faster (E15)")`
    (dos `meadow_common`, la primera a 0: la jaula pierde 5 por segundo; la otra barra baja a
    `1.8 × 1.5`);
    `it("a Calm on the awake beast leaves it asleep at 35 and stops the cage (E15)")`;
    `it("a Calm with two awake beasts raises one and the cage keeps losing for the other")` (foco 2);
    `it("breaks the cart and drops everything loose when the cage runs out")` (la despierta,
    `Awake`; la otra, dormida; `cart.mode == "broken"`; `profile.cartBroken == true`; viaje `lost`);
    `it("breaks a cart whose cage ran out before it reached the zone and fills one that arrives in time")`
    (foco 1);
    `it("fills the cage in the own delivery zone")`;
    `it("lets nobody else's action change a cage")` (un segundo jugador con `CalmStart` sobre él y
    capturas al lado: la jaula solo cambia por lo que lleva el dueño);
    `it("a trip the server cancels leaves the cart whole")` (spec, «Viaje cancelado»:
    `Trip.cancel` con dos bestias en el carro: la carga desaparece, `cart.mode == "out"` y la
    jaula llena).
  - `CartRepair.spec`:
    `it("brings a broken cart back 20 s after its owner reaches the plot")`;
    `it("repairs at once for its price, only on the plot")` (`Wallet` con motivo `repair`, 7.500;
    fuera, `too_far`; sin monedas, `no_coins`; entero, `not_broken`);
    `it("comes back broken to a player who left with it broken")` (foco 3: sale, vuelve tras
    `run(h, 60)`: `broken`, `repairAt == ahora + 20`);
    `it("rebuilds the cart of the new row after a rebirth")` (`Rebirth.grant` dos veces más:
    `index == 2`, `slots == 3`);
    `it("raises the cage maximum when Cage is bought")`.
  - `CartCargo.spec` (entrega múltiple, sprint 2):
    `it("delivers both sleeping beasts of the cart at once")`;
    `it("keeps an awake beast in the cart until it is calmed")`;
    `it("takes 10 % less per Suspension level only with the cart out")` (bache con `Suspension` 2:
    6,4 con el carro fuera, 8 aparcado);
    `it("writes the cart slot of each beast and moves them up when one leaves")`.
  - `CalmCancel.spec`: `it("a helper who leaves halfway through a Calm spends nothing and the bar falls again")`
    (sprint 3); `it("refuses a Calm from a dead player")`.
  - `Upgrades.spec`: `it("sells Cage and Suspension to a player with a cart")` (con
    `rebirths = 2`; sin carro, `needs_cart`); `it("a purchase whose pen rate throws changes nothing")`
    (sprint 3: un perfil con una especie que el registro no tiene, sembrado tras cargar: el saldo y
    el nivel no cambian).
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "Carts|CartCargo|CalmCancel|Upgrades.spec"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar** el servicio, `Trip/Cage`, los cambios de `Trip`, `Meters`,
  `Delivery`, `Calm` y `Upgrades`.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`;
  `Trip/init.luau` y `Trip/Meters.luau` por debajo de 300 líneas, y las pruebas de `Trip` de antes
  sin cambios.
- [ ] **Paso 5:** Play en Studio (agente): `execute_luau` con `DevTools.addRebirth` dos veces,
  `Beasts.spawn` de dos `meadow_common` al lado, `NetRouter.dispatch` de las capturas; esperar a que
  una despierte (o bajarla con `Trip`), leer la clave `cart` y ver bajar la jaula; `CalmStart`;
  entrar en la zona. Expected: E15 completo en las claves y el perfil. Anotar lo leído.
- [ ] **Paso 6: commit** `feat(001): carro en el servidor, jaula y reparación (R001-T062)`.

---

### R001-T063 · Swamp: franja, barrera, cuatro especies y paso máximo

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T061 · **Recorte:** no
- **Conducta:** los biomas en línea según `BiomeOrder`, la franja de `Swamp` con sus baches y sus
  cuatro especies, y la barrera que solo deja pasar a quien lo abrió (D78, C6). Recoge del sprint 3
  el «empujón ≤ 25 studs» de `Hazards` (D80) y del sprint 2 «Pruebas de la costura del Humanoid».
- **Escenarios:** E12 (la barrera tras cargar)
- **Verificación:** `lune run tools/check` completo; recorrido en Play: la barrera para a un jugador
  sin `Swamp` y deja pasar a otro con `Swamp`

**Archivos:**
- Crear: `src/server/Services/World/Strips.luau`, `tests/server/Services/World/Gates.spec.luau`,
  `src/server/Services/Hazards/init.luau` y `src/server/Services/Hazards/Zones.luau` solo si
  `Hazards.luau` pasa de 300 líneas,
  `tests/server/Services/HazardsBiomes.spec.luau`, `tests/shared/Rules/WorldLayoutBiomes.spec.luau`
- Modificar: `src/shared/Config/Biomes.luau`, `src/shared/Config/Beasts.luau`,
  `src/shared/Config/World.luau`, `src/shared/Config/Validate.luau` (solo la lectura de
  `MaxStepStuds` y `MeadowLength`, si la hay), `src/shared/Rules/WorldLayout.luau`,
  `src/shared/Rules/SpawnRules.luau`, `src/server/Services/World/init.luau`,
  `src/server/Services/World/Map.luau`, `src/server/Services/World/Characters.luau`,
  `src/server/Services/Beasts/Population.luau`, `src/server/Services/Hazards.luau`,
  `tests/shared/Rules/WorldLayout.spec.luau`, `tests/shared/Rules/SpawnRules.spec.luau`,
  `tests/shared/Rules/BeastRegistry.spec.luau` (línea 37: `inBiome("Swamp")` deja de estar vacío),
  `tests/server/Services/Hazards.spec.luau`

**Interfaces:**
- `Config.Biomes` gana `Swamp` y `Config.Beasts` las cuatro especies de `Swamp`, con los números de
  las [tablas](#valores-de-partida-del-sprint-5). `Config.World` pierde `MeadowLength` y
  `MaxStepStuds` (los lee quien los leía, desde `Config.Biomes.Meadow.Length` y `StepSlackStuds`).
- `WorldLayout`:
  ```luau
  -- `biomes` defaults to Config.Biomes: a test passes a table without Canyon.
  type Biomes = { [string]: Biomes.BiomeConfig }
  WorldLayout.biomes(biomes: Biomes?): { string }       -- BiomeOrder filtered by `biomes`, in order
  WorldLayout.biome(name: string, biomes: Biomes?): Biome -- start = PlazaDepth + the lengths before it; throws if absent
  WorldLayout.biomeAt(z: number, biomes: Biomes?): string? -- the biome whose strip holds z, nil on the plaza or the plots
  WorldLayout.gate(name: string, biomes: Biomes?): Zone -- the wall at the near edge of a biome after the first; throws for the first
  WorldLayout.bounds(biomes: Biomes?): Zone             -- now to the far end of the last biome
  ```
- `SpawnRules`: `drawIn(rng: Random, biome: string, from: number, to: number): Point` (la
  `drawPoint` de hoy, pública: un punto al azar de la franja entre las fracciones `from` y `to`,
  dentro de `EdgeMargin`) y `rngFor(seed: number, biome: string, kind: string): Random`, que siembra
  `Random.new(seed + BIOME_SALT[biome] + KIND_SALT[kind])` con constantes locales: `BIOME_SALT`
  `Meadow = 0`, `Swamp = 1000`, `Canyon = 2000`; `KIND_SALT` `spawns = 0`, `mud = 101`,
  `rocks = 202`, `patrols = 303`. `points` y `potholes` usan `rngFor(seed, biome, "spawns")` y
  `Config.Biomes[biome]`: `Meadow` sigue sacando los mismos puntos y baches de la misma semilla, y
  sus pruebas no cambian.
- `World/Strips.luau` (nuevo): `Strips.plan(map: Instance, seed: number, steps: { () -> () })`
  añade, por cada bioma de `WorldLayout.biomes()`, el suelo de su `Color`, sus baches y, tras el
  primero, la barrera de `WorldLayout.gate` (`Neon`, `Transparency = 0,5`, en el grupo
  `Gate<Biome>`); `Map.plan` lo llama en lugar de dibujar `Meadow` y sus baches. Las paredes de los
  lados y del fondo llegan al último bioma.
- `World/Characters.luau`:
  - `Characters.groupFor(open: { string }): string`: `Characters` más, en el orden de
    `WorldLayout.biomes()`, el nombre de cada bioma tras el primero mientras esté en `open` (para en
    el primero que falta): `Characters`, `CharactersSwamp` y `CharactersSwampCanyon`. Una lista
    desordenada da lo mismo; una con `Canyon` sin `Swamp` da `Characters` (la validación de R001-T065
    la rechaza igualmente).
  - `registerGroup` registra los grupos de personaje de esos prefijos y un grupo `Gate<Biome>` por
    bioma tras el primero. Matriz: los grupos de personaje no chocan entre sí ni consigo (spec: los
    jugadores no chocan); `Carts` no choca con ningún grupo de personaje ni con ninguna barrera;
    `Gate<B>` choca solo con los grupos de personaje que no incluyen `B`. Todo lo demás, como hoy.
  - `Characters.setGroup(session: Session, group: string)`: guarda el grupo de la sesión y lo pone
    en todas las piezas del personaje actual. `join` y `follow` usan el grupo guardado de la sesión
    (hoy, la constante `GROUP`), así que las piezas que llegan después y los personajes nuevos lo
    reciben. `Characters.place` no cambia.
- `World/init.luau`: al estar lista la sesión y en `Biomes.BiomeOpened`, llama a
  `Characters.setGroup(session, Characters.groupFor(ctx.Biomes.ownedOf(session)))` (sin
  `ctx.Biomes`, `Characters`).
- `Beasts/Population.luau`: puebla cada bioma de `WorldLayout.biomes()` (hoy solo `Meadow`), con
  `SpawnRules.points(seed, biome)`.
- `Biomes.open` (R001-T059) ya abre `Swamp`, que ahora está en `Config.Biomes`.
- `Hazards`: baches de todos los biomas; `mayMeetPothole` deja `MaxStepStuds` y usa un paso máximo
  por fotograma: `Movement.BaseWalkSpeed × Movement.MaxFactor × dt + World.StepSlackStuds`, con el
  `dt` que trae `deps.frame` (D80). Un paso más largo no cuenta (teletransporte o empujón). Si
  `Hazards.luau` pasa de 300 líneas, se convierte en carpeta (`Hazards/init.luau` y
  `Hazards/Zones.luau` con la lista de zonas por bioma) en el mismo commit.

- [ ] **Paso 1: pruebas que fallan.**
  - `WorldLayoutBiomes.spec`: `it("lays the biomes one after the other in BiomeOrder")`
    (`biome("Swamp").start == 460`; con una tabla de prueba sin `Canyon`, `biomes(tabla)` da
    `{ "Meadow", "Swamp" }` y `bounds(tabla)` acaba en `z = −860`);
    `it("puts the Swamp gate at the near edge of Swamp, across the whole field")`;
    `it("knows which biome holds a z")` (`biomeAt(-100) == "Meadow"`, `biomeAt(-500) == "Swamp"`,
    `biomeAt(0) == nil`); `it("refuses the gate of the first biome")`.
  - `SpawnRules.spec`: `it("keeps the Meadow spawn points of the same seed")` (las de antes, sin
    cambio); `it("draws the Swamp spawn points inside Swamp")`; `it("lays Swamp's four rows of potholes in its middle")`.
  - `Gates.spec`: `it("opens Swamp once, publishes it and saves soon")` (`Biomes.open` dos veces:
    `true` y `false`; clave `biomes == { "Meadow", "Swamp" }`; `BiomeOpened` una vez; un guardado);
    `it("gives the group in the order of the biomes")` (`groupFor({ "Swamp" }) == "CharactersSwamp"`,
    `groupFor({ "Canyon", "Swamp" }) == "CharactersSwampCanyon"`, `groupFor({ "Canyon" }) ==
    "Characters"`);
    `it("lets no two character groups collide and no cart collide with a character or a gate")`;
    `it("puts a player without Swamp in the group the Swamp gate stops")`;
    `it("moves a player to the open group when Swamp opens, without a new character")`
    (`Biomes.open`: el grupo cambia en el mismo ciclo, también en una pieza que se añade después);
    `it("keeps the group of a reloaded profile with Swamp")` (E12);
    `it("builds one gate per biome after the first")` (cuenta las de `WorldLayout.biomes()`).
  - `HazardsBiomes.spec`: `it("bumps on a Swamp pothole")`;
    `it("does not count a step longer than one frame can walk")` (sprint 3: un salto de 20 studs en
    un fotograma de 1/60 s no cuenta un bache que cruza);
    `it("counts a fast step that a frame can walk")` (0,7 studs en un fotograma de 1/60 s, por
    debajo del máximo de `16 × 3 / 60 = 0,8`, sí).
  - `Hazards.spec` (costura del Humanoid, sprint 2): `it("stops counting the jumps of a character that died")`
    y `it("stops listening to the jumps when the session closes")`. Si el archivo pasa de 300
    líneas, van en `HazardsBiomes.spec`.
  - `BeastRegistry.spec`: `inBiome("Swamp")`, sin la rareza `Legendary`, tiene las cuatro especies
    de `Swamp`, de Common a Epic (sustituye a la línea que lo esperaba vacío).
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "WorldLayout|SpawnRules|Gates|Hazards|BeastRegistry"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar** `Config`, `WorldLayout`, `SpawnRules`, `Strips`, `Map`,
  `Characters`, `World`, `Population` y `Hazards`.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`, con las pruebas
  de balance de `tests/balance/` iguales (no leen `Swamp` hasta R001-T107).
- [ ] **Paso 5:** Play en Studio con dos clientes: uno con `Open every biome`. Expected: el otro se
  para en la barrera y el primero la cruza; `Swamp` tiene once bestias dormidas. Anotar qué se vio.
- [ ] **Paso 6: commit** `feat(001): Swamp, barreras y paso máximo de Hazards (R001-T063)`.

---

### R001-T105 · Barro

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T063, R001-T106 · **Recorte:** no
- **Conducta:** charcos de barro en `Swamp` (y en `Canyon` cuando exista) que quitan un 40 % de la
  velocidad a cualquiera que esté en ellos, con o sin carga, y no bajan el `Sleep` (spec, D80). Lo
  dibuja el servidor como parte de la franja.
- **Escenarios:** ninguno
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Crear: `tests/server/Services/Mud.spec.luau`
- Modificar: `src/shared/Config/Biomes.luau` (`Swamp.Mud`), `src/shared/Rules/SpawnRules.luau`,
  `src/shared/Rules/MovementRules.luau`, `src/server/Services/Hazards.luau` (o `Hazards/`),
  `src/server/Services/Movement/init.luau`, `src/server/Services/World/Strips.luau`,
  `tests/shared/Rules/SpawnRules.spec.luau`, `tests/shared/Rules/MovementRules.spec.luau`

**Interfaces:**
- `SpawnRules.mud(seed: number, biome: string): { Zone }`: `Count` charcos de `Width × Depth` con
  `drawIn(rngFor(seed, biome, "mud"), biome, From, To)`; `{}` sin `Mud`.
- `MovementRules.Pace` gana `read mud: boolean?`; `walkFactor` multiplica por
  `1 − Config.Trip.MudSlow` cuando es `true`, después de todo lo demás y sin bajar de `MinFactor`
  (que se aplica al final como hoy).
- `Hazards.inMud(session)`: si la posición de la sesión está dentro de un charco (`ZoneRules` o
  `WorldLayout.inRectangle`), calculado en el `scan` de cada fotograma y guardado en la pista.
- `Movement`: el `Pace` de cada comprobación lleva `mud = ctx.Hazards.inMud(session)` (lectura
  opcional del servicio, contexto 2). Sin carga también: el barro frena a cualquiera.
- `Strips.plan` dibuja cada charco como una losa plana de `Mud` (material) a ras de suelo, sin
  colisión propia.

- [ ] **Paso 1: pruebas que fallan.**
  - `SpawnRules.spec`: `it("lays 16 mud pools inside Swamp and none in Meadow")`.
  - `MovementRules.spec`: `it("takes 40 % of the pace in mud")` (`walkFactor` con `mud = true` es
    0,6 veces el de sin barro); `it("keeps the pace of a Pace without mud")`.
  - `Mud.spec`: `it("slows a player without cargo in a Swamp pool")` (`WalkSpeed` 0,6 veces);
    `it("restores the pace when the player leaves the pool")`;
    `it("takes no Sleep in the mud")` (la barra con carga en el charco baja a su ritmo, sin
    `Bumped`).
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "SpawnRules|MovementRules|Mud"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar** los charcos, `walkFactor`, `inMud`, `Movement` y el dibujo.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5: commit** `feat(001): barro en Swamp (R001-T105)`.

---

### R001-T106 · Bordes de la caminadora, del renacimiento y del guardado agrupado

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T059 · **Recorte:** no
- **Conducta:** cierra los aplazados del sprint 4 que tocan `Treadmill`, `Movement`, `Persistence` y
  las pruebas del renacimiento ([defectos](#defectos-del-sprint-4-dónde-cae-cada-uno)). Sin conducta
  nueva para el jugador.
- **Escenarios:** ninguno
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Crear: `tests/server/Services/TreadmillEdges.spec.luau`,
  `tests/server/Services/RebirthEdges.spec.luau`
- Modificar: `src/server/Services/Treadmill/init.luau`,
  `src/server/Services/Treadmill/Training.luau`, `src/server/Services/Movement/init.luau`,
  `src/server/Services/Persistence/init.luau`, `src/server/Services/Persistence/SaveGap.luau`,
  `tests/server/Services/PersistenceSaveSoon.spec.luau`, `specs/001-lanzamiento/decisions.md`
  (notas en D47 y D68)

**Interfaces:** ninguna nueva. Lo que cambia:
- `Treadmill` `mount`: rechaza con `not_available` a un jugador sin `Humanoid` o con `Health <= 0`,
  en vez de acreditarle hasta reaparecer (`Trip/Deaths` es de `Trip` y no se importa).
- `Training.tick`: una sesión cuyo ciclo lanza se baja de la caminadora (`Training.stop(session,
  false)`) además de contarse; ya no queda montada sin avanzar.
- `Movement`: al reaparecer, el `WalkSpeed` sale de `MovementRules` con el estado actual, no del 0
  de la cinta que heredaba el personaje nuevo.
- `Training` `getOff`/`stand()`: no hace nada si la sesión ya cerró (guarda de cierre).
- `Treadmill.ready` conserva su guarda ante una bebida no finita, con un comentario de por qué
  (T053).
- `Persistence.savePending`: cada guardado debido va en su propio `pcall`; uno que lanza se cuenta
  (`Log.count("Persistence", "save_failed")`) y no impide los demás. `SaveGap.forget` borra la
  entrada de `lastSaves` de la sesión que cierra (hoy queda una de más).
- `decisions.md`: una línea en D47 (la caminadora oye `CharacterAdded` después de `Movement`) y en
  D68 (la sesión movida se guarda con `saveNow`, no con `saveSoon`), como pidió la revisión de
  R001-T104.

- [ ] **Paso 1: pruebas que fallan.**
  - `TreadmillEdges.spec`: `it("refuses to mount a dead player")`;
    `it("gets a player off whose training tick throws")`;
    `it("gives a respawned player their walking speed, not the belt's 0")`;
    `it("does nothing when a closed session stands up")`.
  - `RebirthEdges.spec` (sprint 4, T050): `it("a trip ends as it did without ctx.Rebirth")`
    (arranque sin `Rebirth`); `it("publishes the reset to every ready session of the player only")`;
    `it("a helper's Calm in progress at a rebirth ends without spending")`.
  - `PersistenceSaveSoon.spec`: `it("one due save that throws does not stop the others")`;
    `it("forgets the last save of a session that closed")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "TreadmillEdges|RebirthEdges|PersistenceSaveSoon"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar** los cambios y las dos notas.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`;
  `Persistence/init.luau` por debajo de 300 líneas (si no cabe, `savePending` va a `SaveGap.luau`).
- [ ] **Paso 5: commit** `fix(001): bordes de la caminadora, el renacimiento y el guardado agrupado (R001-T106)`.

---

### R001-T064 · Interfaz del carro, de las barreras y del panel de biomas

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T106, R001-T060, R001-T063 ·
  **Recorte:** no
- **Conducta:** el HUD del carro (jaula, sacar y aparcar, reparar, cuenta atrás), las filas del
  `Sleep` por hueco, el aviso de la barrera y el panel `Biomes` (que compra en R001-T065), en
  horizontal (D51, C7). Recoge «Robustez del HUD del viaje» (sprint 2) y «Robustez de las pantallas
  de progreso» (sprint 4).
- **Escenarios:** E15 (lo que se ve)
- **Verificación:** `lune run tools/check` completo; capturas en horizontal (precondición 3)

**Archivos:**
- Crear: `src/client/UI/Motion/Pulse.luau`, `tests/client/UI/Hud/CartHud.spec.luau`,
  `tests/client/UI/Hud/BarrierHint.spec.luau`, `tests/client/UI/Panels/BiomesPanel.spec.luau`,
  `tests/client/Controllers/CartControls.spec.luau`, `tests/client/UI/Motion/Pulse.spec.luau`
- Modificar: `src/client/Controllers/CartControls.luau`, `src/client/UI/Hud/CartHud.luau`,
  `src/client/UI/Hud/BarrierHint.luau`, `src/client/UI/Panels/BiomesPanel.luau`,
  `src/client/UI/Hud/SleepBar.luau`, `src/client/UI/Hud/CalmButton.luau`,
  `src/client/UI/World/WeightIndicator.luau`, `src/client/UI/Hud/PanelButtons.luau`,
  `src/client/UI/Hud/EnergyDrinkButton.luau`, `src/client/UI/Panels/RebirthPanel.luau`,
  `src/client/UI/Hud/TreadmillPrompt.luau`, `specs/001-lanzamiento/acceptance-evidence.md`,
  `src/client/Controllers/TripControls.luau`, `src/client/UI/Theme.luau`,
  `src/client/UI/Assets.luau`, `src/shared/Rules/SleepRules.luau`, y sus pruebas
  (`SleepBar.spec`, `CalmButton.spec`, `WeightIndicator.spec`, `PanelButtons.spec`,
  `RebirthPanel.spec`, `TripControls.spec`, `SleepRules.spec`)

**Interfaces:**
- `CartControls` llena `CartControlsApi`: `view` lee la clave `cart`; `cageAt(now)` con
  `CartRules.cageAt`; `takeOut/park/repair` mandan la acción y disparan `Refused(code)` con el
  rechazo; `Changed` en cada cambio de la clave.
- `UI/Motion/Pulse.luau`: `Pulse.toggle(holder: { stopPulse: (() -> ())? }, target: UIScale |
  UIStroke, on: boolean)`, el `setPulse` que hoy copian `EnergyDrinkButton`, `RebirthPanel` y
  `TreadmillPrompt` (este sobre un `UIStroke`) sobre `Motion.pulse`; los tres pasan a usarlo, y
  `CartHud` y `BarrierHint` también.
- `CartHud`: con carro, la barra de la jaula (`Cage {n}/{max}`, en `danger` por debajo del 30 %),
  un botón `Park cart` o `Take cart` según el modo (solo en la parcela propia; fuera, oculto), y
  roto, `Your cart broke!` una vez, `Back in {s}s` con `repairAt` y `Repair ({price})` con el
  precio de la fila. Sin carro, nada.
- `SleepBar`: una fila por bestia de la carga (hoy una por cada una de brazos), con `Awake!` en la
  despierta; la fila de la jaula va aparte, en `CartHud`. `CalmButton` marca con `danger` si la
  más baja está despierta. `WeightIndicator` con carro usa el peso a la mitad y no repinta si el
  valor no cambia.
- `BarrierHint`: a `Theme.Cart.HintDistance` studs de una barrera cerrada,
  `Unlock {Biome} for {price} coins` (precio de `Config.BiomePrices`); abierto, nada.
- `BiomesPanel`: una tarjeta por bioma de `Config.Biomes` en `BiomeOrder`, con su nombre, sus
  obstáculos, y `Open`, `Unlock` + `{price} coins` o `Needs Swamp`; el botón llama a
  `ctx.BiomeControls.buy(name)` (relleno hasta R001-T065). `PanelButtons` gana `Biomes` y los
  textos de los rechazos de la [tabla](#interfaz-themecart-r001-t064-r001-t065-r001-t067) para
  `CartControls.Refused`.
- `SleepRules.lowest` salta las barras cuyo valor no es finito (NaN, sprint 2) y lo dice su
  comentario; la comprobación de la clave del viaje en `TripControls` rechaza un número que no es
  finito; `TripControls` suelta `Sprint` cuando el personaje muere o se va (sprint 2).
- `Theme.Cart` con los valores de la tabla; `Assets` con los iconos del carro, de los tres biomas y
  de la `Legendary` (este último lo usa R001-T067).

- [ ] **Paso 1: pruebas que fallan.**
  - `CartHud.spec`: `it("shows the cage of a cart that is out and falls in danger below 30 %")`;
    `it("offers Park cart on the own plot and hides it elsewhere")`;
    `it("counts down to the repair and offers it for its price when broken")`;
    `it("shows nothing without a cart")`.
  - `SleepBar.spec`: `it("shows one row per beast in the cart and marks the awake one")`.
  - `CalmButton.spec`: `it("marks an awake lowest bar")`.
  - `WeightIndicator.spec`: `it("counts half the weight with the cart out and repaints only on change")`.
  - `BarrierHint.spec`: `it("shows the price of a closed biome near its gate and nothing once open")`.
  - `BiomesPanel.spec`: `it("lists every biome of WorldLayout.biomes() in order with open, price or needs previous")`
    (sin contar cuántos: con `Swamp`, una tarjeta `Open` y una `Unlock` de 40.000).
  - `CartControls.spec`: `it("tells a refusal with its code")`.
  - `Pulse.spec`: `it("starts one pulse, does not stack a second and stops when told")`, con un
    `UIScale` y con un `UIStroke`.
  - `RebirthPanel.spec` (sprint 4): `it("keeps the double-press lock after a refusal")`;
    `it("forgets the confirmation when the panel closes")`.
  - `SleepRules.spec`: `it("skips a bar whose meter is not a number")`.
  - `TripControls.spec`: `it("lets go of Sprint when the character dies")`;
    `it("ignores a trip state with a number that is not finite")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "CartHud|SleepBar|CalmButton|WeightIndicator|BarrierHint|BiomesPanel|CartControls|Pulse|RebirthPanel|SleepRules|TripControls"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar.**
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5:** capturas en horizontal con la pantalla desbloqueada: carro fuera con dos bestias
  (una despierta), carro roto con la cuenta atrás, barrera de `Swamp` y panel `Biomes`. Como en los
  sprints anteriores: en `.superpowers/guia-ci/galeria/` (fuera de git), enviadas al usuario como
  archivo y anotadas en `acceptance-evidence.md`. Si no hay pantalla, queda pendiente y se anota.
- [ ] **Paso 6: commit** `feat(001): interfaz del carro, barreras y panel de biomas (R001-T064)`.

---

### R001-T065 · Compra de biomas, captura en bioma cerrado y ensayo D79

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T064 · **Recorte:** no
- **Conducta:** comprar un bioma con monedas desde el panel (`BuyBiome`), que la compra sobreviva
  entre servidores (E12) y que capturar en un bioma no abierto se rechace; valida los campos de la
  versión 4 y escribe el ensayo de la migración (D78, D79, C8).
- **Escenarios:** E12
- **Verificación:** `lune run tools/check` completo; ensayo D79 escrito y su paso 1 hecho o anotado
  como pendiente de la precondición 1

**Archivos:**
- Crear: `src/shared/Rules/BiomeRules.luau`, `tests/shared/Rules/BiomeRules.spec.luau`,
  `tests/server/Services/BuyBiome.spec.luau`, `tests/client/Controllers/BiomeControls.spec.luau`,
  `specs/001-lanzamiento/trials/D79-migracion-perfil-v4.md`
- Modificar: `src/server/Services/Biomes.luau`, `src/server/Services/Trip/Capture.luau`,
  `src/shared/Rules/ProfileRules.luau` (solo `validate`), `src/client/Controllers/BiomeControls.luau`,
  `src/client/UI/Hud/CaptureButton.luau`, `tests/shared/Rules/ProfileRulesValidate.spec.luau`,
  `tests/server/Services/PersistenceProfile.spec.luau`, `tests/server/Services/Trip/Capture.spec.luau`,
  `specs/001-lanzamiento/acceptance-evidence.md`

**Interfaces:**
- `BiomeRules` (pura):
  ```luau
  -- Like UpgradeRules.canBuy: true, or false and the first refusal of "not_available",
  -- "already_open", "needs_previous" and "no_coins", in that order. `available` is the list of
  -- WorldLayout.biomes(): a test passes one without Canyon.
  BiomeRules.canBuy(owned: { string }, name: string, coins: number, available: { string }): (boolean, string?)
  BiomeRules.priceOf(name: string): number? -- Config.BiomePrices; nil for the first biome
  BiomeRules.isOpen(owned: { string }, name: string): boolean -- the first biome of the order always
  ```
  `not_available` si `name` no está en `available`; `needs_previous` si el bioma anterior de
  `available` no está abierto.
- `Biomes` registra `BuyBiome`: `BiomeRules.canBuy` con `profile.biomes`, el saldo y
  `WorldLayout.biomes()`,
  `Wallet.change(session, −BiomeRules.priceOf(name), "biome")`, `Biomes.open` (que publica, dispara `BiomeOpened` y
  pide `saveSoon`).
- `Trip/Capture`: `CaptureStart` y `CaptureFinish` rechazan con `locked` una bestia cuyo bioma
  (`BeastRegistry.get(species).biome`, o el atributo de su modelo) no está abierto para la sesión
  (`ctx.Biomes.isOpen`, opcional). `CaptureButton` gana el texto de `locked`.
- `ProfileRules.validate`: `biomes` y `cartBroken` como dice [Perfil versión 4](#perfil-versión-4-y-su-migración);
  además, cada bioma de `biomes` tiene abierto el anterior de `Biome.Names` salvo el primero.
- `BiomeControls` llena `BiomeControlsApi`: `owned` y `isOpen` leen la clave `biomes`; `legendary`
  lee la clave `legendary`; `buy(name)` manda `BuyBiome` y dispara `Refused(code)`; `Changed` y
  `LegendaryChanged` con sus claves.

- [ ] **Paso 1: pruebas que fallan.**
  - `BiomeRules.spec` (con `available = { "Meadow", "Swamp", "Canyon" }` salvo que se diga):
    `it("sells Swamp for 40,000 to a player with the coins")`; `it("refuses Canyon before Swamp")`
    (`needs_previous`); `it("refuses a biome already open")`;
    `it("refuses a biome the server does not have")` (foco 4: `owned = { "Swamp", "Canyon" }`,
    `available = { "Meadow", "Swamp" }`: `Canyon` da `not_available` y `isOpen` da `false`);
    `it("refuses without the coins")`.
  - `BuyBiome.spec`: `it("opens Swamp, takes its price with reason biome and saves soon")`;
    `it("keeps Swamp open after leaving and joining another server (E12)")` (sale, la tienda
    guarda, vuelve con otra sesión: clave `biomes` con `Swamp` y grupo de colisión abierto);
    `it("refuses Canyon while Canyon is not in Config")` (`not_available`, saldo igual; antes de
    R001-T066; esa tarea la cambia por `needs_previous`); `it("refuses before the profile is ready")`
    (`not_ready`).
  - `Capture.spec`: `it("refuses to capture in a biome that is not open")` (`locked`, la bestia sigue
    `Sleeping`).
  - `ProfileRulesValidate.spec`: `it("accepts a version 4 profile")` (`ProfileV4()`);
    `it("accepts Canyon in a profile whatever the server has")` (foco 4);
    `it("refuses a biomes list with Meadow, a repeated name, an unknown name or Canyon without Swamp")`;
    `it("refuses a cartBroken that is not a boolean")`. Las de `profileV3()` pasan a `ProfileV4()`
    donde validan un perfil vigente.
  - `PersistenceProfile.spec`: `it("saves and loads biomes and a broken cart")` (foco 3).
  - `BiomeControls.spec`: `it("reads the open biomes and tells a refusal")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "BiomeRules|BuyBiome|Capture.spec|ProfileRulesValidate|PersistenceProfile|BiomeControls"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar.**
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`; `NetRouter` ya
  no avisa de `BuyBiome`.
- [ ] **Paso 5:** escribir `trials/D79-migracion-perfil-v4.md` con el formato de
  `trials/D74-migracion-perfil-v3.md` (caminos A, B y C, «Antes de que nadie entre», comprobaciones
  P1 a P6, pasos, recuentos, «Vuelta atrás», desvíos y resultados) y lo de
  [Perfil versión 4](#perfil-versión-4-y-su-migración). Hacer el paso 1 si la precondición 1 está
  resuelta; si no, anotarlo como pendiente en el archivo y en `acceptance-evidence.md`.
- [ ] **Paso 6: commit** `feat(001): compra de biomas y perfil versión 4 validado (R001-T065)`.

---

### R001-T107 · Balance de los biomas y los carros

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T065, R001-T066, R001-T060 · **Recorte:** no
  (si `canyon` sale, deja de depender de R001-T066 y las metas de `Canyon` y de los renacimientos 7
  a 10 no se prueban)
- **Conducta:** la simulación del ritmo entiende biomas y carros (política de D82) y las pruebas de
  balance fijan sus metas; ajusta los precios de `Cage` y `Suspension` y el renacimiento 9 (D82).
  Cierra el aplazado de T056 con la prueba de las parcelas 1, 4 y 8.
- **Escenarios:** ninguno
- **Verificación:** `lune run tools/check` completo; `docs/balance.md` con la tabla del
  [ritmo](#ritmo-esperado-d82)

**Archivos:**
- Crear: `tests/balance/Biomes.spec.luau`
- Modificar: `tests/balance/BalanceSim.luau`, `tests/balance/ProgressSim.luau`,
  `tests/balance/Rebirths.spec.luau`, `src/shared/Config/Upgrades.luau` (precios de `Cage` y
  `Suspension`), `src/shared/Config/Rebirth.luau` (renacimiento 9), `docs/balance.md`; puede cambiar
  `src/shared/Config/BiomePrices.luau`, nunca las especies ni `Config.Biomes`. Crear
  `tests/balance/ProgressPolicy.luau` solo si `ProgressSim.luau` pasa de 300 líneas

**Interfaces:**
- `ProgressSim` gana la política de D82: tras cobrar, renace si puede; si no, compra el bioma
  siguiente si le llega (`BiomeRules.canBuy`); después la mejora más barata; con el corral lleno,
  caza la especie que más da si da más que la peor del corral y vende la peor; con carro
  (`CartRules.cartFor(RebirthRules.cartsFor(rebirths))`), trae hasta sus huecos mientras la primera
  llega dormida, con el peso a `CartRules.loadWeight`. Sin carros ni biomas en su entrada, da las
  cifras del sprint 4 (prueba). Devuelve además `biomeAt: { [string]: number }` y
  `firstHuntAt: { [string]: number }`. `BalanceSim.chooseTarget` recorre los biomas abiertos.
- Si `ProgressSim.luau` pasa de 300 líneas, la política va a `tests/balance/ProgressPolicy.luau`.

- [ ] **Paso 1: pruebas que fallan.**
  - `Biomes.spec`: `it("buys Swamp after the first rebirth and before the second")`;
    `it("buys Canyon after the third rebirth and before the fourth")` (solo con `Canyon` en
    `Config.Biomes`); `it("delivers a Swamp beast after buying Swamp")`;
    `it("brings two beasts in one trip once the cart arrives")`;
    `it("gives the sprint 4 numbers without biomes or carts")` (918 s el 1.º).
  - `Rebirths.spec`: `it("holds both windows from plots 1, 4 and 8")` (30 s por viaje: 1.º en
    720–1.080 s, 2.º en 2.100–2.700 s); `it("makes each rebirth take longer than the one before")`
    (del 1.º al 10.º con `Canyon`; del 1.º al 6.º sin él); las que había siguen.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "balance"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar** la política, los precios de D82 y el renacimiento 9.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed` y las cifras de
  la tabla de [ritmo](#ritmo-esperado-d82) con ±2 % (el modelo del plan es una copia en Python).
  Si una meta no se cumple, se cambia solo `BiomePrices`, `Cage`, `Suspension` o el renacimiento
  9, y el cambio se anota como `Dnn` nuevo.
- [ ] **Paso 5:** `docs/balance.md`: la tabla del ritmo de 30, 15 y 60 s y de las parcelas 1, 4 y
  8, los precios y la nota de la pregunta 2.
- [ ] **Paso 6: commit** `feat(001): balance de biomas y carros (R001-T107)`.

---

### R001-T066 · Canyon: franja, barrera, rocas, bestias salvajes y sus cuatro especies

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T105, R001-T063 · **Recorte:** `canyon`
- **Conducta:** `Canyon` tras `Swamp`, con baches, barro, rocas sólidas que hacen tropezar y
  bestias salvajes que embisten a quien lleva carga (D80, C9). Con `Canyon` fuera de
  `Config.Biomes`, el juego funciona con dos biomas.
- **Escenarios:** E11
- **Verificación:** `lune run tools/check` completo; E11 en Studio con 8 clientes (precondición 4);
  viaje de vuelta desde `Canyon` en el teléfono de referencia (precondición 5) o anotado como
  pendiente

**Archivos:**
- Crear: `src/shared/Rules/PatrolRules.luau`, `tests/shared/Rules/PatrolRules.spec.luau`,
  `tests/server/Services/WildBeasts.spec.luau`, `tests/server/Services/Rocks.spec.luau`,
  `tests/client/Controllers/WildBeastView.spec.luau`; modificar también
  `tests/server/Services/World/Gates.spec.luau` y `tests/server/Services/BuyBiome.spec.luau`
- Modificar: `src/shared/Config/Biomes.luau` (`Canyon`), `src/shared/Config/Beasts.luau` (las cuatro
  de `Canyon`), `src/shared/Rules/SpawnRules.luau`, `src/server/Services/WildBeasts.luau`,
  `src/server/Services/Hazards.luau` (o `Hazards/`), `src/server/Services/World/Strips.luau`,
  `src/client/Controllers/WildBeastView.luau`, `tests/shared/Rules/SpawnRules.spec.luau`

**Interfaces:**
- `SpawnRules.rocks(seed: number, biome: string): { Zone }` (tamaño entre `MinSize` y `MaxSize`,
  con `rngFor(seed, biome, "rocks")`) y `SpawnRules.patrols(seed: number, biome: string): { Point }`
  (centro de cada tramo, con `rngFor(seed, biome, "patrols")`).
- `PatrolRules` (pura, función del tiempo):
  ```luau
  PatrolRules.positionAt(center: Point, length: number, seconds: number, phase: number, now: number): Point
  -- goes from center.x − length/2 to center.x + length/2 and back in `seconds`
  PatrolRules.inReach(beast: Point, player: Point, reach: number): boolean
  ```
- `WildBeasts`: con `Canyon.Wild`, crea un modelo por tramo (la especie de `Wild.Species`, con la
  etiqueta `WildBeast` y los atributos `CenterX`, `CenterZ`, `Length`, `Seconds` y `Phase`), anclado
  y sin `Humanoid`; no lo mueve. Un único bucle cada `Config.Movement.CheckSeconds` (0,2): para cada sesión con
  carga, si alguna bestia salvaje está a `RamReach` y su enfriamiento por jugador pasó,
  `ctx.Hazards.bump(session, "ram")`. No hace nada a quien va sin carga.
- `WildBeastView` (cliente): coloca cada modelo `WildBeast` en `PatrolRules.positionAt` con
  `serverTime` en cada fotograma.
- `Hazards`: las rocas cuentan un tropiezo `rock` cuando el paso entra en su huella ampliada
  `RockMargin`, con `RockRepeatSeconds` por roca y jugador. `Strips.plan` dibuja las rocas como
  piezas sólidas (`Rock`, `Anchored`) que chocan con personajes y carros, y el barro de `Canyon`.

- [ ] **Paso 1: pruebas que fallan.**
  - `PatrolRules.spec`: `it("goes to one end and back in its seconds")`;
    `it("is in reach at 6 studs and out at 7")`.
  - `SpawnRules.spec`: `it("lays 24 rocks in Canyon, none closing the strip")`.
  - `Rocks.spec`: `it("takes 12 Sleep when the player walks into a rock")`;
    `it("counts one rock once per second")`.
  - `WildBeasts.spec`: `it("rams a player who carries within reach and takes 20")`;
    `it("waits 5 s before ramming the same player again")`;
    `it("leaves a player without cargo alone")`; `it("builds no wild beast without Canyon")`.
  - `WildBeastView.spec`: `it("places each wild beast where its patrol is now")`.
  - `Gates.spec`: `it("keeps Canyon closed until Swamp and Canyon are open")`.
  - `BuyBiome.spec`: la prueba de `Canyon` sin `Config` pasa a
    `it("refuses Canyon before Swamp")` (`needs_previous`).
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "PatrolRules|SpawnRules|Rocks|WildBeasts|WildBeastView|Gates"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar.**
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`, y las pruebas de
  `tests/balance/` siguen verdes con `Canyon` (si alguna meta cae, se avisa a R001-T107 en vez de
  cambiar `Config.Biomes`).
- [ ] **Paso 5:** E11 en Studio con «Clients and Servers» y 8 clientes, todos con
  `Open every biome` y carro, volviendo desde `Canyon` a la vez; MicroProfiler del servidor y de un
  cliente. Expected: 30 fotogramas o más. Sin el PC o sin pantalla, se anota como pendiente.
- [ ] **Paso 6: commit** `feat(001): Canyon, rocas y bestias salvajes (R001-T066)`.

---

### R001-T067 · Bestia Legendary: aparición cada 10 a 15 minutos y aviso al servidor

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T065, R001-T063, R001-T062 ·
  **Recorte:** `legendary`
- **Conducta:** una `Legendary` por bioma; cada 600 a 900 s aparece una en un bioma al azar entre
  los que existen, se anuncia a todo el servidor y, si nadie la capturó cuando toca la siguiente,
  desaparece (D81, C10). Solo la captura quien tiene su bioma abierto.
- **Escenarios:** ninguno
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Crear: `src/shared/Rules/LegendaryRules.luau`, `tests/shared/Rules/LegendaryRules.spec.luau`,
  `tests/server/Services/Legendary.spec.luau`, `tests/client/UI/Hud/Announcement.spec.luau`
- Modificar: `src/shared/Config/Legendary.luau` (las tres especies), `src/shared/Rules/BeastFsm.luau`,
  `src/server/Services/Legendary.luau`, `src/client/UI/Hud/Announcement.luau`,
  `tests/shared/Rules/BeastFsm.spec.luau`, `tests/shared/Rules/BeastRegistry.spec.luau`

**Interfaces:**
- `LegendaryRules` (pura):
  ```luau
  LegendaryRules.nextAt(now: number, roll: number): number   -- now + lerp(SpawnEverySeconds, roll)
  LegendaryRules.pick(biomes: { string }, roll: number): string -- one of the biomes that have a Legendary
  LegendaryRules.speciesOf(biome: string): string?
  ```
- `BeastFsm`: `Sleeping` + `Vanished → Gone`.
- `Legendary` llena `LegendaryApi`: un reloj `nextAt`; al llegar, si la anterior sigue `Sleeping`,
  `Beasts.apply(id, "Vanished")`; si la llevan o está suelta, sigue su camino; elige bioma
  (`WorldLayout.biomes()` con `Legendary`), crea la bestia con `Beasts.spawn` en
  `SpawnRules.drawIn(rng, biome, From, To)` (su `Random`, sembrado con `SpawnRules.seedOf(deps)`)
  con su mutación tirada
  (`SpawnRules.rollMutation`), publica `legendary` a todas las sesiones (y a cada una que se pone
  lista) y la borra cuando la capturan o desaparece. `spawnNow` adelanta el reloj.
- `Announcement`: con `BiomeControls.LegendaryChanged` con valor,
  `A Legendary {name} appeared in {Biome}!` durante `AnnounceSeconds`, con el icono de `Assets`.

- [ ] **Paso 1: pruebas que fallan.**
  - `LegendaryRules.spec`: `it("spawns the next one between 600 and 900 s")`;
    `it("picks only among the biomes that exist")`.
  - `BeastFsm.spec`: `it("lets a sleeping beast vanish and nothing else")`.
  - `BeastRegistry.spec`: `it("lists one Legendary in each biome after its four species")`.
  - `Legendary.spec`: `it("spawns a Legendary and tells every session")`;
    `it("vanishes the sleeping one when the next one comes")`;
    `it("keeps the one a player is carrying when the next one comes")` (foco 5);
    `it("lets only a player with its biome open capture it")`;
    `it("tells a player who joins late where it is")`.
  - `Announcement.spec`: `it("announces a Legendary for 6 s")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "LegendaryRules|BeastFsm|Legendary.spec|Announcement"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar.**
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`;
  `DevToolsWorld.spec` ya ve `spawnLegendary` devolver `ok`.
- [ ] **Paso 5: commit** `feat(001): bestia Legendary (R001-T067)`.

---

### R001-T068 · Carros cuarto y quinto

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T062, R001-T061 ·
  **Recorte:** `progresion-tardia`
- **Conducta:** las filas 4 y 5 de `Config.Carts` y `Config.CartLooks` (C11). Sin ellas, los
  renacimientos 8 y 10 de R001-T051 siguen dando el tercer carro.
- **Escenarios:** ninguno
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Modificar: `src/shared/Config/Carts.luau`, `src/shared/Config/CartLooks.luau`,
  `tests/server/Services/Carts/CartRepair.spec.luau`

- [ ] **Paso 1: prueba que falla.** `CartRepair.spec`: `it("gives the fifth cart six slots and 300 cage on rebirth 10")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "CartRepair"`.
  Expected: FAIL.
- [ ] **Paso 3: implementar** las dos filas con los valores de las
  [tablas](#carros-configcarts-d77).
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed` (`ValidateWorld`
  acepta las filas).
- [ ] **Paso 5: commit** `feat(001): carros cuarto y quinto (R001-T068)`.

---

### R001-T069 · Aspecto y sonido de los biomas, especies y carros

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T107, R001-T064, R001-T063 ·
  **Recorte:** no (los sonidos salen después de los recortes de D28)
- **Conducta:** las once especies nuevas con su aspecto de bloques (D17) y los sonidos del carro
  (C12).
- **Escenarios:** ninguno
- **Verificación:** `lune run tools/check` completo; capturas de las especies (precondición 3)

**Archivos:**
- Crear: `src/shared/Config/SpeciesLooks.luau`
- Modificar: `src/shared/Config/BeastLook.luau` (lee los aspectos de `SpeciesLooks`),
  `src/client/Controllers/Audio.luau`, `src/client/UI/Assets.luau` (ids de sonido),
  `specs/001-lanzamiento/acceptance-evidence.md`, `tests/client/Controllers/BeastView/Looks.spec.luau`,
  `tests/client/Controllers/Audio.spec.luau`

**Interfaces:**
- `SpeciesLooks`: los aspectos de hoy de `BeastLook.Species` más uno por especie nueva (`Swamp`:
  verdes y marrones; `Canyon`: ocres; `Legendary`: dorado con acento de neón). `BeastLook.Species`
  pasa a ser `SpeciesLooks`; nada más cambia para `BeastView`.
- `Audio`: un sonido al sacar o aparcar el carro, uno cuando la jaula baja del 30 % y uno al
  romperse, con los ids de `Assets` (pendientes de subir; sin id, nada suena y la prueba lo admite).

- [ ] **Paso 1: pruebas que fallan.** `Looks.spec`: `it("has a look for every species of the registry")`
  (`BeastRegistry` con las `Legendary`); `Audio.spec`: `it("plays the cart sounds when the cart changes")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "Looks|Audio"`.
  Expected: FAIL.
- [ ] **Paso 3: implementar.**
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5:** capturas de las once especies y de los tres carros, en horizontal. Sin pantalla,
  pendiente y anotado.
- [ ] **Paso 6: commit** `feat(001): aspecto de las especies nuevas y sonidos del carro (R001-T069)`.

---

### R001-T070 · Cierre del sprint 5

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T069, R001-T062, R001-T066, R001-T067,
  R001-T068 · **Recorte:** no
- **Conducta:** como el cierre del sprint 4: la puerta completa en `main`, el protocolo de
  `docs/guia-de-ingenieria.md` y la entrada en `acceptance-evidence.md`, con E11, E12 y E15, el
  ensayo D79 y lo que siga pendiente de personas (C13).
- **Verificación:** la entrada del sprint 5 en `acceptance-evidence.md`, con la salida real

**Archivos:**
- Modificar: `specs/001-lanzamiento/acceptance-evidence.md`, `docs/rendimiento.md`

- [ ] **Paso 1:** `lune run tools/check` en `main`. Expected: `check: 6 steps passed`; anotar
  archivos y pruebas.
- [ ] **Paso 2:** nivel 1 en Studio (agente): E15 por las claves (R001-T062 paso 5), E12 con dos
  sesiones (R001-T065), una `Legendary` con `Spawn a Legendary` y un viaje a cada bioma.
- [ ] **Paso 3:** con pantalla (precondición 3): lo mismo mirando, y las capturas que quedaron
  pendientes en R001-T064 y R001-T069.
- [ ] **Paso 4:** ensayo D79: comprobar que se hizo y anotar su resultado, o anotar por qué no.
  Solo después de su paso 1, nivel 4: publicar la versión del sprint en el universo de pruebas.
- [ ] **Paso 5:** niveles 2 y 3, E11 y la medición de rendimiento en el teléfono de referencia en
  `docs/rendimiento.md`, comparada con la del sprint 4 (precondiciones 4 y 5), o anotados como
  pendientes.
- [ ] **Paso 6:** entrada del sprint 5 en `acceptance-evidence.md` con los aplazados de las
  revisiones y dónde caen. **Commit** `docs(001): cierre del sprint 5 (R001-T070)`.

---

## Aplazados que no entran

| Aplazado | Va a | Motivo |
|---|---|---|
| `Upgrades.restore` con seis nombres | Sprint 7 (R001-T093) | Sin mejoras nuevas no hay caso |
| `Validate` exige `SaveGapSeconds > 0` | Sprint 7 (R001-T093) | `Validate.luau` al límite; valor constante |
| Muestreo del aviso por `Sprint` y respaldo sin `Died` | Sprint 7 (R001-T093) | `Beasts/Loose` no cambia |
| «Pulido de la caminadora en el mundo» | Sprint 7 (R001-T095) | Pulido menor |
| «Limpieza de `Config/Input`» | Sigue fuera | Sin acciones de entrada nuevas |
| Aplazados del sprint 1 | Sprint 7 | Sin cambio |
| Reparación instantánea con Robux | Sprint 6 | Spec: monetización; su costura es `Carts.repair` |
| `Second Chance` con carro (la jaula queda a 50) | Sprint 6 | Spec: monetización; su costura es la rotura de `Carts` |

## Autorrevisión de writing-plans

1. **Cobertura de la spec.** Carros (huecos, jaula por fila y por `Cage`, peso a la mitad,
   despierta en el carro, barras ×1,5, `Calm` a 35, rotura, 20 s o pago): R001-T059 a R001-T062 y
   R001-T068. Biomas en línea, barreras, precios y compra: R001-T063, R001-T065, R001-T066.
   Obstáculos (baches que se conservan, barro, rocas, embestidas): R001-T063, R001-T105, R001-T066.
   Especies y `Legendary`: R001-T063, R001-T066, R001-T067, R001-T069. Guardado de biomas (E12):
   R001-T065. Rendimiento (E11): R001-T066 y R001-T070. Ritmo: R001-T107. «Instant Repair» es
   del sprint 6 y su costura es `Carts.repair`.
2. **Pasos.** Cada paso nombra sus archivos, sus pruebas con los valores y su comando. Los
   recorridos que piden pantalla, varios clientes o teléfono dicen qué se anota si no los hay.
3. **Nombres.** Los servicios, carpetas y funciones de `main` en `fe982d8` (`Trip/`, `World/`,
   `Movement/`, `Persistence/`, `Treadmill/`, `Characters.place`, `SleepRules`, `ZoneRules`,
   `HazardRules.loss`, `Upgrades.effect`, `Rebirth.cartsOf`, `Deaths.isDead`); los nuevos se
   definen una vez en las Interfaces de R001-T059 y las demás tareas los usan con ese nombre.
4. **Foco de revisión.** Cinco casos, cada uno con su prueba en R001-T062, R001-T065 o R001-T067.
5. **Proporción.** Las fichas dan firmas, valores y nombres de prueba; los cuerpos los escribe quien
   ejecuta. Los únicos bloques de código son las firmas que comparten varias tareas.
6. **Valores.** Cada número está en la spec o en las tablas de partida con su motivo; los que el
   modelo eligió (`Swamp`, `Canyon`, `Cage`, `Suspension`, renacimiento 9, `RepairPrice`) dicen qué
   meta cumplen.
