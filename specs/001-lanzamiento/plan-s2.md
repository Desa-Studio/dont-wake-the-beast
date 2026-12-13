# 001 · Plan detallado del sprint 2: el viaje a pie

> **Para agentes:** sub-skill obligatoria: `superpowers:subagent-driven-development` (recomendada)
> o `superpowers:executing-plans`. Los pasos usan casillas (`- [ ]`). Las tareas están en
> [tasks.json](tasks.json) (autoritativo) y [tasks.md](tasks.md); las fichas de tarea del sprint
> están en [plan.md](plan.md#sprint-2--el-viaje-a-pie) y este archivo las detalla.

**Objetivo:** jugar el viaje completo en `Meadow` (barra `Sleep`, peso con un `Speed` fijado por
configuración, baches, `Sprint`, `Calm` y bestias sueltas) y pasar el control del viaje con los
tres miembros del equipo en un teléfono.

**Arquitectura:** cuatro reglas puras nuevas (`SleepRules`, `MovementRules`, `HazardRules`,
`SpawnRules`, más `ZoneRules` y `LooseRules` de apoyo) con sus números en `Config`. El servidor
lleva el viaje en `Trip` con un reloj que el cliente también ve (`serverTime`), detecta tropiezos
en `Hazards` con la posición del servidor y fija la velocidad en `Movement`. El cliente dibuja la
barra con la misma regla y la misma hora, y manda intenciones (`SprintSet`, `CalmStart`,
`CalmCancel`) por `NetClient.request`.

**Stack:** el del sprint 1 (Luau estricto, Rojo 7.7.1, `jest-roblox` en Studio oculto, luau-lsp,
Selene, StyLua, Lune, Wally, Trove, Signal, piezas propias de interfaz). La norma es
[docs/guia-de-ingenieria.md](../../docs/guia-de-ingenieria.md).

**Spec:** [spec.md](spec.md), escenarios E02 a E07 y E13, y [decisions.md](decisions.md) (D01–D52;
para este sprint pesan D18, D19, D23, D31, D32, D35, D40 y D45–D52).

## Restricciones globales

Valen las de [plan.md](plan.md#restricciones-globales). Además, en este sprint:

- **Hasta el sprint 6 no hay ventana de escape (D32):** con la barra a 0 en brazos la carga queda
  suelta al instante. Ningún paso de este plan añade la ventana ni `Second Chance`.
- **Server Authority (D40) y señales diferidas:** el servidor simula; la velocidad la fija
  `Movement` en el `Humanoid` (D49); todo código funciona con `SignalBehavior = Deferred`.
- **Solo horizontal (D51):** las pantallas se diseñan, prueban y capturan en horizontal.
- **Ningún número suelto:** cada número de este plan viene de la spec o está en la tabla de
  [valores de partida](#valores-de-partida-del-sprint-2) y vive en `Config`.
- **Texto del jugador en inglés de EE. UU.**; documentación en español; código en inglés.
- **Un `Dnn` por decisión** que cambie código, datos o balance, en `decisions.md`. D53 a D57 están
  reservadas para las [decisiones propuestas](#decisiones-propuestas) y D58 son las respuestas del
  usuario; una decisión nueva toma la siguiente libre (hoy D59).

## Contexto que deja el sprint 1

Lo aprendido al construir el sprint 1 que cambia cómo se escriben las tareas. Cada paso afectado
lo repite donde hace falta.

1. **Las pruebas corren en el DataModel del servidor de Studio, con señales diferidas.** Tras
   provocar un evento del motor (`Humanoid.Health = 0`, `ChangeState`, `Parent`, un atributo) la
   prueba hace `task.wait()` antes de mirar. Las señales de la librería Signal (`Trip.BeastLoaded`,
   `Hazards.Bumped`) llaman en el acto y no necesitan espera.
2. **No existe `RBXScriptSignal:GetConnections`** en el lugar de pruebas: el cableado se prueba
   por su efecto o espiando `trove:Connect` (D46).
3. **Las acciones de `Input` se prueban con un `InputBinding` `Scriptable` y `:Fire(bool)`** más
   `task.wait()` (ver `tests/client/Controllers/Input.spec.luau`). Un controlador que consume
   `Input` puede disparar `ctx.Input.ActionBegan:Fire("Sprint")` directamente.
4. **Signal llama primero a la conexión más nueva (D47).** Un módulo puede enterarse de una sesión
   antes que su dueño: las consultas por sesión crean lo que falta y no pisan lo que otro puso.
5. **Límites de `tools/arch`:** función de más de 50 líneas falla, **también el cuerpo de un
   `describe` o un `it`**: cada `describe` agrupa pocas pruebas. Archivo de más de 400 líneas
   falla y de más de 300 avisa. `--!strict` en la primera línea. `require` con ruta estática.
   Un módulo de `Services/` o `Controllers/` no importa a otro de su carpeta: lo que crece se parte
   en submódulos de su propia carpeta (`Trip/init.luau` + `Trip/Calm.luau`), como ya hace
   `Controllers/BeastView/`.
6. **Archivos al borde del límite:** `tests/server/Services/NetRouter.spec.luau` (399),
   `Trip.spec.luau` (393), `PlayerStateSync.spec.luau` (353), `UI/Motion.luau` (346),
   `UI/Primitives/Layers.luau` (343), `Carry.spec.luau` (333), `Controllers/Carry.luau` (289),
   `World.spec.luau` (286), `App.spec.luau` (281), `Types/Context.luau` (262),
   `Services/World.luau` (239), `Services/Beasts.luau` (225). Toda tarea que crezca uno de ellos
   empieza partiéndolo; los pasos lo dicen.
7. **Toda petición del cliente pasa por `NetClient.request`**, que pone un `opId` nuevo en cada
   llamada; `NetRouter` repite la primera respuesta de un `opId` (D48). Un reintento es otra
   llamada.
8. **El cliente dibuja sus propios bloques de cada bestia** y oculta el `Body` del servidor; la
   bestia cargada la dibuja `Carry` siguiendo al jugador del atributo `Carrier`; el modelo de una
   bestia cargada es `Persistent` (D49, D50). El archivo de aspecto es `Config/BeastLook.luau`
   (singular).
9. **`Trip` ya es dueño de la carga, de la captura en curso y de la entrega**, y mide desde la
   posición que ve el servidor (`Movement.positionOf`).
10. **`PlayerStateSync`:** un valor igual no cuenta como cambio; **una tabla cuenta siempre**. Por
    eso `trip` se publica solo en eventos (cargar, tropiezo, `Calm`, pausa, escape, entrega).
11. **En Studio, el agente mueve personajes desde el servidor** (`PivotTo` por `execute_luau`):
    `character_navigation` no mueve personajes con Server Authority. **El recorrido con tres
    clientes y el del teléfono los hace una persona.**
12. **El reloj de los servicios (`deps.clock`, `os.clock`) no lo ve el cliente.** Lo que el
    cliente calcula con tiempos del servidor (la barra) usa `serverTime`
    (`Workspace:GetServerTimeNow()`) en los dos lados (R001-T023).
13. **Las pruebas de servicios reinician los módulos** con `jest.resetModules()` en `beforeEach`;
    desde R001-T100 lo hace el arnés `tests/server/ServerHarness.luau`.

## Precondiciones y riesgos

Los bloqueantes del cierre del sprint 1 (`acceptance-evidence.md`) son trabajo de personas y no
tareas de este plan. El archivo lista cinco; con la parte pendiente de R001-T001 son seis:

| # | Bloqueante | Quién | Qué bloquea en el sprint 2 |
|---|---|---|---|
| 1 | Elegir el teléfono Android de referencia y anotarlo en `docs/entorno.md` | Usuario | Medición de R001-T033 y nivel 3 del protocolo |
| 2 | Recorrido del primer jugable en el teléfono, con toques reales | Una persona | El control del viaje se juega en teléfono |
| 3 | Protocolo de varios clientes en Studio (tres clientes, uno sale con carga) | Una persona | E05, E06 y E07 en R001-T028 y R001-T033 |
| 4 | Confirmar D40 con los otros dos desarrolladores | Los dos | Toda la física del viaje se apoya en D40 |
| 5 | R001-T009, kit FOLK (Blender, subidas, medidas en el teléfono) | Equipo | Cierre del sprint 1 (R001-T021), del que depende R001-T022 |
| 6 | R001-T001, parte del usuario: acceso de Studio a las API y acceso de los otros dos | Usuario | Que los tres trabajen en paralelo |

Riesgos propios del sprint:

- **El viaje puede no divertir** (spec, riesgos). Lo decide el control de R001-T033; los números de
  la tabla de partida están pensados para ajustarse ese día.
- **Salto bajo Server Authority:** no se ha comprobado que `Humanoid.StateChanged` llegue al
  servidor con `Jumping`. R001-T029 lo prueba en Studio y tiene una reserva escrita.
- **Sonidos y iconos pasan por moderación.** R001-T031 y R001-T032 suben lo suyo; si la moderación
  tarda, el juego enseña el texto o la inicial (ya lo hace `Icon`) y calla, sin romperse.
- **Tres días para catorce tareas.** Si el tiempo no alcanza, el orden de recorte de D28 no toca el
  sprint 2; sale primero el pulido de R001-T032 (sonido y efectos repetidos), nunca reglas.

## Conflictos

Lo que una ficha de `plan.md` dice y choca con la spec, con una decisión o con el código real.
Ninguno cambia la spec ni las decisiones; la columna «Resolución» es lo que este plan hace.

| # | Ficha | Conflicto | Resolución |
|---|---|---|---|
| C1 | R001-T031 | Pide capturas «en teléfono vertical y horizontal»; D51 fija solo horizontal | Capturas solo en horizontal (lo manda D51); `tasks.json` lo dice citando D51 |
| C2 | R001-T032 | Nombra `Config/BeastLooks.luau`; el sprint 1 creó `Config/BeastLook.luau` | Se amplía `BeastLook.luau` con el aspecto por especie; la ficha apunta al archivo real |
| C3 | R001-T024, R001-T025 | `Config/Trip` está en R001-T024, pero `MovementRules` (línea B) necesita `SleepMax`, `RestlessAt`, `RestlessSlow` y `SprintSpeed` | R001-T023 escribe todos los valores del sprint en `Config/Trip` y `Config/Movement`; R001-T024 y R001-T025 solo escriben reglas |
| C4 | R001-T027, R001-T030 | Las dos fichas reclaman `Sprint`: T027 «Sprint» en el viaje, T030 «SprintSet cambia el estado» | R001-T023 da a `Movement` la bandera (`setSprint`, `isSprinting`, cuatro líneas); R001-T030 registra `SprintSet` y aplica la velocidad; R001-T027 dobla los tropiezos |
| C5 | R001-T030 | «Según D40, corrige o impide el movimiento imposible». Con Server Authority el motor ya ignora la posición que escribe el cliente (D40 lo probó), y la guía de buenas prácticas de Roblox dice que Server Authority sustituye las comprobaciones de velocidad y teletransporte del servidor | Se mantiene un vigía mínimo, como pide la guía («Red y autoridad», regla 10) y la spec («Viaje cancelado»): mide la posición del propio servidor solo con carga, corrige y cuenta. Es una red contra fallos del servidor y empujones de física. Las pruebas en Studio teletransportan con `Movement.teleport` o sin carga |
| C6 | R001-T031, R001-T032 | «La barra se calcula en el cliente con la misma regla que el servidor»: el reloj del servidor (`os.clock`) no lo ve el cliente | Dependencia nueva `serverTime` (`Workspace:GetServerTimeNow()`) en `ServerDeps` y `ClientDeps`; R001-T023 lo anota como D53 |
| C7 | R001-T027 | E04 pide «con la barra en 20, `Calm` la sube a 55», pero la spec no dice si la barra sigue bajando durante los 2 s del `Calm` | Resuelto por el usuario el 2026-12-13 (D58, [respuesta 1](#respuestas-del-usuario-2026-12-13)): la barra de la carga calmada, propia o ayudada, se detiene mientras dura el `Calm`; con la barra en 20 al empezar, queda en 55 |
| C8 | R001-T023 a R001-T030 | Dependencias que las fichas no declaran: T023 añade `Hazards` al arnés de R001-T100; T027, T029 y T030 usan ese arnés; T028 usa `SpawnRules` y los bordes de R001-T029; T031 usa `MovementRules` y las especies | `tasks.json` añade esas dependencias (tabla de [líneas](#líneas-y-dependencias)) |
| C9 | R001-T027, R001-T031, R001-T032 | Cada una pasa de las 400 líneas de cambio real de la lista de revisión | Cada una se entrega en dos commits, cada uno con su revisión; los pasos marcan el corte |
| C10 | R001-T028 | «Una bestia capturada reaparece»: `BeastFsm` tiene `Gone → Respawned → Sleeping`, pero una bestia capturada acaba `Penned`, nunca `Gone` | Cada punto de aparición vuelve a poblarse 45 s después de la captura con una bestia nueva, de id nuevo. `Respawned` queda sin uso en este sprint; `BeastFsm` no cambia |
| C11 | R001-T027 | «Dentro de la zona de entrega propia las barras se detienen»: en el sprint 2 nada puede quedarse en brazos dentro de la zona. La entrega aplica `Delivered`, que `BeastFsm` siempre permite desde `Carried`, en el mismo ciclo que detiene las barras, y una bestia despierta ya escapó en el camino (D32) | Se implementa la pausa y la cubre `SleepRules.spec` (`pause`, `resume`). Su prueba de servicio necesita una bestia que el corral no acepta, que solo existe con el corral lleno: llega en R001-T037 y está en la lista de [aplazados](#aplazados-que-no-entran-en-el-sprint-2) |

## Decisiones propuestas

Decisiones de constructor que este plan propone. Ninguna está en `decisions.md` todavía: la
escribe, con el formato de la casa, la tarea que la implementa y en su mismo commit. Sus números
(D53 a D57) quedan reservados en la cabecera de `decisions.md`; D58 ya la ocupan las respuestas
del usuario.

| Propuesta | Regla | La escribe |
|---|---|---|
| D53 · Reloj compartido del viaje | `serverTime` (`Workspace:GetServerTimeNow()`) en `ServerDeps` y `ClientDeps`; todo instante que viaja al cliente para calcular algo se mide con él; `deps.clock` sigue para lo que solo ve el servidor (C6) | R001-T023 |
| D54 · Balance de partida de Meadow | Las cuatro especies, la curva de `Speed` y peso, las bandas y el pasillo de baches de este plan, como valores de partida que el control del viaje ajusta | R001-T026 |
| D55 · Las cargas de `Calm` no se guardan | Empiezan en `CalmCharges` en cada sesión y se rellenan en el corral; la spec no las lista en «Guardado» | R001-T027 |
| D56 · Reaparición por punto, con id nuevo | Cada punto de aparición se vuelve a poblar `RespawnSeconds` después de que su bestia se captura, con una bestia nueva de id nuevo en otro punto de su banda; `Gone → Respawned → Sleeping` de `BeastFsm` queda sin uso (C10) | R001-T028 |
| D57 · Vigía de movimiento bajo Server Authority | El servidor vigila su propia posición del personaje solo con carga: más de `BaseWalkSpeed · MaxFactor · segundos + MoveSlack` (10) studs en XZ por comprobación corrige y cuenta un aviso, y `MoveWarnings` (3) avisos en `MoveWarnSeconds` (10) cancelan el viaje; no cuentan `RespawnGraceSeconds` (2) tras reaparecer ni `Movement.teleport` (C5) | R001-T030 |

## Respuestas del usuario (2026-12-13)

El usuario respondió a las cuatro preguntas abiertas del plan aceptando cada recomendación: «Sí,
acepto tus recomendaciones». Están en `decisions.md` como **D58**, y las tareas las cumplen.

| # | Pregunta | Respuesta | Dónde se aplica |
|---|---|---|---|
| 1 | ¿La barra se detiene mientras dura un `Calm` (2 s)? | Sí, para quien se calma y para el jugador al que se ayuda: con la barra en 20 al empezar, queda en 55 (E04) | R001-T024 (`pause` y `resume` sirven también para el `Calm`), R001-T027 (regla y pruebas) |
| 2 | ¿El `Speed` del sprint 2 es el de un jugador nuevo? | Sí, `Config.Movement.FixedSpeed = 0` | R001-T023 (`Config.Movement`), R001-T025, R001-T030, R001-T031 |
| 3 | ¿Qué se hace si `LeftShift` (tecla de `Sprint`) activa el bloqueo del ratón de Roblox? | `Sprint` sigue en `LeftShift`; si la prueba de R001-T031 muestra el choque, se apaga `StarterPlayer.EnableMouseLockOption` en `default.project.json` | R001-T031, paso 10 |
| 4 | ¿Ayudar con `Calm` a otro jugador exige no llevar carga propia? | No: el servidor deja ayudar aunque se lleve carga; el HUD ofrece ayudar solo con los brazos vacíos | R001-T027 (servidor), R001-T031 (`CalmButton`, `TripControls`) |

## Foco de revisión

Fallos que la spec implica y que ningún escenario ejerce. Cada uno tiene su prueba en la tarea
indicada.

1. **El cliente va por detrás del servidor:** la barra llega con un `at` posterior a la hora del
   cliente. `meterAt` devuelve el valor sin pasar de 100. Prueba en R001-T024.
2. **El jugador sale o muere a mitad de un `Calm`, o lo hace el jugador al que ayudan:** nadie
   gasta carga, nada queda a medias en `calm` y las barras detenidas por ese `Calm` vuelven a bajar.
   Pruebas en R001-T027 (salir) y R001-T028 (morir).
3. **Un tropiezo y el desgaste vacían la barra en el mismo ciclo:** la bestia escapa una sola vez
   y el viaje termina una vez. Prueba en R001-T027.
4. **Una bestia suelta despierta corre hacia el borde:** nunca sale del mapa. Prueba en R001-T028.
5. **Un cruce de bache entre dos fotogramas a velocidad de `Sprint`:** se cuenta igual. Prueba en
   R001-T029.

## Valores de partida del sprint 2

«Spec» quiere decir que el número sale de la spec o de la guía; «partida» es un valor de partida
del constructor, que el control del viaje de R001-T033 puede ajustar. Todos viven en `Config`.

### Viaje y movimiento

| Valor | Número | Origen | Dónde |
|---|---|---|---|
| `SleepMax`, `RestlessAt` | 100, 30 | Spec | `Config.Trip` |
| `RestlessSlow` | 0,15 | Spec | `Config.Trip` |
| `Bumps` (`pothole`, `rock`, `ram`, `jump`) | 8, 12, 20, 5 | Spec | `Config.Trip` |
| `SprintSpeed`, `SprintBumpFactor` | 1,4, 2 | Spec | `Config.Trip` |
| `CalmGain`, `CalmSeconds`, `CalmCharges` | 35, 2, 2 | Spec | `Config.Trip` |
| `CalmDistance` (ayudar a otro) | 8 | Spec | `Config.Trip` |
| `CalmMoveTolerance` (cuánto se puede mover sin cancelar `Calm`) | 1 stud | Partida | `Config.Trip` |
| `LooseRunSpeed` (bestia suelta despierta) | 10 studs/s | Partida | `Config.Trip` |
| `RecordKeepSeconds` (cuánto se guarda el registro de una bestia `Penned` o `Gone`) | 60 | Partida | `Config.Trip` |
| `CaptureDistance`, `NoticeDistance`, `NoticeSeconds`, `LooseSeconds`, `LooseSleep`, `RespawnSeconds`, holds | 8, 12, 10, 10, 50, 45, 2 y 1,5 | Spec (ya en `Config.Trip`) | `Config.Trip` |
| `BaseWalkSpeed`, `MinFactor`, `MaxFactor` | 16, 0,35, 3 | Spec (ya en `Config.Movement`) | `Config.Movement` |
| `CommonMeadowMaxSlow` | 0,10 | Spec | `Config.Movement` |
| `FixedSpeed` (el `Speed` de todos en el sprint 2) | 0 | Partida: un jugador nuevo | `Config.Movement` |
| `SpeedHalf` (el `Speed` con el que se anda al doble) | 2.000 | Partida | `Config.Movement` |
| `CarryBase`, `CarryPerSpeed` (cuánto peso aguanta un jugador) | 100, 0,1 por punto de `Speed` | Partida | `Config.Movement` |
| `CheckSeconds` (ciclo de velocidad y vigía) | 0,2 s | Partida | `Config.Movement` |
| `MoveSlack` (studs de más que tolera el vigía por ciclo) | 10 | Partida | `Config.Movement` |
| `MoveWarnings`, `MoveWarnSeconds` | 3 avisos en 10 s | Guía, «Red y autoridad» 10 | `Config.Movement` |
| `RespawnGraceSeconds` | 2 s | Partida | `Config.Movement` |

Fórmulas (R001-T025), con esos números:

- `speedFactor(speed) = 1 + (MaxFactor − 1) · speed / (speed + SpeedHalf)`: 1 con `Speed` 0, 2 con
  2.000, y nunca llega a 3.
- `loadFactor(speed, weight) = max(MinFactor, 1 − weight / (CarryBase + CarryPerSpeed · speed))`.
- `walkFactor = clamp(speedFactor · loadFactor · (SprintSpeed si corre) · (1 − RestlessSlow si va
  inquieta), MinFactor, MaxFactor)`.
- Indicador: velocidad sin `Sprint` ni inquietud, `t = distancia / velocidad`,
  `Sleep estimado = SleepMax − sleepDrain · t`; `reach` por encima de `RestlessAt`, `tight` por
  encima de 0, `heavy` en otro caso. La distancia es la recta desde la bestia al centro de la zona
  de entrega del propio corral.

### Las cuatro especies de Meadow (R001-T026)

Todos son valores de partida, salvo lo que fija la spec: «a más rareza, más monedas, más peso,
barra más rápida y más daño», y que la `Common` frene a un jugador nuevo un 10 % como mucho.

| id | Nombre en pantalla | Rareza | `weight` | `sleepDrain` (por s) | `cageDamage` | `coinsPerSecond` |
|---|---|---|---|---|---|---|
| `meadow_common` | Meadow Snoozer | `Common` | 8 | 1,8 | 5 | 1 |
| `meadow_uncommon` | Dandy Dozer | `Uncommon` | 20 | 2,2 | 8 | 3 |
| `meadow_rare` | Snorehorn | `Rare` | 35 | 2,4 | 12 | 8 |
| `meadow_epic` | Thundernap | `Epic` | 70 | 3,0 | 18 | 20 |

Qué da con `FixedSpeed = 0`, desde el centro de la banda de cada especie (`x = 0`) hasta la zona
de entrega de una parcela del centro de la fila. Con `WorldLayout`, la zona de entrega está en
`z = 25` y `Meadow` empieza en `z = −60`, así que los centros de banda (0,30, 0,50, 0,70 y 0,885 de
la longitud) quedan a 205, 285, 365 y 439 studs. Las columnas de baches cuentan los cuatro baches
que todo camino recto cruza como mínimo (tabla de Meadow, abajo):

| Especie | Velocidad | Tiempo | `Sleep` al llegar, sin baches | Con 4 baches andando (−32) | Indicador |
|---|---|---|---|---|---|
| Meadow Snoozer | 14,7 studs/s (frena un 8 %) | 13,9 s | 75 | 43 | `reach` |
| Dandy Dozer | 12,8 | 22,3 s | 51 | 19 | `reach` |
| Snorehorn | 10,4 | 35,1 s | 16 | se pierde sin `Calm` | `tight` |
| Thundernap | 5,6 (tope del 35 %) | 78,4 s | por debajo de 0 | se pierde | `heavy` |

- **El indicador cambia de una parcela a otra.** Las bestias se reparten ±176 studs a lo ancho y
  las zonas de entrega van de x = −161 a x = +161, así que la distancia hasta la propia parcela
  cambia hasta unos ±160 studs. Desde la parcela más lejana, la `Common` llega con 68 y la `Rare`
  con 8. El indicador calcula con la parcela de cada jugador (clave `plot`).
- **El indicador no cuenta los baches** (la spec lo define por `Speed` y peso). Andando, la
  `Uncommon` llega inquieta y la `Rare` pide un `Calm`: esa es la decisión «cuándo gastar `Calm`»
  del objetivo 2, y el control del viaje dice si pesa demasiado.
- **E02** («camina sin tropiezos… llega dormida») se cumple aun cruzando los baches andando: 43.
- **E03 con la `Common`:** con `Sprint` el camino dura 10 s y quita unos 18; los cuatro baches
  mínimos quitan el doble, 64. Llega con unos 18, inquieta. Con tres baches llegaría con 34,
  todavía dormida; por eso la regla de los baches garantiza cuatro, no tres.

### Meadow (R001-T029 y R001-T028)

| Valor | Número | Origen | Dónde |
|---|---|---|---|
| Bandas de aparición a lo largo de la franja, desde la plaza | `Common` 0,20–0,40; `Uncommon` 0,40–0,60; `Rare` 0,60–0,80; `Epic` 0,80–0,97 | Partida (la spec pide «las más valiosas más lejos»; empiezan en 0,20 para dejar sitio al pasillo de baches) | `Config.Biomes.Meadow.Species` |
| Bestias por especie | 5, 3, 2, 1 | Partida | `Config.Biomes.Meadow.Species` |
| `EdgeMargin` (distancia mínima a los lados de la franja) | 8 studs | Partida | `Config.Biomes.Meadow` |
| `RespawnShift` (distancia mínima entre el punto viejo y el nuevo) | 20 studs | Partida | `Config.Biomes.Meadow` |
| Baches: el pasillo entre las bandas y la plaza | 8 filas de lado a lado entre 0,02 y 0,18 de la longitud (de 8 a 72 studs desde la plaza) | Partida | `Config.Biomes.Meadow.Potholes` (`Rows = 8`, `From = 0.02`, `To = 0.18`) |
| Baches: tamaño y hueco | 10 studs de ancho (x) por 4 de fondo (z), con 6 studs de hueco entre dos de una fila, de muro a muro: 23 o 24 por fila según la semilla, y los de los extremos, recortados por los lados de la franja (D60) | Partida | `Config.Biomes.Meadow.Potholes` (`Width = 10`, `Depth = 4`, `Gap = 6`) |
| Baches: lo que garantizan | Las filas van por pares, la segunda desplazada medio periodo (8 studs): como el hueco (6) es menor que el ancho (10), cada par tapa todo x, y un camino recto hacia la plaza desde cualquier banda cruza al menos 4 baches. La semilla elige el desfase de cada par | Partida; el mínimo de 4 sale de E03 (arriba) | `SpawnRules.potholes` |
| Ancho de `Meadow` | El de la fila de corrales (368 studs) | Aplazado del sprint 1 («al ancho de la plaza») | `WorldLayout.biome` |
| Altura de los muros del borde | 50 studs | Partida | `Config.World.EdgeHeight` |

### Red (R001-T023)

| Acción | Argumentos | `rate` | `mutating` |
|---|---|---|---|
| `CalmStart` | `targetUserId` opcional, entero de 1 a 2^53 | `{ 2, 2 }` (partida) | sí |
| `CalmCancel` | ninguno | `{ 4, 2 }` (partida) | no |
| `SprintSet` | `on`, booleano | `{ 10, 2 }` (partida) | no |

## Líneas y dependencias

| Línea | Tareas, en orden |
|---|---|
| A | R001-T022, R001-T023, R001-T024, R001-T027, R001-T028 |
| B | R001-T100, R001-T025, R001-T026, R001-T029, R001-T030 |
| C | R001-T099, R001-T031, R001-T032, R001-T033 |

| Tarea | Depende de | Cambio frente a `plan.md` |
|---|---|---|
| R001-T023 | R001-T022, R001-T100 | + R001-T100: añade `Hazards` al arnés, que tiene que existir |
| R001-T099 (nueva) | R001-T022 | Nueva |
| R001-T100 (nueva) | R001-T022 | Nueva |
| R001-T024 | R001-T023 | — |
| R001-T025 | R001-T023 | — |
| R001-T026 | R001-T025 | — |
| R001-T027 | R001-T024, R001-T026, R001-T100 | + R001-T100 (ya implícita por R001-T023) |
| R001-T028 | R001-T027, R001-T029 | + R001-T029 |
| R001-T029 | R001-T026, R001-T100 | + R001-T100 |
| R001-T030 | R001-T029, R001-T100 | + R001-T100 |
| R001-T031 | R001-T023, R001-T025, R001-T026, R001-T099 | + R001-T025, R001-T026, R001-T099 |
| R001-T032 | R001-T031 | — |
| R001-T033 | R001-T028, R001-T030, R001-T032 | — |

El primer día arrancan a la vez R001-T100 (línea B) y R001-T099 (línea C); R001-T023 (línea A)
empieza cuando R001-T100 está en la rama, y todo lo demás espera a R001-T023. Mientras, la línea A
puede preparar R001-T023 sin commit.

Archivos que dos líneas podrían tocar a la vez, y quién los toca:

- `src/server/Main.server.luau`: R001-T023 y después R001-T026 (una línea), nadie más.
- `src/server/Services/Beasts.luau`: R001-T027 (añade `release` y `setMood`) y después R001-T028;
  los dos en la línea A. R001-T029 no lo toca.
- `src/server/Services/Movement.luau`: R001-T023 (bandera de `Sprint`, `teleport`) y después
  R001-T030.
- `src/client/Controllers/BeastView/init.luau`: R001-T031 (`sleepingNear`) y después R001-T032,
  los dos en la línea C.
- `tests/server/ServerHarness.luau`: lo crea R001-T100 y R001-T023 le añade `Hazards`; los demás
  solo lo usan.

---

### R001-T022 · Plan detallado del sprint 2

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T021 · **Recorte:** no
- **Conducta:** Este documento.
- **Verificación:** autorrevisión de writing-plans hecha (al final de este archivo)

**Archivos:**
- Crear: `specs/001-lanzamiento/plan-s2.md`
- Modificar: `specs/001-lanzamiento/tasks.json`, `specs/001-lanzamiento/tasks.md` y la tabla de
  líneas del sprint 2 en `specs/001-lanzamiento/plan.md`

- [x] **Paso 1:** leer el sprint 1 (código, decisiones, evidencia) y escribir este plan.
- [x] **Paso 2:** registrar R001-T099 y R001-T100 y poner al día las fichas del sprint 2 en
  `tasks.json` y `tasks.md`.
- [x] **Paso 3:** autorrevisión de writing-plans.
- [x] **Paso 4: commit** `docs(001): plan detallado del sprint 2 (R001-T022)`.
- [x] **Paso 4b:** revisión con contexto limpio y commit de sus correcciones,
  `docs(001): correcciones de la revisión del plan del sprint 2 (R001-T022)`.
- [x] **Paso 4c:** respuestas del usuario a las cuatro preguntas abiertas, anotadas como D58 y
  aplicadas a las fichas (`docs(001): respuestas del usuario al plan del sprint 2 (R001-T022)`).
- [x] **Paso 5:** subir el plan a Linear (hito `001·S2`, R001-T099 y R001-T100 nuevas, bloqueos
  nuevos) como pide `AGENTS.md`, y anotar aquí los identificadores de las dos issues nuevas.
  Hecho: R001-T099 es DESA-342 y R001-T100 es DESA-343.
- [ ] **Paso 6:** los tres desarrolladores leen este plan; con eso el alcance del sprint queda
  fijado.

---

### R001-T023 · Contratos del sprint 2: acciones, claves de estado, tipos y módulos

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T022, R001-T100 · **Recorte:** no
- **Conducta:** Declara todo lo que las tareas del sprint comparten, para que cada una toque solo
  sus archivos. Lo que crece de un servicio existe como función de relleno que cumple su tipo.
- **Nombres de la ficha frente a los de este plan:** el `Trip.Cargo` de la ficha es la lista
  `{ TripBeast }` (clave `trip`), y su `Trip.SleepState` es el `SleepState` de `Types/Trip.luau`.
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores en la consola

**Archivos:**
- Crear: `src/shared/Types/Trip.luau`, `src/shared/Types/ProfileStore.luau`,
  `src/shared/Types/Wire.luau`, `src/server/Services/Hazards.luau`,
  `src/client/Controllers/TripControls.luau`, `src/client/Controllers/Effects.luau`,
  `src/client/Controllers/Audio.luau`, `src/client/UI/Hud/SleepBar.luau`,
  `src/client/UI/Hud/CalmButton.luau`, `src/client/UI/Hud/SprintButton.luau`,
  `src/client/UI/World/WeightIndicator.luau`
- Modificar: `src/shared/Types/Context.luau`, `src/shared/Types/ClientContext.luau`,
  `src/shared/Types/Beast.luau`, `src/shared/Infra/Net/Actions.luau`,
  `src/shared/Infra/StateKeys.luau`, `src/shared/Config/Trip.luau`,
  `src/shared/Config/Movement.luau`, `src/server/Services/Movement.luau`,
  `src/server/Services/Beasts.luau`, `src/server/Services/Trip.luau`,
  `src/client/Controllers/NetClient.luau`, `src/client/Controllers/BeastView/init.luau`,
  `src/client/Controllers/Carry.luau`, `src/server/Main.server.luau`,
  `src/client/Main.client.luau`, `src/client/UI/App.luau`, `tests/client/ClientHarness.luau`,
  `tests/server/ServerHarness.luau` (añade `Hazards` a `BOOT_ORDER`, entre `World` y `Beasts`),
  `tests/server/Services/Movement.spec.luau`, `tests/client/Controllers/NetClient.spec.luau`,
  `tests/shared/Infra/Net.spec.luau`, `tests/client/UI/App.spec.luau`,
  `specs/001-lanzamiento/decisions.md`

**Interfaces:**
- Produce `Types/Trip.luau`:
  ```luau
  export type Hazard = "pothole" | "rock" | "ram" | "jump"
  export type Mood = "Asleep" | "Restless" | "Awake"
  -- The sleep bar of one carried beast as a function of time (SleepRules reads it).
  export type SleepState = { read value: number, read at: number, read rate: number }
  -- One carried beast as its owner's client sees it: state key `trip` is a list of these.
  export type TripBeast =
      { read id: string, read species: string, read value: number, read at: number, read rate: number }
  -- A Calm in progress: state key `calm`. `endsAt` is server time.
  export type CalmView = { read endsAt: number, read targetUserId: number? }
  export type Load = { read weight: number, read restless: boolean }
  export type EndReason = "delivered" | "lost" | "cancelled"
  export type Notice = { read kind: "bump", read hazard: Hazard }
  ```
- Produce en `Actions`: las tres de la [tabla de red](#red-r001-t023), con
  `Schema.optional(Schema.int(1, 2 ^ 53))` y `Schema.bool()`.
- Produce en `StateKeys`: `"trip"` (`{ TripBeast }`), `"calmCharges"` (número), `"calm"`
  (`CalmView`, borrada sin `Calm` en curso) y `"plot"` (número de parcela, para el indicador).
- Produce en `Config.Trip` y `Config.Movement` todos los valores marcados con esos destinos en la
  [tabla de partida](#viaje-y-movimiento). `Bumps` es un registro con campos `read`.
- Produce en `Types/Context.luau` (las firmas exactas; los rellenos entre paréntesis):
  - `ServerDeps.serverTime: (() -> number)?` (sin él, quien lo use cae en `clock`) y
    `ServerDeps.seed: number?` (sin él, 1).
  - `HazardsService = { name, init, start, read Bumped: Signal<Session, TripTypes.Hazard> }`.
  - `MovementService` + `setSprint: (session: Session, on: boolean) -> ()`,
    `isSprinting: (session: Session) -> boolean` (implementadas aquí: una tabla por sesión que se
    borra con su trove) y `teleport: (session: Session, to: CFrame) -> ()` (aquí: `PivotTo`).
  - `BeastsService` + `release: (beastId: string, position: Vector3, lostBy: number?, awake: boolean) -> boolean`
    (relleno: `false`), `noticedUntil: (beastId: string, userId: number) -> number?` (relleno:
    `nil`) y `setMood: (beastId: string, mood: TripTypes.Mood) -> ()` (relleno: nada).
  - `TripService` + `cancel: (session: Session) -> ()`, `loadOf: (session: Session) -> TripTypes.Load`
    (relleno: `{ weight = 0, restless = false }`), `metersOf: (session: Session) -> { TripTypes.TripBeast }`
    (relleno: `{}`), `calmChargesOf: (session: Session) -> number` (relleno:
    `Config.Trip.CalmCharges`), y las señales `BeastEscaped: Signal<Session, string>`,
    `TripStarted: Signal<Session>`, `TripEnded: Signal<Session, TripTypes.EndReason>`.
  - `ServerContext.Hazards`.
- Produce en `Types/Beast.luau`, `Record`: `lostBy: number?` (quien la perdió, mientras está
  `Loose`) y `awake: boolean?` (escapó despierta). Atributos del modelo que el cliente leerá:
  `Mood` (cargada), `LostBy` y `Awake` (suelta).
- Produce en `Types/ClientContext.luau`:
  - `ClientDeps.serverTime: (() -> number)?` y `ClientDeps.userId: number?`.
  - `NetClientController.Noticed: Signal<TripTypes.Notice>` (implementado aquí).
  - `NearBeast = { read id: string, read species: string, read position: Vector3 }`;
    `BeastViewController.sleepingNear: (radius: number) -> { NearBeast }` (relleno: `{}`) y
    `buildDrawing: (name: string, species: string?) -> Model` (la especie se ignora hasta
    R001-T032).
  - `CarryController.CaptureRefused: Signal<string>`, con el código del rechazo (la señal existe;
    nadie la dispara hasta R001-T032).
  - `TripControlsController = { name, init, start, cargo: () -> { TripTypes.TripBeast }, calmCharges: () -> number, calm: () -> TripTypes.CalmView?, sprinting: () -> boolean, helpTarget: () -> number?, beginCalm: () -> (), CargoChanged: Signal<{ TripTypes.TripBeast }>, CalmChanged: Signal<TripTypes.CalmView?>, CalmChargesChanged: Signal<number>, SprintChanged: Signal<boolean>, HelpTargetChanged: Signal<number?> }`
    (rellenos: `{}`, 0, `nil`, `false`, `nil`, nada; señales reales).
  - `EffectsController` y `AudioController`, de solo ciclo de vida.
  - `ClientContext.TripControls`, `.Effects` y `.Audio`.
- Produce el orden de arranque. Servidor: `PlayerSession`, `NetRouter`, `PlayerStateSync`,
  `Persistence`, `Movement`, `World`, `Hazards`, `Beasts`, `Trip`, `DevTools`. Cliente:
  `NetClient`, `ClientState`, `Input`, `BeastView`, `Carry`, `TripControls`, `Effects`, `Audio`,
  `App`. `Main` del servidor pasa `serverTime = function() return Workspace:GetServerTimeNow() end`
  y `seed = Random.new():NextInteger(1, 2 ^ 30)`; el del cliente pasa el mismo `serverTime` y
  `userId = localPlayer.UserId`.
- Produce en `App.screens`, capa `hud`, después de `CaptureButton`: `SleepBar`, `CalmButton`,
  `SprintButton` y `WeightIndicator`, cada uno con un `build` que hoy monta un `Frame` vacío con
  su nombre (`Layers.frame`).

- [ ] **Paso 1: partir `Types/Context.luau` por dominio** (aplazado del sprint 1). Los tipos de
  ProfileStore (`ProfileConnection`, `ProfileSignal`, `StoredProfile`, `StartSessionParams`,
  `ProfileStore`) pasan a `Types/ProfileStore.luau`; los del cable (`StateMessage`,
  `ServerTransport`, `ClientTransport`, `FrameSignal`) a `Types/Wire.luau`. `Context.luau` los
  reexporta con el mismo nombre (`export type ProfileStore = ProfileStoreTypes.ProfileStore`), de
  modo que ningún archivo que los usa cambia. Correr `lune run tools/check`. Expected:
  `check: 6 steps passed`, sin cambios de conducta.
- [ ] **Paso 2: quitar el detector de cambios de `Config.Movement`** (aplazado): borrar de
  `tests/server/Services/Movement.spec.luau` el `describe("Config.Movement")` que compara la tabla
  entera con tres literales.
- [ ] **Paso 3: pruebas que fallan.**
  - `tests/shared/Infra/Net.spec.luau`:
    `it("declares CalmStart, CalmCancel and SprintSet with their schema and rate")`:
    `Schema.check(Actions.CalmStart.args, {})` y `{ targetUserId = 148009906 }` pasan;
    `{ targetUserId = 0 }` y `{ targetUserId = 1.5 }` no; `Schema.check(Actions.SprintSet.args, { on = true })`
    pasa y `{}` no; `Actions.CalmStart.mutating == true`, `Actions.SprintSet.mutating == false`;
    `Actions.CalmStart.rate` es `{ 2, 2 }`.
  - `tests/server/Services/Movement.spec.luau`:
    `it("isSprinting is false until setSprint turns it on, and forgotten when the session closes")`.
  - `tests/client/Controllers/NetClient.spec.luau`:
    `it("fires Noticed with a bump notice the server sent")` (el transporte doble entrega
    `{ kind = "bump", hazard = "pothole" }` y la señal llega con esa tabla);
    `it("ignores a notice that is not a known kind or hazard")` (`{ kind = "bump", hazard = "lava" }`
    y `"bump"` no disparan nada).
  - `tests/client/UI/App.spec.luau`: `it("registers the trip HUD after the Capture button")`: los
    nombres de `App.screens` contienen, en este orden, `CaptureButton`, `SleepBar`, `CalmButton`,
    `SprintButton` y `WeightIndicator`.
- [ ] **Paso 4: correr** `jest-roblox --backend studio-cli --testPathPattern "Net.spec|Movement.spec|NetClient.spec|App.spec"`.
  Expected: FAIL en las cuatro pruebas nuevas.
- [ ] **Paso 5: implementar** los tipos, acciones, claves y valores de `Config`; los módulos nuevos
  como esqueletos (`name`, `init`, `start`, y lo que su tipo pida con el relleno de arriba); los
  rellenos en `Beasts`, `Trip`, `BeastView` y `Carry`; la bandera de `Sprint` y `teleport` en
  `Movement`; `NetClient.Noticed` escuchando `transport.onNotice` y validando `kind` y `hazard`;
  ambos `Main`, `App.screens`, la lista y las dependencias de `ClientHarness`, y `Hazards` en la
  tabla de `require` y en el `BOOT_ORDER` de `ServerHarness` (entre `World` y `Beasts`), con
  `serverTime` (el mismo `FakeClock`) y `seed = options.seed or 1` en sus dependencias.
- [ ] **Paso 6:** anotar en `decisions.md` **D53 · Reloj compartido del viaje**: `serverTime`
  (`Workspace:GetServerTimeNow()`) en `ServerDeps` y `ClientDeps`; todo instante que viaja al
  cliente para calcular algo se mide con él; `deps.clock` sigue para lo que solo ve el servidor.
- [ ] **Paso 7: correr** `lune run tools/check`. Expected: `check: 6 steps passed`. Play en Studio
  con un cliente. Expected: consola sin errores y `server started with 10 modules`.
- [ ] **Paso 8: commit** `feat(001): contratos del sprint 2 (R001-T023)`.

---

### R001-T099 · Interfaz: Motion se salta lo oculto, Motion y Layers partidos, limpieza de Input.bindButton

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T022 · **Recorte:** no
- **Conducta:** Prepara la interfaz para el HUD del viaje. Recoge tres aplazados del sprint 1:
  «Motion se salta lo que no se ve», «Partir Motion y Layers» y «Limpieza y guarda de
  Input.bindButton».
- **Verificación:** `lune run tools/check` completo, sin avisos de tamaño en `Motion` ni `Layers`

**Archivos:**
- Mover y partir: `src/client/UI/Motion.luau` → `src/client/UI/Motion/init.luau`,
  `Motion/Buttons.luau` (`bindButton`) y `Motion/Windows.luau` (`openWindow`, `closeWindow`,
  `setSelection`); `src/client/UI/Primitives/Layers.luau` → `Layers/init.luau` y
  `Layers/Text.luau` (`text`, `setText` y su etiqueta)
- Modificar: `src/client/UI/Theme.luau` (`Motion.VisibilityCheckSeconds`),
  `src/client/Controllers/Input.luau`, `tests/client/UI/Motion.spec.luau`,
  `tests/client/Controllers/Input.spec.luau`

**Interfaces:**
- La API pública no cambia: `Motion.start`, `spin`, `pulse`, `bindButton`, `openWindow`,
  `closeWindow`, `setSelection`, `activeCount` y todo `Layers.*` se llaman igual desde
  `script.Parent.Motion` y `script.Parent.Layers`. Ningún archivo pasa de 250 líneas.
- Produce `Theme.Motion.VisibilityCheckSeconds = 0.25` (valor de partida).
- `Input.bindButton(action, button)`: un mismo par se enlaza una vez; el `InputBinding` de un botón
  se destruye cuando el botón sale del árbol (`button.Destroying`). `Input.start` llamado dos
  veces lanza `Input.start: already started`.

- [ ] **Paso 1: pruebas que fallan.**
  - `Motion.spec`: `it("does not turn or pulse an instance that is hidden")`: un `Frame` con
    `Visible = false` registrado con `spin` y un `UIStroke` dentro de otro oculto con `pulse`; tras
    `VisibilityCheckSeconds` y dos fotogramas, `Rotation` y `Thickness` siguen igual;
    `it("moves it again once it is shown")`: `Visible = true`, otro intervalo, y `Rotation` cambia.
  - `Input.spec`: `it("binds the same button to the same action once")` (dos llamadas dejan un
    solo `InputBinding` con ese `UIButton`); `it("drops the binding of a button that is destroyed")`
    (tras `button:Destroy()` y `task.wait()`, no queda binding con ese botón);
    `it("throws when started twice")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "Motion.spec|Input.spec"`.
  Expected: FAIL en las cinco nuevas.
- [ ] **Paso 3: implementar** la visibilidad en el bucle de `Motion`: cada
  `VisibilityCheckSeconds` vuelve a calcular qué registros se ven (la función `isShown` que ya
  existe, sobre la instancia o, para `UIScale` y `UIStroke`, su padre) y cada fotograma mueve solo
  esos. Después partir `Motion` y `Layers` sin cambiar su API.
- [ ] **Paso 4: implementar** las guardas de `Input`.
- [ ] **Paso 5: correr** `lune run tools/check`. Expected: `check: 6 steps passed` y ningún aviso
  de tamaño de `UI/Motion` ni de `UI/Primitives/Layers` en la salida de `tools/arch`.
- [ ] **Paso 6: commit** `refactor(001): Motion se salta lo oculto; Motion y Layers partidos (R001-T099)`.

---

### R001-T100 · Arnés de pruebas del servidor y red: specs partidas, rechazos contados y acciones sin manejador

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T022 · **Recorte:** no
- **Conducta:** Un arnés común para las pruebas de servicios, antes de que el sprint añada cinco
  archivos de pruebas más, y la red lista para acciones nuevas. Recoge los aplazados «Partir las
  specs de NetRouter y PlayerStateSync», «Contar todos los rechazos de NetRouter», «Registro de
  opId que conserva las operaciones en curso», «Validación de acciones al arrancar» y la parte de
  «Quitar duplicación» que copia el arranque y los dobles de transporte en cada spec.
- **Verificación:** `lune run tools/check` completo; ninguna spec de servidor por encima de 300
  líneas

**Archivos:**
- Crear: `tests/server/ServerHarness.luau`,
  `tests/server/Services/Trip/Capture.spec.luau`, `tests/server/Services/Trip/Delivery.spec.luau`,
  `tests/server/Services/NetRouterChecks.spec.luau`,
  `tests/shared/Infra/PlayerStateSyncSend.spec.luau`
- Modificar: `src/server/Services/NetRouter.luau`, `src/shared/Infra/OpLog.luau`,
  `src/shared/Infra/RateLimiter.luau`, `tests/server/Services/NetRouter.spec.luau`,
  `tests/shared/Infra/PlayerStateSync.spec.luau`, `tests/shared/Infra/OpLog.spec.luau`,
  `tests/shared/Infra/RateLimiter.spec.luau`, `tests/server/Services/Beasts.spec.luau`,
  `tests/server/Services/World.spec.luau`, `tests/server/Services/DevTools.spec.luau`
- Borrar: `tests/server/Services/Trip.spec.luau` (sus pruebas pasan, sin cambios, a
  `Trip/Capture.spec` y `Trip/Delivery.spec`)

**Interfaces:**
- Produce `tests/server/ServerHarness.luau` (la spec llama a `jest.resetModules()` antes de
  `boot` y a `destroy` después de cada prueba):
  ```luau
  -- `modules`: names of services, or a module table (a double such as FakeTrip) used as it is.
  export type Options =
      { read modules: { string | Lifecycle.Module }?, read seed: number?, read world: boolean? }
  export type Harness = {
      clock: FakeClock.FakeClock, frame: Packages.Signal<number>, players: FakePlayers.FakePlayers,
      store: FakeProfileStore.FakeProfileStore, ctx: Context.ServerContext, root: Folder,
      sent: { [Player]: { unknown } }, notices: { [Player]: { unknown } }, operations: number,
  }
  ServerHarness.boot(options: Options?): Harness
  ServerHarness.enter(h: Harness, userId: number, position: Vector3): (Player, Context.Session)
  ServerHarness.moveTo(h: Harness, player: Player, position: Vector3)
  ServerHarness.act(h: Harness, session: Context.Session, name: string, args: Context.ActionArgs): Context.ActionResult
  ServerHarness.step(h: Harness, seconds: number)        -- avanza el reloj y dispara un fotograma
  ServerHarness.run(h: Harness, seconds: number)         -- pasos de 0,2 s hasta sumar `seconds`
  ServerHarness.lastState(h: Harness, player: Player, key: string): unknown
  ServerHarness.stateCount(h: Harness, player: Player, key: string): number
  ServerHarness.destroy(h: Harness)
  ```
  `boot` arranca, en el orden de `Main`, los nombres de su `BOOT_ORDER` (`PlayerSession`,
  `NetRouter`, `PlayerStateSync`, `Persistence`, `Movement`, `World`, `Beasts`, `Trip`) o los de
  `options.modules`. Cada nombre sale de una tabla que `boot` construye en cada llamada con un
  `require` estático por módulo (`PlayerSession = require(Services.PlayerSession)`, …;
  `PlayerStateSync` desde `Shared.Infra`), porque `tools/arch` rechaza un `require` dinámico
  también en `tests/`. Así el arnés nombra solo módulos que existen hoy; `Hazards` lo añade
  R001-T023, que lo crea. Un nombre que no está en la tabla lanza `unknown module "<name>"`. Pasa
  `clock` de un `FakeClock` que empieza en 1000 y `worldRoot = root` solo si `options.world`;
  `options.seed` se guarda en el arnés y R001-T023 lo pasa como `deps.seed`, junto con
  `deps.serverTime` del mismo `FakeClock`, al crear esos campos de `ServerDeps` (antes no existen y
  el analizador estricto rechaza un campo de más). `act` usa un `opId` nuevo por llamada. `sent` guarda
  cada mensaje de estado que el transporte doble recibe, y `notices` cada aviso.
- Produce `OpLog.begin(self, opId: string)`: la entrada queda en curso (`find` devuelve
  `Result.fail("in_progress")`) y el desalojo de las más viejas se la salta hasta que `remember`
  le da su respuesta.
- `RateLimiter.new` lanza con `capacity < 1` o `windowSeconds <= 0`.
- `NetRouter` cuenta con `Log.count("NetRouter", code)` todo rechazo, también el de un manejador y
  el `in_progress`; y, un instante después de su `start` (`task.defer`), cuenta
  `missing_handler` y avisa con `Log.warn` por cada acción declarada sin manejador.

- [ ] **Paso 1: crear el arnés y mover a él, sin cambiar ninguna prueba,** `Trip.spec` (partida en
  `Trip/Capture.spec` con «capture», «in progress», «refusals» y «contested», y `Trip/Delivery.spec`
  con «delivery», «aftermath», «when a player leaves» y «carrier»), `Beasts.spec`, `World.spec` y
  `DevTools.spec`. Partir `NetRouter.spec` (los `describe` de forma, sesión, frecuencia y orden van a
  `NetRouterChecks.spec`) y `PlayerStateSync.spec` (lo de envío y fallos de envío va a
  `PlayerStateSyncSend.spec`). Correr `jest-roblox --backend studio-cli`. Expected: en verde el
  mismo número de pruebas que antes del paso (354 en `d09bdcc`), ahora en más archivos.
- [ ] **Paso 2: pruebas que fallan.**
  - `OpLog.spec`: `it("keeps an operation in progress while 64 newer ones are remembered")`.
  - `RateLimiter.spec`: `it("throws on a window of 0 seconds or a capacity below 1")`.
  - `NetRouterChecks.spec`: `it("counts a refusal that the handler returns")`
    (`Log.counter("NetRouter", "too_soon")` sube en 1);
    `it("counts an in_progress answer")`;
    `it("counts and warns once per declared action without a handler, after every start")`
    (con solo `Ping` registrado, tras `task.wait()`, `Log.counter("NetRouter", "missing_handler")`
    es el número de acciones declaradas menos una).
- [ ] **Paso 3: correr** `jest-roblox --backend studio-cli --testPathPattern "OpLog|RateLimiter|NetRouterChecks"`.
  Expected: FAIL en las cinco nuevas.
- [ ] **Paso 4: implementar** `OpLog.begin` (y que `NetRouter.execute` lo use en vez de
  `remember(opId, IN_PROGRESS)`), la guarda de `RateLimiter.new` y el conteo de `NetRouter`.
- [ ] **Paso 5: correr** `lune run tools/check`. Expected: `check: 6 steps passed`; en la salida de
  `tools/arch`, ningún archivo de `tests/server` ni `tests/shared/Infra` por encima de 300 líneas.
- [ ] **Paso 6: commit** `test(001): arnés del servidor y red endurecida (R001-T100)`.

---

### R001-T024 · SleepRules: barra en función del tiempo, tropiezos y estados

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T023 · **Recorte:** no
- **Conducta:** La regla central del viaje como funciones puras.
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Crear: `src/shared/Rules/SleepRules.luau`, `tests/shared/Rules/SleepRules.spec.luau`

**Interfaces:**
- Consume `Types/Trip` (`SleepState`, `Mood`) y `Config.Trip` (`SleepMax`, `RestlessAt`,
  `CalmGain`).
- Produce, todas puras y con el resultado congelado:
  ```luau
  SleepRules.start(value: number, now: number, rate: number): SleepState
  SleepRules.meterAt(state: SleepState, now: number): number       -- entre 0 y SleepMax
  SleepRules.bump(state: SleepState, now: number, loss: number): SleepState
  SleepRules.calm(state: SleepState, now: number): SleepState      -- + CalmGain, tope SleepMax
  SleepRules.pause(state: SleepState, now: number): SleepState     -- rate 0 (zona y Calm, D58)
  SleepRules.resume(state: SleepState, now: number, rate: number): SleepState
  SleepRules.rateFor(drain: number, reduction: number): number     -- drain · (1 − reduction)
  SleepRules.stateOf(meter: number): Mood
  SleepRules.emptyAt(state: SleepState): number                   -- math.huge con rate 0
  SleepRules.lowest(states: { SleepState }, now: number): number?  -- índice de la más baja
  ```
  `meterAt` con `now < state.at` devuelve `state.value` (un cliente por detrás del servidor).
  `rateFor` lanza si `reduction` no está en `[0, 1)`.

- [ ] **Paso 1: pruebas que fallan**, en `describe` de pocas pruebas cada uno:
  - `it("falls by rate times the seconds since at")`: `meterAt(start(100, 10, 2), 20) == 80`.
  - `it("never goes below 0")`: `meterAt(start(100, 10, 2), 70) == 0`.
  - `it("reads the value at a moment before at, as a client behind the server")`:
    `meterAt(start(100, 10, 2), 5) == 100`.
  - `it("takes the loss from the value at that moment and moves at to it")`:
    `bump(start(100, 0, 2), 5, 8)` es `{ value = 82, at = 5, rate = 2 }`.
  - `it("does not bump below 0")`: `bump(start(10, 0, 0), 0, 12).value == 0`.
  - `it("calm turns 20 into 55 (E04)")`: `meterAt(calm(start(40, 0, 2), 10), 10) == 55`.
  - `it("calm never goes above 100")`: `calm(start(80, 0, 0), 0).value == 100`.
  - `it("a paused bar keeps its value however long it waits")`:
    `meterAt(pause(start(100, 0, 2), 10), 500) == 80`.
  - `it("a resumed bar falls again from the moment it resumed")`:
    `meterAt(resume(pause(start(100, 0, 2), 10), 500, 2), 510) == 60`.
  - `it("is Asleep above 30, Restless from 30 down to above 0, and Awake at 0")`:
    `stateOf(30.01) == "Asleep"`, `stateOf(30) == "Restless"`, `stateOf(0.01) == "Restless"`,
    `stateOf(0) == "Awake"`.
  - `it("slows the drain by the reduction, for Soft Grip")`: `rateFor(2, 0) == 2`,
    `rateFor(2, 0.05)` ≈ 1,9; `rateFor(2, 1)` y `rateFor(2, -0.1)` lanzan.
  - `it("empties at the moment the bar reaches 0, and never while paused")`:
    `emptyAt(start(100, 10, 2)) == 60`; `emptyAt(pause(start(100, 0, 2), 0)) == math.huge`.
  - `it("picks the lowest bar at that moment")`: con `start(90, 0, 1)`, `start(50, 0, 0)` y
    `start(60, 0, 3)` en `now = 5` (85, 50, 45) devuelve 3; con `{}` devuelve `nil`.
  - `it("returns new states and leaves the given one untouched")`: el estado de entrada está
    congelado y `bump`, `calm`, `pause` y `resume` no lanzan.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern SleepRules`.
  Expected: FAIL, el módulo no existe.
- [ ] **Paso 3: implementar** `SleepRules`.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`, con la regla de
  `tools/arch` que pide una prueba por módulo de `Rules` cumplida.
- [ ] **Paso 5: commit** `feat(001): SleepRules (R001-T024)`.

---

### R001-T025 · MovementRules: Speed, peso, Sprint e indicador de tres estados

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T023 · **Recorte:** no
- **Conducta:** Convierte `Speed` y peso en velocidad real y decide el indicador de cada bestia.
  En este sprint el `Speed` es `Config.Movement.FixedSpeed`.
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Crear: `src/shared/Rules/MovementRules.luau`, `tests/shared/Rules/MovementRules.spec.luau`

**Interfaces:**
- Consume `Config.Movement` y `Config.Trip` (`SprintSpeed`, `RestlessSlow`, `SleepMax`,
  `RestlessAt`), con las [fórmulas](#viaje-y-movimiento) de la tabla de partida.
- Produce:
  ```luau
  export type Indicator = "reach" | "tight" | "heavy"
  export type Pace = { read speed: number, read weight: number, read sprinting: boolean, read restless: boolean }
  MovementRules.speedFactor(speed: number): number
  MovementRules.walkSpeed(speed: number): number
  MovementRules.loadFactor(speed: number, weight: number): number
  MovementRules.walkFactor(pace: Pace): number      -- dentro de [MinFactor, MaxFactor]
  MovementRules.estimateSleep(speed: number, weight: number, drain: number, distance: number): number
  MovementRules.indicator(speed: number, weight: number, drain: number, distance: number): Indicator
  ```

- [ ] **Paso 1: pruebas que fallan.**
  - `it("walks at the base speed at Speed 0")`: `walkSpeed(0) == 16`.
  - `it("walks twice as fast at Speed 2000 and grows on the way")`: `walkSpeed(2000) == 32` y
    `walkSpeed(1000) < walkSpeed(2000)`.
  - `it("never reaches three times the base speed")`: `walkSpeed(1e6)` está entre 47,9 y 48 sin
    llegar.
  - `it("slows a new player carrying a Common of Meadow by 10 % at most")`: para cada especie de
    `Config.Beasts` con `biome == "Meadow"` y `rarity == "Common"`,
    `loadFactor(0, weight) >= 1 - Config.Movement.CommonMeadowMaxSlow`.
  - `it("never slows below 35 %")`: `loadFactor(0, 1000) == 0.35`.
  - `it("carries more with more Speed")`: `loadFactor(0, 40) == 0.6` y `loadFactor(1000, 40) == 0.8`.
  - `it("multiplies by 1.4 while sprinting and takes 15 % off while restless")`:
    `walkFactor({ speed = 0, weight = 0, sprinting = true, restless = false }) == 1.4` y
    `walkFactor({ speed = 0, weight = 0, sprinting = false, restless = true }) == 0.85`.
  - `it("keeps the walk factor between 0.35 and 3")`:
    `{ speed = 1e6, weight = 0, sprinting = true, restless = false }` da 3 y
    `{ speed = 0, weight = 1000, sprinting = false, restless = true }` da 0,35.
  - `it("estimates the Sleep left on arrival")`: `estimateSleep(0, 8, 1.8, 200)` ≈ 75,5 (dos
    decimales: 75,54).
  - `it("is reach above 30, tight above 0 and heavy otherwise")`:
    `indicator(0, 8, 1.8, 200) == "reach"`, `indicator(0, 35, 2.4, 340) == "tight"`,
    `indicator(0, 70, 3.0, 420) == "heavy"`.
  - `it("turns a heavy beast into a lighter mark with more Speed (E13)")`:
    `indicator(0, 70, 3.0, 420) == "heavy"` y `indicator(20000, 70, 3.0, 420) == "reach"`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern MovementRules`.
  Expected: FAIL, el módulo no existe.
- [ ] **Paso 3: implementar** `MovementRules`.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5: commit** `feat(001): MovementRules (R001-T025)`.

---

### R001-T026 · Las cuatro especies de Meadow, su registro y la validación de Config

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T025 · **Recorte:** no
- **Conducta:** El contenido del primer bioma como datos, con un validador que impide arrancar el
  servidor con datos rotos.
- **Verificación:** `lune run tools/check` completo; Play en Studio arranca y, con una especie
  rota a propósito en una copia local, no arranca y nombra el campo

**Archivos:**
- Crear: `src/shared/Config/Validate.luau`, `src/shared/Rules/BeastRegistry.luau`,
  `tests/shared/Config/Validate.spec.luau`, `tests/shared/Rules/BeastRegistry.spec.luau`,
  `docs/balance.md`
- Modificar: `src/shared/Config/Beasts.luau`, `src/server/Main.server.luau` (una línea),
  `specs/001-lanzamiento/decisions.md`

**Interfaces:**
- Produce `Config.Beasts` con las cuatro especies de la [tabla](#las-cuatro-especies-de-meadow-r001-t026),
  en ese orden.
- Produce `Validate.species(list: { Beast.Species }): { string }` (un mensaje por problema, vacío si
  no hay), `Validate.all(): { string }` (toda la configuración del juego) y `Validate.assert()`, que
  lanza `Config is invalid:` seguido de un problema por línea. `Main.server.luau` llama a
  `Validate.assert()` antes de `Lifecycle.run`.
  Reglas: cada campo de `Species` presente y del tipo; números finitos y mayores que 0; `id` único;
  `biome` en `{ "Meadow", "Swamp", "Canyon" }`; dentro de un bioma, cada rareza más alta tiene más
  `weight`, `sleepDrain`, `cageDamage` y `coinsPerSecond` que la anterior.
- Produce `BeastRegistry.get(id: string): Beast.Species` (lanza `unknown species "<id>"`),
  `BeastRegistry.has(id: string): boolean` y `BeastRegistry.inBiome(biome: string): { Beast.Species }`,
  de `Common` a `Epic`.

- [ ] **Paso 1: pruebas que fallan.**
  - `Validate.spec`: `it("passes the game's own config")` (`Validate.all()` es `{}`);
    `it("names the field when a species misses its weight")` (una especie `x` sin `weight` da
    `{ "species x: weight is missing or not a positive number" }`);
    `it("refuses a rarer species that is not heavier than the one before")` (el mensaje nombra
    `weight` y las dos especies); `it("refuses two species with the same id")`;
    `it("refuses a species of a biome the world does not have")`;
    `it("assert throws with every problem in the message")`.
  - `BeastRegistry.spec`: `it("get returns the species of a known id")`;
    `it("get throws naming an unknown id")`;
    `it("lists the four species of Meadow from Common to Epic")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "Validate|BeastRegistry"`.
  Expected: FAIL, los módulos no existen.
- [ ] **Paso 3: implementar** las especies, `Validate` y `BeastRegistry`; la llamada en `Main`.
- [ ] **Paso 4:** abrir `docs/balance.md` con las dos tablas de partida de este plan (especies y
  lo que dan con `FixedSpeed = 0`) y anotar **D54 · Balance de partida de Meadow** en
  `decisions.md`: los números de la tabla, que son de partida y que el control del viaje los
  ajusta.
- [ ] **Paso 5: correr** `lune run tools/check`. Expected: `check: 6 steps passed`
  (`MovementRules.spec` sigue en verde con la `Common` de peso 8).
- [ ] **Paso 6: commit** `feat(001): especies de Meadow y validación de Config (R001-T026)`.

---

### R001-T027 · Servicio del viaje: barra, Calm, Sprint, tropiezos y escape

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T024, R001-T026, R001-T100 · **Recorte:** no
- **Conducta:** El servidor lleva el viaje con `serverTime` y aplica las reglas. Hasta el sprint 6
  todo escape suelta la carga al instante (D32).
- **Verificación:** `lune run tools/check` completo; Play con dos clientes (una persona), o en su
  defecto un cliente y teletransportes desde el servidor

**Archivos:**
- Mover y partir: `src/server/Services/Trip.luau` → `src/server/Services/Trip/init.luau`
  (ciclo de vida, acciones, API pública, bucle), `Trip/Capture.luau` (captura en curso, lo que hoy
  hace `Trip`), `Trip/Meters.luau` (barras por sesión, tropiezos, escape, pausa, publicación) y
  `Trip/Calm.luau` (cargas, `Calm` propio y ayuda)
- Crear: `src/shared/Rules/HazardRules.luau`, `tests/shared/Rules/HazardRules.spec.luau`,
  `tests/server/Services/Trip/Meters.spec.luau`, `tests/server/Services/Trip/Escape.spec.luau`,
  `tests/server/Services/Trip/Calm.spec.luau`
- Modificar: `src/server/Services/Beasts.luau` (`release`, `setMood`),
  `tests/server/Services/Trip/Delivery.spec.luau`, `specs/001-lanzamiento/decisions.md`

**Interfaces:**
- Consume `SleepRules`, `BeastRegistry`, `HazardRules`, `ctx.Hazards.Bumped`,
  `ctx.Movement.isSprinting`, `ctx.Movement.positionOf`, `ctx.World.isInDeliveryZone`,
  `ctx.deps.serverTime`.
- Produce `HazardRules.loss(kind: Trip.Hazard, sprinting: boolean, reduction: number): number` =
  `Bumps[kind] · (SprintBumpFactor si sprinting) · (1 − reduction)`; lanza con un `kind` que no
  está en `Bumps`.
- Produce lo que R001-T023 dejó de relleno: `Trip.cancel`, `Trip.loadOf` (suma de `weight` de la
  carga y si alguna barra está `Restless`), `Trip.metersOf`, `Trip.calmChargesOf`, las señales
  `BeastEscaped`, `TripStarted` y `TripEnded`; `Beasts.release` (pone la bestia en el suelo en
  `position`, aplica `Escaped`, guarda `lostBy` y `awake` y los muestra como atributos `LostBy` y
  `Awake`; `false` si la transición no vale) y `Beasts.setMood` (atributo `Mood` del modelo de una
  bestia `Carried`).
- Acciones: `CalmStart` y `CalmCancel`. Códigos de rechazo de `CalmStart`, que nunca gastan
  carga: `no_charges`; `nothing_to_calm` (sin carga propia y sin destino, el destino no lleva
  nada, o todas las barras de la carga calmada están en `SleepMax`); `too_far` (destino a más de
  `CalmDistance`); `busy` (ya hay un `Calm` en curso).
- Estado hacia el cliente: `trip`, `calmCharges` y `calm`, cada uno solo cuando cambia. Aviso
  `{ kind = "bump", hazard = kind }` por `ctx.deps.net.sendNotice` a quien tropieza con carga.
- Reglas del servicio:
  - Al cargar (`Captured` o `Caught`) nace la barra con `SleepRules.start(v, serverTime, rateFor(drain, 0))`,
    con `v = SleepMax` o `LooseSleep` (50) si la bestia estaba suelta. Con la carga vacía antes,
    dispara `TripStarted`.
  - `Hazards.Bumped(session, kind)` quita `HazardRules.loss(kind, isSprinting, 0)` a cada barra de
    su carga y manda el aviso.
  - Cada ciclo de `CHECK_SECONDS` (0,2 s): la bestia cuya barra llega a 0 escapa con
    `Beasts.release(id, posición, userId, true)`, sale de la carga y dispara `BeastEscaped`; el
    cambio de `Mood` de una barra se escribe con `Beasts.setMood`; la zona de entrega propia
    rellena las cargas de `Calm` hasta `CalmCharges`, detiene las barras de lo que quede en brazos
    y entrega como hoy.
  - `Calm` (propio o con `targetUserId`): exige 2 s con el que calma a menos de
    `CalmMoveTolerance` del punto donde empezó. Mientras dura, las barras de la carga calmada (la
    propia o la del jugador al que se ayuda) se detienen con `SleepRules.pause` (D58, decisión del
    usuario). Una barra sigue detenida mientras quede al menos una causa: la zona de entrega propia
    o cualquier `Calm` en curso sobre esa carga, también de dos jugadores a la vez; con la última
    se reanuda con `SleepRules.resume` y su ritmo de especie. Se completa en la primera
    comprobación con `CalmSeconds` o más desde el `CalmStart`: `SleepRules.calm` sobre la barra más
    baja y una carga menos. Si el que calma se mueve, sale o pulsa `CalmCancel`, o el destino sale
    o se aleja más de `CalmDistance`, se cancela sin gastar y las barras se reanudan (la muerte la
    añade R001-T028).
    El servicio guarda por barra su `baseRate` y un contador de causas que la detienen, y aplica
    cada cambio del contador con `SleepRules.hold(state, now, baseRate, holds)`.
  - Con la carga vacía otra vez, `TripEnded` con `"delivered"`, `"lost"` o `"cancelled"`.
  - `Trip.cancel(session)` aplica `Cancelled` a cada bestia de la carga (desaparece, no queda
    suelta) y termina el viaje.
  - Al salir el jugador, como hoy, la carga queda suelta donde estaba, ahora con
    `Beasts.release(id, posición, userId, false)`.
- Aplazados del sprint 1 que entran aquí: «Ajustes del ciclo de captura de Trip» (`pen` se publica
  con copia de cada entrada, `lastCheck` empieza en la hora del `start`, la captura en curso se
  comprueba cada fotograma), «Contador de guardado fallido en la entrega»
  (`Log.count("Trip", "save_failed")` cuando `saveNow` devuelve `false`) y la mitad de servidor de
  «Unificar la medida de alcance» (la distancia de captura se mide en el plano XZ).

**Entrega 1 (barra, tropiezos, escape, cancelación):**

- [ ] **Paso 1:** mover `Trip.luau` a `Trip/init.luau` y sacar la captura a `Trip/Capture.luau`
  sin cambiar conducta. Correr `jest-roblox --backend studio-cli --testPathPattern "Trip/"`.
  Expected: PASS con las pruebas de R001-T100.
- [ ] **Paso 2: pruebas que fallan.**
  - `HazardRules.spec`: `it("loses 8 for a pothole, 12 for a rock, 20 for a ram and 5 for a jump")`;
    `it("loses twice as much while sprinting")` (`pothole` 16, `jump` 10);
    `it("takes the reduction off, for Suspension")` (`loss("pothole", false, 0.1)` ≈ 7,2);
    `it("throws on an unknown hazard")`.
  - Forma de las specs de servicio de esta tarea (`tools/arch` falla con cualquier función de más
    de 50 líneas, también el cuerpo de un `describe` o un `it`): `describe` de 5 pruebas como
    mucho, cada `it` de unas 8 líneas, y la preparación en el arnés o en helpers locales con
    nombre, que cada spec declara arriba: `carry(h, userId): (Player, Session, string)` (entra al
    jugador junto a una `meadow_common` nueva y la captura), `barAt(h, session, value)` (avanza el
    reloj hasta que la barra más baja vale `value`), `bump(session, kind)` (dispara
    `Hazards.Bumped`) y `meter(session): number` (`SleepRules.meterAt` de la primera barra de
    `metersOf` con la hora del arnés).
  - `Trip/Meters.spec` (con `ServerHarness`, especie `meadow_common`, `drain = BeastRegistry.get("meadow_common").sleepDrain`):
    - `it("loads a captured beast with Sleep 100 falling at its species' drain")`: el último
      `trip` es `{ { id = id, species = "meadow_common", value = 100, at = 1002, rate = drain } }`
      (la captura termina en `1000 + 2`).
    - `it("a new player walking home without bumps arrives with a Common asleep (E02)")`: tras
      capturar, `run(h, 20)`, mover a la zona de entrega propia y un ciclo más: la bestia está en
      `delivered` y nunca escapó.
    - `it("a pothole takes 8, and 16 while sprinting")`: `Hazards.Bumped:Fire(session, "pothole")`
      deja `metersOf(session)[1].value == 100 - 8` en el mismo instante; con
      `Movement.setSprint(session, true)`, otro bache deja 76.
    - `it("sprinting through four potholes on the way home leaves a Common restless (E03)")`:
      `run(h, 10)` (el camino con `Sprint` desde el centro de su banda), `setSprint(true)` y
      cuatro baches: `meter(session)` ≈ 18, `SleepRules.stateOf(meter(session)) == "Restless"` y
      `loadOf(session).restless == true`.
    - `it("publishes the bar only when it changes")`: tras cargar, `run(h, 5)` no añade mensajes
      con `trip` (`stateCount` igual); un bache añade uno.
    - `it("marks the model Restless when its bar reaches 30")`: tras `(100 - 30) / drain + 0.2` s,
      el atributo `Mood` del modelo es `"Restless"` (arnés con `world = true`).
    - `it("sends a bump notice to whoever bumps with cargo")`: `h.notices[player]` termina en
      `{ kind = "bump", hazard = "pothole" }`; un bache sin carga no manda nada.
  - `Trip/Escape.spec` (misma forma y mismos helpers):
    - `it("leaves the beast loose and awake where the player is when its bar reaches 0")`: tras
      `100 / drain + 0.2` s, `Beasts.get(id)` tiene `state = "Loose"`, `awake = true`,
      `lostBy = userId` y la posición del jugador en el suelo; `cargoOf` vacío; `BeastEscaped` y
      `TripEnded("lost")` disparadas una vez.
    - `it("escapes once when a bump and the drain empty the bar in the same check")`: barra a 3,
      bache de 8 y un ciclo: una sola `BeastEscaped` y una sola `TripEnded`.
    - `it("cancel makes the cargo disappear without leaving it loose")`: `Trip.cancel(session)`
      deja la bestia `Gone`, la carga vacía y `TripEnded("cancelled")`.
    - `it("a player who leaves with cargo leaves it loose and asleep, and the pen stays (E07)")`:
      entrega una, captura otra, sale: la segunda queda `Loose` con `awake = false`, y el perfil
      guardado en `FakeProfileStore` tiene 1 bestia.
    - `it("starts a trip with the first beast and ends it when the cargo is empty again")`:
      `TripStarted` una vez al cargar; `TripEnded("delivered")` al entregar.
- [ ] **Paso 3: correr** `jest-roblox --backend studio-cli --testPathPattern "HazardRules|Trip/"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 4: implementar** `HazardRules`, `Trip/Meters.luau`, lo que toca a `Trip/init.luau`,
  `Beasts.release`, `Beasts.setMood` y los tres aplazados.
- [ ] **Paso 5: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 6: commit** `feat(001): barra del viaje, tropiezos y escape (R001-T027)`, y revisión
  con contexto limpio de este commit.

**Entrega 2 (Calm, ayuda y zona de entrega):**

- [ ] **Paso 7: pruebas que fallan.**
  - `Trip/Calm.spec` (misma forma y mismos helpers, más `calmDone(h)`, que corre el arnés hasta la
    comprobación que completa el `Calm`):
    - `it("starts with 2 charges")`: `calmChargesOf(session) == 2` y el estado `calmCharges` es 2.
    - `it("Calm on a bar at 20 raises it to 55 after 2 s still, and spends one charge (E04)")`:
      `barAt(h, session, 20)`, `CalmStart {}` ok, `calmDone(h)`: `meter(session) == 55` (la barra
      estuvo detenida), cargas 1, estado `calm` borrado.
    - `it("stops the bar while Calm lasts")`: a 1 s de un `CalmStart` con la barra en 20,
      `meter(session) == 20` y el ritmo publicado en `trip` es 0.
    - `it("moving before 2 s cancels Calm and keeps the charge (E04)")`: a 1 s, `moveTo` 2 studs:
      cargas 2, `calm` borrado, y la barra vuelve a bajar desde 20 al ritmo de su especie.
    - `it("CalmCancel stops a Calm in progress without spending")`.
    - `it("refuses Calm with no_charges and busy, spending nothing")`.
    - `it("refuses Calm with nothing_to_calm when every bar is at 100, spending nothing")`: recién
      cargada (barra 100 en el mismo instante), `CalmStart {}` da `nothing_to_calm` y las cargas
      siguen en 2.
    - `it("Calm on another player within 8 studs spends the helper's charge on that player's lowest bar")`:
      B a 6 studs de A; `barAt(h, sessionA, 40)`; B pide `CalmStart { targetUserId = A }`; la
      barra de A se detiene en 40 y, tras `calmDone(h)`, está en 75; B tiene 1 carga.
    - `it("keeps a bar stopped while two players calm it and resumes it after the last one")`.
    - `it("refuses to help a player farther than 8 studs with too_far")`.
    - `it("no action of another player lowers a bar")`: ayudar a una barra en 95 la deja en 100;
      los baches de B no tocan la carga de A.
    - `it("a target who leaves cancels the help and the helper keeps the charge")`.
    - `it("a helper who walks away cancels the help and the target's bar falls again")`.
    - `it("a player who leaves while calming spends nothing")`.
  - `Trip/Delivery.spec`: `it("refills Calm charges in the own delivery zone and not in another player's")`.
- [ ] **Paso 8: correr** `jest-roblox --backend studio-cli --testPathPattern "Trip/"`. Expected:
  FAIL en las nuevas.
- [ ] **Paso 9: implementar** `Trip/Calm.luau`, el registro de `CalmStart` y `CalmCancel` y la
  zona de entrega (relleno y pausa).
- [ ] **Paso 10:** anotar en `decisions.md` la decisión propuesta **D55 · Las cargas de `Calm`
  no se guardan** ([decisiones propuestas](#decisiones-propuestas)). La pausa durante el `Calm` ya
  está anotada como D58 (decisión del usuario); esta tarea solo la cumple.
- [ ] **Paso 11: correr** `lune run tools/check`. Expected: `check: 6 steps passed`. Play: una
  persona con dos clientes (o el agente con un cliente y teletransportes desde el servidor, sin
  carga o con `Movement.teleport`): capturar, ver bajar la barra en el estado `trip`, un `Calm`
  propio, uno a otro jugador y un escape.
- [ ] **Paso 12: commit** `feat(001): Calm, ayuda y zona de entrega del viaje (R001-T027)`, y su
  revisión.

---

### R001-T028 · Bestias sueltas, exclusión de quien la perdió y aviso por Sprint

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T027, R001-T029 · **Recorte:** no
- **Conducta:** La única interacción entre jugadores sobre una bestia: atrapar la que se le escapó
  a otro. Más la población de `Meadow` y sus temporizadores.
- **Verificación:** `lune run tools/check` completo; Play con tres clientes para E05 y E06 (una
  persona)

**Archivos:**
- Mover y partir: `src/server/Services/Beasts.luau` → `Beasts/init.luau` (registros, API),
  `Beasts/Models.luau` (modelo y atributos), `Beasts/Loose.luau` (bestias sueltas, aviso por
  `Sprint`) y `Beasts/Population.luau` (puntos y reaparición)
- Crear: `src/shared/Rules/LooseRules.luau`, `tests/shared/Rules/LooseRules.spec.luau`,
  `tests/server/Services/Beasts/Loose.spec.luau`,
  `tests/server/Services/Beasts/Population.spec.luau`,
  `tests/server/Services/Trip/Loose.spec.luau`
- Modificar: `src/shared/Rules/CaptureRules.luau`, `src/shared/Rules/BeastFsm.luau`,
  `src/server/Services/Trip/init.luau`, `src/server/Services/Trip/Capture.luau`,
  `tests/shared/Rules/CaptureRules.spec.luau`, `tests/server/Services/Beasts.spec.luau`,
  `specs/001-lanzamiento/decisions.md`

**Interfaces:**
- Consume `SpawnRules.points`, `SpawnRules.respawnPoint`, `WorldLayout.bounds`, `Config.Biomes`
  (de R001-T029), `BeastRegistry`, `ctx.Movement.isSprinting` y `ctx.deps.seed`.
- Produce `LooseRules`:
  ```luau
  LooseRules.expiresAt(escapedAt: number): number           -- + LooseSeconds
  LooseRules.heading(rng: Random): WorldLayout.Point        -- vector unitario en XZ
  LooseRules.run(from: WorldLayout.Point, heading: WorldLayout.Point, seconds: number,
      bounds: WorldLayout.Zone): (WorldLayout.Point, WorldLayout.Point)  -- rebota en el borde
  ```
- Produce `Beasts.noticedUntil` de verdad. `Beasts` lleva un único bucle (cada
  `Config.Movement.CheckSeconds`) que: marca `noticed[beastId][userId] = now + NoticeSeconds` para
  cada sesión con `isSprinting` a `NoticeDistance` o menos de una bestia `Sleeping`; expira las
  bestias sueltas (`Expired`); mueve con `PivotTo` las sueltas despiertas con `LooseRules.run`
  dentro de `WorldLayout.bounds()`; vuelve a poblar cada punto 45 s después de su captura, con un
  `id` nuevo en `SpawnRules.respawnPoint`; y borra los registros `Penned` y `Gone` pasados
  `RecordKeepSeconds`.
- Una bestia suelta tiene `ModelStreamingMode = Persistent` mientras está suelta.
- `CaptureRules.holdSeconds` devuelve `math.huge` para un estado que no se captura; `Trip`
  comprueba el rechazo antes que la espera. `BeastFsm` congela sus filas internas.
- `Trip` conecta `Humanoid.Died` de cada personaje: la carga queda suelta donde muere, dormida, y
  un `Calm` en curso de ese jugador se cancela sin gastar.
- `Trip.refusal` pasa a `CaptureRules` `noticedUntil = ctx.Beasts.noticedUntil(beastId, userId)` y
  `lostByMe = beast.lostBy == userId`.
- Aplazados que entran aquí: «La muerte suelta la carga», «Temporizadores de bestia suelta,
  perdida y reaparición», «Pruebas de captura pisada» (la de entrega múltiple espera a los carros:
  `ArmSlots = 1`), «Pruebas de CaptureRules: orden y estados no capturables» y la parte de
  congelar de «Congelar las tablas de BeastFsm».

- [ ] **Paso 1:** partir `Beasts` en su carpeta sin cambiar conducta. Correr
  `jest-roblox --backend studio-cli --testPathPattern "Beasts|Trip/"`. Expected: PASS.
- [ ] **Paso 2: pruebas que fallan.**
  - `LooseRules.spec`: `it("expires 10 s after the escape")`;
    `it("runs 10 studs per second along its heading")` (`run({ x = 0, z = 0 }, { x = 1, z = 0 }, 1, grande)`
    llega a `{ x = 10, z = 0 }`); `it("turns back at the edge and never leaves the bounds")`
    (desde `x = 95` hacia +x durante 1 s en una caja de 200 centrada en 0: `x == 95` y rumbo
    `{ x = -1, z = 0 }`); `it("gives the same unit heading for the same seed")`.
  - `CaptureRules.spec`: `it("checks in the order too_far, no_room, not_available, noticed, lost_it")`
    (una entrada que falla en todo da `too_far`; arreglando una cada vez salen los siguientes);
    `it("holdSeconds is math.huge for a state that cannot be captured")`.
  - `Beasts/Population.spec`: `it("puts 5, 3, 2 and 1 sleeping beasts of the four species in Meadow at start")`;
    `it("refills a captured beast's spot 45 s after the capture, at another point")` (a 44,9 s
    sigue habiendo 4 `meadow_common` dormidas; a 45,1, 5, y la nueva está a 20 studs o más de la
    vieja); `it("drops the record of a delivered beast 60 s later")`.
  - `Beasts/Loose.spec`: `it("a loose beast disappears 10 s after it escaped")`;
    `it("an asleep loose beast stays where it fell and an awake one runs")`;
    `it("a sprinting player within 12 studs cannot capture that beast for 10 s, and others can")`
    (A con `setSprint(true)` a 11 studs; `CaptureStart` de A da `noticed`, el de B da ok; pasados
    10 s, A puede); `it("a walking player within 12 studs is not noticed")`;
    `it("keeps a loose beast Persistent for every client")`.
  - `Trip/Loose.spec`, en tres `describe` («loose beast», «race», «death»), cada uno de 5 pruebas
    como mucho y cada `it` de unas 8 líneas. Helpers locales con nombre: `carry` y `barAt` (los de
    R001-T027), `loseIt(h, userId): (Session, string)` (carga una `meadow_common` y deja que su
    barra llegue a 0) y `finishBoth(h, a, b, beastId)` (los dos `CaptureFinish` en el mismo
    instante, en el orden dado):
    - `it("a Common that wakes in the arms is loose for 10 s; another player catches it with a 1.5 s hold at Sleep 50 and delivers it (E05)")`;
    - `it("refuses the loose beast to the player who lost it with lost_it (E05)")`;
    - `it("two players finishing the same loose beast at once: one gets it, the other a refusal, and it exists once (E06)")`
      (después, la bestia está en una sola carga y en ningún perfil);
    - `it("a capture finishing in the instant the loose beast expires leaves it in one state")`:
      reloj exactamente en la expiración; si llega antes `CaptureFinish`, `Carried`; si llega
      antes el fotograma, `Gone` y `not_available`;
    - `it("a second player's start does not interrupt a capture in progress")`;
    - `it("a CaptureStart on another beast replaces the player's own capture in progress")`;
    - `it("dying with cargo leaves it loose and asleep where the player died")`
      (`humanoid.Health = 0` y `task.wait()`; personaje dentro de una carpeta de `Workspace`);
    - `it("dying while calming cancels the Calm and keeps the charge")`.
- [ ] **Paso 3: correr** `jest-roblox --backend studio-cli --testPathPattern "LooseRules|CaptureRules|Beasts/|Trip/Loose"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 4: implementar** `LooseRules`, `Beasts/Loose.luau`, `Beasts/Population.luau` (que
  sustituye a los seis puntos fijos de `START_SPOTS`; la prueba `"puts six sleeping beasts"` de
  `Beasts.spec` pasa a la de población), los cambios de `CaptureRules`, `BeastFsm` y `Trip`.
- [ ] **Paso 5:** anotar en `decisions.md` la decisión propuesta **D56 · Reaparición por punto,
  con id nuevo** ([decisiones propuestas](#decisiones-propuestas)), con su número reservado.
- [ ] **Paso 5b: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 6:** Play en Studio con un cliente: el agente teletransporta al jugador desde el
  servidor junto a una bestia, la captura, espera a que despierte y comprueba que queda suelta y
  corre. Una persona juega E05 y E06 con tres clientes (Probar → Clientes y servidores → 3) y lo
  anota en la nota de la tarea.
- [ ] **Paso 7: commit** `feat(001): bestias sueltas, aviso por Sprint y población de Meadow (R001-T028)`.

---

### R001-T029 · Meadow: puntos de aparición, baches y detección en el servidor

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T026, R001-T100 · **Recorte:** no
- **Conducta:** Puebla `Meadow` desde una semilla, cierra el mapa y detecta los tropiezos con la
  posición que ve el servidor.
- **Verificación:** `lune run tools/check` completo; Play en Studio y en el teléfono (una persona)

**Archivos:**
- Crear: `src/shared/Rules/SpawnRules.luau`, `src/shared/Rules/ZoneRules.luau`,
  `src/shared/Config/Biomes.luau`, `tests/shared/Rules/SpawnRules.spec.luau`,
  `tests/shared/Rules/ZoneRules.spec.luau`, `tests/server/Services/Hazards.spec.luau`,
  `tests/server/Services/World/Map.spec.luau`, `tests/server/Services/World/Characters.spec.luau`
- Mover y partir: `src/server/Services/World.luau` → `World/init.luau` (parcelas, API),
  `World/Map.luau` (pasos de construcción) y `World/Characters.luau` (colocación y grupo de
  colisión)
- Modificar: `src/server/Services/Hazards.luau`, `src/shared/Rules/WorldLayout.luau`,
  `src/shared/Config/World.luau`, `tests/shared/Rules/WorldLayout.spec.luau`,
  `tests/server/Services/World.spec.luau`, `tests/server/Services/Beasts.spec.luau` (solo la
  aserción de anchura de `"puts six sleeping beasts"`, que pasa a
  `WorldLayout.biome("Meadow").width / 2`: con `Meadow` más ancha, los seis puntos fijos salen de
  los 60 studs de antes)

**Interfaces:**
- Produce `Config.Biomes`:
  ```luau
  export type SpawnBand = { read species: string, read count: number, read from: number, read to: number }
  -- Rows of potholes across the strip between `From` and `To` of its length, from the plaza.
  export type PotholeConfig = { read Rows: number, read From: number, read To: number,
      read Width: number, read Depth: number, read Gap: number }
  export type BiomeConfig = { read Species: { SpawnBand }, read Potholes: PotholeConfig,
      read EdgeMargin: number, read RespawnShift: number }
  -- Biomes.Meadow con los valores de la tabla de Meadow
  ```
- Produce en `WorldLayout`: `export type Zone = { read center: Point, read size: Point }`;
  `WorldLayout.rowWidth(): number` (= `PlotCount · (PlotWidth + PlotGap)`);
  `WorldLayout.biome("Meadow").width = math.max(rowWidth(), Config.World.StripWidth)`;
  `WorldLayout.bounds(): Zone` (de la trasera de la fila, `z = PlotDepth`, al final de `Meadow`, y
  de lado a lado de la fila). `Config.World.EdgeHeight = 50`.
- Produce `SpawnRules`:
  ```luau
  export type Spawn = { read species: string, read point: WorldLayout.Point }
  SpawnRules.points(seed: number, biome: string): { Spawn }
  SpawnRules.respawnPoint(rng: Random, species: string, biome: string, previous: WorldLayout.Point): WorldLayout.Point
  SpawnRules.potholes(seed: number, biome: string): { WorldLayout.Zone }
  ```
  Cada especie aparece en su banda (`from`..`to` de la longitud, desde la plaza) y a `EdgeMargin`
  o más de los lados. Los baches: `Rows` filas repartidas por igual entre `From` y `To`; en cada
  fila, baches de `Width` × `Depth` cada `Width + Gap` studs a lo ancho, dentro de `EdgeMargin`;
  las filas van por pares y la segunda de cada par se desplaza `(Width + Gap) / 2` respecto de la
  primera; la semilla elige el desfase de cada par. El azar sale de `Random.new(seed)`.
- Produce `ZoneRules.entered(from: WorldLayout.Point, to: WorldLayout.Point, zones: { WorldLayout.Zone }): { number }`:
  los índices de las zonas que el segmento `from → to` toca y en las que `from` no estaba.
- `Hazards`: cada fotograma, para cada sesión con carga (`#ctx.Trip.cargoOf(session) > 0`), el
  segmento desde su posición anterior pasa por `ZoneRules.entered` contra los baches de
  `SpawnRules.potholes(ctx.deps.seed or 1, "Meadow")`, y dispara `Bumped(session, "pothole")` por
  cada uno. Un salto con carga (`Humanoid.StateChanged` a `Jumping`) dispara
  `Bumped(session, "jump")`. Abre `debug.profilebegin("Hazards")`.
- `World`: construye en sus pasos de 3 ms los baches (marcas planas sin colisión), cuatro muros
  invisibles (`Transparency = 1`, `CanCollide = true`, `CanQuery = false`, altura `EdgeHeight`) en
  los bordes de `WorldLayout.bounds()` y la franja de `Meadow` a su nuevo ancho; crea al momento un
  `SpawnLocation` neutral en el centro de la plaza; registra el grupo de colisión `Characters`, que
  no choca consigo mismo, y pone en él cada parte de cada personaje (también las que llegan
  después); publica `plot` con `PlayerStateSync.set`; y suelta su conexión de fotograma al
  terminar de construir.
- Aplazados que entran aquí: «Bordes del mapa y franja de Meadow al ancho de la plaza»,
  «SpawnLocation de reserva en la plaza» y «Pruebas de reaparición y limpieza de World».

- [ ] **Paso 1:** partir `World` en su carpeta sin cambiar conducta. Correr
  `jest-roblox --backend studio-cli --testPathPattern World`. Expected: PASS.
- [ ] **Paso 2: pruebas que fallan.**
  - `SpawnRules.spec`: `it("gives the same points for the same seed")`;
    `it("gives 5 Common, 3 Uncommon, 2 Rare and 1 Epic in Meadow")`;
    `it("puts every rarer beast farther from the plaza than every commoner one")`;
    `it("keeps every point inside the strip, 8 studs from its sides")`;
    `it("respawns inside the species' band and at least 20 studs from the previous point")`;
    `it("places 8 rows of 10 by 4 stud potholes, 22 per row, between 8 and 72 studs from the plaza")`;
    `it("places other potholes for another seed")`;
    `it("a straight walk from each band to the plaza crosses at least 4 potholes, for any seed")`:
    para las semillas 1 a 20 y `x` en −150, −75, 0, 75 y 150, el segmento desde el centro de cada
    banda de `Config.Biomes.Meadow.Species` hasta el borde de la plaza, a `x` constante, da 4 o más
    índices en `ZoneRules.entered` (por eso esta prueba usa `ZoneRules`, de esta misma tarea).
  - `ZoneRules.spec`: `it("reports a zone the step walks into")`;
    `it("reports nothing for a step that stays inside a zone")`;
    `it("catches a zone crossed between two points outside it, as at sprint speed")`;
    `it("reports nothing for a step that misses every zone")`.
  - `WorldLayout.spec`: `it("makes Meadow as wide as the row of plots")` (368);
    `it("bounds cover the row, the plaza and Meadow")`.
  - `Hazards.spec` (arnés, captura real como en el sprint 1). `describe` de 5 pruebas como mucho,
    cada `it` de unas 8 líneas; helpers locales con nombre: `carry(h, userId)` (como en
    R001-T027), `firstPothole(h): WorldLayout.Zone` (el primero de `SpawnRules.potholes(1, "Meadow")`)
    y `walk(h, player, from, to)` (pone al personaje en `from`, corre un fotograma, lo pone en `to`
    y corre otro):
    `it("emits Bumped pothole once when a carrying player walks into a pothole")`;
    `it("does not emit again while the player stays inside")`;
    `it("emits nothing for a player who carries nothing")`;
    `it("catches a pothole crossed in a single frame at sprint speed")`;
    `it("emits Bumped jump when a carrying player jumps")` (personaje en una carpeta de
    `Workspace`, `humanoid:ChangeState(Enum.HumanoidStateType.Jumping)` y `task.wait()`).
  - `World/Map.spec`: `it("closes the map with a wall on every side")`;
    `it("has a SpawnLocation in the plaza before the first frame")`;
    `it("draws the potholes of the seed in Meadow")`;
    `it("lets go of its frame connection once the map is built")` (espiando `trove:Connect`, D46).
  - `World/Characters.spec`:
    `it("puts every part of a character in the Characters group, which does not collide with itself")`;
    `it("places the next character of a player on their plot after a respawn")`;
    `it("places a character that already existed when the plot was assigned")`;
    `it("publishes the plot number to the player's client")`.
- [ ] **Paso 3: correr** `jest-roblox --backend studio-cli --testPathPattern "SpawnRules|ZoneRules|WorldLayout|Hazards|World/"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 4: implementar** `Config.Biomes`, `SpawnRules`, `ZoneRules`, lo de `WorldLayout`,
  `Hazards` y `World`.
- [ ] **Paso 5: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 6: Studio.** Play con un cliente: los muros paran al jugador en los cuatro bordes; los
  baches se ven en `Meadow`. Con una bestia en brazos, el agente lleva al personaje desde el
  servidor a través de un bache y lo hace saltar; la consola del servidor muestra los dos
  `Bumped`. **Si `StateChanged` no llega con `Jumping` en el servidor**, reserva: `Hazards`
  escucha `humanoid:GetPropertyChangedSignal("Jump")` y cuenta un salto cuando pasa a `true` con el
  `Humanoid` en el suelo; la prueba cambia `humanoid.Jump = true`. Lo que se use se anota en la
  nota de la tarea.
- [ ] **Paso 7: commit** `feat(001): Meadow poblada, bordes y baches detectados en el servidor (R001-T029)`.

---

### R001-T030 · Velocidad real en el servidor y rechazo del movimiento imposible

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T029, R001-T100 · **Recorte:** no
- **Conducta:** Aplica a cada jugador la velocidad que dictan las reglas y vigila, con la posición
  del servidor, el desplazamiento imposible durante un viaje (C5).
- **Alcance de E09:** esta tarea cubre solo la parte de movimiento de E09, y la prueba con
  desplazamientos que hace el propio servidor (teletransportes desde el servidor), porque con
  Server Authority un cliente modificado no mueve al personaje en el servidor (D40). Lo demás de
  E09 (entregar desde lejos, capturar con los brazos ocupados, la caminadora ajena) está en
  R001-T019 y en el repaso de R001-T093.
- **Verificación:** `lune run tools/check` completo; Play: un personaje empujado 60 studs desde el
  servidor tres veces en 10 s con carga pierde la carga

**Archivos:**
- Mover y partir: `src/server/Services/Movement.luau` → `Movement/init.luau` (velocidad, `Sprint`,
  API) y `Movement/Watch.luau` (vigía)
- Crear: `tests/fakes/FakeTrip.luau`, `tests/server/Services/Movement/Watch.spec.luau`
- Modificar: `tests/server/Services/Movement.spec.luau`, `tests/fakes/FakePlayers.luau`,
  `specs/001-lanzamiento/decisions.md`

**Interfaces:**
- Consume `MovementRules.walkFactor`, `Config.Movement`, `ctx.Trip.loadOf`, `ctx.Trip.cancel`.
- `SprintSet { on }` llama a `Movement.setSprint(session, on)`.
- Un bucle cada `CheckSeconds`: para cada sesión, `walkFactor({ speed = FixedSpeed, weight, sprinting, restless })`
  con lo de `Trip.loadOf`, y `setWalkFactor` solo si el factor cambió.
- Vigía, solo para sesiones con carga: si el desplazamiento en XZ desde la última comprobación
  pasa de `BaseWalkSpeed · MaxFactor · segundos + MoveSlack`, vuelve a poner al personaje en la
  última posición válida (`PivotTo`) y anota un aviso; con `MoveWarnings` avisos en
  `MoveWarnSeconds`, llama a `ctx.Trip.cancel(session)`, `Log.count("Movement", "trip_cancelled")`
  y `Log.warn`. No cuenta los `RespawnGraceSeconds` posteriores a un `CharacterAdded`, ni el salto
  de un `Movement.teleport`, que pone la posición válida en el destino.
- El `Humanoid` que llega tarde: en vez de `WaitForChild` con plazo, `Movement` aplica la velocidad
  cuando el `Humanoid` aparece (`ChildAdded`), llegue cuando llegue.
- Produce `tests/fakes/FakeTrip.luau`: un `Context.TripService` con `setLoad(session, load)` y
  `cancelled: { Session }`; el arnés lo recibe en `options.modules` en lugar de `Trip`.
- `FakePlayers.spawn(self, player, position: Vector3?, withHumanoid: boolean?)`: con `false`, el
  personaje llega sin `Humanoid`.
- Aplazados que entran aquí: «Aviso y prueba del Humanoid tardío en Movement» y «Comprobar en
  Studio el factor de velocidad y la tecla del aviso».

- [ ] **Paso 1: pruebas que fallan** (arnés con `modules` que pone `FakeTrip` en lugar de `Trip`).
  - `Movement.spec`: `it("a player carrying nothing walks at the base speed of the fixed Speed")`
    (16); `it("carrying weight 35 walks at 0.65 of the base")` (10,4);
    `it("SprintSet makes the player 1.4 times faster on the server")` (22,4 tras `act(h, s, "SprintSet", { on = true })`
    y un ciclo); `it("a restless beast takes 15 % more off")` (8,84);
    `it("does not write the walk speed again while nothing changes")`
    (`GetPropertyChangedSignal("WalkSpeed")` cuenta una escritura en cinco ciclos, con
    `task.wait()`); `it("applies the speed to a Humanoid that arrives late")` (personaje sin
    `Humanoid`; al emparentar uno y `task.wait()`, `WalkSpeed` es la de la sesión).
  - `Movement/Watch.spec`: `it("puts back a carrying player who moved farther than possible and counts a warning")`;
    `it("cancels the trip at the third warning within 10 s and logs it")`
    (`FakeTrip.cancelled == { session }`, `Log.counter("Movement", "trip_cancelled") == 1`);
    `it("forgets warnings older than 10 s")`; `it("does not count the first 2 s after a respawn")`;
    `it("does not count a teleport made through Movement.teleport")`;
    `it("watches nobody who carries nothing")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern Movement`. Expected:
  FAIL en las nuevas.
- [ ] **Paso 3: implementar** la partición, el bucle, `SprintSet`, el vigía y `FakeTrip`.
- [ ] **Paso 3b:** anotar en `decisions.md` la decisión propuesta **D57 · Vigía de movimiento
  bajo Server Authority** ([decisiones propuestas](#decisiones-propuestas)), con su número
  reservado.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5: Studio.** Play con un cliente y una bestia en brazos: la velocidad es la de la
  tabla (14,7 con la `Common`), `Sprint` la sube (`LeftShift`) y la bestia inquieta la baja; el
  agente empuja al personaje 60 studs con `PivotTo` desde el servidor tres veces en menos de 10 s
  y la carga desaparece; el aviso de `DevTools` responde a su tecla (`B`). Anotarlo en la nota.
- [ ] **Paso 6: commit** `feat(001): velocidad real y vigía de movimiento (R001-T030)`.

---

### R001-T031 · HUD del viaje: barra Sleep, Calm, Sprint e indicador de peso

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T023, R001-T025, R001-T026, R001-T099 · **Recorte:** no
- **Conducta:** Lo que el jugador mira y toca durante el viaje. La barra se calcula en el cliente
  con `SleepRules.meterAt` y `deps.serverTime`.
- **Verificación:** `lune run tools/check` completo; capturas en horizontal (D51) en el Galaxy A06
  simulado

**Archivos:**
- Crear: `tests/client/Controllers/TripControls.spec.luau`, `tests/client/UI/Hud/SleepBar.spec.luau`,
  `tests/client/UI/Hud/CalmButton.spec.luau`, `tests/client/UI/Hud/SprintButton.spec.luau`,
  `tests/client/UI/World/WeightIndicator.spec.luau`
- Modificar: `src/client/Controllers/TripControls.luau`, `src/client/UI/Hud/SleepBar.luau`,
  `src/client/UI/Hud/CalmButton.luau`, `src/client/UI/Hud/SprintButton.luau`,
  `src/client/UI/World/WeightIndicator.luau`, `src/client/UI/Primitives/ProgressBar.luau`,
  `src/client/UI/Assets.luau`, `src/client/Controllers/BeastView/init.luau`,
  `tests/client/UI/Primitives/ProgressBar.spec.luau`, `tests/client/Controllers/BeastView.spec.luau`,
  `assets/ui/README.md`
- Crear también: `assets/ui/make-icons.ps1` y los siete `assets/ui/icon-*.png` que dibuja
- Modificar solo si el paso 10 ve el choque de `LeftShift`: `default.project.json`
  (`StarterPlayer.EnableMouseLockOption = false`, D58)

**Interfaces:**
- Produce `TripControls` (tipos de R001-T023): lee y valida `trip`, `calmCharges` y `calm` de
  `ClientState` (una tabla que no tiene la forma se ignora con `Log.warn`); `Sprint` de `Input`
  manda `SprintSet { on = true }` al empezar y `{ on = false }` al soltar; `beginCalm()` y la
  acción `Calm` mandan `CalmStart {}` con carga propia, `CalmStart { targetUserId }` sin carga y
  con `helpTarget()`, o `CalmCancel {}` con un `Calm` en curso. `helpTarget()` es el portador más
  cercano que no es uno mismo (`BeastView.carried()` y `deps.rootOf`) a `CalmDistance` o menos;
  se recalcula cada `BeastLook.ViewCheckSeconds`. Toda petición, con `task.spawn` y
  `NetClient.request`.
- Produce `BeastView.sleepingNear(radius)`: las bestias `Sleeping` con cuerpo y con atributo
  `Species` a `radius` o menos de la cámara.
- Produce `ProgressBar` + `setTone(tone: Tone)`, que cambia el relleno y el pulso sin crear
  instancias.
- Produce las pantallas (cada una con `build(parent, ctx): ScreenHandle`, piezas base, estados de
  reposo, pulsación y foco, y animación de `Motion`):
  - `SleepBar`, arriba al centro: una `ProgressBar` por bestia de `TripControls.cargo()`, con el
    icono `Sleep`, el texto `Sleep {n}%` (entero) y el tono por `SleepRules.stateOf`: `Asleep` →
    `calm`, `Restless` → `warn`, `Awake` → `danger`. Se actualiza cada `BeastLook.ViewCheckSeconds`
    con `deps.serverTime`; oculta sin carga.
  - `CalmButton`: `Button` con icono `Calm` y texto `Calm x{n}`; sin carga propia y con
    `helpTarget()`, texto `Help x{n}` y tema `blue`; apagado (`setDisabled`) sin cargas o sin nada
    que calmar; una `ProgressBar` encima que se llena en los 2 s mientras hay `calm`
    (`(serverTime − (endsAt − CalmSeconds)) / CalmSeconds`). Enlazado a la acción `Calm` con
    `Input.bindButton`.
  - `SprintButton`: `Button` con icono `Sprint` y texto `Sprint`, tema `blue` en reposo y `orange`
    mientras `TripControls.sprinting()`. Enlazado a `Sprint` con `Input.bindButton`.
  - `WeightIndicator`: un `BillboardGui` por bestia de `sleepingNear(BeastLook.ZzzDistance)`, en
    una carpeta propia bajo `deps.guiRoot`, con icono y texto según
    `MovementRules.indicator(FixedSpeed, weight, sleepDrain, distancia al centro de la zona de entrega de la parcela de plot)`:
    `reach` → icono `Reach`, texto `Easy`, verde; `tight` → `Tight`, `Risky`, amarillo; `heavy` →
    `Heavy`, `Too heavy`, rojo. Sin `plot`, no muestra nada. Recicla los `BillboardGui`.
  - En el teléfono, `SprintButton` y `CalmButton` quedan encima del salto de Roblox, como
    `CaptureButton` (`CaptureButton.clearance`).
- Produce en `Assets.Icons` las entradas `Reach`, `Tight`, `Heavy` y `Help`, y los identificadores
  de `Sleep`, `Sprint`, `Calm` y las cuatro nuevas, dibujados y subidos bajo el grupo (parte del
  aplazado «Dibujar y subir los iconos de la interfaz»). Mientras falte un identificador, `Icon`
  muestra la inicial.

**Entrega 1 (controles):**

- [ ] **Paso 1: pruebas que fallan.**
  - `TripControls.spec` (con `ClientHarness`), en dos `describe` («state» y «intents») de 5
    pruebas como mucho, cada `it` de unas 8 líneas; helpers locales con nombre:
    `pushState(harness, values)` (entrega un mensaje `{ values, cleared = {} }` al oyente de estado
    del arnés), `carrierAt(harness, userId, offset): Model` (un modelo `Carried` con `Carrier` y
    la raíz de ese jugador a `offset`) y `sentArgs(harness, name)` (los argumentos de la última
    petición con ese nombre). Pruebas: `it("reads the carried beasts' bars from the trip state")`;
    `it("ignores a trip state that is not a list of bars")`;
    `it("sends SprintSet on when Sprint begins and off when it ends")`;
    `it("Calm with cargo sends CalmStart with no target")`;
    `it("Calm without cargo next to a carrying player sends CalmStart for that player")`;
    `it("Calm while a Calm is in progress sends CalmCancel")`;
    `it("helpTarget is the nearest other carrier within 8 studs, and nil beyond")`.
  - `CalmButton.spec`: `it("shows Calm x2 and is disabled with no charges")`;
    `it("offers Help x2 when the player carries nothing and another carrier is near")`;
    `it("fills its bar over the 2 s while the calm state is set")`;
    `it("is bound to the Calm action of Input")`.
  - `SprintButton.spec`: `it("is bound to the Sprint action of Input")`;
    `it("turns orange while sprinting and back to blue after")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern "TripControls|CalmButton|SprintButton"`.
  Expected: FAIL.
- [ ] **Paso 3: implementar** `TripControls`, `CalmButton` y `SprintButton`.
- [ ] **Paso 4: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 5: commit** `feat(001): controles del viaje: Sprint y Calm (R001-T031)`, y su revisión.

**Entrega 2 (barra e indicador):**

- [ ] **Paso 6: pruebas que fallan.**
  - `SleepBar.spec`: `it("shows no bar while nothing is carried")`;
    `it("shows the bar falling with the shared clock")` (`trip` con `value = 100, at = 1000, rate = 2`
    y `serverTime` en 1010: valor 0,8 y texto `Sleep 80%`);
    `it("turns warn when restless and danger when awake")`;
    `it("does not create instances while the bar falls")`.
  - `WeightIndicator.spec`: `it("shows Easy, Risky or Too heavy with its icon over each sleeping beast near the camera")`
    (`plot` = 1; tres modelos juntos, cerca de la cámara y a 340 studs del centro de la zona de
    entrega de la parcela 1: `meadow_common` da `Easy` (llega con 58), `meadow_rare` da `Risky`
    (21,5) y `meadow_epic` da `Too heavy`); `it("hides the mark of a beast that is not Sleeping")`;
    `it("reuses its billboards instead of making new ones")`.
  - `ProgressBar.spec`: `it("setTone changes the fill without new instances")`.
  - `BeastView.spec` (spec existente de 222 líneas): un `describe("BeastView.sleepingNear")` nuevo,
    de 5 pruebas como mucho, con `it` de unas 8 líneas y los helpers que ya usa el archivo
    (`ClientHarness.beast`); si el archivo pasara de 300 líneas, las pruebas nuevas van a
    `tests/client/Controllers/BeastView/SleepingNear.spec.luau`:
    `it("sleepingNear lists the sleeping beasts within the radius with their species")`.
- [ ] **Paso 7: correr** `jest-roblox --backend studio-cli --testPathPattern "SleepBar|WeightIndicator|ProgressBar|BeastView"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 8: implementar** `SleepBar`, `WeightIndicator`, `setTone` y `sleepingNear`.
- [ ] **Paso 8b: iconos**, como las texturas del sprint 1:
  1. escribir `assets/ui/make-icons.ps1` (PowerShell con System.Drawing, como
     `assets/ui/make-textures.ps1`), que dibuja desde cero, en blanco sobre transparente y a
     256 px, `icon-sleep.png`, `icon-sprint.png`, `icon-calm.png`, `icon-reach.png`,
     `icon-tight.png`, `icon-heavy.png` e `icon-help.png`;
  2. correr `powershell -File assets/ui/make-icons.ps1 -OutDir assets/ui`. Expected: los siete
     PNG en `assets/ui/`;
  3. subirlos bajo el grupo con la herramienta `upload_image` del MCP de Roblox Studio, desde el
     directorio que el MCP acepta, como en R001-T018;
  4. anotar cada identificador en `Assets.Icons` de `src/client/UI/Assets.luau` y en la tabla de
     `assets/ui/README.md` (que también explica `make-icons.ps1`).
  Si la subida falla o la moderación tarda, el identificador queda vacío y `Icon` sigue mostrando
  la inicial; la tarea no se bloquea y la nota lo dice.
- [ ] **Paso 9: correr** `lune run tools/check`. Expected: `check: 6 steps passed`. Comprobar con
  `grep -rn "rbxassetid" src/` que todo identificador sale de `Assets.luau`.
- [ ] **Paso 10: Studio.** Play en el Galaxy A06 simulado en horizontal: capturar con el
  personaje llevado desde el servidor, ver bajar la barra, pulsar `Calm` y `Sprint`, y comprobar
  que los botones no tapan el salto. Comprobar también si `LeftShift` activa el bloqueo del ratón
  de Roblox: si lo hace, poner `"EnableMouseLockOption": false` en `StarterPlayer` de
  `default.project.json` (D58, respuesta 3), repetir la prueba y anotar el antes y el después en la
  nota; si no lo hace, `default.project.json` no se toca. Capturas PNG en horizontal, enviadas al
  usuario como archivo.
- [ ] **Paso 11: commit** `feat(001): barra Sleep e indicador de peso (R001-T031)`, y su revisión.

---

### R001-T032 · Cliente del viaje: bestia inquieta, tropiezo, escape, bestia suelta y aspecto de las especies

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T031 · **Recorte:** no
- **Conducta:** La parte cómica y legible del viaje: que se vea y se oiga lo que pasa.
- **Verificación:** `lune run tools/check` completo; recorrido en el teléfono (una persona)

**Archivos:**
- Modificar: `src/shared/Config/BeastLook.luau` (C2),
  `src/client/Controllers/BeastView/BeastBlocks.luau`, `src/client/Controllers/BeastView/init.luau`,
  `src/client/Controllers/Effects.luau`, `src/client/Controllers/Audio.luau`,
  `src/client/UI/Hud/CaptureButton.luau`, `src/client/UI/Assets.luau`,
  `tests/client/UI/Hud/CaptureButton.spec.luau`
- Crear: `tests/client/Controllers/BeastView/Looks.spec.luau`,
  `tests/client/Controllers/BeastView/Loose.spec.luau`, `assets/audio/README.md`
- Mover y partir: `src/client/Controllers/Carry.luau` → `Carry/init.luau` (captura) y
  `Carry/Follow.luau` (dibujo en brazos); `tests/client/Controllers/Carry.spec.luau` →
  `Carry.spec.luau` y `Carry/Follow.spec.luau`
- Crear: `tests/client/Controllers/Effects.spec.luau`, `tests/client/Controllers/Audio.spec.luau`

**Interfaces:**
- Produce `BeastLook.Species: { [string]: SpeciesLook }` con
  `SpeciesLook = { read Blocks: { Block }, read Accent: Color3 }` para las cuatro especies de
  `Meadow`: bloques propios y al menos un bloque de material `Neon` en `Accent`. Una especie sin
  entrada usa `BeastLook.Blocks`. Produce además, como valores de partida en `BeastLook`:
  `WritheDegrees = 12`, `WritheSpeed = 8`, `ShakeSeconds = 0.3`, `ShakeStuds = 0.4`,
  `TantrumSeconds = 1.2`, `BeaconHeight = 8`.
- `BeastBlocks.build(name: string, species: string?): (Model, BillboardGui)`; `BeastView` pasa el
  atributo `Species`. `BeastView.buildDrawing(name, species)` deja de ignorar la especie.
- `BeastView`: la bestia suelta y despierta sigue a su cuerpo cada fotograma (las demás, cada
  `ViewCheckSeconds`); `nearestCapturable` no ofrece una bestia con `LostBy == deps.userId` y mide
  en el plano XZ, como el servidor.
- `Carry`: la bestia cargada con `Mood == "Restless"` se retuerce (giro de ±`WritheDegrees` a
  `WritheSpeed`); `follow` guarda la raíz del portador y los atributos y los refresca con
  `GetAttributeChangedSignal`, sin leerlos cada fotograma; cuando `CaptureFinish` o `CaptureStart`
  vuelven con `not_available`, `lost_it` o `noticed`, dispara `CaptureRefused(code)`.
- `CaptureButton` muestra con `Toast.show(texto, "bad")`: `not_available` sobre una bestia que
  estaba suelta → `Someone else caught it!`; `lost_it` → `It got away from you!`; `noticed` →
  `It noticed you! Wait a moment.`
- `Effects`: rabieta (partículas y sacudida del dibujo durante `TantrumSeconds`) donde una bestia
  pasa de `Carried` a `Loose` con `Awake`; baliza (`Highlight` y un `BillboardGui` `!` a
  `BeaconHeight`, visible de lejos) sobre cada bestia suelta que el jugador puede atrapar, ninguna
  sobre la que perdió; sacudida de cámara con `Humanoid.CameraOffset` del personaje local durante
  `ShakeSeconds` y `ShakeStuds` con cada `NetClient.Noticed` de tropiezo. Todo efecto sale de una
  reserva y vuelve a ella.
- `Audio`: un `AudioPlayer` por sonido conectado con `Wire` a un `AudioDeviceOutput` (API de
  audio actual de Roblox; no `Sound`); toca `Bump` con cada tropiezo y `Tantrum` con cada escape.
  Los identificadores viven en `Assets.Sounds = { Bump, Tantrum }`; uno vacío deja ese sonido
  mudo con un único `Log.warn`.
- Aplazados que entran aquí: «Optimizar Carry.follow», «Unificar la medida de alcance y limpiar
  el botón Capture» (mitad del cliente, el parpadeo tras capturar y el respaldo duplicado de
  `os.clock`) y «Pruebas de BeastView y Carry por estado».

**Entrega 1 (aspecto, brazos y bestias sueltas):**

- [ ] **Paso 1:** partir `Carry` y su spec sin cambiar conducta. Correr
  `jest-roblox --backend studio-cli --testPathPattern "Carry"`. Expected: PASS.
- [ ] **Paso 2: pruebas que fallan.**
  - `BeastView`: las seis pruebas van a `tests/client/Controllers/BeastView/Looks.spec.luau` (las
    dos de aspecto) y `BeastView/Loose.spec.luau` (las cuatro de estado), para no pasar de 300
    líneas en `BeastView.spec`; `describe` de 5 pruebas como mucho, cada `it` de unas 8 líneas, y
    helpers locales con nombre: `beastOf(harness, state, offset, attributes): Model` (llama a
    `ClientHarness.beast` y pone `Species`, `Awake` o `LostBy`) y `drawingOf(harness, model): Model?`
    (el dibujo de ese modelo en la carpeta `BeastViews`).
    `it("draws each Meadow species with its own blocks and a neon accent")`;
    `it("draws an unknown species with the default look")`;
    `it("moves the drawing of an awake loose beast every frame")`;
    `it("does not offer a loose beast to the player who lost it")`;
    `it("measures reach on the ground, as the server does")` (bestia a 8 studs en XZ y 3 más
    baja: capturable); `it("drops the drawing of a Penned or Gone beast")`.
  - `Carry/Follow.spec`: `it("writhes a carried beast whose Mood is Restless and holds still one that is Asleep")`;
    `it("follows its carrier again after the carrier respawns")`;
    `it("stops drawing a carried beast whose carrier left")`.
  - `CaptureButton.spec`: `it("shows Someone else caught it! when the race for a loose beast is lost")`;
    `it("shows It got away from you! for lost_it")`; `it("shows It noticed you! Wait a moment. for noticed")`;
    `it("does not flicker after a capture")` (tras el ok de `CaptureFinish`, el botón se oculta una
    vez y no vuelve a aparecer en el mismo ciclo).
- [ ] **Paso 3: correr** `jest-roblox --backend studio-cli --testPathPattern "BeastView|Carry|CaptureButton"`.
  Expected: FAIL en las nuevas.
- [ ] **Paso 4: implementar** los aspectos, `BeastView`, `Carry` y `CaptureButton`.
- [ ] **Paso 5: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 6: commit** `feat(001): aspecto de las especies y bestias en brazos y sueltas (R001-T032)`,
  y su revisión.

**Entrega 2 (efectos y sonido):**

- [ ] **Paso 7: pruebas que fallan.**
  - `Effects.spec`: `it("plays the tantrum where a carried beast escapes awake")`;
    `it("shakes the camera through the local Humanoid's CameraOffset on a bump notice and settles back to zero")`;
    `it("marks a loose beast the player can catch with a beacon, and none for the one they lost")`;
    `it("recycles its effects: a second tantrum makes no new emitter")`.
  - `Audio.spec`: `it("plays the bump sound on a bump notice through one AudioPlayer per sound")`;
    `it("stays silent and warns once when a sound has no asset id")`.
- [ ] **Paso 8: correr** `jest-roblox --backend studio-cli --testPathPattern "Effects|Audio"`.
  Expected: FAIL.
- [ ] **Paso 9: implementar** `Effects` y `Audio`.
- [ ] **Paso 9b: sonidos.** Buscar en la Creator Store, con `search_asset` del MCP de Roblox Studio,
  un audio gratuito para `Bump` (golpe cómico corto) y otro para `Tantrum` (rabieta o gruñido
  cómico), comprobar en Studio con `insert_asset` que suenan, y anotar en `assets/audio/README.md`
  cada identificador, su nombre en la tienda y su creador, y en `Assets.Sounds` de
  `src/client/UI/Assets.luau`. Si ninguno sirve y hay que subir un audio nuevo, ese paso lo
  confirma el usuario en el chat antes de subirlo. Mientras tanto el identificador queda vacío y
  `Audio` calla con su único aviso.
- [ ] **Paso 10: correr** `lune run tools/check`. Expected: `check: 6 steps passed`.
- [ ] **Paso 11: Studio.** Play en horizontal: las cuatro especies se distinguen; una bestia
  inquieta se retuerce; un bache sacude la cámara y suena; el escape hace la rabieta y la bestia
  corre con su baliza. Capturas PNG en horizontal. Una persona repite el recorrido en el teléfono.
- [ ] **Paso 12: commit** `feat(001): efectos y sonido del viaje (R001-T032)`, y su revisión.

---

### R001-T033 · Cierre del sprint 2

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T028, R001-T030, R001-T032 · **Recorte:** no
- **Conducta:** Aplica la definición de terminado de sprint de la guía y corre el control del
  viaje.
- **Verificación:** entrada del sprint 2 en `acceptance-evidence.md` con la salida real de
  `lune run tools/check` completo y el recorrido de los cuatro niveles

**Archivos:**
- Modificar: `specs/001-lanzamiento/acceptance-evidence.md`, `docs/rendimiento.md`,
  `docs/balance.md`, `specs/001-lanzamiento/decisions.md` (si el control cambia números)

- [ ] **Paso 1:** con todo el sprint en `main` (el usuario pide integrar), correr
  `lune run tools/check` y pegar la salida. Expected: `check: 6 steps passed`.
- [ ] **Paso 2: protocolo de cuatro niveles**, anotando qué se probó y qué pasó:
  1. solo en Studio (agente, teletransportes desde el servidor): E02, E03, E04 y E13 por
     `execute_luau`;
  2. tres clientes en Studio (una persona): E05, E06 y E07;
  3. teléfono de referencia (una persona): un viaje de cada especie;
  4. lugar de pruebas publicado con `lune run tools/publish -- staging`: un viaje, salir y volver.
- [ ] **Paso 3:** medir en el teléfono con el lugar publicado y añadir la fila del sprint 2 a
  `docs/rendimiento.md`, comparada con la del sprint 1.
- [ ] **Paso 4: control del viaje (spec, «Sprints»).** Los tres juegan cinco viajes cada uno en un
  teléfono. Pasa si los tres quieren otro viaje y cada uno vivió al menos un «casi la pierdo». Se
  anota por persona. Si no pasa: un día como máximo ajustando los números de la tabla de partida
  (cada cambio en `docs/balance.md` y como `Dnn`) y sale alcance según D28; si sigue sin pasar, el
  equipo decide antes de abrir el sprint 3.
- [ ] **Paso 5:** capturas PNG en horizontal de las pantallas nuevas (barra, `Calm`, `Sprint`,
  indicador, bestia suelta con baliza), enviadas al usuario como archivo.
- [ ] **Paso 6:** clasificar los defectos abiertos como bloqueantes o aplazados; los aplazados,
  como tareas para el plan del sprint 3.
- [ ] **Paso 7:** en Linear, pasar a Done las issues terminadas de `001·S1` y `001·S2` (aplazado
  «Pasar a Done las issues terminadas del hito 001·S1»).
- [ ] **Paso 8: commit** `docs(001): cierre del sprint 2 (R001-T033)`.

---

## Aplazados que no entran en el sprint 2

Del cierre del sprint 1; ninguna tarea de este sprint toca su código o depende de él. Una línea
cada uno, con el sprint donde encaja mejor.

- «Comprobar la moderación de sunburst y retirar texturas sin uso»: con la subida de recursos del sprint 6.
- «Ocultar o apartar los controles táctiles con una ventana abierta»: sprint 3, con el primer panel.
- «Casos límite de PlayerStateSync en el cliente»: el HUD del sprint 2 ya trata `nil`; sprint 3.
- «Reenviar las claves no entregadas»: sprint 3, junto al guardado.
- «Endurecer Net y su prueba de cliente»: sprint 7 (R001-T093, repaso de autoridad).
- «Guardas de Lifecycle contra init que cede y start bloqueante»: sprint 3.
- «Limpieza de sesión tolerante a fallos»: sprint 3.
- «Quitar duplicación de Infra y de los dobles de prueba», salvo el arnés (R001-T100): `xpcall` común, `StateKeys` en dos módulos y `PROFILE` de prueba; sprint 3.
- «La sesión deja de estar lista al terminar su perfil»: sprint 3 (R001-T039).
- «DevTools añade bestias por la misma función que la entrega»: sprint 3 (R001-T037).
- «Spec y fidelidad de FakeProfileStore»: sprint 3 (R001-T039).
- «Reintentos de carga con espera y más margen»: sprint 3 (R001-T039).
- «Mensajes de fin de sesión según la causa»: sprint 3 (R001-T039).
- «Registrar la limpieza del perfil antes de markReady»: sprint 3 (R001-T039).
- «Conectar los avisos de ProfileStore a Log y tipar el perfil»: sprint 3 (R001-T039).
- «Corregir comentarios de cierre del servidor»: sprint 3 (R001-T039).
- «Pruebas del cableado de DevTools»: sprint 3.
- «Repetir el ensayo de guardado con conteos y permiso de revisiones»: sprint 3 (R001-T039).
- «Pruebas de entrega múltiple»: sprint 5, cuando un carro lleve varias (`ArmSlots = 1`).
- Prueba de servicio de «dentro de la zona de entrega propia las barras se detienen» (C11): en
  R001-T037, con el corral lleno.
- «Congelar las tablas de BeastFsm», parte de las reexportaciones `State` y `Event`: cuando se toque `BeastFsm` otra vez.
- «Regla de tools/arch: avisos sin teclas de Config/Input»: la regla, cuando aparezca el primer `ProximityPrompt` de juego; el choque de `LeftShift` se mira en R001-T031.
- «Fijar la iluminación en default.project.json»: sprint 7 (R001-T091) o antes si molesta en las pruebas.
- «tools/publish rechaza proyectos con LoadStringEnabled»: antes de la primera publicación en producción (sprint 7).
- «Primera publicación desde GitHub Actions»: sprint 7.
- «Probar la publicación con el lugar abierto por otro»: cuando los tres publiquen (sprint 3).
- «Aislar los DataStores de la CI»: sprint 3, antes de la primera prueba que guarde datos.
- «Auditar la cadena de suministro de la CI»: sprint 7.
- «Definiciones de tipos de script de juego con checksum»: sprint 7.
- «Una sola versión de Lune en el repo»: al subir Lune.
- «Kit de trabajo para las otras dos máquinas»: cuando los otros dos desarrolladores arranquen (precondición 6).
- «Meter jest.config y las plantillas en la puerta»: sprint 7.
- «Precisión de la regla pure-folders»: cuando dé un falso positivo.
- «Reglas de entry-points y de servidor/cliente»: sprint 7.
- «Ajustar tamaño de función en specs y capa de State»: sprint 3; hasta entonces cada `describe` agrupa pocas pruebas.
- «Resolución de require fiel al motor»: sprint 7.

## Autorrevisión de writing-plans

Hecha el 2026-12-13 sobre este archivo, con la spec y el código de `main` (`d09bdcc`) delante.

1. **Cobertura de la spec.** Barra en función del tiempo, desgaste por especie y tropiezos →
   R001-T024, R001-T027. Tropiezos con sus valores y `Sprint` ×1,4 y doble → R001-T023, R001-T027,
   R001-T030. Barro → sprint 5 (no está en `Meadow`). `Calm` (+35, 2 s quieto, se cancela sin
   gastar, 2 cargas, relleno en el corral, ayuda a otro a 8 studs) → R001-T027, R001-T031. Estados
   dormida, inquieta (−15 % y se retuerce) y despierta (escapa) → R001-T024, R001-T030, R001-T032.
   Escape inmediato (D32) → R001-T027. Bestias sueltas (10 s, corre o se queda, 8 studs, 1,5 s,
   `Sleep` 50, quien la perdió no, el primero válido) → R001-T028. Aviso por `Sprint` (12 studs,
   10 s, solo para ese jugador) → R001-T028. Reaparición en 45 s en otro punto → R001-T028,
   R001-T029. `Speed` y peso (tope ≈ ×3, mínimo 35 %, `Common` ≤ 10 %) e indicador de tres estados
   → R001-T025, R001-T031. Especies más raras más lejos → R001-T029. Baches desde una semilla →
   R001-T029. Jugadores que no chocan → R001-T029. Desconexión (E07) → R001-T027. Viaje cancelado
   → R001-T027, R001-T030. Escenarios: E02, E03 y E04 (R001-T024, R001-T027), E05 y E06
   (R001-T028), E07 (R001-T027), E13 (R001-T025). Control del viaje → R001-T033. Sin hueco.
2. **Pasos sin ambigüedad.** Cada paso de prueba tiene su nombre y sus valores; cada paso de
   código, su firma y sus números de la tabla; cada comando, su `Expected:`. Donde queda una
   elección (la reserva del salto), el paso dice cuál se toma y cuándo.
3. **Nombres coherentes con el código del sprint 1.** `Trip.cargoOf`, `Beasts.get/apply/moveTo/setCarrier`,
   `Movement.positionOf/setWalkFactor`, `World.isInDeliveryZone/plotOf`, `PlayerStateSync.set`,
   `NetRouter.handle/dispatch`, `NetClient.request`, `Input.bindButton/release`,
   `BeastView.nearestCapturable/stateOf/carried/buildDrawing`, `Carry.CaptureProgress`,
   `CaptureButton.clearance`, `App.screens`, `Config/BeastLook`, `Types/Context`, `FakeClock`,
   `FakePlayers.spawn` y `FakeProfileStore` existen con esas firmas. Los nombres nuevos se declaran
   una vez en R001-T023 y las tareas siguientes los usan igual (`SleepState`, `TripBeast`,
   `Trip.metersOf`, `Hazards.Bumped`, `Movement.isSprinting`, `Beasts.release`,
   `TripControls.helpTarget`).
4. **Foco de revisión.** Cinco casos, cada uno con su prueba en la tarea dueña.
5. **Proporción.** El plan fija firmas, valores y nombres de prueba; ningún cuerpo de función,
   salvo los tipos compartidos de R001-T023, que son el contrato.

**Segunda pasada, tras la revisión con contexto limpio (2026-12-13).** Repasado solo lo que cambió:

- El arnés (R001-T100) usa solo `require` estáticos y no salta módulos; `Hazards` entra con
  R001-T023, que por eso depende de R001-T100. Ningún paso pide un `require` dinámico.
- Distancias recalculadas desde `WorldLayout` (entrega en `z = 25`, `Meadow` desde `z = −60`) con
  las bandas nuevas; cada número de las tablas, de las pruebas de E03, E04 y del indicador sale de
  las fórmulas con esas distancias (`Common` a 205 studs: 75; con `Sprint` y cuatro baches: 18;
  E04: 20 + 35 = 55 con la barra detenida; indicador a 340 studs: 58, 21,5 y por debajo de 0).
- Baches: el pasillo de filas por pares garantiza cuatro cruces en un camino recto hacia la
  plaza, y `SpawnRules.spec` lo prueba para 20 semillas y cinco valores de `x`.
- `Calm` detiene la barra de la carga calmada, como respondió el usuario (D58, tercera pasada del
  2026-12-13). Cada `Dnn` propuesto tiene la tarea que lo escribe.
- Cada spec de servicio y de cliente con muchas pruebas dice su forma (`describe` de 5 pruebas
  como mucho, `it` de unas 8 líneas) y nombra sus helpers.
- Iconos y sonidos tienen pasos ejecutables (script, `upload_image`, `search_asset`) y la reserva
  de identificador vacío.
