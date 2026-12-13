# 001 · Plan detallado del sprint 4: caminadora y renacimientos

> **Para agentes:** sub-skill obligatoria: `superpowers:subagent-driven-development` (recomendada)
> o `superpowers:executing-plans`. Los pasos usan casillas (`- [ ]`). Las tareas están en
> [tasks.json](tasks.json) (autoritativo) y [tasks.md](tasks.md); las fichas de tarea del sprint
> están en [plan.md](plan.md#sprint-4--caminadora-y-renacimientos) y este archivo las detalla y manda
> sobre ellas en archivos, dependencias y criterios.

**Objetivo:** entrenar `Speed` en la caminadora propia, con `Energy Drink`, y renacer: el perfil
versión 3 guarda `Speed`, renacimientos y bebida; la velocidad real y el indicador salen del
`Speed` del jugador; y la simulación da el primer renacimiento hacia el minuto 15 y el segundo hacia
el 40.

**Arquitectura:** dos reglas puras nuevas (`TreadmillRules`, `RebirthRules`) con sus números en
`Config.Treadmill` y `Config.Rebirth`. Dos servicios nuevos: `Treadmill` (dueño de `profile.speed`
y `profile.drinkUntil`, un bucle de 1 s para todos los que entrenan) y `Rebirth` (dueño de
`profile.rebirths`, que aplica el renacimiento en un bloque pidiendo a cada dueño su parte:
`Wallet`, `Upgrades`, `Treadmill`, `Pen`). El `Speed` mientras se entrena es, como la barra `Sleep`
y las monedas sin cobrar, una función del tiempo que servidor y cliente calculan con la misma regla
(D71). Los carros no se guardan: salen del número de renacimientos (D74). `Movement` toma el `Speed`
del perfil en vez de `Config.Movement.FixedSpeed`. En el mundo, cada parcela muestra su caminadora
con el aspecto de su nivel y el cartel suma los renacimientos; en el cliente, `ProgressControls` lee
el estado y `TreadmillView` anima la cinta y al que corre.

**Stack:** el de los sprints anteriores (Luau estricto, Rojo 7.7.1, `jest-roblox` en Studio oculto,
luau-lsp, Selene, StyLua, Lune, Wally, ProfileStore, Trove, Signal, piezas propias de interfaz). La
norma es [docs/guia-de-ingenieria.md](../../docs/guia-de-ingenieria.md).

**Spec:** [spec.md](spec.md), «Caminadora», «Renacimiento», «`Speed` y peso», «Carros» (solo la
concesión), «Guardado», escenarios E09 (caminadora ajena), E13, E14, E15 (en parte: el carro se
concede) y E17 (en parte: la regla del escalón), y [decisions.md](decisions.md) (D01–D75; para este
sprint pesan D10, D11, D19, D21, D26, D31, D47, D53, D57, D63–D65 y D71–D75, que escribió esta tarea).

## Restricciones globales

Valen las de [plan.md](plan.md#restricciones-globales) y las de los sprints 2 y 3. Además, en este
sprint:

- **Las monedas cambian solo en `Wallet.change`**, también al renacer (motivo `rebirth`) y al comprar
  la bebida (motivo `drink`).
- **Cada dato del perfil tiene un único dueño:** `Treadmill` escribe `speed` y `drinkUntil`;
  `Rebirth`, `rebirths`; `Upgrades`, `upgrades`; `Pen`, `beasts`, `uncollected` y `settledAt`;
  `Wallet`, `coins`. `Rebirth` no escribe lo de otro: se lo pide a su dueño.
- **El perfil cambia de versión** (2 → 3): migración con su prueba y su fixture, y ensayo en staging
  antes de cerrar el sprint ([perfil versión 3](#perfil-versión-3-y-su-migración)).
- **El `Speed` nunca crece sin conexión** (D26) y ningún jugador entrena en la caminadora de otro
  (E09, anti-objetivo «arruinar el entrenamiento de otro»).
- **Solo horizontal (D51):** pantallas diseñadas, probadas y capturadas en horizontal.
- **Ningún número suelto:** cada número viene de la spec o está en los
  [valores de partida](#valores-de-partida-del-sprint-4) y vive en `Config`.
- **Texto del jugador en inglés de EE. UU.**; documentación en español; código en inglés.
- **Un `Dnn` por decisión** que cambie código, datos o balance. D71 a D75 ya están escritas; una
  decisión nueva toma la siguiente libre (hoy D76).

## Contexto que deja el sprint 3

Lo que cambia cómo se escriben las tareas. Vale también el contexto de los sprints 1 y 2
([plan-s3.md](plan-s3.md#contexto-que-deja-el-sprint-2)).

1. **Archivos al borde del límite** (aviso a 300, error a 400): `tests/server/Services/Persistence.spec`
   (299), `tests/server/ServerHarness.luau` (294), `Types/Context.luau` (284), `World.spec` (286),
   `Movement.spec` (282), `Validate.luau` (287), `DevTools.spec` (265), `Pen/init.luau` (265),
   `Trip/init.luau` (265), `Types/ClientContext.luau` (258). Una tarea que crece uno de ellos pone sus
   pruebas en un archivo nuevo o lo compacta antes; los pasos lo dicen.
2. **Specs que arrancan su propia lista de módulos** (`modules = { … }`): `DevTools.spec`,
   `Movement.spec`, `Movement/Watch.spec`, `World.spec`, `World/Map.spec`, `Beasts.spec`,
   `Beasts/Population.spec`, `NetRouter.spec` y `NetRouterChecks.spec`. Un módulo que pasa a leer
   `ctx.Treadmill` o `ctx.Rebirth` lo hace como `World` lee `ctx.Pen`: `local treadmill:
   Context.TreadmillService? = ctx.Treadmill`, y sin él se porta como un jugador nuevo (`Speed` 0,
   sin entrenar, 0 renacimientos). Así esas specs no cambian.
3. **`ServerHarness`** da `h.clock` (empieza en 1000; también es `serverTime`), `h.wallNow()`
   (`WALL_START = 1765000000` más el reloj), `h.store:seed("Player_<UserId>", data)`,
   `h.store:active(key).saves`, `ServerHarness.enter/moveTo/jump/act/step/run/lastState`. La
   parcela del primer jugador que entra es la 1, la del segundo la 2: el centro de la caminadora de
   la parcela `i` está en `x = (i − 4,5) × 46`, `z = 15` (−161 en la 1, −115 en la 2), y mide 6 × 10.
4. **`NetRouter` avisa de cada acción declarada sin manejador** un instante después de arrancar.
   Entre R001-T046 y las tareas que registran `TreadmillMount`, `TreadmillDismount`,
   `BuyEnergyDrink` (R001-T048) y `Rebirth` (R001-T050), esos cuatro avisos son lo esperado.
5. **El nivel 1 del protocolo se hizo con la pantalla bloqueada** (cierre del sprint 3): sin
   fotogramas del cliente, sin capturas y sin `ProximityPrompt`. Para los recorridos de este sprint,
   `execute_luau` llama a los servicios del servidor (`DevTools.addCoins/addSpeed/addBeast`,
   `NetRouter.dispatch`) y lo que dibuja el cliente se mira con la pantalla desbloqueada.
6. **Las acciones del juego las crea el servidor (D61).** Este sprint no añade ninguna `InputAction`:
   subir a la caminadora, la bebida y el renacimiento son botones.
7. **Iconos** con `assets/ui/make-icons.ps1` y `upload_image` del MCP de Roblox Studio; un
   identificador vacío deja la inicial y la tarea no se bloquea.
8. **Signal llama primero a la conexión más nueva (D47).** Por eso el renacimiento no reparte su
   trabajo entre oyentes de `Rebirthed`: llama a cada dueño en orden y solo después dispara la señal,
   que escuchan lo que se ve (cartel, caminadora, cargas de `Calm`).
9. **`Types/Context.luau` ya prevé la forma corta** de un servicio: `ServerModule & { … }` (su propio
   comentario). R001-T046 la usa para que el archivo quepa en 300 líneas con dos servicios más.

## Precondiciones y riesgos

Siguen abiertos los bloqueantes del cierre del sprint 3 (`acceptance-evidence.md`): ensayo D64,
recorrido con pantalla y capturas, corral lleno dentro de la zona, niveles 2 a 4 del protocolo y
medición; y los de los sprints 1 y 2 (teléfono de referencia, firmas de D40, kit FOLK, control del
viaje). Son trabajo de personas y no tareas de este plan; dos de ellos condicionan tareas del sprint:

| # | Lo que hace falta | Quién | Qué bloquea en el sprint 4 |
|---|---|---|---|
| 1 | Conceder `universe-datastores.objects:read` y `universe-datastores.versions:list` a la herramienta de Open Cloud del MCP (Studio, ajustes del Assistant, «MCP Permissions») | Usuario, una sola vez | Leer el perfil versión 1 (D64) y el versión 2 (D74) en staging |
| 2 | Terminar el ensayo D64: leer el perfil versión 1 de la cuenta de D41 y entrar después en staging (versión 24), que lo deja en versión 2 | Una persona | Ese perfil versión 2 es el punto de partida del ensayo de R001-T053. Si no se hizo cuando R001-T053 publica, el perfil pasa de 1 a 3 en una carga y las dos notas lo dicen |
| 3 | Una persona con la pantalla desbloqueada para el recorrido con pantalla y las capturas (las del sprint 3 y las de este) | Equipo | Capturas de R001-T054 y R001-T055, nivel 1 con pantalla de R001-T057 |
| 4 | Dos personas con Studio para el protocolo de varios clientes | Equipo | «Play con dos clientes» de R001-T048 y nivel 2 de R001-T057 |
| 5 | Visto bueno de los valores de partida (preguntas 1 a 3) y de los aspectos de la caminadora (pregunta 6) | Usuario | Nada: el plan usa los valores de partida mientras tanto |

Riesgos del sprint:

- **Una versión anterior no lee un perfil versión 3.** `ProfileRules` rechaza una versión más nueva
  y expulsa con el perfil intacto. Ninguna rama con R001-T046 se publica en staging antes del paso
  6 de R001-T053 (la lectura del perfil versión 2), y después no se publica ninguna anterior.
  R001-T053 reinicia los servidores del universo tras publicar, o espera a que no quede ninguno viejo.
- **`WalkSpeed` 0 con Server Authority** (D71) no se ha visto en un teléfono. Si el personaje tiembla
  o se desliza, D71 dice el camino de reserva: anclar la raíz.
- **El ritmo depende de cómo juegue el jugador simulado** (D73): entrenar 30 s tras cada viaje. Con
  15 s o 60 s el modelo del plan sigue dentro de las ventanas, salvo el segundo renacimiento con
  15 s (45,3 min); R001-T056 corre las tres y lo anota.
- **Solo hay `Meadow`.** Los renacimientos 3 a 6 tardan mucho más que la meta de «cada uno más que
  el anterior» sin `Swamp` ni `Canyon`; el plan del sprint 5 los revisa con los biomas.
- **Tres días para catorce tareas.** Si el tiempo no alcanza, sale primero R001-T051
  (`progresion-tardia`, D28), después la animación de la cinta de R001-T054 (queda el aspecto por
  nivel) y después R001-T104; nunca reglas, guardado ni el renacimiento.

## Conflictos

Lo que una ficha de `plan.md` dice y choca con la spec, con una decisión o con el código real. Las
fichas de `plan.md` y `tasks.json` ya están corregidas; la columna «Resolución» es lo que se hizo.

| # | Ficha | Conflicto | Resolución |
|---|---|---|---|
| C1 | R001-T050, R001-T052, R001-T054 | Nombran `Services/Pen.luau`, `Services/Movement.luau` y `Services/World.luau`; son carpetas desde los sprints 2 y 3 | Apuntan a `Pen/init.luau`, `Movement/init.luau` y `World/init.luau`, `World/Map.luau`, `World/PenShow.luau` y `World/TreadmillShow.luau` (nuevo) |
| C2 | R001-T053 | Nombra `tests/fixtures/profile-v2.json`; el fixture de la versión 2 existe como `tests/fixtures/ProfileV2.luau` (Luau, porque Jest corre en Roblox) | Se usa `ProfileV2.luau` sin tocarlo y se añade `ProfileV3.luau` |
| C3 | R001-T046, R001-T053 | R001-T046 pide el tipo `Profile` versión 3, que obliga a cambiar plantilla y versión | Como C7 del sprint 3: R001-T046 hace el esquema entero (tipo, plantilla, `CURRENT_VERSION = 3`, migración 2 → 3, su prueba y `ProfileV3.luau`); R001-T053 valida los campos nuevos, prueba la vuelta del perfil y ensaya en staging |
| C4 | R001-T046, R001-T047, R001-T049, R001-T051 | `Config.Treadmill` es de R001-T047 (línea B) y `Config.Rebirth` de R001-T049 (línea A), pero su validación vive en un archivo de `Config` que las dos tocarían a la vez, y `Validate.luau` tiene 287 líneas | Como C6 del sprint 3: R001-T046 escribe los dos `Config` con los valores del sprint y `Config/ValidateProgress.luau`; R001-T047 y R001-T049 solo escriben reglas; R001-T051 solo añade filas |
| C5 | R001-T046 | `Types/Context.luau` tiene 284 líneas y recibe dos servicios | Paso 1 de R001-T046: cada tipo de servicio pasa a `ServerModule & { … }` (C9 del contexto) |
| C6 | R001-T047 | La ficha pide solo `gainPerSecond` | Añade `speedAt`, `extendDrink` y `drinkPrice`, que necesita el entrenamiento como función del tiempo (D71, D72) |
| C7 | R001-T048 | Lista solo `Treadmill.luau` y su spec | Añade `DevTools.addSpeed` (lo necesitan los recorridos de E13 y E14), `Config.DevTools` y `TreadmillDrink.spec` |
| C8 | R001-T049 | `apply(profile)`; «concede el carro que corresponde» | `apply(profile, now)`: borrar las monedas sin cobrar pone `settledAt = now`. El carro no se guarda: `cartsFor(rebirths)` (D74) |
| C9 | R001-T050 | «La caminadora sube un nivel y el cartel muestra el renacimiento»: el aspecto y el cartel son de R001-T054 | R001-T050 comprueba el estado (`Treadmill.levelOf`, claves `rebirths` y `carts`); R001-T054 lo dibuja. R001-T050 toca además `Trip/init.luau` (cargas de `Calm` al renacer) |
| C10 | R001-T052 | Lista `Movement`, `Config/Movement`, `MovementRules` y sus specs | `MovementRules` ya tiene el tope y la curva: solo pruebas. Se añaden `WeightIndicator.luau` (el indicador del cliente lee `FixedSpeed`), `tests/balance/BalanceSim.luau` (también) y `MovementSpeed.spec` (`Movement.spec` tiene 282 líneas). Depende también de R001-T048 |
| C11 | R001-T053 | Lista `Persistence.luau`; «renacer pide un guardado» | Nada de `Persistence` cambia con la versión 3; el guardado al renacer es de R001-T050 y el agrupado de R001-T104. R001-T053 toca `ProfileRules`, `ProfileRulesValidate.spec`, `PersistenceProfile.spec` y la nota del ensayo |
| C12 | R001-T054 | «Al subirse, el personaje corre en el sitio»: quién lo anima | El servidor marca la caminadora (`TrainingUserId`) y cada cliente anima la cinta y reproduce en local la carrera del personaje que la usa; no depende de que se replique una animación con Server Authority |
| C13 | R001-T055 | Depende solo de R001-T046; capturas «en vertical y horizontal» | Depende también de R001-T047 y R001-T049 (el contador y el panel usan sus reglas). Solo horizontal (D51) |
| C14 | R001-T056 | Depende de R001-T055 y R001-T050, que no usa | Depende de R001-T055 (orden de la línea), R001-T047, R001-T049 y R001-T052 (quita `FixedSpeed` de `BalanceSim`) |
| C15 | R001-T057 | No depende de la tarea nueva | Depende también de R001-T104 |
| C16 | R001-T046 | Acciones sin códigos de rechazo ni ritmo | Tabla de [red](#red-r001-t046) |

## Decisiones de este plan

Escritas en `decisions.md` con este archivo (R001-T045). Las tareas las cumplen.

| Decisión | Regla en una línea | La implementa |
|---|---|---|
| D71 · El entrenamiento es una función del tiempo | `Training = { speed, at, rate, boostedUntil }` en `serverTime`; un bucle de 1 s abona lo ganado; montar solo en la propia caminadora y sin carga; `WalkSpeed` 0; bajar con botón, salto, salir, cargar o morir | R001-T046, R001-T047, R001-T048, R001-T052 |
| D72 · Caminadora y Energy Drink: valores de partida | `Speed` por segundo 5 a 60 (niveles 0–6); bebida de 300 s que se alarga, con precio por nivel; fin en hora Unix, también sin conexión; renacer no la quita | R001-T046, R001-T047, R001-T048, R001-T051 |
| D73 · Renacimiento: requisitos, pago y orden del bloque | Tabla 1–6; paga con todo el saldo por `Wallet`; rechazos en orden; bloque `Wallet → Upgrades → Treadmill → Pen → rebirths → Rebirthed → saveNow`; `Calm` al máximo nuevo; D65 sin cambios; política de la simulación | R001-T046, R001-T049, R001-T050, R001-T056 |
| D74 · Perfil versión 3; carros deducidos | `speed`, `rebirths`, `drinkUntil`; migración 2 → 3; `coins` entero; carros = renacimientos con carro hechos | R001-T046, R001-T049, R001-T053 |
| D75 · Guardado agrupado | `saveSoon` con 6 s de hueco por sesión; entregar, vender, comprar y beber lo usan; renacer usa `saveNow`. Modifica D47 | R001-T046, R001-T104 |

## Preguntas abiertas para el equipo

Ninguna bloquea empezar; cada una tiene la opción que el plan toma mientras tanto.

1. **`Speed` por segundo y requisitos de los renacimientos** ([tablas](#valores-de-partida-del-sprint-4)).
   El plan los fija para el primer renacimiento hacia el minuto 15 y el segundo hacia el 40 con un
   jugador que entrena 30 s por viaje. ¿Sirven como punto de partida, y es esa la forma de jugar
   que se espera? Ojo: D19 y la spec dicen que el `Speed` «crece hasta los miles»; con estas tablas
   llega a los miles en el primer renacimiento y a cientos de miles en los últimos (130.000 en el 6.º,
   850.000 en el 10.º). La velocidad real no cambia (tope del triple); si se quiere el `Speed` en
   miles hasta el final, se dividen las dos tablas por la misma cifra.
2. **Precio de la `Energy Drink`**: cerca del 10 % de las monedas del renacimiento siguiente (2.000
   en el nivel 0). ¿O un precio fijo?
3. **La bebida se gasta también sin conexión** (D72) y **renacer no la quita**. ¿Se prefiere que se
   pause al salir, o que renacer la borre?
4. **Cómo se baja de la caminadora:** botón `Stop` o saltar (D71). El personaje no puede andar
   mientras entrena. ¿O se prefiere que andar fuera de la cinta lo baje?
5. **Paso 4 del tutorial** («entrena medio minuto y una bestia más rara deja de pesar demasiado»).
   Con 5 de `Speed` por segundo, 30 s dan 150: la `Rare` pasa de `tight` a `reach`; la `Epic` pasa de
   `heavy` a `tight` hacia los 657 (unos 131 s). Cumplirlo al pie de la letra pide 22 por segundo en el nivel
   0, que adelanta todo el ritmo. El plan deja 5 y el sprint 6 decide si el tutorial señala la `Rare`.
6. **Aspecto de los once niveles de la caminadora** ([tabla](#aspecto-de-la-caminadora-configtreadmilllooks)):
   pendiente del visto bueno, como las demás decisiones de identidad visual.
7. **El carro del renacimiento 2 llega en el sprint 4 y se juega en el 5.** El panel lo anuncia como
   recompensa («+ Cart»); `Cage` y `Suspension` siguen bloqueadas hasta R001-T062. ¿Se prefiere
   desbloquearlas ya con el carro concedido?
8. **Cierre del sprint sin teléfono de referencia.** Si sigue sin elegir, el nivel 3 y la medición
   de R001-T057 quedan pendientes otra vez. ¿Se cierra el sprint así, como el 2 y el 3?
9. **Siguen abiertas** la pregunta 3 del sprint 3 (texto de sesión movida, D68) y la 8 (banda de las
   mutaciones, D69).

**Pendiente de personas:** los tres desarrolladores leen este plan; con eso el alcance del sprint
queda fijado (criterio de R001-T045 que solo pueden cerrar ellos).

## Foco de revisión

Fallos que la spec implica y que ningún escenario ejerce. Cada uno tiene su prueba en la tarea
indicada.

1. **La bebida se acaba a mitad de un segundo de entrenamiento:** lo ganado se parte en el instante
   exacto; con 10 s con bebida y 10 s sin ella a 5 por segundo, 150. Pruebas en R001-T047 y R001-T048.
2. **Renacer con el mismo `opId` dos veces, o dos peticiones seguidas:** un solo renacimiento; la
   segunda, con otro `opId`, se rechaza con `needs_speed` (el `Speed` ya es 0) sin tocar nada. Prueba
   en R001-T050.
3. **Salir del juego entrenando:** lo ganado hasta salir se guarda, nada más; al volver no entrena.
   Prueba en R001-T048.
4. **Un perfil cargado con `rebirths` por encima de las filas de `Config.Rebirth`** (de una versión
   con R001-T051, servido por una que se publicó sin él): no se carga y queda intacto, como una
   versión nueva. Prueba en R001-T053.
5. **Renacer con un `Calm Kit` comprado y cargas por encima del máximo nuevo:** las cargas quedan en
   el máximo de nivel 0 (2), nunca por encima. Prueba en R001-T050.

## Valores de partida del sprint 4

«Spec» quiere decir que el número sale de la spec o de la guía; «partida» es un valor de partida del
constructor, que `docs/balance.md` recoge y el balance puede cambiar. Todos viven en `Config`; los de
`Config.Treadmill` y `Config.Rebirth` los escribe R001-T046 (C4).

### Entrenamiento (D71)

- `Training = { speed, at, rate, boostedUntil }`: `speed` es el `Speed` abonado en `at`; `rate`, lo
  que se gana por segundo sin bebida; hasta `boostedUntil` se gana `DrinkFactor × rate`. `at` y
  `boostedUntil` en `serverTime`.
- `speedAt(t, now) = t.speed + DrinkFactor × t.rate × max(0, min(now, t.boostedUntil) − t.at) +
  t.rate × max(0, now − max(t.at, t.boostedUntil))`. Con `now < at`, `t.speed`.
- Cada `TickSeconds` el servidor abona `speedAt(t, now)` en `profile.speed` y empieza un `Training`
  nuevo en `now`. Al bajarse, abona hasta ese instante.

### Caminadora (`Config.Treadmill`)

| Valor | Número | Origen |
|---|---|---|
| `Ladder` (escalones de la tienda) | 1, 2, 4, 8, 16 | Spec |
| `VipFactor` | 1,1 | Spec |
| `DrinkFactor`, `DrinkSeconds` | 2, 300 | Spec |
| `TickSeconds` | 1 | Spec (ficha de R001-T048) |
| `MountReach` (studs que se amplía el rectángulo de la caminadora por cada lado, para subir y seguir encima: de 6 × 10 a 10 × 14, sin llegar al punto de aparición, en `z = 5`) | 2 | Partida |

| Nivel (renacimientos) | `SpeedPerSecond` | `DrinkPrice` | Segundos de entrenamiento hasta el `Speed` del renacimiento siguiente |
|---|---|---|---|
| 0 | 5 | 2.000 | 400 |
| 1 | 8 | 15.000 | 1.125 |
| 2 | 12 | 50.000 | 1.667 |
| 3 | 18 | 150.000 | 2.222 |
| 4 | 27 | 400.000 | 2.778 |
| 5 | 40 | 1.000.000 | 3.250 |
| 6 | 60 | 2.500.000 | 3.667 (renacimiento 7, de R001-T051) |
| 7 a 10 (R001-T051) | 90, 135, 200, 300 | 6.000.000, 14.000.000, 32.000.000, 80.000.000 (el 10 no tiene renacimiento siguiente) | — |

Todo es partida salvo los factores. `gainPerSecond(level, ladder, vip, drink) = SpeedPerSecond ×
ladder × (VipFactor si vip) × (DrinkFactor si drink)`. Hasta el sprint 6, `ladder = 1` y `vip = false`.

Qué abre el `Speed` en `Meadow` (indicador desde el centro de cada banda a la zona de entrega de la
parcela 4, con `MovementRules.indicator` y los números de D54): `Meadow Snoozer` y `Dandy Dozer`,
`reach` desde 0; `Snorehorn`, `tight` hasta ≈ 141 y `reach` desde ahí (unos 28 s de entrenamiento
en el nivel 0); `Thundernap`, `heavy` hasta ≈ 657 (unos 131 s), `tight` hasta ≈ 1.171 y `reach` desde
ahí. Con
`Speed` 2.000 (`SpeedHalf`) se anda al doble; el tope sigue siendo 3 (`MaxFactor`).

### Renacimientos (`Config.Rebirth`)

| Renacimiento | `Speed` | Monedas | Carro | Origen |
|---|---|---|---|---|
| 1 | 2.000 | 20.000 | — | Partida |
| 2 | 9.000 | 150.000 | 1.º | Partida; carro: spec |
| 3 | 20.000 | 500.000 | — | Partida |
| 4 | 40.000 | 1.500.000 | 2.º | Partida; carro: spec |
| 5 | 75.000 | 4.000.000 | — | Partida |
| 6 | 130.000 | 10.000.000 | 3.º | Partida; carro: spec |
| 7 a 10 (R001-T051) | 220.000, 350.000, 550.000, 850.000 | 25 M, 60 M, 140 M, 320 M | 4.º en el 8, 5.º en el 10 | Partida; carros: spec |

Qué reinicia y qué conserva: spec y D21. `Validate` exige que el `Speed` y las monedas crezcan, que
sean enteros, que haya carro solo en renacimientos pares y que `Config.Treadmill` tenga un nivel por
renacimiento más el 0.

### Ritmo esperado (D73)

Modelo del plan: el bucle de `BalanceSim` (viaje, cobro, mejora más barata) con el `Speed` del
jugador en vez de `FixedSpeed`, 30 s de caminadora tras cada viaje, renacer en cuanto se puede y, con
las monedas ya reunidas, entrenar seguido hasta el `Speed` que falta; parcela 4, sin mutaciones (el
`BalanceSim` real las tira y puede adelantar unos segundos el cobro).

| Política | 1.er renacimiento | 2.º renacimiento | Bestias en el corral al 1.º / 2.º |
|---|---|---|---|
| 30 s de caminadora por viaje | **918 s (15,3 min)** | **2.433 s (40,5 min)** | 13 / 23 |
| 15 s por viaje | 1.080 s (18,0 min) | 2.719 s (45,3 min) | 17 / 30 |
| 60 s por viaje | 824 s (13,7 min) | 2.263 s (37,7 min) | 9 / 18 |

- **La primera mejora sigue antes de 3 min:** el jugador entrena 30 s después del primer viaje
  (`Speed` 150), la segunda entrega es ya una `Snorehorn` hacia los 123 s y la primera compra llega
  hacia los 124 s.
- **El ritmo rápido de después de la primera mejora** (R001-T043: todas las mejoras sin carro a los
  948 s) queda dentro del primer renacimiento: el jugador simulado las tiene todas al renacer a los
  918 s, y el renacimiento las devuelve a 0 salvo `Pen`. Los precios de D65 no cambian (D73).
- **Cada renacimiento tarda más que el anterior** (918, 1.515, 1.952, 2.717, 7.089 y 17.585 s del
  1.º al 6.º, solo `Meadow`). Del 3.º en adelante el corral ya está lleno (30) y el ritmo lo ponen
  las especies de `Meadow`; con `Swamp` y `Canyon` el sprint 5 los acorta.

### Aspecto de la caminadora (`Config.TreadmillLooks`)

Once aspectos, del nivel 0 al 10 (spec), de bloques con acentos de neón (D17), dentro del
rectángulo de 6 × 10 de `WorldLayout`. Partida, pendiente del visto bueno (pregunta 6).

| Nivel | `Frame` (RGB) | `Accent` (RGB, `Neon`) | `Stripes` | `RailHeight` |
|---|---|---|---|---|
| 0 | 90, 90, 100 | 120, 200, 255 | 0 | 2 |
| 1 | 70, 110, 170 | 80, 220, 255 | 1 | 2,2 |
| 2 | 60, 150, 110 | 90, 255, 160 | 1 | 2,4 |
| 3 | 160, 120, 60 | 255, 200, 60 | 2 | 2,6 |
| 4 | 150, 60, 60 | 255, 90, 90 | 2 | 2,8 |
| 5 | 120, 60, 160 | 200, 110, 255 | 3 | 3 |
| 6 | 40, 40, 50 | 255, 60, 200 | 3 | 3,2 |
| 7 | 30, 60, 90 | 60, 255, 255 | 4 | 3,4 |
| 8 | 200, 200, 210 | 255, 255, 120 | 4 | 3,6 |
| 9 | 20, 20, 20 | 255, 140, 0 | 5 | 3,8 |
| 10 | 255, 215, 0 | 255, 255, 255 | 6 | 4 |

`BeltColor` (todas): 35, 35, 40. `BeltSpeed` (studs por segundo de las marcas de la cinta en el
cliente): 8. Partida.

### Guardado (`Config.Persistence`, R001-T104)

| Valor | Número | Origen |
|---|---|---|
| `SaveGapSeconds` (hueco mínimo entre dos guardados de `saveSoon` de una sesión) | 6 | Partida: el límite de escritura por clave de DataStore; R001-T104 lo comprueba en la documentación |

### Interfaz (`Theme.Progress`, R001-T055)

| Valor | Número | Origen |
|---|---|---|
| `Counter` (contador de `Speed`) | el tamaño de `Theme.Panels.Counter`, debajo de él con 8 px de hueco | Partida |
| `PromptBottom` (px del borde inferior al botón `Train`/`Stop`, centrado) | 140 | Partida |
| `ConfirmSeconds` del renacimiento | `Theme.Panels.ConfirmSeconds` (3) | Ya en `Theme` |

Textos (inglés de EE. UU.): `Train`, `Stop`, `Energy Drink`, `{m}:{ss}` mientras dura, `Rebirth`,
`Speed {n} / {need}`, `Coins {n} / {need}`, `Treadmill level {n}`, `+ Cart`, `You lose`: `Speed`,
`Coins (bought ones too)`, `Coins on your pen`, `Upgrades (not Pen)`; `You keep`: `Beasts`,
`Pen space`, `Carts`, `Biomes`, `Passes`; confirmación `Sure? All your coins will be gone, bought
ones too.`; al máximo, `Max rebirths reached!`. En el cartel, `Rebirths: {n}`.

### Red (R001-T046)

| Acción | Argumentos | `rate` | `mutating` | Rechazos |
|---|---|---|---|---|
| `TreadmillMount` | ninguno | `{ 4, 2 }` | no | `carrying`, `too_far` |
| `TreadmillDismount` | ninguno | `{ 4, 2 }` | no | — (sin entrenar responde `ok`) |
| `BuyEnergyDrink` | ninguno | `{ 4, 2 }` | sí | `no_coins` |
| `Rebirth` | ninguno | `{ 2, 5 }` | sí | `max_rebirths`, `carrying`, `training`, `needs_speed`, `needs_coins`, en ese orden |

Todos responden `not_ready` sin perfil cargado (D48). Ritmos: partida.

### Claves de estado (R001-T046)

| Clave | Valor | La escribe |
|---|---|---|
| `speed` | número: el `Speed` abonado | `Treadmill` |
| `training` | `Progress.Training`; borrada sin entrenar | `Treadmill` |
| `drinkUntil` | número en `serverTime`; borrada sin bebida | `Treadmill` |
| `rebirths` | número | `Rebirth` |
| `carts` | número de carros (`RebirthRules.cartsFor`) | `Rebirth` |

### Atajos de desarrollo (`Config.DevTools`, R001-T048)

`SpeedPromptText = "Add 5,000 Speed"`, `TrialSpeed = 5000`, `SpeedPromptKey = Enum.KeyCode.M`,
`SpeedPromptGamepadKey = Enum.KeyCode.DPadRight` (fuera de `Config/Input`: E, Q, LeftShift, ButtonX,
ButtonY, ButtonL2, y de los otros dos avisos: B, N, DPadUp, DPadDown). Partida.

## Perfil versión 3 y su migración

| Campo | Versión 2 | Versión 3 | Valor nuevo |
|---|---|---|---|
| `version` | 2 | 3 | — |
| `createdAt`, `beasts`, `coins`, `uncollected`, `settledAt`, `upgrades` | sí | sí | — |
| `speed` | — | número finito ≥ 0 | 0 |
| `rebirths` | — | entero de 0 a `#Config.Rebirth.Steps` | 0 |
| `drinkUntil` | — | hora Unix del fin de la bebida; 0 = ninguna | 0 |

- **Migración 2 → 3** (`ProfileRules` `MIGRATIONS[2]`, R001-T046): pone cada campo nuevo solo si
  falta, así que repetirla no cambia nada. Los carros no se guardan (D74).
- **Fixtures:** `ProfileV1.luau` y `ProfileV2.luau` no se tocan; `ProfileV3.luau` (R001-T046) es lo
  que guarda la versión 3: el `ProfileV2` con `speed = 1234.5`, `rebirths = 1` y
  `drinkUntil = 1765501500`.
- **Validación** (R001-T053): `speed` y `drinkUntil` finitos y ≥ 0; `rebirths` entero de 0 a
  `#Config.Rebirth.Steps`; `coins` entero (aplazado «coins entero al cargar» del sprint 3: un saldo
  con decimales haría lanzar a `Wallet.change` al renacer). Un perfil que no pasa no se carga.
- **Ensayo** (R001-T053, con una persona y la precondición 1): leer por Open Cloud el perfil
  versión 2 de la cuenta de prueba, publicar, reiniciar servidores, entrar, entrenar, comprar la
  bebida, salir, leer `version == 3` con `speed` > 0 y `drinkUntil` > 0, volver en otro servidor y
  ver el mismo `Speed`. Nota en `trials/D74-migracion-perfil-v3.md`.
- **Vuelta atrás:** un servidor de la versión del lugar que publicó el sprint 3 o anterior rechaza un
  perfil versión 3 y lo deja intacto.

## Defectos del sprint 3: dónde cae cada uno

| Defecto (clase · origen) | Cae en | Motivo |
|---|---|---|
| bloqueante · T039 · ensayo D64 sin hacer | Precondiciones 1 y 2 | Lo hace una persona; R001-T053 encadena su ensayo detrás |
| bloqueante · T041, T042 · pantallas sin ver con pantalla | Precondición 3; se cierra en el nivel 1 con pantalla de R001-T057 | Pide una pantalla desbloqueada |
| bloqueante · T037, T042 · corral lleno dentro de la zona | Con el anterior | Igual |
| bloqueante · T044 · niveles 2 a 4, MicroProfiler, publicar con el lugar abierto | Precondiciones 3 y 4; se hace con el protocolo de R001-T057 | Personas |
| aplazado · T037 · guardado agrupado (`saveSoon`) | **R001-T104** (D75) | El sprint añade dos compras que guardan (bebida y renacimiento) |
| aplazado · T037 · `coins` entero al cargar | **R001-T053** | El renacimiento paga todo el saldo por `Wallet.change`, que lanza con decimales |
| aplazado · T037 · índice > 30 no vendible; `entriesOf` clona para contar; tablero de DevTools sin refresco | Sprint 7 (R001-T093) | Solo perfiles de `DevTools` versión 1 por encima de 30; coste de 30 entradas; solo Studio |
| aplazado · T038 · faltan pruebas de `Calm Kit` | **R001-T050** | El renacimiento devuelve el `Calm Kit` a 0 y su prueba cubre la compra y el tope |
| aplazado · T038 · `Validate` no comprueba `SoftGrip.Step × MaxLevel < 1` | **R001-T104** | Toca las mejoras y `Validate` |
| aplazado · T038 · `Pen.settle` tras el cobro; ayudante que sale a mitad del `Calm` | Sprint 5 (R001-T062) | `Trip` y el cobro no cambian en el sprint 4; crecen con los carros |
| aplazado · T041 · `PenShow.write` que lanza deja la parcela sin liberar | **R001-T054** | Toca `World` y `PenShow` |
| aplazado · T041 · pila de ~2 M sobre la placa, z-fighting, recrear al vender | Sprint 7 (R001-T095) | Pulido visual |
| aplazado · T042 · doble pulsación, `nothing_waiting` sin texto, estados inválidos, `CoinsCounter` conectado al fotograma | **R001-T055** | Hace las mismas piezas para el progreso |
| aplazado · T043 · ritmo tras la primera mejora | **R001-T056** y D73 | El renacimiento lo absorbe; los precios no cambian |
| aplazado · T043 · prueba de C17 | **R001-T056** | Toca la simulación |
| aplazado · T101 · `PivotTo` de `World.assign` salta D57 | **R001-T054** | Toca `World` |
| aplazado · T101 · Hazards cuenta un empujón ≤ 25 studs | Sprint 5 (R001-T063) | `Hazards` crece con el barro |
| aplazado · varios · menores `Final: minor (deferred)` | La tarea de este sprint que toque su archivo los lee y los cierra si caben; los demás siguen | — |
| aplazado · motor · cancelación del vigía no reproducida | R001-T057 mira el registro del servidor | — |

Del sprint 2 seguían para este sprint «Robustez del HUD del viaje» y el NaN de `SleepRules.lowest`
(plan-s3, «Aplazados»): pasan al sprint 5 (R001-T064), donde el HUD del viaje cambia con el carro.
Este sprint no lo toca.

## Líneas y dependencias

| Línea | Tareas, en orden |
|---|---|
| A | R001-T045, R001-T046, R001-T049, R001-T050, R001-T104, R001-T051 (`progresion-tardia`) |
| B | R001-T047, R001-T048, R001-T052, R001-T053, R001-T054 |
| C | R001-T055, R001-T056, R001-T057 |

| Tarea | Depende de | Cambio frente a `plan.md` |
|---|---|---|
| R001-T046 | R001-T045 | — |
| R001-T047 | R001-T046 | — |
| R001-T048 | R001-T047 | — |
| R001-T049 | R001-T046 | — |
| R001-T050 | R001-T049, R001-T048 | — |
| R001-T104 (nueva) | R001-T050, R001-T048 | Nueva |
| R001-T051 | R001-T050 | — |
| R001-T052 | R001-T046, R001-T048 | + R001-T048 (C10) |
| R001-T053 | R001-T052 | — |
| R001-T054 | R001-T053 | — |
| R001-T055 | R001-T046, R001-T047, R001-T049 | + R001-T047, + R001-T049 (C13) |
| R001-T056 | R001-T055, R001-T047, R001-T049, R001-T052 | − R001-T050, + R001-T047, + R001-T049, + R001-T052 (C14) |
| R001-T057 | R001-T056, R001-T054, R001-T051, R001-T104 | + R001-T104 (C15) |

R001-T046 entrega en tres commits; las líneas esperan a la entrega que necesitan: R001-T047 y
R001-T049 a la 1; R001-T048, R001-T050 y R001-T052 a la 2; R001-T055 a la 3.

Archivos que dos líneas podrían tocar, y quién los toca:

- `src/shared/Types/*.luau`, `Infra/Net/Actions.luau`, `Infra/StateKeys.luau`, los dos `Main` y los
  dos arneses: solo R001-T046.
- `src/shared/Config/Treadmill.luau` y `Config/Rebirth.luau`: R001-T046 y después R001-T051 (línea A).
- `Config/ValidateProgress.luau`: R001-T046 y después R001-T054 (los aspectos).
- `src/server/Services/Upgrades.luau`, `Pen/init.luau`: R001-T046 (rellenos), R001-T050 y R001-T104,
  todas en la línea A. `Trip/init.luau`: R001-T050; `Trip/Delivery.luau`: R001-T104.
- `src/server/Services/Treadmill.luau`: R001-T046, R001-T048 y R001-T104 (la bebida guarda con
  `saveSoon`), que espera a R001-T048.
- `src/server/Services/Persistence.luau`: R001-T046 (relleno de `saveSoon`) y R001-T104.
- `src/server/Services/Movement/init.luau`, `UI/World/WeightIndicator.luau`: solo R001-T052.
- `tests/balance/BalanceSim.luau`: R001-T052 y después R001-T056 (que depende de ella).
- `src/server/Services/World/`: solo R001-T054. `DevTools.luau`: R001-T046 y después R001-T048.
- `src/shared/Config/Validate.luau`: R001-T046 (la llamada a `ValidateProgress.all`) y después
  R001-T104 (`Soft Grip`); R001-T054 no lo toca.
- `src/client/UI/Hud/PanelButtons.luau`, `Controllers/EconomyControls/`: solo R001-T055.
- `docs/balance.md`: solo R001-T056.

---

### R001-T045 · Plan detallado del sprint 4

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T044 · **Recorte:** no
- **Conducta:** este documento.
- **Verificación:** autorrevisión de writing-plans hecha (al final de este archivo)

**Archivos:**
- Crear: `specs/001-lanzamiento/plan-s4.md`
- Modificar: `specs/001-lanzamiento/decisions.md` (D71 a D75 y la nota de D47),
  `specs/001-lanzamiento/plan.md` (líneas, fichas del sprint 4), `specs/001-lanzamiento/tasks.json`
  y `specs/001-lanzamiento/tasks.md` (R001-T104 y fichas corregidas)

- [x] **Paso 1:** leer el sprint 3 (código de `main` en `980d7b2`, decisiones, evidencia, balance) y
  escribir este plan.
- [x] **Paso 2:** registrar R001-T104 en `tasks.json` y `tasks.md` (en `plan.md`, en la tabla de
  líneas; su ficha vive aquí, como R001-T101 a R001-T103), corregir fichas y dependencias, y escribir
  D71 a D75.
- [x] **Paso 3:** autorrevisión de writing-plans.
- [x] **Paso 4: commit** `docs(001): plan detallado del sprint 4 (R001-T045)` (el hook corre la
  puerta rápida).
- [x] **Paso 5:** revisión con contexto limpio y commit de sus correcciones
  (`docs(001): hallazgos de la revisión del plan del sprint 4 (R001-T045)`).
- [x] **Paso 6:** subir el plan a Linear (hito `001·S4`, R001-T104 nueva, bloqueos nuevos) como pide
  `AGENTS.md`, y anotar aquí el identificador de la issue nueva. Hecho el 2026-12-13: R001-T104 es
  DESA-347; DESA-288 a DESA-300 actualizadas con la ficha y los bloqueos de este plan.
- [ ] **Paso 7:** los tres desarrolladores leen este plan; con eso el alcance del sprint queda
  fijado. **Pendiente: solo pueden hacerlo ellos.**

---

### R001-T046 · Contratos del sprint 4: acciones, claves de estado, tipos y módulos

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T045 · **Recorte:** no
- **Conducta:** declara todo lo que las tareas del sprint comparten, para que cada una toque solo sus
  archivos; hace el esquema del perfil versión 3 entero (C3) y escribe los dos `Config` del
  progreso con su validación (C4). Lo que crece de un servicio existe como relleno que cumple su
  tipo.
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores en la consola, salvo
  los cuatro avisos esperados de acciones sin manejador
- **Entregas:** tres commits, cada uno con la puerta completa y su revisión con contexto limpio antes
  del siguiente: (1) tipos, `Config`, validación, acciones, claves y perfil versión 3; (2) esqueletos
  de servidor, rellenos, `Main` del servidor y su arnés; (3) esqueletos de cliente, `App.screens`,
  `Main` del cliente y su arnés.

**Archivos:**
- Crear: `src/shared/Types/Progress.luau`, `src/shared/Config/Treadmill.luau`,
  `src/shared/Config/Rebirth.luau`, `src/shared/Config/ValidateProgress.luau`,
  `src/server/Services/Treadmill.luau`, `src/server/Services/Rebirth.luau`,
  `src/client/Controllers/ProgressControls.luau`, `src/client/Controllers/TreadmillView.luau`,
  `src/client/UI/Hud/SpeedCounter.luau`, `src/client/UI/Hud/TreadmillPrompt.luau`,
  `src/client/UI/Hud/EnergyDrinkButton.luau`, `src/client/UI/Panels/RebirthPanel.luau`,
  `tests/fixtures/ProfileV3.luau`, `tests/shared/Config/ValidateProgress.spec.luau`
- Modificar: `src/shared/Types/Context.luau`, `src/shared/Types/ClientContext.luau`,
  `src/shared/Types/Profile.luau`, `src/shared/Types/Economy.luau`,
  `src/shared/Infra/Net/Actions.luau`, `src/shared/Infra/StateKeys.luau`,
  `src/shared/Rules/ProfileRules.luau`, `src/shared/Config/Validate.luau`,
  `src/server/Services/Upgrades.luau`, `src/server/Services/Pen/init.luau`,
  `src/server/Services/Persistence.luau`, `src/server/Services/DevTools.luau`,
  `src/server/Main.server.luau`, `src/client/Main.client.luau`, `src/client/UI/App.luau`,
  `tests/server/ServerHarness.luau`, `tests/client/ClientHarness.luau`,
  `tests/shared/Infra/Net.spec.luau`, `tests/shared/Rules/ProfileRules.spec.luau`,
  `tests/client/UI/AppScreens.spec.luau`, y las pruebas que dan por hecho el perfil versión 2:
  `tests/server/Services/Persistence.spec.luau` (línea 250, `toEqual(profileV2())`),
  `tests/server/Services/PersistenceMigration.spec.luau` (línea 49, `version` 2) y el `PROFILE`
  versión 2 de `NetRouter.spec`, `NetRouterChecks.spec`, `PlayerSession.spec`,
  `PlayerStateSync.spec`, `PlayerStateSyncResend.spec` y `PlayerStateSyncSend.spec`

**Interfaces:**
- Produce `Types/Progress.luau`:
  ```luau
  -- Speed while a player trains, as a function of time (decision D71): `at` and `boostedUntil` are
  -- server time; until `boostedUntil` the player gains DrinkFactor times `rate`.
  export type Training = {
      read speed: number, read at: number, read rate: number, read boostedUntil: number,
  }
  -- Why a rebirth was refused, in the order the server checks (decision D73).
  export type RebirthRefusal = "max_rebirths" | "carrying" | "training" | "needs_speed" | "needs_coins"
  ```
- Produce en `Types/Economy.luau`: `CoinReason = "collect" | "sell" | "upgrade" | "dev" | "rebirth" | "drink"`.
- Produce en `Types/Profile.luau` el `Profile` versión 3 de la [tabla](#perfil-versión-3-y-su-migración):
  `speed: number`, `rebirths: number`, `drinkUntil: number`, cada uno con su línea de comentario.
- Produce en `ProfileRules`: `CURRENT_VERSION = 3`, la plantilla versión 3 y `MIGRATIONS[2] = toVersion3`.
- Produce `Config.Treadmill` y `Config.Rebirth` con las [tablas](#caminadora-configtreadmill) de los
  niveles 0 a 6 y los renacimientos 1 a 6:
  ```luau
  export type TreadmillLevel = { read SpeedPerSecond: number, read DrinkPrice: number }
  export type TreadmillConfig = {
      read Levels: { TreadmillLevel }, -- Levels[level + 1]
      read Ladder: { number }, read VipFactor: number, read DrinkFactor: number,
      read DrinkSeconds: number, read TickSeconds: number, read MountReach: number,
  }
  export type RebirthStep = { read Speed: number, read Coins: number, read Cart: boolean }
  export type RebirthConfig = { read Steps: { RebirthStep } } -- Steps[n] is rebirth n
  ```
- Produce `Config/ValidateProgress.luau` (devuelven la lista de problemas, como `Validate.species`):
  ```luau
  ValidateProgress.treadmill(config: Treadmill.TreadmillConfig): { string }
  ValidateProgress.rebirth(config: Rebirth.RebirthConfig, treadmill: Treadmill.TreadmillConfig): { string }
  ```
  `treadmill`: al menos un nivel; `SpeedPerSecond` y `DrinkPrice` finitos, > 0 y crecientes nivel a
  nivel; `Ladder` exactamente `{ 1, 2, 4, 8, 16 }`; `VipFactor` y `DrinkFactor` > 1; `DrinkSeconds`,
  `TickSeconds` y `MountReach` > 0. `rebirth`: `Speed` y `Coins` enteros, > 0 y crecientes; `Cart`
  solo en renacimientos pares; `#treadmill.Levels == #config.Steps + 1`. `ValidateProgress.all(): { string }` las concatena y
  `Validate.all` la llama (una línea en `Validate.luau`); R001-T054 añade los aspectos dentro de
  `ValidateProgress.all`, sin tocar `Validate.luau`.
- Produce en `Actions` las cuatro de la [tabla de red](#red-r001-t046), con `args = {}`.
- Produce en `StateKeys` las cinco [claves](#claves-de-estado-r001-t046).
- Produce en `Types/Context.luau` (firmas exactas; los rellenos entre paréntesis). Cada tipo de
  servicio, los de antes incluidos, se escribe `ServerModule & { … }` con solo sus campos propios:
  - `TreadmillService = ServerModule & { read speedOf: (session: Session) -> number, read levelOf: (session: Session) -> number, read isTraining: (session: Session) -> boolean, read resetSpeed: (session: Session) -> (), read addSpeed: (session: Session, amount: number) -> (), read TrainingChanged: Signal<Session, boolean> }`
    (`speedOf` y `levelOf` reales: `profile.speed` y `profile.rebirths`, 0 sin perfil; rellenos:
    `false`, nada, nada; señal real). `addSpeed` lanza con un `amount` que no es un número > 0 y finito.
  - `RebirthService = ServerModule & { read rebirthsOf: (session: Session) -> number, read cartsOf: (session: Session) -> number, read Rebirthed: Signal<Session, number> }`
    (`rebirthsOf` real; relleno de `cartsOf`: 0; señal real).
  - `UpgradesService` + `read restore: (session: Session, levels: Economy.UpgradeLevels) -> ()`
    (relleno: nada).
  - `PenService` + `read resetCoins: (session: Session) -> ()` (relleno: nada).
  - `PersistenceService` + `read saveSoon: (session: Session) -> boolean` (relleno: llama a
    `saveNow`; R001-T104 lo agrupa).
  - `DevToolsService` + `read addSpeed: (player: Player) -> Result.Result<number>` (relleno:
    `Result.fail("disabled")`; lo llena R001-T048).
  - `ServerContext.Treadmill` y `.Rebirth`, después de `Trip`.
- Produce en `Types/ClientContext.luau`:
  - `ProgressControlsController = { name, init, start, speed: () -> number, speedAt: (now: number) -> number, training: () -> Progress.Training?, rebirths: () -> number, carts: () -> number, drinkUntil: () -> number?, mount: () -> (), dismount: () -> (), buyDrink: () -> (), rebirth: () -> (), SpeedChanged: Signal<number>, TrainingChanged: Signal<Progress.Training?>, RebirthsChanged: Signal<number>, DrinkChanged: Signal<number?>, Refused: Signal<string> }`
    (rellenos: 0, 0, `nil`, 0, 0, `nil` y nada; señales reales; lo llena R001-T055).
  - `TreadmillViewController = ClientModule` (lo llena R001-T054).
  - `PanelName = "Pen" | "Upgrades" | "FullPen" | "Rebirth"`.
  - `ClientContext.ProgressControls` (después de `EconomyControls`) y `.TreadmillView` (después de
    `PenView`).
- Produce el orden de arranque. Servidor: `PlayerSession`, `PlayerInput`, `NetRouter`,
  `PlayerStateSync`, `Persistence`, `Wallet`, `Upgrades`, `Movement`, `World`, `Hazards`, `Beasts`,
  `Pen`, `Trip`, `Treadmill`, `Rebirth`, `DevTools` (16). Cliente: `NetClient`, `ClientState`,
  `Input`, `BeastView`, `Carry`, `TripControls`, `EconomyControls`, `ProgressControls`,
  `PanelControls`, `PenView`, `TreadmillView`, `Effects`, `Audio`, `App` (14). `ServerHarness` añade
  `Treadmill` y `Rebirth` a su `BOOT_ORDER` y a su catálogo, tras `Trip`; `ClientHarness`, los dos
  controladores nuevos.
- Produce en `App.screens`, capa `hud`, después de `WelcomeBack`: `SpeedCounter`, `TreadmillPrompt` y
  `EnergyDrinkButton`; capa `panel`, después de `FullPenPrompt` y antes de `Toasts`: `RebirthPanel`.
  Cada `build` monta hoy un `Frame` vacío con su nombre (`Layers.frame`).

- [ ] **Paso 1: compactar `Types/Context.luau`:** cada tipo de servicio pasa a
  `ServerModule & { … }` sin sus tres campos de ciclo de vida, y `PlayerInputService` sigue siendo
  `ServerModule`. Correr `lune run tools/check`. Expected: `check: 6 steps passed`, sin cambios de
  conducta, y el archivo por debajo de 260 líneas. Si el analizador nuevo rechazara la intersección
  en algún uso, se deja ese servicio como registro completo y se anota en la nota de la tarea.
- [ ] **Paso 2: pruebas que fallan.**
  - `Net.spec`: `it("declares TreadmillMount, TreadmillDismount, BuyEnergyDrink and Rebirth with their rate")`:
    las cuatro aceptan `{}` y rechazan `{ level = 1 }`; `TreadmillMount` y `TreadmillDismount` con
    `mutating == false` y `rate` `{ 4, 2 }`; `BuyEnergyDrink` con `mutating == true` y `{ 4, 2 }`;
    `Rebirth` con `mutating == true` y `{ 2, 5 }`.
  - `ProfileRules.spec`:
    `it("template is version 3 with Speed, rebirths and drink at 0")` (sustituye a la de la versión 2);
    `it("migrates a version 2 profile to version 3 and keeps everything it had")`: con `ProfileV2()`,
    `version == 3`, las mismas dos bestias, `coins == 250`, `uncollected == 37.5`,
    `settledAt == 1765501200`, `upgrades.Pen == 1`, `upgrades.Feeder == 2`, y `speed`, `rebirths` y
    `drinkUntil` a 0;
    `it("migrates a version 1 profile straight to version 3")` (`ProfileV1()`: `version == 3`,
    `coins == 0`, `speed == 0`);
    `it("keeps a version 3 field that a version 2 profile already had")` (`ProfileV2()` con
    `speed = 40`: migra con `speed == 40`);
    `it("returns a version 3 profile as it was saved, in the same table")` con `ProfileV3()`.
    Con `CURRENT_VERSION = 3` se rompen las pruebas que pasan sus propias migraciones desde la
    versión 1 («leaves the table as it came when a migration throws…» y «returns what the migration
    made…»): se reescriben con el perfil en `version = 2` y el paso propio en `[2]`, esperando
    `version = 3`. Las que esperan `version == 2` del perfil migrado pasan a 3, y «returns a version
    2 profile as it was saved» (línea 40) desaparece: la sustituye la de `ProfileV3`.
  - Las pruebas que dan por hecho la versión 2 (lista de archivos): los seis `PROFILE` de prueba pasan
    a `version = 3` con `speed = 0`, `rebirths = 0` y `drinkUntil = 0` (el tipo los exige y la puerta
    analiza `tests/`); `PersistenceMigration.spec` espera `version` 3; en `Persistence.spec` la línea
    250 pasa a `toEqual(ProfileRules.migrate(profileV2()))`, en el sitio, sin crecer de 299 líneas.
  - `ValidateProgress.spec`: `it("passes the game's own Treadmill and Rebirth")`;
    `it("refuses a level that gains no more than the one before")` (copia con el nivel 2 a 8);
    `it("refuses a ladder other than 1, 2, 4, 8 and 16")` (`{ 1, 2, 4, 8 }`);
    `it("refuses rebirth requirements that do not grow")` (el 3 con `Coins = 150000`);
    `it("refuses a cart on an odd rebirth")`;
    `it("refuses a treadmill without one level per rebirth plus level 0")` (seis niveles y seis pasos).
  - `AppScreens.spec`: `it("registers the progress HUD after the economy HUD and the rebirth panel before the toasts")`:
    los nombres de `App.screens` contienen en este orden `WelcomeBack`, `SpeedCounter`,
    `TreadmillPrompt`, `EnergyDrinkButton`, `FullPenPrompt`, `RebirthPanel` y `Toasts`.
- [ ] **Paso 3: correr** `jest-roblox --backend studio-cli --testPathPattern "Net.spec|ProfileRules.spec|ValidateProgress|AppScreens"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 4: implementar** tipos, `Config`, validación, acciones, claves, plantilla y migración,
  `ProfileV3`, los esqueletos con sus rellenos, los dos `Main`, `App.screens` y los dos arneses.
- [ ] **Paso 5: correr** `lune run tools/check`. Expected: `check: 6 steps passed`;
  `Types/Context.luau`, `Types/ClientContext.luau` y `ServerHarness.luau` por debajo de 300 líneas.
  Si `ClientContext.luau` (258) pasa de 300 con `ProgressControlsController`, sus controladores se
  compactan como el paso 1 hace con `Context.luau` (`ClientModule & { … }`).
  Los pasos 2 a 5 se hacen una vez por entrega, con las pruebas y los archivos de esa entrega.
- [ ] **Paso 6:** Play en Studio con un cliente. Expected: `server started with 16 modules`,
  `client started with 14 modules` y, como únicos avisos, uno de `NetRouter` por cada una de
  `TreadmillMount`, `TreadmillDismount`, `BuyEnergyDrink` y `Rebirth`.
- [ ] **Paso 7: commits**, uno por entrega, cada uno revisado antes del siguiente:
  `feat(001): tipos, configuración y perfil versión 3 del sprint 4 (R001-T046)`,
  `feat(001): esqueletos de la caminadora y del renacimiento (R001-T046)` y
  `feat(001): esqueletos de cliente y pantallas del progreso (R001-T046)`.
  Ninguna de estas ramas se publica en staging antes del paso 6 de R001-T053.

---

### R001-T047 · TreadmillRules: Speed por segundo y multiplicadores

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T046 · **Recorte:** no
- **Conducta:** cuánto `Speed` gana un jugador y su `Speed` mientras entrena, como funciones puras
  (D71, D72).
- **Escenarios:** E13, E17 (la regla del escalón)
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Crear: `src/shared/Rules/TreadmillRules.luau`, `tests/shared/Rules/TreadmillRules.spec.luau`

**Interfaces:**
- Consume `Config.Treadmill` y `Types/Progress` (R001-T046).
- Produce, todas puras:
  ```luau
  TreadmillRules.gainPerSecond(level: number, ladder: number, vip: boolean, drinkActive: boolean): number
  TreadmillRules.speedAt(training: Progress.Training, now: number): number
  TreadmillRules.extendDrink(drinkUntil: number, now: number): number -- max(drinkUntil, now) + DrinkSeconds
  TreadmillRules.drinkPrice(level: number): number
  ```
  `gainPerSecond` y `drinkPrice` lanzan con un nivel sin fila (negativo, no entero o desde
  `#Levels`); `gainPerSecond`, con un escalón que no está en `Ladder`. `speedAt` sigue la
  [fórmula](#entrenamiento-d71).

- [ ] **Paso 1: pruebas que fallan.**
  - `it("gains 5 a second at level 0 and 60 at level 6")`: `gainPerSecond(0, 1, false, false) == 5`,
    `gainPerSecond(6, 1, false, false) == 60`.
  - `it("multiplies by the ladder step, by 1.1 with VIP and by 2 with the drink")`:
    `gainPerSecond(0, 4, false, false) == 20` (E17: ×4); `gainPerSecond(3, 2, true, true)` ≈ 79,2.
  - `it("refuses a ladder step that is not 1, 2, 4, 8 or 16")` (0, 3 y 32 lanzan).
  - `it("refuses a level without a row")` (−1, 1,5 y `#Config.Treadmill.Levels` lanzan).
  - `it("adds rate per second since the last credit")`:
    `speedAt({ speed = 100, at = 10, rate = 5, boostedUntil = 0 }, 20) == 150`.
  - `it("doubles the gain until the drink runs out, also inside a second")`:
    `speedAt({ speed = 100, at = 10, rate = 5, boostedUntil = 15 }, 20) == 175`;
    `speedAt({ speed = 0, at = 0, rate = 5, boostedUntil = 100 }, 30) == 300`;
    `speedAt({ speed = 0, at = 0, rate = 5, boostedUntil = 10 }, 20) == 150` (foco 1).
  - `it("never gives less than the speed it started from")`: con `now < at`, `speed`.
  - `it("extends a running drink from its end and a new one from now")`:
    `extendDrink(0, 1000) == 1300`, `extendDrink(1200, 1000) == 1500`.
  - `it("prices the drink by the level of the treadmill")`: `drinkPrice(0) == 2000`,
    `drinkPrice(6) == 2500000`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "TreadmillRules"`.
  Expected: FAIL, el módulo no existe.
- [ ] **Paso 3: implementar** `TreadmillRules`.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`, con la prueba
  por módulo de `Rules` cumplida.
- [ ] **Paso 5: commit** `feat(001): TreadmillRules (R001-T047)`.

---

### R001-T048 · Servicio de la caminadora y Energy Drink

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T047 · **Recorte:** no
- **Conducta:** entrenar en la caminadora propia con un único ciclo de 1 s para todos (D71), y la
  bebida (D72). Añade el atajo de `DevTools` para el `Speed` (C7).
- **Escenarios:** E13, E09
- **Verificación:** `lune run tools/check` completo; Play con dos clientes (una persona): cada uno
  entrena en la suya, el otro no puede subir a la ajena, y los dos ven correr al que entrena (con
  R001-T054; antes, solo el estado)

**Archivos:**
- Modificar: `src/server/Services/Treadmill.luau`, `src/server/Services/DevTools.luau`,
  `src/shared/Config/DevTools.luau`, `tests/server/Services/DevTools.spec.luau`
- Crear: `tests/server/Services/Treadmill.spec.luau`, `tests/server/Services/TreadmillDrink.spec.luau`

**Interfaces:**
- Consume `TreadmillRules` (R001-T047), `Wallet.change`, `Trip.cargoOf`, `Trip.BeastLoaded`,
  `Movement.positionOf/teleport`, `World.plotOf`, `WorldLayout.plot(i).treadmill/treadmillSize`,
  `WorldLayout.inRectangle`, `Persistence.saveSoon`, `deps.humanoidEvents.onJumped`,
  `deps.wallTime` (`assert` en `init`, como `Pen`).
- Llena `TreadmillService` (R001-T046). Estado por sesión: el `Training` en curso o nada, el fin de
  la bebida en `serverTime` y lo que para la escucha del salto. Al estar lista la sesión publica
  `speed` y, si `profile.drinkUntil > wallTime()`, `drinkUntil = serverNow + (profile.drinkUntil −
  wallNow)`.
- Maneja `TreadmillMount` (D71: `not_ready`, `carrying`, `too_far`; ya entrenando, `ok`; aceptado:
  `Movement.teleport` al centro de la cinta conservando la altura, con `CFrame.new(x, y, z)`, que
  mira a la plaza; `Training` nuevo con `rate = gainPerSecond(levelOf, 1, false, false)`; publica
  `training`; `TrainingChanged(session, true)`), `TreadmillDismount` (abona y para; `ok` también sin
  entrenar) y `BuyEnergyDrink` (cobra `drinkPrice(levelOf)` por `Wallet.change(session, −precio,
  "drink")`, `no_coins` si no llega; `profile.drinkUntil = wallNow + (extendDrink(serverUntil,
  serverNow) − serverNow)`; publica `drinkUntil`; si entrena, abona y empieza un `Training` con el
  `boostedUntil` nuevo; `saveSoon`).
- El bucle: cada `TickSeconds` por `deps.clock`, con `debug.profilebegin("Treadmill")`, abona a cada
  sesión que entrena y la baja si su posición sale del rectángulo ampliado o no tiene personaje.
  También baja al jugador, abonando antes, en `Trip.BeastLoaded`, al saltar
  (`deps.humanoidEvents.onJumped`), al morir (`deps.humanoidEvents.onDied`), cuando llega un personaje
  nuevo (`CharacterAdded`) y en `SessionClosing`. Las dos escuchas del `Humanoid` se abren al montar y
  se paran al bajar.
  Una sesión que lanza en el bucle se cuenta (`Log.count("Treadmill", "tick_failed")`) y no para a
  las demás, como `Movement`.
- `resetSpeed(session)`: para sin abonar, `profile.speed = 0`, publica `speed`. `addSpeed(session,
  amount)`: si entrena, abona primero; suma, publica y, si entrena, empieza un `Training` nuevo desde
  el valor sumado, para que el abono siguiente no lo pise. `DevTools.addSpeed(player)`: `Treadmill.addSpeed(session, TrialSpeed)` y
  devuelve el `Speed` nuevo; un tercer aviso en el escenario con los [valores](#atajos-de-desarrollo-configdevtools-r001-t048).
- Hasta el sprint 6 el escalón es 1 y no hay VIP: dos constantes del módulo, como `NO_BONUS` en `Pen`.

- [ ] **Paso 1: pruebas que fallan.** El primer jugador entra en la parcela 1 (caminadora en
  `x = −161`, `z = 15`).
  - `Treadmill.spec`:
    `it("puts a player who mounts their own treadmill on its belt")`: entra en `(−161, 3, 12)`,
    `TreadmillMount` da `ok`, `isTraining == true`, la posición es `(−161, 3, 15)`, `training` llega
    con `speed = 0`, `rate = 5` y `at = h.clock:now()`, y `TrainingChanged` se disparó con `true`;
    `it("refuses another player's treadmill and a spot too far from the own one (E09)")`: en
    `(−115, 3, 15)` (la de la parcela 2), en `(−161, 3, 27)` y en `(−161, 3, 22.5)` (medio stud fuera del
    rectángulo ampliado), `too_far`, sin entrenar y `speedOf == 0`;
    `it("refuses a player who carries a beast")` (con `FakeTrip` en lugar de `Trip` y
    `setLoad(session, { weight = 8, restless = false })`: `carrying`);
    `it("gains 5 Speed a second at level 0 without pressing anything")`: monta,
    `ServerHarness.run(h, 10)`, `TreadmillDismount`: `speedOf` ≈ 50 y la clave `speed` igual;
    `it("credits every player who trains in one loop")`: dos jugadores 4 s, 20 cada uno; un tercero
    al lado sin montar, 0;
    `it("stops training on a jump, off the treadmill and on loading a beast")` (tres casos:
    `ServerHarness.jump`; `moveTo` a 20 studs y un ciclo; `Trip.BeastLoaded:Fire(session, "b1")`):
    `isTraining == false` y `training` borrada;
    `it("stops training when the character dies or is replaced")` (`ServerHarness.die`; y
    `h.players:spawn(player)` con un personaje nuevo): sin entrenar y sin ganar nada después;
    `it("keeps Speed added by DevTools while training")` (monta, 2 s, `addSpeed(session, 100)`, 2 s,
    baja: ≈ 120);
    `it("keeps what was gained when the player leaves and gains nothing while away")` (foco 3):
    monta, 5 s, sale; el perfil guardado tiene `speed` ≈ 25; vuelve tras `run(h, 100)`: `speedOf`
    ≈ 25 y `isTraining == false`;
    `it("gains 12 a second with two rebirths")` (perfil sembrado con `rebirths = 2`).
  - `TreadmillDrink.spec`:
    `it("charges 2,000 coins for a drink through Wallet and doubles the gain")`: con 2.500 monedas,
    `BuyEnergyDrink` da `ok`, saldo 500, `CoinsChanged` con motivo `drink`, `drinkUntil` llega con
    `h.clock:now() + 300`; 10 s entrenando dan 100;
    `it("adds 300 s to the end of a drink that runs")`: con 4.500 monedas, otra a los 100 s deja el
    fin en `inicio + 600`;
    `it("refuses a drink without the coins and changes nothing")` (`no_coins`, saldo igual);
    `it("splits the gain where the drink runs out")` (foco 1): bebida, `run(h, 290)`, monta, 20 s:
    `speedOf` ≈ 150;
    `it("keeps running while away (D72)")`: bebida, sale, vuelve tras 400 s: sin `drinkUntil` y el
    perfil con `drinkUntil == wall de la compra + 300`;
    `it("buys once for a repeated opId")` (`h.ctx.NetRouter.dispatch` dos veces con el mismo `opId`:
    saldo 500).
  - `DevTools.spec`: `it("adds 5,000 Speed to the player's profile")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "Treadmill|DevTools"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar** el servicio, las tres acciones, el bucle y el atajo.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`; `DevTools.spec`
  por debajo de 300 líneas.
- [ ] **Paso 5:** Play en Studio con un cliente (agente): `execute_luau` con `DevTools.addSpeed` y
  `NetRouter.dispatch` de `TreadmillMount`; leer `WalkSpeed`, la posición y las claves. Expected:
  el personaje en la cinta y `speed` subiendo 5 por segundo. Con dos clientes (una persona): E09
  desde el cliente que no es dueño.
- [ ] **Paso 6: commit** `feat(001): caminadora propia y Energy Drink (R001-T048)`.

---

### R001-T049 · RebirthRules: requisitos, qué reinicia y qué conserva

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T046 · **Recorte:** no
- **Conducta:** el renacimiento como funciones puras (D73, D74).
- **Escenarios:** E14, E15 (la concesión del carro)
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Crear: `src/shared/Rules/RebirthRules.luau`, `tests/shared/Rules/RebirthRules.spec.luau`

**Interfaces:**
- Consume `Config.Rebirth`, `Types/Profile`, `Types/Progress`.
- Produce, todas puras:
  ```luau
  RebirthRules.next(rebirths: number): Rebirth.RebirthStep? -- nil once every rebirth is done
  RebirthRules.canRebirth(profile: Profile): (boolean, Progress.RebirthRefusal?) -- max_rebirths, needs_speed, needs_coins
  RebirthRules.apply(profile: Profile, now: number): Profile
  RebirthRules.cartsFor(rebirths: number): number
  ```
  `apply` devuelve un perfil nuevo (copia profunda; el de entrada no cambia) con `speed = 0`,
  `coins = 0`, `uncollected = 0`, `settledAt = now`, todas las mejoras a 0 salvo `Pen`, y
  `rebirths + 1`; el resto, también un campo que el tipo aún no tenga, se copia tal cual. Lanza si
  `canRebirth` es falso. `now` es hora Unix (`deps.wallTime`). Con `carrying` y `training` decide el
  servicio: no están en el perfil.

- [ ] **Paso 1: pruebas que fallan.**
  - `it("asks for the Speed and the coins of the next rebirth")`: `next(0)` es
    `{ Speed = 2000, Coins = 20000, Cart = false }`; `next(#Config.Rebirth.Steps) == nil`.
  - `it("refuses without enough Speed, then without enough coins")`: plantilla con `speed = 1999` y
    `coins = 20000` → `false, "needs_speed"`; `speed = 2000`, `coins = 19999` → `needs_coins`;
    `2000`/`20000` → `true`.
  - `it("refuses once every rebirth is done, whatever the Speed and the coins")`:
    `rebirths = #Config.Rebirth.Steps` → `max_rebirths` (escrita sin número fijo: vale con y sin
    R001-T051).
  - `it("resets Speed, coins, coins on the pen and every upgrade but Pen (E14)")`: perfil con
    `speed = 2500`, `coins = 20500`, `uncollected = 300`, `settledAt = 1765000000`, `upgrades =
    { Pen = 2, Feeder = 3, CalmKit = 1, SoftGrip = 2, Cage = 0, Suspension = 0 }`, 12 bestias (una
    `Golden`) y `drinkUntil = 1765000300`; `apply(p, 1765000600)` da `speed == 0`, `coins == 0`,
    `uncollected == 0`, `settledAt == 1765000600`, `upgrades == { Pen = 2, todo lo demás 0 }`,
    `rebirths == 1`, las mismas 12 bestias en el mismo orden, `drinkUntil == 1765000300` y el mismo
    `createdAt`.
  - `it("keeps what it does not reset, also a field a later version adds")` (el perfil con
    `tutorialStep = 3` añadido con un molde: sigue en 3).
  - `it("returns a new profile and leaves the given one untouched")` (entrada congelada a fondo).
  - `it("throws for a profile that cannot rebirth")`.
  - `it("counts one cart for every rebirth with a cart done (D74)")`: `cartsFor` de 0, 1, 2, 3, 4 y
    6 da 0, 0, 1, 1, 2 y 3.
  - `it("gives the first cart on the second rebirth (E15)")`: `cartsFor(apply(p1, now).rebirths) == 1`
    con `p1` en `rebirths = 1`, `speed = 9000`, `coins = 150000`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "RebirthRules"`.
  Expected: FAIL, el módulo no existe.
- [ ] **Paso 3: implementar** `RebirthRules`.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5: commit** `feat(001): RebirthRules (R001-T049)`.

---

### R001-T050 · Servicio de renacimiento

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T049, R001-T048 · **Recorte:** no
- **Conducta:** aplica el renacimiento en un bloque sin esperas y lo guarda (D73). Recoge el aplazado
  «faltan pruebas de `Calm Kit`» del sprint 3.
- **Escenarios:** E14, E15 (en parte)
- **Verificación:** `lune run tools/check` completo; recorrido en Play: renacer y comprobar cada
  punto de E14

**Archivos:**
- Modificar: `src/server/Services/Rebirth.luau`, `src/server/Services/Upgrades.luau`,
  `src/server/Services/Pen/init.luau`, `src/server/Services/Trip/init.luau`
- Crear: `tests/server/Services/Rebirth.spec.luau`, `tests/server/Services/RebirthKeeps.spec.luau`

**Interfaces:**
- Consume `RebirthRules` (R001-T049), `Wallet.balanceOf/change`, `Treadmill.isTraining/resetSpeed`
  (R001-T048), `Trip.cargoOf`, `Persistence.saveNow`.
- Llena `RebirthService`: publica `rebirths` y `carts` al estar lista la sesión; `cartsOf =
  RebirthRules.cartsFor(rebirthsOf)`. Maneja `Rebirth`: `not_ready`; `max_rebirths` si
  `RebirthRules.next` es `nil`; `carrying` con carga; `training` si entrena; después
  `RebirthRules.canRebirth`. Aceptado, sin ceder: calcula `expected = RebirthRules.apply(profile,
  wallTime())` y, en este orden, `Wallet.change(session, −saldo, "rebirth")`,
  `Upgrades.restore(session, expected.upgrades)`, `Treadmill.resetSpeed(session)`,
  `Pen.resetCoins(session)`, `profile.rebirths = expected.rebirths`, publica `rebirths` y `carts`,
  `Rebirthed:Fire(session, rebirths)` y `Persistence.saveNow`; devuelve `ok(rebirths)`.
- Llena `Upgrades.restore(session, levels)`: escribe los seis niveles, publica `upgrades`; no dispara
  `UpgradeBought`.
- Llena `Pen.resetCoins(session)`: deja el corral con 0 monedas en este instante y al ritmo de ahora
  (`Ledger.write` con `Ledger.make(0, Ledger.now(), rateFor(…))`), dispara `PenChanged`.
- `Trip/init.luau` escucha `ctx.Rebirth.Rebirthed` y llama a `Calm.refill` (cargas al máximo del
  `Calm Kit` nuevo, foco 5), tolerando un `ctx.Rebirth` ausente (contexto 2).

- [ ] **Paso 1: pruebas que fallan.** Perfil sembrado `E14_PROFILE`: el de la prueba de E14 de
  R001-T049 (12 bestias de `meadow_common`, una `Golden`).
  - `Rebirth.spec`:
    `it("rebirths in one block: the profile ends as RebirthRules.apply says (E14)")`: `Rebirth` da
    `ok(1)`; cada campo del perfil es igual al de `RebirthRules.apply(antes, h.wallNow())`; claves
    `coins` 0, `speed` 0, `upgrades` con `Pen = 2` y el resto 0, `uncollected.value` 0, `rebirths`
    1, `carts` 0; `Treadmill.levelOf == 1`; `Rebirthed` una vez con `(session, 1)`;
    `h.store:active("Player_1").saves` sube en 1;
    `it("refuses without the Speed or the coins, carrying or training, and changes nothing")`:
    `speed = 1999` → `needs_speed`; `coins = 19999` → `needs_coins`; montado → `training`; con
    `FakeTrip` y carga → `carrying`; en cada caso el perfil guardado es igual al de antes;
    `it("refuses once every rebirth is done")` (`rebirths = #Steps`, `max_rebirths`);
    `it("rebirths once for a repeated opId and refuses a second request with needs_speed")` (foco 2:
    el mismo `opId` devuelve `ok(1)` otra vez y `rebirths` sigue en 1; otro `opId` justo después da
    `needs_speed` y el perfil no cambia);
    `it("gives the first cart on the second rebirth (E15)")`: `rebirths = 1`, `speed = 9000`,
    `coins = 150000` → `carts` 1.
  - `RebirthKeeps.spec`:
    `it("keeps the beasts, the pen size and a running drink")`: 12 bestias, `penCapacity` 20,
    `drinkUntil` igual;
    `it("keeps the pen making coins at the rate without Feeder")`: con las 12 bestias de
    `E14_PROFILE` (13 monedas por segundo) y `Feeder = 3`, el ritmo de `uncollected` pasa de 16,9 a
    13;
    `it("a Calm Kit bought gives a charge at once, never above 5, and a rebirth brings them to 2")`
    (foco 5): tres `BuyUpgrade { name = "CalmKit" }` dan 3, 4 y 5 cargas; renacer deja
    `calmCharges` 2.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "Rebirth"`. Expected:
  FAIL en las nuevas.
- [ ] **Paso 3: implementar** el servicio, `Upgrades.restore`, `Pen.resetCoins` y la escucha de
  `Trip`.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`;
  `Pen/init.luau` y `Trip/init.luau` por debajo de 300 líneas.
- [ ] **Paso 5:** Play en Studio (agente): `execute_luau` con `DevTools.addSpeed` y monedas hasta los
  requisitos, `NetRouter.dispatch` de `Rebirth`; leer el perfil y las claves y comprobar cada punto
  de E14. Anotar lo leído en la nota de la tarea.
- [ ] **Paso 6: commit** `feat(001): renacimiento en un bloque (R001-T050)`.

---

### R001-T104 · Guardado agrupado y tope de Soft Grip

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T050, R001-T048 · **Recorte:** no
- **Conducta:** recoge del sprint 3 «Guardado agrupado (saveSoon) en Persistence» (D75) y el
  `Validate` de `Soft Grip` de «Bordes de las mejoras».
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Modificar: `src/server/Services/Persistence.luau`, `src/shared/Config/Persistence.luau`,
  `src/server/Services/Pen/init.luau`, `src/server/Services/Upgrades.luau`,
  `src/server/Services/Trip/Delivery.luau`, `src/server/Services/Treadmill.luau`,
  `src/shared/Config/Validate.luau`, `tests/shared/Config/Validate.spec.luau`
- Crear: `tests/server/Services/PersistenceSaveSoon.spec.luau`

**Interfaces:**
- Llena `Persistence.saveSoon(session): boolean` (D75): `false` sin perfil activo; guarda si el
  último guardado de la sesión fue hace `SaveGapSeconds` o más por `deps.clock`; si no, marca uno
  pendiente, que el bucle de `Persistence` en `deps.frame` hace al cumplirse el plazo. `saveNow`
  anota la hora del último guardado. Lo pendiente se olvida al cerrarse la sesión (ProfileStore guarda
  al soltar el perfil).
- `Config.Persistence.SaveGapSeconds = 6`. Antes de fijarlo, se comprueba en la documentación de
  DataStore (skill `rbx-docs-search`) el límite de escritura por clave; si es otro, se usa ese y la
  nota lo dice.
- Pasan a `saveSoon`: `Pen.sell`, la entrega y `ResolveFullPen` de `Trip/Delivery`, `Upgrades.buy` y
  `BuyEnergyDrink`. `Rebirth` sigue con `saveNow`.
- `Validate.upgrades` comprueba además `SoftGrip.Step × MaxLevel < 1`, junto a `capacityProblems`
  (`Validate.luau` sigue por debajo de 300 líneas; si no, la comprobación va en una función local
  nueva del mismo archivo y se compacta lo que haga falta).
- Si `Persistence.luau` pasa de 300 líneas, se hace carpeta (`Persistence/init.luau` y
  `Persistence/SaveGap.luau`) en el mismo commit, sin cambiar conducta.

- [ ] **Paso 1: pruebas que fallan.**
  - `PersistenceSaveSoon.spec`:
    `it("saves at once when the last save was 6 s ago or more")`;
    `it("leaves one save pending inside 6 s and makes it when the gap ends")` (`saveSoon` en t y en
    t + 1: un guardado en t y otro en t + 6, dos en total);
    `it("saveNow always saves and counts as the last save")`;
    `it("forgets a pending save of a player who leaves")`;
    `it("ResolveFullPen that sells one beast and lets the other in saves once at once")` (la venta y
    la entrega piden `saveSoon` en el mismo instante: un guardado en t y uno pendiente en t + 6, dos
    en total, y no dos en t como hoy).
  - `Validate.spec`: `it("refuses a Soft Grip that would stop the bar at its last level")`
    (`Step = 0.2` con 5 niveles).
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "PersistenceSaveSoon|Validate.spec"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar** `saveSoon`, su bucle, los cinco cambios de llamada y la comprobación.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`, con las pruebas
  de `Pen`, `Upgrades`, `Delivery` y `TreadmillDrink` que contaban guardados al día.
- [ ] **Paso 5: commit** `fix(001): guardado agrupado y tope de Soft Grip (R001-T104)`.

---

### R001-T051 · Renacimientos 7 a 10 y niveles de caminadora 7 a 10

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T050 · **Recorte:** `progresion-tardia`
- **Conducta:** las filas del tramo final (D72, D73). Es el último bloque del orden de recorte.
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Modificar: `src/shared/Config/Rebirth.luau`, `src/shared/Config/Treadmill.luau`
- Crear: `tests/shared/Config/LateProgression.spec.luau`

**Interfaces:**
- Añade a `Config.Rebirth.Steps` los renacimientos 7 a 10 y a `Config.Treadmill.Levels` los niveles 7
  a 10 de las [tablas](#renacimientos-configrebirth). Ningún código cambia: `ValidateProgress` exige
  que crezcan y que vayan juntos.

- [ ] **Paso 1: pruebas que fallan.**
  - `it("has ten rebirths, with carts on the eighth and the tenth")`: `#Steps == 10`,
    `RebirthRules.cartsFor(10) == 5`.
  - `it("has eleven treadmill levels, up to 300 Speed a second")`.
  - `it("ends the game at the tenth rebirth")`: `RebirthRules.canRebirth` con `rebirths = 10` da
    `max_rebirths`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "LateProgression"`.
  Expected: FAIL.
- [ ] **Paso 3: añadir** las filas.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`, con
  `ValidateProgress.spec` y `RebirthRules.spec` en verde sin tocarlos.
- [ ] **Paso 5: commit** `feat(001): renacimientos 7 a 10 (R001-T051)`.

---

### R001-T052 · Velocidad real desde el Speed del perfil e indicador vivo

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T046, R001-T048 · **Recorte:** no
- **Conducta:** sustituye el `Speed` fijo del sprint 2 por el del jugador, en el servidor, en el
  indicador y en la simulación (C10), y deja quieto al que entrena (D71).
- **Escenarios:** E13
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Modificar: `src/server/Services/Movement/init.luau`, `src/shared/Config/Movement.luau`,
  `src/client/UI/World/WeightIndicator.luau`, `tests/balance/BalanceSim.luau`,
  `tests/shared/Rules/MovementRules.spec.luau`, `tests/client/UI/World/WeightIndicator.spec.luau`
- Crear: `tests/server/Services/MovementSpeed.spec.luau`

**Interfaces:**
- `Movement` toma `pace.speed` de `ctx.Treadmill.speedOf(session)` en cada comprobación (0 sin
  `ctx.Treadmill`, contexto 2). Si `ctx.Treadmill.isTraining(session)`, escribe `WalkSpeed = 0` en el
  `Humanoid` y no pasa por `setWalkFactor` (que sigue rechazando un factor fuera de rango). Al empezar
  a entrenar borra `factors[session]`, así que la primera comprobación tras bajarse ve un factor
  distinto y vuelve a escribir el de las reglas (D57 solo escribe cuando el factor cambia; D71 lo
  modifica).
- `Config.Movement.FixedSpeed` desaparece. `WeightIndicator` lee la clave `speed` de `ClientState`
  (0 si falta o no es un número finito ≥ 0) en cada refresco. `BalanceSim` usa una constante propia
  `NEW_PLAYER_SPEED = 0`; su resultado no cambia.
- `MovementRules` no cambia: ya tiene la curva y el tope.

- [ ] **Paso 1: pruebas que fallan.**
  - `MovementRules.spec`: `it("turns Thundernap from heavy to tight and reach as Speed grows (E13)")`:
    con su peso (70), su ritmo (3,0) y 439,6 studs, `indicator` de 0 es `heavy`, de 700 `tight` y de
    1.200 `reach`; `it("never walks above three times the base speed, with any Speed")`:
    `speedFactor(1e9) < 3` y `walkFactor({ speed = 1e9, weight = 0, sprinting = true, restless = false }) == 3`.
  - `MovementSpeed.spec`: `it("walks at twice the base speed with 2,000 Speed")` (perfil sembrado con
    `speed = 2000`, sin carga: `WalkSpeed` 32 tras un ciclo);
    `it("walks faster as soon as Speed grows")` (`Treadmill.addSpeed(session, 2000)`: de 16 a 32);
    `it("stands still while training and walks again after")` (`WalkSpeed` 0 montado; 16 al bajarse);
    `it("walks at the speed of a new player without Treadmill in the context")` (lista de módulos
    sin `Treadmill`: 16).
  - `WeightIndicator.spec`: `it("recomputes a mark when the Speed changes (E13)")`: con el arnés de
    esa spec, `plot = 4` y una `meadow_epic` dormida a 439,6 studs de la zona de entrega de la parcela
    4, la marca muestra `Heavy` con `speed` 0; tras recibir `speed = 700` y un refresco
    (`ViewCheckSeconds`), `Tight`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "MovementRules|MovementSpeed|WeightIndicator"`.
  Expected: FAIL en las de servicio (las de `MovementRules` pueden pasar ya: lo dice la nota).
- [ ] **Paso 3: implementar** `Movement`, el indicador y el cambio de `BalanceSim`, y borrar
  `FixedSpeed`.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`, con
  `FirstUpgrade.spec` igual (85,12 s).
- [ ] **Paso 5: commit** `feat(001): velocidad e indicador desde el Speed del jugador (R001-T052)`.

---

### R001-T053 · Perfil con Speed, renacimientos y bebida: migración y ensayo

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T052 · **Recorte:** no
- **Conducta:** el perfil versión 3 (R001-T046) se valida entero, vuelve igual tras salir y la
  migración se ensaya en staging (D74). Recoge «coins entero al cargar» del sprint 3.
- **Escenarios:** E14 (lo que se guarda)
- **Verificación:** `lune run tools/check` completo; ensayo en staging anotado en
  `trials/D74-migracion-perfil-v3.md`

**Archivos:**
- Modificar: `src/shared/Rules/ProfileRules.luau`, `tests/shared/Rules/ProfileRulesValidate.spec.luau`,
  `tests/server/Services/PersistenceProfile.spec.luau`
- Crear: `specs/001-lanzamiento/trials/D74-migracion-perfil-v3.md`
- Modificar, si la precondición 2 faltaba: `specs/001-lanzamiento/trials/D64-migracion-perfil-v2.md`

**Interfaces:**
- `ProfileRules.validate` comprueba además, con [estas reglas](#perfil-versión-3-y-su-migración):
  `speed` y `drinkUntil` finitos ≥ 0, `rebirths` entero de 0 a `#Config.Rebirth.Steps` y `coins`
  entero.

- [ ] **Paso 1: pruebas que fallan.**
  - `ProfileRulesValidate.spec`: `it("refuses a negative or infinite Speed")`;
    `it("refuses rebirths that are not a whole number up to the last rebirth")` (−1, 1,5 y
    `#Steps + 1`: foco 4); `it("refuses a drink end that is negative or not a number")`;
    `it("refuses coins that are not a whole number")` (`coins = 10.5`).
  - `PersistenceProfile.spec`: `it("a player who leaves and joins again keeps Speed, rebirths and drink")`
    (perfil sembrado con `speed = 2500`, `rebirths = 1`, `drinkUntil = h.wallNow() + 200`; sale y
    vuelve: los tres iguales; `drinkUntil` llega en `serverTime`).
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "ProfileRulesValidate|PersistenceProfile"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar** la validación.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5: commit** `feat(001): perfil versión 3 validado (R001-T053)`.
- [ ] **Paso 6:** con la precondición 1 hecha, leer por Open Cloud (skills `rbx-open-cloud-usage` y
  `rbx-permissions`, `open_cloud_invoke`) la entrada `Player_<UserId>` de `PlayerProfiles` de la
  cuenta de prueba y anotar versión, bestias, `coins` y `upgrades`. Si la precondición 2 no se hizo,
  es versión 1: anotarlo también en `trials/D64-migracion-perfil-v2.md` (que esta tarea modifica en
  ese caso).
- [ ] **Paso 7: ensayo** (una persona entra):
  1. publicar la rama con `lune run tools/publish -- staging` (D52), anotar la versión del lugar y
     reiniciar los servidores del universo (la llamada se busca antes con `rbx-open-cloud-usage`; si
     no existe o la clave no tiene permiso, esperar a que no quede servidor viejo);
  2. la persona entra, usa el aviso «Add 5,000 Speed» de `DevTools` (R001-T048; los botones de la
     caminadora llegan con R001-T055 y esta rama no los tiene) y sale;
  3. leer otra vez: `version == 3`, las mismas bestias, `speed == 5000`, `rebirths == 0` y
     `drinkUntil == 0`;
  4. vuelve a entrar en otro servidor: el mismo `Speed`;
  5. anotar cada lectura y las revisiones de la entrada en `trials/D74-migracion-perfil-v3.md`.
- [ ] **Paso 8: commit** `docs(001): ensayo de la migración del perfil versión 3 (R001-T053)`.

---

### R001-T054 · Caminadora en el mundo: aspecto por nivel, correr en el sitio y cartel

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T053 · **Recorte:** no
- **Conducta:** la caminadora de cada parcela con el aspecto de su nivel, la cinta y el personaje que
  corre a la vista de todos (C12), y el cartel con los renacimientos. Recoge del sprint 3 la
  liberación protegida de la parcela y el `PivotTo` de `World.assign`.
- **Verificación:** `lune run tools/check` completo; capturas de tres niveles distintos (0, 3 y 6) con
  un jugador corriendo, enviadas al usuario

**Archivos:**
- Crear: `src/shared/Config/TreadmillLooks.luau`, `src/server/Services/World/TreadmillShow.luau`,
  `tests/server/Services/World/TreadmillShow.spec.luau`, `tests/client/Controllers/TreadmillView.spec.luau`
- Modificar: `src/server/Services/World/init.luau`, `src/server/Services/World/Map.luau`,
  `src/server/Services/World/PenShow.luau`, `src/server/Services/World/Characters.luau`,
  `src/client/Controllers/TreadmillView.luau`, `src/shared/Config/ValidateProgress.luau`,
  `tests/shared/Config/ValidateProgress.spec.luau`, `tests/server/Services/World/PenShow.spec.luau`,
  `tests/server/Services/World/Map.spec.luau`

**Interfaces:**
- `Config.TreadmillLooks`: `{ read Levels: { TreadmillLook }, read BeltColor: Color3, read BeltSpeed: number }`
  con `TreadmillLook = { read Frame: Color3, read Accent: Color3, read Stripes: number, read RailHeight: number }`,
  los once de la [tabla](#aspecto-de-la-caminadora-configtreadmilllooks).
  `ValidateProgress.treadmillLooks(looks): { string }`: once niveles (0 a 10), `Stripes` entero de 0
  a 6, `RailHeight` en (0, 5], `BeltSpeed` > 0; `ValidateProgress.all` la suma.
- `TreadmillShow` (como `PenShow`): `plot(index, model)`, `has(index)` y
  `write(index, view: { level: number, trainingUserId: number? }?)`. Dentro del modelo de la parcela,
  un `Model` `Treadmill` con una base `Frame`, una cinta `Belt` (`BeltColor`), dos barandillas de
  `RailHeight` y `Stripes` tiras de `Neon` con `Accent`, todo anclado y sin `CanQuery`/`CanTouch`,
  dentro del rectángulo de `WorldLayout`, y los atributos `Level` y `TrainingUserId`. Reconstruye las
  piezas solo si cambia el nivel. Una parcela libre muestra el nivel 0 sin `TrainingUserId`.
- `World` escribe la caminadora al estar lista la sesión, en `Treadmill.TrainingChanged` y en
  `Rebirth.Rebirthed` (con `ctx.Treadmill` y `ctx.Rebirth` opcionales, contexto 2), y vacía la de la
  parcela al liberarla.
- `Map.planPlot` deja de poner la marca plana `Treadmill` en la parcela: su sitio lo ocupa el modelo
  `Treadmill` de `TreadmillShow`, y dos hijos con el mismo nombre confundirían a `TreadmillView`.
- `PenShow.View` + `rebirths: number?` (de `ctx.Rebirth.rebirthsOf`); la función local `buildSign` de
  `Map` añade la línea `Rebirths` y `Map.SignLabels` + `rebirths: TextLabel`; el cartel muestra `Rebirths: {n}` (vacío en una parcela libre).
- La limpieza de la parcela al cerrarse la sesión envuelve `PenShow.write` y `TreadmillShow.write`
  en `pcall` y libera la parcela aunque lancen (cuenta `Log.count("World", "release_failed")`).
- `Characters.place` mueve con `ctx.Movement.teleport` cuando hay sesión y `ctx.Movement`, y con
  `PivotTo` si no (aplazado del vigía, D57).
- `TreadmillView` (cliente): sigue los modelos con la etiqueta `Plot` y su `Treadmill`. Para cada uno
  con `TrainingUserId`, mueve las tiras de la cinta a `BeltSpeed` en `deps.frame` y reproduce en el
  `Animator` del personaje de ese jugador (`deps.rootOf(userId).Parent`) la animación de carrera de su
  propio `Animate` (`Animate.run.RunAnim`), en bucle y con prioridad `Action`; la para al quitarse
  `TrainingUserId`. Sin `Animate` o sin `Animator`, solo la cinta.

- [ ] **Paso 1: pruebas que fallan.**
  - `TreadmillShow.spec`: `it("builds a treadmill on every plot at the spot of WorldLayout")`;
    `it("shows the look of the owner's level and rebuilds it on a rebirth")` (perfil con
    `rebirths = 3`: `Level` 3; `Rebirthed:Fire(session, 4)` con el perfil en 4: `Level` 4);
    `it("marks who trains and clears it when they stop")` (`TrainingUserId`);
    `it("shows level 0 on a free plot")`;
    `it("frees the plot even when what it shows throws")`.
  - `PenShow.spec`: `it("writes the owner's rebirths on the sign")` (`Rebirths: 3`).
  - `ValidateProgress.spec`: `it("passes the game's own treadmill looks")`;
    `it("refuses looks that are not one per level from 0 to 10")`.
  - `TreadmillView.spec`: `it("moves the belt of a treadmill with a runner and leaves the others")`;
    `it("plays the runner's own run animation and stops it when they step off")` (personaje del
    arnés con un `Animate`, `run`, `RunAnim` y un `Animator`).
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "TreadmillShow|PenShow|ValidateProgress|TreadmillView"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar** el `Config`, `TreadmillShow`, el cartel, la limpieza protegida,
  `Characters.place` y `TreadmillView`.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`; `World/init.luau`
  y `Map.luau` por debajo de 300 líneas.
- [ ] **Paso 5:** Play con pantalla (precondición 3): capturas en horizontal de las caminadoras de
  nivel 0, 3 y 6 (`DevTools.addSpeed` y monedas para renacer) con el jugador corriendo, enviadas al
  usuario como archivo.
- [ ] **Paso 6: commit** `feat(001): caminadora en el mundo y cartel con renacimientos (R001-T054)`.

---

### R001-T055 · Contador de Speed, aviso de caminadora, panel de renacimiento y Energy Drink

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T046, R001-T047, R001-T049 · **Recorte:** no
- **Conducta:** las pantallas del entrenamiento y del renacimiento, con las piezas base. Recoge del
  sprint 3 «Robustez de los paneles de la economía».
- **Escenarios:** E14 (el aviso)
- **Verificación:** `lune run tools/check` completo; capturas en horizontal (D51) del HUD entrenando
  con bebida, del panel con los requisitos a medias, de la confirmación y del máximo

**Archivos:**
- Modificar: `src/client/Controllers/ProgressControls.luau`, `src/client/UI/Hud/SpeedCounter.luau`,
  `src/client/UI/Hud/TreadmillPrompt.luau`, `src/client/UI/Hud/EnergyDrinkButton.luau`,
  `src/client/UI/Panels/RebirthPanel.luau`, `src/client/UI/Hud/PanelButtons.luau`,
  `src/client/UI/Hud/CoinsCounter.luau`, `src/client/Controllers/EconomyControls/init.luau`,
  `src/client/UI/Theme.luau`, `src/client/UI/Assets.luau`, `tests/client/UI/Hud/PanelButtons.spec.luau`,
  `tests/client/Controllers/EconomyControls.spec.luau`, `tests/client/UI/Hud/CoinsCounter.spec.luau`
- Crear: `tests/client/Controllers/ProgressControls.spec.luau`,
  `tests/client/UI/Hud/SpeedCounter.spec.luau`, `tests/client/UI/Hud/TreadmillPrompt.spec.luau`,
  `tests/client/UI/Hud/EnergyDrinkButton.spec.luau`, `tests/client/UI/Panels/RebirthPanel.spec.luau`

**Interfaces:**
- Llena `ProgressControls` (R001-T046): lee `speed`, `training`, `rebirths`, `carts` y `drinkUntil`,
  comprobando su forma (un valor roto se ignora con `Log.warn`, como `EconomyControls`);
  `speedAt(now) = TreadmillRules.speedAt(training, now)` mientras entrena y `speed()` si no; las
  cuatro peticiones con `NetClient.request` y `Refused` con el código. Cada petición deja de enviarse
  mientras otra igual espera respuesta (doble pulsación); `EconomyControls` hace lo mismo con
  `sell`, `resolveFullPen` y `buy`.
- `SpeedCounter`: píldora como la de monedas, debajo de ella (`Theme.Progress.Counter`), icono `Speed`,
  `Format.thousands(ProgressControls.speedAt(serverTime))`; se conecta al fotograma solo mientras
  entrena y se desconecta al parar. `CoinsCounter` igual: conectado solo mientras cuenta.
- `TreadmillPrompt`: un botón `Stud` centrado a `PromptBottom` del borde inferior; `Train` cuando el
  personaje está en el rectángulo ampliado de su caminadora (`ClientState` `plot`,
  `WorldLayout`, `Config.Treadmill.MountReach`) sin carga ni entrenar; `Stop` mientras entrena;
  oculto en otro caso.
- `EnergyDrinkButton`: debajo del contador de `Speed`, visible cerca de la caminadora propia,
  entrenando o con bebida; `Energy Drink` y el precio (`TreadmillRules.drinkPrice(rebirths)`) sin
  bebida, `{m}:{ss}` que quedan con ella, refrescado una vez por segundo.
- `RebirthPanel` (`PanelName` `Rebirth`, en `Window`): dos `ProgressBar` (`Speed` y monedas contra
  `RebirthRules.next(rebirths)`), la recompensa (`Treadmill level {n + 1}`, `+ Cart` si el paso lo
  da), las listas `You lose` y `You keep`, y `Rebirth`: la primera pulsación cambia el texto a la
  confirmación durante `ConfirmSeconds`; la segunda llama a `ProgressControls.rebirth()`. Sin paso
  siguiente, `Max rebirths reached!` y el botón apagado. Textos de la [tabla](#interfaz-themeprogress-r001-t055).
- `PanelButtons`: un tercer botón `Rebirth` (tema `orange`, el de lo especial en `Palette`; `purple`
  es Robux; icono `Rebirth`), y los textos de rechazo
  `needs_speed` «Train more Speed first.», `needs_coins` «Not enough coins!», `carrying` «Drop off
  your beast first.», `training` «Step off the treadmill first.», `max_rebirths` «Max rebirths
  reached!» y `nothing_waiting` «That beast is gone.» (aplazado del sprint 3). Escucha también
  `ProgressControls.Refused`.
- Iconos: `Speed` y `Rebirth` ya tienen clave en `Assets` (vacía); se añaden `Treadmill` y
  `EnergyDrink`. Todos se dibujan y se suben en esta tarea; vacíos, la pieza muestra la inicial.

- [ ] **Paso 1: pruebas que fallan.**
  - `ProgressControls.spec`: `it("reads speed, training, rebirths, carts and drink from the state")`;
    `it("ignores a training state that is not a Training")`;
    `it("computes the live Speed with TreadmillRules while training")`
    (`{ speed = 100, at = 10, rate = 5, boostedUntil = 0 }` a las 20: 150);
    `it("sends each request once while it waits for its answer")` (dos `rebirth()` seguidos: un
    `Rebirth` enviado).
  - `EconomyControls.spec`: `it("sends a purchase once while it waits for its answer")`;
    `it("ignores upgrades, coins on the pen, a waiting beast and offline coins of the wrong shape")`
    (`upgrades = { Pen = "x" }`, `uncollected = { value = -1 }`, `fullPen = { species = 3 }`,
    `offlineEarned = -5`: los valores anteriores siguen y cada uno avisa una vez).
  - `SpeedCounter.spec`: `it("shows the live Speed while training and stops following frames after")`.
  - `CoinsCounter.spec`: `it("follows frames only while it counts")`.
  - `TreadmillPrompt.spec`: `it("offers Train on the own treadmill, Stop while training and nothing elsewhere")`.
  - `EnergyDrinkButton.spec`: `it("shows the price without a drink and the time left with one")`
    (precio `2,000`; con 125 s, `2:05`).
  - `RebirthPanel.spec`: `it("shows both requirements with their progress")` (`Speed 1,500 / 2,000`,
    `Coins 5,000 / 20,000`); `it("lists what is lost and what is kept")`;
    `it("asks for a second press that warns about every coin, bought ones too (E14)")`;
    `it("names the cart of the second rebirth as its reward")`;
    `it("says max rebirths and disables the button after the last one")`.
  - `PanelButtons.spec`: `it("opens the rebirth panel")`;
    `it("explains a refused rebirth and a beast that is gone")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "ProgressControls|EconomyControls|SpeedCounter|CoinsCounter|TreadmillPrompt|EnergyDrinkButton|RebirthPanel|PanelButtons"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 3: implementar** el controlador, las cuatro pantallas, los cambios de `PanelButtons`,
  `CoinsCounter` y `EconomyControls`, `Theme.Progress` y los iconos (`assets/ui/make-icons.ps1`,
  `upload_image`).
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5:** capturas con pantalla (precondición 3), en el Galaxy A06 simulado en horizontal,
  enviadas al usuario como archivo.
- [ ] **Paso 6: commit** `feat(001): pantallas del entrenamiento y del renacimiento (R001-T055)`.

---

### R001-T056 · Balance del progreso: primer renacimiento hacia el minuto 15 y segundo hacia el 40

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T055, R001-T047, R001-T049, R001-T052 · **Recorte:** no
- **Conducta:** amplía la simulación con entrenamiento y renacimientos (D73) y convierte las metas de
  ritmo en pruebas, como R001-T043 con la primera mejora. Recoge del sprint 3 «Revisar precios tras
  la primera mejora» y la prueba de C17.
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Crear: `tests/balance/ProgressSim.luau`, `tests/balance/Rebirths.spec.luau`
- Modificar: `tests/balance/BalanceSim.luau`, `tests/balance/FirstUpgrade.spec.luau`, `docs/balance.md`

**Interfaces:**
- `BalanceSim` exporta sus pasos para reutilizarlos, sin cambiar su resultado: `BalanceSim.newState(options)`,
  `BalanceSim.hunt(state): boolean`, `BalanceSim.collect(state): boolean`, `BalanceSim.buyAll(state)`,
  con `State.speed: number` (0 en `run`) que `hunt` y `collect` usan en vez de `NEW_PLAYER_SPEED`, y
  la especie elegida en cada `hunt` según ese `speed` (`chooseTarget(home, speed)`).
- Produce:
  ```luau
  export type Options = { read seed: number, read plot: number, read seconds: number, read trainPerTrip: number }
  export type Event = BalanceSim.Event -- kinds plus "trained" and "rebirth"
  ProgressSim.run(options: Options): { Event }
  ProgressSim.rebirthsAt(events: { Event }): { number }
  ```
  `BalanceSim.EventKind` gana `"trained"` y `"rebirth"`. Para `RebirthRules.canRebirth`, la simulación
  arma un perfil desde `ProfileRules.template()` con su `speed`, `coins` y `rebirths`.
- La política (D73), en cada vuelta: si cabe otra bestia, `hunt`; `collect`; si
  `RebirthRules.canRebirth` con su `speed`, `coins` y `rebirths`, renace (saldo, monedas sin cobrar,
  `Speed` y mejoras salvo `Pen` a 0, nivel + 1) y empieza otra vuelta; si no, `buyAll`; después, si
  las monedas llegan al paso siguiente y el `Speed` no, anda a la caminadora (`plot.treadmill`) y
  entrena el tiempo que falta a `gainPerSecond(nivel, 1, false, false)`, vuelve a cobrar y renace si
  puede; si no, anda a la caminadora y entrena `trainPerTrip` segundos. Mientras entrena el corral
  sigue produciendo. No compra bebida.

- [ ] **Paso 1: pruebas que fallan.**
  - `Rebirths.spec` (`{ seed = 1, plot = 4, seconds = 40000, trainPerTrip = 30 }`):
    `it("rebirths for the first time between minute 12 and 18")` (`rebirthsAt(...)[1]` en
    [720, 1080]; el modelo del plan da unos 918);
    `it("rebirths for the second time between minute 35 and 45")` ([2100, 2700]; unos 2.433);
    `it("takes longer for each rebirth than for the one before")` (los seis);
    `it("still buys the first upgrade before 180 s while training")`;
    `it("never has a negative balance")`;
    `it("gives the same events for the same seed")`.
  - `FirstUpgrade.spec`: `it("rolls each beast's mutation from one generator (C17)")`: con la semilla
    1, la primera entrega es `meadow_uncommon` y la segunda `meadow_uncommon Golden`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "balance/"`.
  Expected: FAIL, `ProgressSim` no existe.
- [ ] **Paso 3: implementar** las exportaciones de `BalanceSim` y `ProgressSim`.
- [ ] **Paso 4:** si el primero o el segundo caen fuera de su ventana, ajustar `Config.Rebirth` (las
  monedas primero) y anotarlo como `Dnn` nuevo que modifica D73.
- [ ] **Paso 5:** añadir a `docs/balance.md` la sección «Caminadora y renacimientos»: las tablas de
  `Speed` por segundo, bebida y requisitos, qué abre el `Speed` en `Meadow`, la política del jugador
  simulado y el resultado (hora de cada renacimiento con 15, 30 y 60 s por viaje, y del 1.º al 6.º
  con 30 s), y la decisión sobre los precios de D65 (D73).
- [ ] **Paso 6: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 7: commit** `test(001): simulación de los renacimientos (R001-T056)`.

---

### R001-T057 · Cierre del sprint 4

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T056, R001-T054, R001-T051, R001-T104 · **Recorte:** no
- **Conducta:** aplica la definición de terminado de sprint de la guía.
- **Escenarios:** E13, E14
- **Verificación:** entrada del sprint 4 en `acceptance-evidence.md` con la salida real de
  `lune run tools/check` completo y el recorrido de los cuatro niveles

**Archivos:**
- Modificar: `specs/001-lanzamiento/acceptance-evidence.md`, `docs/rendimiento.md`

- [ ] **Paso 1:** con todo el sprint en `main` (el usuario pide integrar), correr
  `lune run tools/check` y pegar la salida. Expected: `check: 6 steps passed`.
- [ ] **Paso 2: protocolo de cuatro niveles**, anotando qué se probó y qué pasó:
  1. solo en Studio, con pantalla (precondición 3): subir y bajar de la caminadora (botón y salto),
     bebida, E13 (una `Thundernap` pasa de `heavy` a `tight` tras entrenar), E14 completo con el
     panel y su confirmación, segundo renacimiento con el carro concedido; y lo que el sprint 3 dejó
     con pantalla: pila de monedas, paneles, venta confirmada, aviso de regreso, corral lleno
     resuelto dentro de la zona y «Your pen is full!» cerrándose;
  2. dos clientes en Studio (dos personas): E09 en la caminadora ajena, cada uno ve correr al otro,
     el cartel del otro tras su renacimiento; y lo pendiente del sprint 3 (E09 del corral, corral que
     se vacía, `ResolveFullPen` desde otra parcela, Server Authority con varios jugadores de D40) y
     del sprint 2 (E05 a E07 con varios clientes);
  3. teléfono de referencia: entrenar, `WalkSpeed` 0 sin temblor (riesgo de D71), panel con toques;
     y lo que sigue abierto del sprint 2: el botón `Capture` táctil y el salto con carga en un
     personaje real;
  4. lugar de pruebas publicado con `lune run tools/publish -- staging`: E14 en otro servidor (el
     perfil renacido vuelve igual) y E08 del sprint 3.
- [ ] **Paso 3:** comprobar que los ensayos D64 y D74 están anotados y que staging sirve la versión 3;
  si no, hacerlos aquí.
- [ ] **Paso 4:** publicar con el lugar abierto por otro desarrollador (pendiente del sprint 3) y
  anotar qué pasa.
- [ ] **Paso 5:** medir con el MicroProfiler (skill `rbx-perf-profiling`) ocho jugadores entrenando a
  la vez (el bucle de `Treadmill` y la cinta de `TreadmillView`) y el peor caso de corrales del sprint
  3; con teléfono de referencia, también en él. Añadir la fila del sprint 4 a `docs/rendimiento.md`
  y compararla con la del sprint 3.
- [ ] **Paso 6:** capturas PNG en horizontal de las pantallas nuevas (las de R001-T054 y R001-T055
  si faltan), enviadas al usuario como archivo.
- [ ] **Paso 7:** mirar en el registro del servidor si volvió la cancelación del vigía (aviso
  detallado de R001-T101) y clasificar los defectos abiertos como bloqueantes o aplazados; los
  aplazados, como tareas para el plan del sprint 5.
- [ ] **Paso 8:** en Linear, pasar a Done las issues terminadas de `001·S4`.
- [ ] **Paso 9: commit** `docs(001): cierre del sprint 4 (R001-T057)`.

---

## Aplazados que no entran en el sprint 4

Además de los de la [tabla de defectos](#defectos-del-sprint-3-dónde-cae-cada-uno), siguen fuera,
con su motivo:

- Del sprint 2, «Pulido de efectos del viaje» (sprint 7, R001-T091), «Limpieza de `Config/Input` y de
  la llegada de `GameActions`» (este sprint no añade acciones de entrada) y «Pruebas de la costura del
  Humanoid» (sprint 5, con el salto del carro; R001-T048 usa `onJumped` y lo prueba con el doble).
- Del sprint 1, los que el plan del sprint 3 situó en el sprint 7 (limpieza de sesión tolerante a
  fallos, duplicación de `Infra`, cableado de `DevTools`, tamaño de función en specs) y «Aislar los
  DataStores de la CI» (ninguna prueba de este sprint escribe en un DataStore real).
- Que la bebida se pause sin conexión (pregunta 3) y desbloquear `Cage` y `Suspension` con el carro
  concedido (pregunta 7): fuera mientras el equipo no responda.

## Autorrevisión de writing-plans

Hecha el 2026-12-13 sobre este archivo, con la spec y el código de `main` (`980d7b2`) delante.

1. **Cobertura de la spec.** Caminadora propia frente al corral que solo usa su dueño → R001-T048
   (E09), R001-T054. Correr en el sitio y ganar `Speed` cada segundo sin pulsar nada → R001-T048,
   R001-T052 (`WalkSpeed` 0), R001-T054 (animación). `Speed` por segundo según nivel, tienda y bebida
   → R001-T047. Once aspectos → R001-T054. Sin entrenar con carga → R001-T048. Entrenar sin atender,
   sin trucos contra la inactividad → D71, R001-T048. Renacer con `Speed` y monedas crecientes →
   R001-T049, R001-T050. Qué reinicia y qué conserva, con aviso → R001-T049, R001-T050, R001-T055.
   Un nivel más y los carros de los renacimientos pares → R001-T049, R001-T050, R001-T054. Ritmo de
   15 y 40 min y cada uno más largo → R001-T056. Diez renacimientos → R001-T049 (1–6), R001-T051.
   `Speed` hasta los miles y velocidad real con tope del triple → R001-T052. `Speed` sin crecer sin
   conexión → R001-T048. `Energy Drink` por monedas, sin azar → R001-T048. Cartel con los
   renacimientos → R001-T054. Guardado de `Speed` y renacimientos → R001-T046, R001-T053. Escenarios:
   E09 caminadora (R001-T048, R001-T057), E13 (R001-T052, R001-T057), E14 (R001-T049, R001-T050,
   R001-T053, R001-T055, R001-T057), E15 en parte (R001-T049, R001-T050; el viaje con carro es del
   sprint 5), E17 en parte (R001-T047; la compra es del sprint 6). Invariantes 1 (servidor), 3
   (`Wallet`), 4 (caminadora ajena), 6 (`opId` del renacimiento y de la bebida) y 8 (reglas puras).
   Sin hueco.
2. **Pasos sin ambigüedad.** Cada paso de prueba tiene su nombre y sus valores; cada paso de código,
   su firma y sus números de la tabla; cada comando, su `Expected:`. Donde un paso toca algo de lo que
   el plan no está seguro (el límite de escritura de DataStore, `Animate.run.RunAnim`, la llamada para
   reiniciar servidores, la intersección de tipos del paso 1 de R001-T046), dice cómo comprobarlo y
   qué hacer si no es así.
3. **Nombres coherentes con el código de los sprints 1 a 3.** `Wallet.change/balanceOf`,
   `Upgrades.levelOf/effect/UpgradeBought`, `Pen.settle/rateOf/uncollectedOf/PenChanged`,
   `Pen/Ledger.write/make/now`, `Trip.cargoOf/BeastLoaded`, `Trip/Calm.refill`, `Movement.positionOf/teleport/setWalkFactor`,
   `World.plotOf`, `WorldLayout.plot/inRectangle` (con `treadmill` y `treadmillSize`), `PenShow.View/write`,
   `Map.SignLabels` (y su función local `buildSign`), `Persistence.saveNow`, `PlayerStateSync.set`, `NetRouter.handle/dispatch`,
   `MovementRules.indicator/speedFactor/walkFactor`, `ProfileRules.migrate/validate/CURRENT_VERSION`,
   `BalanceSim.run/firstPurchaseAt`, `ServerHarness.enter/jump/die/run/act` y `h.wallNow`,
   `FakeProfileStore.seed/active(...).saves`, `FakeTrip.setLoad` y `Theme.Panels.Counter/ConfirmSeconds`
   existen con esas firmas. Los nombres nuevos se declaran una vez en R001-T046 y las tareas
   siguientes los usan igual (`Training`, `RebirthRefusal`, `Treadmill.speedOf/levelOf/isTraining/resetSpeed/addSpeed`,
   `Rebirth.rebirthsOf/cartsOf/Rebirthed`, `Upgrades.restore`, `Pen.resetCoins`,
   `Persistence.saveSoon`, `DevTools.addSpeed`, `ProgressControls`, `TreadmillView`).
4. **Foco de revisión.** Cinco casos, cada uno con su prueba en la tarea dueña.
5. **Proporción.** El plan fija firmas, valores y nombres de prueba; ningún cuerpo de función, salvo
   los tipos compartidos de R001-T046, que son el contrato.
6. **Tras la revisión con contexto limpio** (`980d7b2..14804bf`, 2026-12-13): cada hallazgo se
   comprobó contra el código antes de aplicarlo. Cambiaron el rechazo del segundo renacimiento
   (`needs_speed`, foco 2), las pruebas que daban por hecho el perfil versión 2 (R001-T046), bajar de
   la caminadora al morir o con un personaje nuevo y `addSpeed` mientras se entrena (R001-T048, D71),
   la vuelta del `WalkSpeed` tras entrenar y la nota de que D71 modifica D57 (R001-T052), la marca
   plana `Treadmill` que el modelo nuevo sustituye (R001-T054), `ValidateProgress.all` para que solo
   R001-T046 y R001-T104 toquen `Validate.luau`, el ensayo de R001-T053 con el aviso de `DevTools`, la
   prueba del indicador vivo, el recuento de guardados de `ResolveFullPen`, la prueba de estados rotos
   de la economía, `MountReach` por lado (2), los umbrales del indicador, los precios de la bebida 8
   y 9, la escala del `Speed` (pregunta 1) y los bloqueantes del sprint 2 en el protocolo de R001-T057.
