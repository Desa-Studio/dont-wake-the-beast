# 001 · Plan de implementación: lanzamiento de Don't Wake the Beast!

> **Para agentes:** sub-skill obligatoria: `superpowers:subagent-driven-development` (recomendada)
> o `superpowers:executing-plans`. Los pasos usan casillas (`- [ ]`). Las tareas están en
> [tasks.json](tasks.json) (autoritativo) y [tasks.md](tasks.md).

**Objetivo:** publicar Don't Wake the Beast! alrededor del 2027-01-01: capturar bestias dormidas,
llevarlas al corral antes de que despierten, entrenar `Speed` en la caminadora, renacer y ganar
carros.

**Arquitectura:**
- **Reglas puras, motor alrededor.** Cada regla del juego es una función de `src/shared/Rules`,
  con el tiempo y el azar como parámetros y sus números en `src/shared/Config`. Los servicios leen
  del motor, llaman a la regla y escriben el resultado.
- **El servidor decide.** El cliente envía intenciones por `Infra/Net`, que valida cada acción
  antes de que llegue a un servicio. El estado del viaje, las monedas, el `Speed` y las compras
  viven en el servidor.
- **Un arranque, un dueño por dato.** Un `Main` por lado lista los módulos; cada servicio es dueño
  de su dato y publica sus hechos como señales. Tutorial y analítica solo escuchan.
- **La barra y las monedas son funciones del tiempo.** El servidor guarda valor, instante y ritmo;
  el cliente calcula lo que dibuja con la misma regla.

**Stack:** Luau estricto con Rojo 7.7.1; Jest-Lua con `jest-roblox`; luau-lsp, Selene y StyLua;
Lune para los scripts del repositorio; Wally para los paquetes; ProfileStore, Trove y Signal;
piezas de interfaz propias, portadas de Stud UI Clean. La norma es [docs/guia-de-ingenieria.md](../../docs/guia-de-ingenieria.md).

**Spec:** [spec.md](spec.md) y [decisions.md](decisions.md) (D01–D31). Las decisiones de
constructor de este plan son D32 a D35. Las seis pruebas técnicas del sprint 1 tienen reservadas
D36 a D41. D42 fija el kit de recursos de terceros y D43 queda reservada para las dos pruebas de
recursos de R001-T009.

**Linear:** proyecto «Don't Wake the Beast», equipo `DESA`, hitos `001·S1` a `001·S7`. Cada tarea
es una issue `[R001-Tnnn] <título>`, con los bloqueos de [tasks.json](tasks.json).

## Linear

Proyecto «Don't Wake the Beast» (`P-DESA-2`), equipo `DESA`: <https://linear.app/desa-studio/project/dont-wake-the-beast-a7cd71da5476>. Subido el 2026-12-12.

- **Hitos:** los siete, `001·S1` a `001·S7`, con su fecha y sus criterios de salida.
- **Issues:** las 98, en Backlog, sin asignar y con sus bloqueos. Leídas de vuelta: 98 en el proyecto, y 17 comprobadas con sus relaciones.
- Los identificadores no siguen el orden de las tareas, porque se crearon por lotes.
- El equipo `DESA` tiene issues `[R0..-T0..]` del juego anterior en el proyecto «Build an AI Lab». Toda búsqueda por clave se filtra por este proyecto.
- Linear enlaza por su cuenta textos como `Config.Game` en algunas descripciones; el contenido es el del plan.

| Tarea | Issue | Tarea | Issue |
|---|---|---|---|
| R001-T001 | DESA-239 | R001-T050 | DESA-295 |
| R001-T002 | DESA-240 | R001-T051 | DESA-297 |
| R001-T003 | DESA-241 | R001-T052 | DESA-292 |
| R001-T004 | DESA-242 | R001-T053 | DESA-296 |
| R001-T005 | DESA-245 | R001-T054 | DESA-298 |
| R001-T006 | DESA-243 | R001-T055 | DESA-293 |
| R001-T007 | DESA-247 | R001-T056 | DESA-299 |
| R001-T008 | DESA-244 | R001-T057 | DESA-300 |
| R001-T009 | DESA-246 | R001-T058 | DESA-301 |
| R001-T010 | DESA-248 | R001-T059 | DESA-302 |
| R001-T011 | DESA-249 | R001-T060 | DESA-303 |
| R001-T012 | DESA-254 | R001-T061 | DESA-304 |
| R001-T013 | DESA-250 | R001-T062 | DESA-306 |
| R001-T014 | DESA-255 | R001-T063 | DESA-307 |
| R001-T015 | DESA-256 | R001-T064 | DESA-305 |
| R001-T016 | DESA-251 | R001-T065 | DESA-308 |
| R001-T017 | DESA-252 | R001-T066 | DESA-309 |
| R001-T018 | DESA-253 | R001-T067 | DESA-310 |
| R001-T019 | DESA-257 | R001-T068 | DESA-311 |
| R001-T020 | DESA-258 | R001-T069 | DESA-312 |
| R001-T021 | DESA-259 | R001-T070 | DESA-313 |
| R001-T022 | DESA-260 | R001-T071 | DESA-314 |
| R001-T023 | DESA-261 | R001-T072 | DESA-315 |
| R001-T024 | DESA-262 | R001-T073 | DESA-316 |
| R001-T025 | DESA-263 | R001-T074 | DESA-317 |
| R001-T026 | DESA-265 | R001-T075 | DESA-318 |
| R001-T027 | DESA-266 | R001-T076 | DESA-320 |
| R001-T028 | DESA-268 | R001-T077 | DESA-323 |
| R001-T029 | DESA-267 | R001-T078 | DESA-326 |
| R001-T030 | DESA-269 | R001-T079 | DESA-319 |
| R001-T031 | DESA-264 | R001-T080 | DESA-321 |
| R001-T032 | DESA-270 | R001-T081 | DESA-324 |
| R001-T033 | DESA-271 | R001-T082 | DESA-322 |
| R001-T034 | DESA-272 | R001-T083 | DESA-325 |
| R001-T035 | DESA-273 | R001-T084 | DESA-327 |
| R001-T036 | DESA-274 | R001-T085 | DESA-328 |
| R001-T037 | DESA-275 | R001-T086 | DESA-329 |
| R001-T038 | DESA-281 | R001-T087 | DESA-330 |
| R001-T039 | DESA-282 | R001-T088 | DESA-331 |
| R001-T040 | DESA-284 | R001-T089 | DESA-332 |
| R001-T041 | DESA-285 | R001-T090 | DESA-333 |
| R001-T042 | DESA-283 | R001-T091 | DESA-336 |
| R001-T043 | DESA-286 | R001-T092 | DESA-338 |
| R001-T044 | DESA-287 | R001-T093 | DESA-339 |
| R001-T045 | DESA-288 | R001-T094 | DESA-334 |
| R001-T046 | DESA-289 | R001-T095 | DESA-335 |
| R001-T047 | DESA-290 | R001-T096 | DESA-337 |
| R001-T048 | DESA-294 | R001-T097 | DESA-340 |
| R001-T049 | DESA-291 | R001-T098 | DESA-341 |
| R001-T099 | DESA-342 | R001-T100 | DESA-343 |
| R001-T101 | DESA-344 | R001-T102 | DESA-345 |
| R001-T103 | DESA-346 | R001-T104 | DESA-347 |
| R001-T105 | DESA-349 | R001-T106 | DESA-348 |
| R001-T107 | DESA-350 | | |

## Cómo se lee este plan

- **Siete sprints de tres días** (D28). Cada sprint es un hito y entrega una funcionalidad.
- **Cada sprint se planifica, se construye y se prueba** (D05). Abre con el plan detallado del
  sprint y con una tarea de contratos; siguen las tareas de construcción, cortadas como pide la
  guía (regla pura, servicio con dobles, capa de motor, datos, prueba jugada); y cierra con la
  definición de terminado de sprint.
- **El sprint 1 está aquí a nivel de paso.** Los sprints 2 a 7 están a nivel de tarea; sus pasos
  se escriben en `plan-s<N>.md` en la primera tarea de cada uno, con lo que dejó el anterior.
- **Tres líneas, `A`, `B` y `C`**, una por desarrollador. `A` lleva sobre todo reglas y servicios; `B`,
  mundo, movimiento y datos; `C`, interfaz, herramientas y catálogo. Dos tareas de líneas distintas que
  pueden correr a la vez nunca tocan el mismo archivo. Dentro de una línea, las tareas van en el
  orden de su número.
- **Tarea de contratos.** Declara las acciones de red, las claves de estado y los tipos del sprint,
  y registra los módulos y pantallas nuevos como esqueletos. Las demás tareas del sprint dependen
  de ella y solo rellenan sus archivos.
- **Recorte** (D28). Una tarea marcada con un bloque de recorte sale entera, con sus dependencias,
  si el tiempo no alcanza. Orden: `legendary`, `coleccion`, `vip`, `canyon`, `progresion-tardia`.
  Ninguna tarea sin marca depende de una marcada, salvo los cierres, que la ignoran si salió.
- **Tareas del usuario.** Lo que solo él puede aportar está como tarea propia, con dueño
  `usuario`, en el día en que hace falta.

## Calendario

| Sprint | Días | Funcionalidad |
|---|---|---|
| 1 | 12 al 14 de diciembre | Cimientos y carga en brazos |
| 2 | 15 al 17 de diciembre | El viaje a pie |
| 3 | 18 al 20 de diciembre | Corral y monedas |
| 4 | 21 al 23 de diciembre | Caminadora y renacimientos |
| 5 | 24 al 26 de diciembre | Carros y biomas |
| 6 | 27 al 29 de diciembre | Tienda y tutorial |
| 7 | 30 de diciembre al 1 de enero | Acabado y lanzamiento |

## Restricciones globales

- **Norma.** Todo el código cumple `docs/guia-de-ingenieria.md`. Donde un informe de
  `docs/research/` y la guía difieren, vale la guía.
- **Puerta.** Una tarea está terminada cuando `lune run tools/check` pasa completo y su nota lleva
  la salida real. Nada se da por pasado sin leer la salida.
- **Prueba primero.** La prueba se escribe antes que el código y se ve fallar.
- **Invariantes de la spec.** Las ocho, en todas las tareas: el servidor decide; una bestia existe
  en un solo sitio; las monedas cambian en un único punto y nunca son negativas; nadie perjudica el
  viaje ni el entrenamiento de otro; se juega con el perfil cargado o no se entra; una compra se
  entrega una sola vez; nada comprable tiene azar; mismas entradas, mismo resultado.
- **Tamaño.** Aviso a las 300 líneas por archivo y error a más de 400; función de 50 líneas, cuatro
  parámetros y tres niveles de anidación como máximo.
- **Interfaz.** Cada pantalla se monta con las piezas base y lleva textura, estados de pulsación y
  de foco, animación y efectos. Áreas táctiles de 44 px o más. Móvil primero.
- **Idioma.** Texto del jugador en inglés de EE. UU.; código y comentarios en inglés;
  documentación en español.
- **Datos.** Un cambio del perfil trae su migración, su prueba, su fixture y su ensayo en el
  universo de pruebas. Las pruebas de guardado y las claves apuntan al universo de pruebas.
- **Recursos de terceros.** Los paquetes de `kit-folk/` viven fuera del historial de git y se usan
  con las condiciones de `docs/kit-auditoria/README.md`. Su código Luau es referencia: lo que
  entra a `src/` se reescribe en `--!strict` y pasa la puerta. Antes de planificar un sprint
  que use modelos, mapas, caminadoras o interfaz se lee el informe de esa carpeta que corresponda.
- **Secretos.** Ninguna clave en el repositorio, en el chat ni en la salida de un script. Se
  nombra la variable, nunca su valor.
- **Balance.** Todo número vive en `Config`. Un cambio de balance vuelve a correr la simulación y
  se anota en `docs/balance.md`.
- **Decisiones.** Lo que cambia código, datos o balance se anota como el siguiente `Dnn` en
  `decisions.md`.
- **Commits.** Cada tarea termina en un commit con solo sus archivos y sin atribución a asistentes
  en el mensaje. Push, merge y PR, cuando el desarrollador que dirige al agente lo pide.
- **Revisión.** Cada tarea pasa la lista de revisión de la guía con un revisor de contexto limpio,
  que lee con `git diff` y `git show`.

## Foco de revisión

Casos que la spec implica y que ningún escenario de aceptación ejerce. Cada uno tiene su prueba en
la tarea que se indica.

1. **El servidor se cierra con un jugador a mitad de viaje y con monedas sin cobrar.** Las monedas
   sin cobrar se guardan; la carga no. Prueba en R001-T037 (plan-s3.md, conflicto C8).
2. **Un reintento de red repite un cobro o una entrega.** La misma petición con el mismo `opId`
   cambia el saldo una sola vez. Prueba en R001-T037.
3. **El jugador se desconecta con la ventana de escape abierta y la compra en curso.** La carga
   queda suelta y el recibo, cuando llega, se guarda como `Second Chance`. Prueba en R001-T077.
4. **El dueño de un corral sale y su parcela pasa a otro jugador.** El corral se vacía a la vista
   antes de reasignarse y el recién llegado ve solo lo suyo. Prueba en R001-T041.
5. **Una captura termina en el mismo instante en que la bestia suelta expira.** La bestia acaba en
   un solo estado: cargada o desaparecida. Prueba en R001-T028.

## Estructura de archivos

| Ruta | Responsabilidad |
|---|---|
| `src/shared/Types/` | Tipos compartidos: `Beast`, `Profile`, `Trip`, `Context`, `Result` |
| `src/shared/Config/` | Contenido y balance, congelados, más `Validate` |
| `src/shared/Rules/` | Reglas puras: `SleepRules`, `MovementRules`, `HazardRules`, `CaptureRules`, `BeastFsm`, `EscapeRules`, `EconomyRules`, `UpgradeRules`, `TreadmillRules`, `RebirthRules`, `CartRules`, `BiomeRules`, `SpawnRules`, `ShopRules`, `TutorialRules`, `CollectionRules`, `ProfileRules`, `WorldLayout` |
| `src/shared/Infra/` | `Net` (acciones, esquemas, remotos), `RateLimiter`, `OpLog`, `PlayerStateSync`, `StateKeys`, `Lifecycle`, `Log` |
| `src/server/Main.server.luau` | Único punto de entrada del servidor |
| `src/server/Services/` | `PlayerSession`, `NetRouter`, `Persistence`, `Movement`, `World`, `Hazards`, `Beasts`, `Trip`, `Wallet`, `Pen`, `Upgrades`, `Treadmill`, `Rebirth`, `Carts`, `Biomes`, `WildBeasts`, `Legendary`, `Shop`, `Vip`, `Collection` |
| `src/server/CrossCutting/` | `Tutorial` y `Analytics`, que solo escuchan |
| `src/client/Main.client.luau` | Único punto de entrada del cliente |
| `src/client/Controllers/` | `NetClient`, `Input`, `BeastView`, `Carry`, `PenView`, `TreadmillView`, `CartView`, `TutorialView`, `Effects`, `Audio` |
| `src/client/State/` | `ClientState` y `useClientState` |
| `src/client/UI/` | `Theme`, `Primitives/`, `Hud/`, `Panels/`, `World/`, `App` |
| `tests/` | Espejo de `src/`, más `fakes/`, `fixtures/`, `balance/` y `security/` |
| `tools/` | `check`, `arch`, `publish` |
| `vendor/` | `ProfileStore` |
| `specs/001-lanzamiento/trials/` | Un archivo por prueba técnica del sprint 1 |
| `docs/` | Guía, informes, `entorno.md`, `balance.md`, `rendimiento.md`, `precios.md`, `lanzamiento.md` |

## Valores de partida

Los fija la spec. Viven en `Config` y el balance puede cambiarlos; las reglas no cambian con ellos.

```lua
-- Config.Trip
CaptureDistance = 8, CaptureHoldSeconds = 2, LooseHoldSeconds = 1.5,
NoticeDistance = 12, NoticeSeconds = 10, LooseSeconds = 10, LooseSleep = 50, RespawnSeconds = 45,
SleepMax = 100, RestlessAt = 30, RestlessSlow = 0.15,
Bumps = { pothole = 8, rock = 12, ram = 20, jump = 5 }, MudSlow = 0.40,
SprintSpeed = 1.4, SprintBumpFactor = 2,
CalmGain = 35, CalmSeconds = 2, CalmCharges = 2, CalmAwakeTo = 35,
EscapeWindowSeconds = 5, EscapeWindowMaxSeconds = 30, SecondChanceSleep = 50, SecondChanceCage = 50,
-- Config.Movement
BaseWalkSpeed = 16, MaxFactor = 3, MinFactor = 0.35, CommonMeadowMaxSlow = 0.10,
CartWeightFactor = 0.5, AwakeNeighborDrain = 1.5,
-- Config.Carts (renacimiento, huecos, vida de la jaula)
{ 2, 2, 100 }, { 4, 3, 150 }, { 6, 4, 200 }, { 8, 5, 250 }, { 10, 6, 300 },
CartRespawnSeconds = 20,
-- Config.Economy
PenStart = 10, PenMax = 30, OfflineCapSeconds = 7200, SellSeconds = 60, MaxDrawnCoins = 20,
-- Config.Mutations (probabilidad, multiplicador de monedas)
Golden = { 0.05, 2 }, Crystal = { 0.01, 4 }, Shadow = { 0.002, 8 },
-- Config.Upgrades (niveles máximos)
Pen = 4, Feeder = 5, CalmKit = 3, SoftGrip = 5, Cage = 5, Suspension = 5,
-- Config.Treadmill y Config.Rebirth
EnergyDrinkSeconds = 300, EnergyDrinkFactor = 2, Rebirths = 10, TreadmillLevels = 11,
-- Config.Legendary
SpawnEverySeconds = { 600, 900 },
-- Config.Shop
SpeedLadder = { 2, 4, 8, 16 }, CoinsPass = 2, VipSpeedBonus = 0.10, VipCoinsBonus = 0.10,
-- Config.Game
MaxPlayers = 8,
```

Los valores que quedan al constructor (spec, «Lo que queda al constructor») se fijan en el plan detallado de
cada sprint: producción, peso, ritmo de barra y daño por especie; `Speed` por segundo por nivel;
requisitos de cada renacimiento; precios en monedas; la curva de `Speed` a velocidad real.

---

## Sprint 1 · Cimientos y carga en brazos

Hito `001·S1`, del 2026-12-12 a 2026-12-14. Al terminar:

- Capturar una bestia y llevarla en brazos al corral en un mapa gris, en el teléfono de
  referencia.
- Puerta de calidad e integración continua en marcha.
- Las seis pruebas técnicas resueltas, cada una con su decisión (D36 a D41).
- Kit de trabajo con IA definido.

| Línea | Tareas, en orden |
|---|---|
| A | R001-T002, R001-T004, R001-T005, R001-T010, R001-T011, R001-T012, R001-T019 |
| B | R001-T003, R001-T013, R001-T014, R001-T015, R001-T016, R001-T017, R001-T020 |
| C | R001-T001 (usuario), R001-T006, R001-T007, R001-T008, R001-T009, R001-T018, R001-T021 |

### R001-T001 · Cuentas, claves y teléfono de referencia

- **Línea:** C · **Dueño:** usuario · **Depende de:** nada · **Recorte:** no
- **Conducta:** El usuario deja listo lo que solo él puede crear, para que las pruebas técnicas
  del sprint no esperen.
- **Verificación:** Los tres desarrolladores confirman acceso al repositorio y al universo de
  pruebas; docs/entorno.md no contiene ningún secreto

**Quién:** el usuario. No lleva código ni commit del equipo salvo `docs/entorno.md`.

- [ ] **Paso 1:** crear el repositorio en la organización del estudio en GitHub y dar acceso de
  escritura a los tres desarrolladores.
- [ ] **Paso 2:** crear el universo de pruebas bajo el grupo, con un lugar vacío. Activar en él
  «Studio Access to API Services».
- [ ] **Paso 3:** crear la clave de Open Cloud desde la cuenta del usuario, no desde el grupo, con
  estos permisos sobre el universo de pruebas: publicar el lugar, sesiones de ejecución de Luau
  (lectura y escritura) y DataStores (lectura y escritura).
- [ ] **Paso 4:** en GitHub, crear el entorno `staging` y guardar la clave como el secreto
  `ROBLOX_OPEN_CLOUD_API_KEY`. El valor no se pega en el chat ni en ningún archivo.
- [ ] **Paso 5:** elegir el teléfono Android de gama baja que se usará todo el proyecto.
- [ ] **Paso 6:** escribir `docs/entorno.md` con: URL del repositorio, identificador del universo y
  del lugar de pruebas, nombre del secreto y modelo del teléfono. Commit
  `docs(001): entorno de pruebas (R001-T001)`.

### R001-T002 · Esqueleto del repositorio y cadena de herramientas

- **Línea:** A · **Dueño:** equipo · **Depende de:** nada · **Recorte:** no
- **Conducta:** Estructura de carpetas de la guía, herramientas fijadas con Rokit, paquetes con
  Wally y los dos proyectos de Rojo. Incluye la prueba técnica de Rojo con archivos .luau y de los
  tipos de los paquetes.
- **Verificación:** `rokit install`, `wally install` y `rojo build` sin errores; salida pegada en
  la nota de la tarea

**Archivos:**
- Crear: `rokit.toml`, `wally.toml`, `wally.lock`, `default.project.json`, `test.project.json`,
  `.luaurc`, `selene.toml`, `stylua.toml`, `.gitignore`, `.gitattributes`, `README.md`,
  `src/shared/Config/Game.luau`, `specs/001-lanzamiento/trials/D36-rojo-y-wally.md`
- Crear vacías con `.gitkeep`: las carpetas de «Estructura de archivos»

**Interfaces:**
- Produce el árbol de Rojo: `ReplicatedStorage.Shared` ← `src/shared`, `ReplicatedStorage.Packages`
  ← `Packages`, `ServerScriptService.Server` ← `src/server`, `ServerScriptService.Vendor` ←
  `vendor`, `StarterPlayer.StarterPlayerScripts.Client` ← `src/client`. `test.project.json` añade
  `ReplicatedStorage.Tests` ← `tests` y `ReplicatedStorage.DevPackages` ← `DevPackages`.
- Produce `Config.Game = table.freeze({ Title = "Don't Wake the Beast!", MaxPlayers = 8 })`.

- [ ] **Paso 1:** `rokit.toml` con `rojo 7.7.1`, `luau-lsp 1.70.1`, `selene 0.33.0`,
  `StyLua 2.6.0`, `lune 0.11.2`, `wally 0.3.2` y `jest-roblox-cli 0.4.12`. Correr `rokit install`.
  Se espera: las siete herramientas instaladas.
- [ ] **Paso 2:** `wally.toml` con `[dependencies]` `Trove = "sleitnick/trove@1.8.0"`,
  `Signal = "sleitnick/signal@2.0.3"` y `[dev-dependencies]`
  `Jest = "jsdotlua/jest@3.10.0"`, `JestGlobals = "jsdotlua/jest-globals@3.10.0"`. Correr
  `wally install`. Se espera: `Packages/`, `DevPackages/` y `wally.lock`.
- [ ] **Paso 3:** los dos proyectos de Rojo con el árbol de arriba y
  `Workspace.StreamingEnabled = true`.
- [ ] **Paso 4:** `.luaurc` con `languageMode = "strict"`; `selene.toml` con `std = "roblox"`;
  `stylua.toml` con tabuladores y 100 columnas; `.gitignore` con `Packages/`, `DevPackages/`,
  `build/`, `sourcemap.json` y `.cache/`; `.gitattributes` con `* text=auto eol=lf`.
- [ ] **Paso 5:** `src/shared/Config/Game.luau` en `--!strict` y `README.md` con los tres comandos
  de arranque (`rokit install`, `wally install`, `rojo serve`).
- [ ] **Paso 6, prueba técnica:** correr `rojo build default.project.json -o build/game.rbxl` y
  `rojo sourcemap default.project.json -o sourcemap.json`; escribir un módulo temporal que haga
  `require` de `Packages.Trove` y analizarlo con `luau-lsp analyze`. Pasa si el lugar construye y
  el tipo de `Trove.new()` se resuelve. Si no pasa, repetir el paso 2 con pesde 0.7.6 y el
  registro de Wally. Borrar el módulo temporal.
- [ ] **Paso 7:** anotar en `trials/D36-rojo-y-wally.md` qué se corrió, la salida real y la
  decisión.
- [ ] **Paso 8: commit** `chore(001): esqueleto del repositorio y herramientas (R001-T002)`.

### R001-T003 · Pruebas con Jest-Lua y jest-roblox

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T002 · **Recorte:** no
- **Conducta:** Monta el corredor de pruebas y resuelve su prueba técnica: que funcione con un
  proyecto de Luau puro.
- **Verificación:** Diez corridas cronometradas de `jest-roblox --backend studio-cli`; tiempos y
  resultados en la nota del ensayo

**Archivos:**
- Crear: `jest.config.luau`, `tests/smoke.spec.luau`, `tests/fakes/FakeClock.luau`,
  `tests/fakes/FakeClock.spec.luau`, `specs/001-lanzamiento/trials/D38-jest-roblox.md`

**Interfaces:**
- Produce el comando de pruebas: `jest-roblox --backend studio-cli`, con `-t "<nombre>"` para una
  prueba y `--testPathPattern <ruta>` para un archivo.
- Produce `FakeClock.new(start: number): FakeClock` con `now(self): number` y
  `advance(self, seconds: number): ()`.

- [ ] **Paso 1: pruebas que fallan.** En `tests/smoke.spec.luau`:
  `it("Config.Game is frozen and titled Don't Wake the Beast!")`. En `FakeClock.spec.luau`:
  `it("starts at the given time")` y `it("advance moves now forward by the given seconds")`.
- [ ] **Paso 2:** `jest.config.luau` que apunta a `ReplicatedStorage.Tests` y reconoce
  `*.spec.luau`.
- [ ] **Paso 3: correr** `jest-roblox --backend studio-cli`. Se espera FAIL: `FakeClock` no existe.
- [ ] **Paso 4: implementar** `FakeClock`.
- [ ] **Paso 5: correr** de nuevo. Se espera PASS en las tres.
- [ ] **Paso 6, prueba técnica:** cronometrar diez corridas seguidas. Romper una aserción a
  propósito y comprobar el código de salida distinto de 0; deshacerlo. Pasa con 15 s o menos por
  corrida y diez resultados iguales. Si no pasa: escribir `tools/run-tests.luau`, que lanza
  `runCLI` de Jest-Lua dentro de Studio, y usarlo como comando de pruebas.
- [ ] **Paso 7:** anotar tiempos y decisión en `trials/D38-jest-roblox.md`.
- [ ] **Paso 8: commit** `test(001): corredor de pruebas con jest-roblox (R001-T003)`.

### R001-T004 · Comprobaciones de arquitectura: tools/arch

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T002 · **Recorte:** no
- **Conducta:** Script de Lune que hace cumplir las reglas de la guía que se pueden comprobar
  leyendo el código.
- **Verificación:** `lune run tools/tests/arch.test` sin fallos; `lune run tools/arch` sobre el
  repo termina con código 0

**Archivos:**
- Crear: `tools/arch.luau`, `tools/lib/Files.luau`, `tools/lib/Requires.luau`,
  `tools/tests/arch.test.luau`, `tools/tests/fixtures/`

**Interfaces:**
- Produce `lune run tools/arch`: imprime una línea por infracción con archivo, línea y regla, y
  termina con código 1 si hay alguna.
- Produce en `tools/lib/Requires.luau`: `layerOf(path: string): number?`, con las capas 0 a 5 de la
  guía, y `requiresOf(source: string): { string }`.
- Reglas, cada una una función `check*(files): { Violation }` con
  `Violation = { path: string, line: number, rule: string, message: string }`:
  `checkEntryPoints`, `checkLayers`, `checkCycles`, `checkSize` (aviso a 300 líneas, error a más
  de 400; función de más de 50), `checkStrict`, `checkPureFolders`, `checkRuleTests`.

- [ ] **Paso 1: pruebas que fallan** en `tools/tests/arch.test.luau`, con una carpeta de fixtures
  por regla, una que pasa y una que falla:
  - `two server entry points are reported`;
  - `a Rules module requiring Infra is reported, and Infra requiring Rules is not`;
  - `a require cycle between two services is reported`;
  - `a 401-line file is an error and a 301-line file is a warning`;
  - `a 51-line function is reported`;
  - `a file without --!strict on its first line is reported`;
  - `os.clock inside Rules is reported, and inside Services is not`;
  - `Random.new() without a seed inside Rules is reported, and Random.new(seed) is not`;
  - `a Rules module without its spec file is reported`.
- [ ] **Paso 2: correr** `lune run tools/tests/arch.test`. Se espera FAIL: las reglas no existen.
- [ ] **Paso 3: implementar** las siete reglas y el programa principal.
- [ ] **Paso 4: correr** `lune run tools/tests/arch.test` y `lune run tools/arch`. Se espera PASS y
  código 0 sobre el repositorio.
- [ ] **Paso 5: commit** `chore(001): comprobaciones de arquitectura (R001-T004)`.

### R001-T005 · Puerta de calidad: tools/check y hooks de git

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T004, R001-T003 · **Recorte:** no
- **Conducta:** El único comando que decide si una tarea está terminada. Incluye la prueba técnica
  del analizador de tipos nuevo.
- **Verificación:** `lune run tools/check` completo sobre el repo limpio, y con un error de tipo
  sembrado a mano que lo hace fallar

**Archivos:**
- Crear: `tools/check.luau`, `.luau-analyze.json`, `.githooks/pre-commit`, `.githooks/pre-push`,
  `specs/001-lanzamiento/trials/D37-analizador-de-tipos.md`
- Modificar: `README.md`

**Interfaces:**
- Produce `lune run tools/check`. Pasos, en orden, cada uno con su nombre impreso:
  `stylua --check src tests tools`; `selene src tests tools`;
  `rojo sourcemap default.project.json -o sourcemap.json` y `luau-lsp analyze` con las
  definiciones de Roblox, el mapa de fuentes y `.luau-analyze.json`; `lune run tools/arch`; el
  comando de pruebas de D38; `rojo build default.project.json -o build/game.rbxl`.
- `lune run tools/check -- --fast` corre los dos primeros.

- [ ] **Paso 1, prueba técnica:** correr `luau-lsp analyze --help` y anotar las opciones reales de
  definiciones, mapa de fuentes y ajustes. Analizar el repositorio con el analizador nuevo.
  Pasa con cero errores y sin falsos positivos que obliguen a usar `any`. Si no pasa, fijar
  `--flag:LuauSolverV2=false`.
- [ ] **Paso 2:** anotar opciones y decisión en `trials/D37-analizador-de-tipos.md`.
- [ ] **Paso 3: implementar** `tools/check.luau`: corre cada paso, imprime su salida y se detiene
  en el primero que falla con su código.
- [ ] **Paso 4: comprobar que falla cuando debe.** Sembrar, de uno en uno y deshaciendo cada vez:
  una línea mal formateada, una variable sin usar, `local n: number = "x"`, un `os.clock()` en
  `src/shared/Rules`, y una prueba rota. Se espera: la puerta falla en el paso que corresponde.
- [ ] **Paso 5:** hooks `pre-commit` (versión rápida) y `pre-push` (completa); documentar en
  `README.md` el comando `git config core.hooksPath .githooks`.
- [ ] **Paso 6: correr** `lune run tools/check`. Se espera: los seis pasos en verde.
- [ ] **Paso 7: commit** `chore(001): puerta de calidad y hooks (R001-T005)`.

### R001-T006 · Publicación al universo de pruebas por Open Cloud

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T002, R001-T001 · **Recorte:** no
- **Conducta:** Construye el lugar y lo publica en el universo de pruebas del grupo. Resuelve la
  prueba técnica de publicar con una clave de usuario.
- **Verificación:** Número de versión del lugar de pruebas antes y después de publicar, anotado en
  la nota del ensayo

**Archivos:**
- Crear: `tools/publish.luau`, `.github/workflows/publish.yml`,
  `specs/001-lanzamiento/trials/D39-publicacion-open-cloud.md`

**Interfaces:**
- Produce `lune run tools/publish -- <staging|production>`: lee los identificadores de
  `docs/entorno.md`, construye `build/game.rbxl`, lo sube con el procedimiento de publicación de
  lugares de Open Cloud y espera a que la operación termine. Devuelve el número de versión.
- Lee la clave de `ROBLOX_OPEN_CLOUD_API_KEY`. Si falta, termina con un mensaje que nombra la
  variable.

- [ ] **Paso 1: implementar** `tools/publish.luau`. `production` se rechaza con un mensaje mientras
  `docs/entorno.md` no tenga identificadores de producción.
- [ ] **Paso 2, prueba técnica:** con la clave en la variable de entorno de la terminal, correr
  `lune run tools/publish -- staging`. Pasa si la versión nueva aparece en el historial del lugar
  de pruebas del grupo. Una respuesta 401 con la clave correcta apunta a un cambio de IP por VPN:
  pausar la VPN y repetir. Si no pasa por permisos de grupo, se publica a mano desde Studio y la
  nota dice qué falta.
- [ ] **Paso 3:** `publish.yml` con `workflow_dispatch` y el entorno `staging`.
- [ ] **Paso 4:** anotar versión anterior, versión nueva y decisión en
  `trials/D39-publicacion-open-cloud.md`.
- [ ] **Paso 5: commit** `chore(001): publicación al universo de pruebas (R001-T006)`.

### R001-T007 · Integración continua en GitHub Actions

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T005, R001-T006 · **Recorte:** no
- **Conducta:** La puerta de calidad corre en cada push y en cada pull request.
- **Verificación:** Dos ejecuciones de CI enlazadas en la nota: una en rojo provocada y una en
  verde

**Archivos:** crear `.github/workflows/ci.yml`.

**Interfaces:** consume `lune run tools/check` y el secreto `ROBLOX_OPEN_CLOUD_API_KEY` del entorno
`staging`.

- [ ] **Paso 1:** `ci.yml` en `push` y `pull_request`: instalar Rokit, `rokit install`,
  `wally install`, y `lune run tools/check` con las pruebas en el backend `open-cloud`, en una
  sola ejecución por flujo.
- [ ] **Paso 2: comprobar en rojo.** Subir una rama con una prueba rota. Se espera: ejecución en
  rojo en el paso de pruebas.
- [ ] **Paso 3: comprobar en verde.** Corregir la prueba. Se espera: ejecución en verde.
- [ ] **Paso 4: commit** `ci(001): puerta de calidad en cada push (R001-T007)`, con los enlaces a
  las dos ejecuciones en la nota de la tarea.

### R001-T008 · Kit de trabajo con IA: instrucciones, skills y MCP

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T002 · **Recorte:** no
- **Conducta:** Lo que hace que los tres desarrolladores y sus agentes trabajen igual:
  instrucciones del repositorio, skills comunes, configuración de MCP y plantillas de módulo.
- **Verificación:** Sesión de agente con contexto limpio que crea Rules/Example con su prueba y
  pasa `lune run tools/check` completo; el módulo de ejemplo se borra después

**Archivos:**
- Crear: `AGENTS.md`, `CLAUDE.md`, `.mcp.json`, `docs/plantillas/Service.luau`, `docs/plantillas/Rules.luau`, `docs/plantillas/Fsm.luau`,
  `docs/plantillas/Component.luau`, `docs/plantillas/Spec.luau`

**Interfaces:**
- Produce `AGENTS.md`, que carga todo agente al abrir el repositorio. Secciones: norma
  (`docs/guia-de-ingenieria.md`), puerta (`lune run tools/check`), mapa de carpetas en una tabla,
  flujo de una tarea, skills por situación, límites.
- `CLAUDE.md` contiene `@AGENTS.md` y lo que sea propio de Claude.

- [ ] **Paso 1:** `AGENTS.md`. Flujo de una tarea: leer su ficha en `plan.md` o `plan-s<N>.md`,
  rama propia, prueba en rojo, código, `lune run tools/check`, revisión con contexto limpio,
  nota con la salida real. Skills: planificar con `superpowers:writing-plans`, probar primero con
  `superpowers:test-driven-development`, depurar con `superpowers:systematic-debugging`, verificar
  con `superpowers:verification-before-completion`, revisar con
  `superpowers:requesting-code-review`. Límites: commits sin atribución a asistentes; push, merge y
  PR cuando el desarrollador lo pide; los revisores leen con `git diff` y `git show`.
- [ ] **Paso 2:** `CLAUDE.md` con la importación.
- [ ] **Paso 3:** `.mcp.json` con los servidores de Roblox Studio y de Linear, sin claves.
- [ ] **Paso 4:** las cinco plantillas, cada una en `--!strict`, con el orden de archivo de la guía
  y un comentario de una línea por decisión que el autor debe tomar.
- [ ] **Paso 5: comprobar con un agente de contexto limpio.** Pedirle «crea el módulo de reglas
  Example con una función double y su prueba». Se espera: usa las plantillas, ve la prueba en rojo
  y pasa `lune run tools/check`. Borrar `Example` y su prueba.
- [ ] **Paso 6: commit** `docs(001): kit de trabajo con IA (R001-T008)`.

### R001-T009 · Kit de recursos FOLK: instalación auditada y dos pruebas de recursos

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T008, R001-T006 · **Recorte:** no
- **Conducta:** Deja instalado lo que pasó la auditoría de docs/kit-auditoria/, con sus
  condiciones escritas en las instrucciones del repositorio, y prueba en el teléfono las dos piezas
  de las que dependen los sprints 2 y 4: una bestia de una sola malla animada desde el cliente y una
  caminadora del paquete con la cinta solo visual.
- **Verificación:** `git ls-files kit-folk` sin salida; capturas del teléfono de la bestia y de la
  caminadora enlazadas en trials/D43-recursos-folk.md; `lune run tools/check` completo

**Archivos:**
- Modificar: `AGENTS.md` (lo creó R001-T008), `docs/kit-recursos-folk.md`
- Crear: `spikes/kit/`, `specs/001-lanzamiento/trials/D43-recursos-folk.md`
- Leer antes: `docs/kit-auditoria/README.md` y los cinco informes de esa carpeta

- [ ] **Paso 1: instalar el vault.** Los tres parten de la copia auditada de `kit-folk/`
  (versión 2.5.0): extraer el zip completo e instalar el plugin desde esa carpeta. Comprobar que
  el buscador responde a una consulta de prueba. El hook se deja activo; si estorba,
  `LIHFOLK_HOOK=off`.
- [ ] **Paso 2: condiciones en `AGENTS.md`.** Añadir un apartado «Recursos de terceros» con las
  condiciones de `docs/kit-auditoria/README.md` y la línea «para dudas de plataforma, busca en el
  vault antes de responder; donde el vault y la guía difieran, vale la guía».
- [ ] **Paso 3: comprobar las dos ediciones de la copia del kit.** Se hicieron el 2026-12-12 en
  la copia auditada; una copia recién extraída de los zip no las trae y hay que repetirlas
  (`docs/kit-auditoria/README.md`, condición 9). Comprobar con
  `grep -rn "expanduser" kit-folk/LihFolk-Stud-Voxel-Pack-Full --include=*.py` que solo quedan las
  dos líneas que cargan una textura, y que la línea 5 de `scripts/forest_props.py` de las
  caminadoras apunta a su propia carpeta.
- [ ] **Paso 3b: comprobar el aislamiento.** `git ls-files kit-folk` sin salida y
  `git log --all --oneline -- kit-folk` sin salida.
- [ ] **Paso 4: bestia de prueba.** Con Blender en `--factory-startup` y desde una carpeta de
  trabajo fuera del repositorio, generar una bestia con el método de malla única del paquete de
  modelos, tras leer el script que se va a ejecutar. Exportar, subir al universo de pruebas bajo el
  grupo y anotar triángulos y tamaño de textura.
- [ ] **Paso 5: animarla desde el cliente.** En `spikes/kit/`, un script de cliente que mueve la
  malla entera: dormida (respiración por escala y partículas «Zzz») y rabieta (sacudida y saltos).
  Sin `Humanoid`, sin huesos, con la parte principal anclada y un solo bucle.
- [ ] **Paso 6: caminadora de prueba.** Subir las mallas de Boxcar bajo el grupo con el atlas
  reducido a 512 px. En `spikes/kit/`, montarla con la cinta solo visual (`CARRY = false` en su
  animador, o un desplazamiento de textura propio) y un solo bucle para todas las caminadoras.
- [ ] **Paso 7: medir en el teléfono de referencia.** Ocho copias de la caminadora y veinte de la
  bestia a la vista. Anotar tiempo de fotograma, memoria e instancias.
- [ ] **Paso 8: anotar en `trials/D43-recursos-folk.md`** qué se hizo, las capturas, las cifras y
  la decisión: el método de bestias y de caminadoras vale, o qué se cambia.
- [ ] **Paso 9: commit** `docs(001): kit de recursos FOLK y pruebas de recursos (R001-T009)`.

### R001-T010 · Ciclo de vida, contexto y sesión de jugador

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T005 · **Recorte:** no
- **Conducta:** El arranque explícito de servidor y cliente, el contexto tipado y el objeto de
  sesión por jugador. Registra como esqueletos todos los módulos del sprint, para que las demás
  tareas solo rellenen su archivo.
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores en la consola

**Archivos:**
- Crear: `src/server/Main.server.luau`, `src/client/Main.client.luau`,
  `src/shared/Types/Context.luau`, `src/shared/Types/Result.luau`,
  `src/shared/Infra/Lifecycle.luau`, `src/shared/Infra/Log.luau`,
  `src/server/Services/PlayerSession.luau`, `tests/shared/Infra/Lifecycle.spec.luau`,
  `tests/server/Services/PlayerSession.spec.luau`, `tests/fakes/FakePlayers.luau`
- Crear como esqueleto (solo `name`, `init`, `start`): `NetRouter`, `Persistence`, `Movement`,
  `World`, `Beasts` y `Trip` en `src/server/Services/`; `NetClient`, `Input`, `BeastView` y `Carry`
  en `src/client/Controllers/`; `src/client/UI/App.luau`

**Interfaces:**
- Produce `Lifecycle.Module = { name: string, init: (ctx: any) -> (), start: () -> () }` y
  `Lifecycle.run(modules: { Lifecycle.Module }): { [string]: Lifecycle.Module }`, que devuelve el
  contexto por nombre.
- Produce `Result.Result<T> = { ok: true, value: T } | { ok: false, code: string }`, con
  `Result.ok(value)` y `Result.fail(code)`.
- Produce `Log.info(scope: string, message: string)`, `Log.warn` y `Log.count(scope, key)`.
- Produce en `PlayerSession`:
  `Session = { player: Player, userId: number, trove: Trove, profile: Profile?, state: "loading" | "ready" | "closing" }`;
  `PlayerSession.get(player: Player): Session?`; `PlayerSession.all(): { Session }`;
  señales `SessionAdded`, `SessionReady` y `SessionClosing`, cada una con la sesión.
- Produce `Context.ServerContext` y `Context.ClientContext`, con un campo por módulo.

- [ ] **Paso 1: pruebas que fallan.** En `Lifecycle.spec.luau`:
  - `it("calls every init in list order before any start")`;
  - `it("stops and names the module when an init throws")`;
  - `it("keeps starting the others when one start throws")`;
  - `it("returns a context with one entry per module name")`.
  En `PlayerSession.spec.luau`, con `FakePlayers`:
  - `it("creates a session for a player already in the server when it starts")`;
  - `it("creates a session when a player joins and fires SessionAdded")`;
  - `it("destroys the session trove when the player leaves")`.
- [ ] **Paso 2: correr** `jest-roblox --backend studio-cli --testPathPattern Lifecycle` y
  `--testPathPattern PlayerSession`. Se espera FAIL: los módulos no existen.
- [ ] **Paso 3: implementar** `Result`, `Log`, `Lifecycle`, `FakePlayers` y `PlayerSession`, que
  recibe el servicio de jugadores por `ctx.deps.players`.
- [ ] **Paso 4:** escribir los dos `Main` con la lista ordenada de módulos (servidor:
  `PlayerSession`, `NetRouter`, `Persistence`, `Movement`, `World`, `Beasts`, `Trip`) y los
  esqueletos.
- [ ] **Paso 5: correr** `lune run tools/check` y Play en Studio. Se espera: puerta en verde y
  consola sin errores.
- [ ] **Paso 6: commit** `feat(001): ciclo de vida, contexto y sesión de jugador (R001-T010)`.

### R001-T011 · Capa de red: acciones, validación, límite de frecuencia y repetición

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T010 · **Recorte:** no
- **Conducta:** El único sitio que crea remotos. Reescribe en estricto el diseño de validación del
  juego anterior (D04).
- **Verificación:** `lune run tools/check` completo; búsqueda de texto que confirma que solo
  Infra/Net crea remotos

**Archivos:**
- Crear: `src/shared/Infra/Net/init.luau`, `src/shared/Infra/Net/Actions.luau`,
  `src/shared/Infra/Net/Schema.luau`, `src/shared/Infra/RateLimiter.luau`,
  `src/shared/Infra/OpLog.luau`, y sus pruebas en `tests/shared/Infra/`
- Modificar: `src/server/Services/NetRouter.luau`, `src/client/Controllers/NetClient.luau`;
  probar en `tests/server/Services/NetRouter.spec.luau`

**Interfaces:**
- Produce `Schema.id(maxLength: number?)`, `Schema.int(min, max)`, `Schema.number(min, max)`,
  `Schema.bool()`, `Schema.enum(values: { string })`, `Schema.optional(check)`, todas
  `(any) -> boolean`; `Schema.check(schema, args): (boolean, string?)`; `Schema.opId(value): boolean`.
- Produce `Actions`: tabla congelada
  `{ [name]: { args: { [string]: Check }, rate: { number }, mutating: boolean } }`, donde `rate` es
  `{ capacidad, segundos }`. En esta tarea: `Ping = { args = {}, rate = { 5, 5 }, mutating = false }`.
- Produce `RateLimiter.new(capacity: number, windowSeconds: number, now: () -> number)` con
  `allow(self, key: any): boolean` y `forget(self, key: any)`.
- Produce `OpLog.new(limit: number)` con `find(self, opId: string): Result?` y
  `remember(self, opId: string, result: Result)`.
- Produce `NetRouter.handle(name: string, handler: (session: Session, args: any) -> Result)` y
  `NetRouter.dispatch(session: Session?, name: any, args: any, opId: any): Result`. Códigos de
  rechazo: `bad_request`, `rate_limited`, `not_ready` y `server_error`.
- Produce `NetClient.request(name: string, args: { [string]: any }?): Result`, que genera el
  `opId`.
- `Infra/Net` crea un `RemoteFunction` `Action` y los `RemoteEvent` `State` y `Notice`.

- [ ] **Paso 1: pruebas que fallan.**
  - `Schema.spec`: `it("rejects NaN, infinity and out-of-range numbers")`;
    `it("rejects ids longer than 64 characters or with characters outside %w_-:")`;
    `it("rejects a payload with a key the schema does not declare")`;
    `it("names the bad field")`.
  - `RateLimiter.spec`, con `FakeClock`: `it("allows a burst up to capacity and then refuses")`;
    `it("refills over the window")`.
  - `OpLog.spec`: `it("returns the remembered result for a known opId")`;
    `it("forgets the oldest entry past its limit")`, con límite 64.
  - `NetRouter.spec`: `it("rejects an unknown action with bad_request")`;
    `it("rejects before the session is ready with not_ready")`;
    `it("applies the per-action rate limit")`;
    `it("runs a mutating action once when the same opId arrives twice")`;
    `it("returns server_error and logs when the handler throws")`;
    `it("checks shape before rate limit, and rate limit before the handler")`.
- [ ] **Paso 2: correr** las cuatro. Se espera FAIL.
- [ ] **Paso 3: implementar** en el orden de las interfaces. `NetRouter` valida en el orden de la
  guía («Red y autoridad», regla 3) y deja propiedad, distancia y espera al manejador.
- [ ] **Paso 4: correr** `lune run tools/check`. Se espera PASS.
- [ ] **Paso 5:** buscar `Instance.new("Remote` en `src/`. Se espera: solo en `Infra/Net`.
- [ ] **Paso 6: commit** `feat(001): capa de red con validación y límite (R001-T011)`.

### R001-T012 · Estado del jugador hacia el cliente: PlayerStateSync

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T011 · **Recorte:** no
- **Conducta:** Réplica propia del estado de cada jugador, tras una interfaz que permite cambiarla
  por una librería más adelante.
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Crear: `src/shared/Infra/PlayerStateSync.luau`, `src/shared/Infra/StateKeys.luau`,
  `src/client/State/ClientState.luau`, `src/client/State/useClientState.luau`,
  `tests/shared/Infra/PlayerStateSync.spec.luau`, `tests/client/State/ClientState.spec.luau`

**Interfaces:**
- Produce `StateKeys`: lista congelada de claves válidas. En esta tarea: `"cargo"` y `"pen"`.
- Produce `PlayerStateSync.set(session: Session, key: string, value: any)`,
  `PlayerStateSync.snapshot(session: Session)` y `PlayerStateSync.flush(now: number)`.
- Produce `ClientState.get(key: string): any`, `ClientState.changed(key: string): Signal` y
  `useClientState(key: string): any` para componentes.

- [ ] **Paso 1: pruebas que fallan.**
  - `it("sends only the keys that changed since the last flush")`;
  - `it("sends at most one message per 0.1 s per player")`, con `FakeClock`;
  - `it("sends a full snapshot when the session becomes ready")`;
  - `it("never sends one player's state to another")`;
  - `it("throws on a key that is not in StateKeys")`;
  - `ClientState.spec`: `it("fires changed only for the keys in the message")`.
- [ ] **Paso 2: correr.** Se espera FAIL.
- [ ] **Paso 3: implementar.** El envío sale por el `RemoteEvent` `State` de `Infra/Net`; el
  transporte entra como dependencia para poder probar sin motor.
- [ ] **Paso 4: correr** `lune run tools/check`. Se espera PASS.
- [ ] **Paso 5: commit** `feat(001): estado del jugador hacia el cliente (R001-T012)`.

### R001-T013 · Prueba de Server Authority con carga en brazos y carro de prueba

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T006, R001-T003 · **Recorte:** no
- **Conducta:** Decide cómo se mueve el personaje durante todo el proyecto. Es código desechable
  en spikes/; lo que queda es la decisión.
- **Verificación:** Vídeo o capturas del teléfono enviados al equipo; decisión firmada por los
  tres en la nota del ensayo

**Archivos:**
- Crear: `spikes/authority/spike.project.json`, `spikes/authority/Server.server.luau`,
  `spikes/authority/Client.client.luau`, `specs/001-lanzamiento/trials/D40-server-authority.md`

`spikes/` queda fuera de `tools/arch`, de la puerta y del lugar del juego. Es código desechable.

- [ ] **Paso 1:** lugar de prueba con `Workspace.AuthorityMode = Server` y los ajustes que ese modo
  exige. Una pista recta de 200 studs con tres giros, dos rampas y una fila de baches.
- [ ] **Paso 2, caso A:** el personaje lleva una caja soldada a los brazos. Recorrer la pista
  andando y con la velocidad multiplicada por 1,4.
- [ ] **Paso 3, caso B:** el personaje tira de un carro de un solo ensamble, con las piezas
  decorativas sin masa y un único enganche. Recorrer la pista igual.
- [ ] **Paso 4:** publicar el lugar de prueba en el universo de pruebas con
  `lune run tools/publish`, apuntando a `spike.project.json`, y repetir los dos casos en el
  teléfono de referencia con datos móviles.
- [ ] **Paso 5:** con un cliente modificado, intentar mover al personaje al triple de su velocidad.
  Anotar qué ve el servidor.
- [ ] **Paso 6:** repetir A y B con el modo de reserva: el cliente mueve y el servidor muestrea la
  posición cuatro veces por segundo.
- [ ] **Paso 7: decidir.** Server Authority pasa si en el teléfono no hay saltos visibles en A ni
  en B y el intento del paso 5 no mueve al personaje en el servidor. Escribir
  `trials/D40-server-authority.md` con vídeo o capturas, la decisión y los ajustes de proyecto que
  exige. Los tres desarrolladores la confirman.
- [ ] **Paso 8: commit** `docs(001): prueba de Server Authority (R001-T013)`.

### R001-T014 · Movimiento y entrada según el modo elegido

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T013, R001-T010 · **Recorte:** no
- **Conducta:** El servicio que sabe dónde está cada jugador y a qué velocidad puede ir, y el
  controlador de entrada del cliente, construidos sobre el modo que decidió la prueba.
- **Verificación:** `lune run tools/check` completo; Play en Studio y en el teléfono con el lugar
  publicado

**Archivos:**
- Crear: `src/shared/Config/Movement.luau`, `tests/server/Services/Movement.spec.luau`,
  `tests/client/Controllers/Input.spec.luau`
- Modificar: `src/server/Services/Movement.luau`, `src/client/Controllers/Input.luau`,
  `default.project.json`

**Interfaces:**
- Produce `Config.Movement = { BaseWalkSpeed = 16, MinFactor = 0.35, MaxFactor = 3 }`.
- Produce `Movement.positionOf(session: Session): Vector3?` y
  `Movement.setWalkFactor(session: Session, factor: number)`.
- Produce en `Input`: señales `ActionBegan` y `ActionEnded`, cada una con
  `"Capture" | "Sprint" | "Calm"`.

- [ ] **Paso 1: pruebas que fallan.**
  - `it("setWalkFactor multiplies BaseWalkSpeed")`: factor 2 da 32;
  - `it("throws on a factor below 0.35 or above 3")`;
  - `it("positionOf is nil for a player without a character")`;
  - `Input.spec`: `it("fires ActionBegan and ActionEnded once per press, from touch, keyboard and gamepad")`.
- [ ] **Paso 2: correr.** Se espera FAIL.
- [ ] **Paso 3: implementar** sobre el modo de D40. Con Server Authority, la entrada va por el
  sistema de acciones de entrada y la velocidad se aplica dentro de la simulación; con el modo de
  reserva, la velocidad se fija en el `Humanoid` desde el servidor.
- [ ] **Paso 4:** fijar en `default.project.json` los ajustes de proyecto que anotó D40.
- [ ] **Paso 5: correr** `lune run tools/check`, Play en Studio y en el teléfono. Se espera PASS y
  el personaje moviéndose al doble con factor 2.
- [ ] **Paso 6: commit** `feat(001): movimiento y entrada (R001-T014)`.

### R001-T015 · Mundo gris: fila de corrales, plaza y franja de Meadow

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T014 · **Recorte:** no
- **Conducta:** El mapa mínimo, generado desde configuración: ocho parcelas en fila con corral,
  zona de entrega, hueco de caminadora y cartel; la plaza; y una franja de Meadow.
- **Verificación:** `lune run tools/check` completo; Play en Studio con dos clientes: cada uno
  aparece en su parcela

**Archivos:**
- Crear: `src/shared/Config/World.luau`, `src/shared/Rules/WorldLayout.luau`,
  `tests/shared/Rules/WorldLayout.spec.luau`, `tests/server/Services/World.spec.luau`
- Modificar: `src/server/Services/World.luau`

**Interfaces:**
- Produce `Config.World`: `PlotCount = 8`, `PlotWidth`, `PlotDepth`, `PlotGap`, `PlazaDepth`,
  `MeadowLength`, `StripWidth`.
- Produce `WorldLayout.plot(index: number): Plot`, con
  `Plot = { origin: Point, pen: Point, delivery: { center: Point, size: Point }, treadmill: Point, sign: Point, spawn: Point }`
  y `Point = { x: number, z: number }`; y `WorldLayout.biome(name: string): { start: number, length: number, width: number }`.
- Produce `World.plotOf(session: Session): number?` y
  `World.isInDeliveryZone(session: Session, position: Vector3): boolean`.

- [ ] **Paso 1: pruebas que fallan.**
  - `it("gives eight plots in a row that do not overlap")`;
  - `it("puts the treadmill spot in front of the pen, between the pen and the plaza")`;
  - `it("throws for plot 0 and plot 9")`;
  - `it("starts Meadow where the plaza ends")`;
  - `World.spec`: `it("assigns the first free plot and frees it when the player leaves")`;
    `it("isInDeliveryZone is true only inside the owner's own delivery zone")`.
- [ ] **Paso 2: correr.** Se espera FAIL.
- [ ] **Paso 3: implementar** `WorldLayout` solo con números, y `World`, que construye el suelo,
  las ocho parcelas y la franja de Meadow con piezas grises ancladas, repartiendo la creación en
  lotes de 3 ms por fotograma.
- [ ] **Paso 4: correr** `lune run tools/check` y Play con dos clientes. Se espera PASS y cada
  jugador en su parcela, con su nombre en el cartel.
- [ ] **Paso 5: commit** `feat(001): mundo gris con corrales, plaza y Meadow (R001-T015)`.

### R001-T016 · Reglas mínimas de bestia y de captura

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T005 · **Recorte:** no
- **Conducta:** El tipo de una bestia, su máquina de estados y la regla que decide si una captura
  es válida. Funciones puras.
- **Verificación:** `lune run tools/check` completo

**Archivos:**
- Crear: `src/shared/Types/Beast.luau`, `src/shared/Config/Beasts.luau`,
  `src/shared/Config/Trip.luau`, `src/shared/Rules/BeastFsm.luau`,
  `src/shared/Rules/CaptureRules.luau`, `tests/shared/Rules/BeastFsm.spec.luau`,
  `tests/shared/Rules/CaptureRules.spec.luau`

**Interfaces:**
- Produce `Beast.Rarity = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary"`;
  `Beast.Species = { id: string, name: string, biome: string, rarity: Rarity, weight: number, sleepDrain: number, cageDamage: number, coinsPerSecond: number }`;
  `Beast.State = "Sleeping" | "Carried" | "Loose" | "Penned" | "Gone"`;
  `Beast.Event = "Captured" | "Delivered" | "Escaped" | "Caught" | "Expired" | "Cancelled" | "Respawned"`.
- Produce `BeastFsm.next(state: State, event: Event): State?` con estas transiciones:
  `Sleeping → Captured → Carried`; `Carried → Delivered → Penned`; `Carried → Escaped → Loose`;
  `Carried → Cancelled → Gone`; `Loose → Caught → Carried`; `Loose → Expired → Gone`;
  `Gone → Respawned → Sleeping`.
- Produce `Config.Trip`: `CaptureDistance = 8`, `CaptureHoldSeconds = 2`, `LooseHoldSeconds = 1.5`,
  `NoticeDistance = 12`, `NoticeSeconds = 10`, `LooseSeconds = 10`, `RespawnSeconds = 45`,
  `LooseSleep = 50`.
- Produce `CaptureRules.canCapture(input): (boolean, string?)`, con
  `input = { distance: number, freeSlots: number, state: State, noticedUntil: number?, now: number, lostByMe: boolean }`
  y códigos `too_far`, `no_room`, `not_available`, `noticed` y `lost_it`; y
  `CaptureRules.holdSeconds(state: State): number`.

- [ ] **Paso 1: pruebas que fallan.**
  - `BeastFsm.spec`: una prueba por cada una de las siete transiciones, y
    `it("returns nil for every pair that is not in the table")`, que recorre todos los pares.
  - `CaptureRules.spec`: `it("allows a sleeping beast at 8 studs with a free slot")`;
    `it("refuses at 8.1 studs with too_far")`; `it("refuses with no free slot")`;
    `it("refuses a Carried, Penned or Gone beast with not_available")`;
    `it("refuses while now is before noticedUntil, and allows after")`;
    `it("refuses a loose beast to the player who lost it")`;
    `it("holdSeconds is 2 for Sleeping and 1.5 for Loose")`.
- [ ] **Paso 2: correr.** Se espera FAIL.
- [ ] **Paso 3: implementar.** `Config.Beasts` lleva una especie `Common` de `Meadow` con sus
  ocho campos.
- [ ] **Paso 4: correr** `lune run tools/check`. Se espera PASS, incluida la regla de
  `tools/arch` que pide una prueba por módulo de `Rules`.
- [ ] **Paso 5: commit** `feat(001): reglas de bestia y de captura (R001-T016)`.

### R001-T017 · Guardado con ProfileStore y prueba en servidor publicado

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T010, R001-T006 · **Recorte:** no
- **Conducta:** El perfil del jugador con bloqueo de sesión. Resuelve la prueba técnica de
  ProfileStore, que es bloqueante.
- **Verificación:** `lune run tools/check` completo; recorrido en el lugar publicado: entregar,
  salir, volver a entrar

**Archivos:**
- Crear: `vendor/ProfileStore.luau`, `src/shared/Types/Profile.luau`,
  `src/shared/Rules/ProfileRules.luau`, `tests/shared/Rules/ProfileRules.spec.luau`,
  `tests/server/Services/Persistence.spec.luau`, `tests/fakes/FakeProfileStore.luau`,
  `specs/001-lanzamiento/trials/D41-profilestore.md`
- Modificar: `src/server/Services/Persistence.luau`

**Interfaces:**
- Produce `Profile.Profile = { version: number, createdAt: number, beasts: { { species: string, mutation: string? } } }`.
- Produce `ProfileRules.CURRENT_VERSION = 1`, `ProfileRules.template(): Profile` y
  `ProfileRules.migrate(data: any): Profile`, que lanza error si falta una migración.
- Produce `Persistence.saveNow(session: Session): boolean` y el flujo de sesión: al añadirse una
  sesión, la carga; con el perfil listo, lo pone en `session.profile`, pasa el estado a `ready` y
  dispara `SessionReady`.
- El almacén entra por `ctx.deps.profileStore`, con la forma de `ProfileStore.New(...)`.
  `FakeProfileStore.new()` la imita y permite `failNext(n)` y `stealSession(key)`.

- [ ] **Paso 1:** copiar el módulo de ProfileStore del commit del 2025-07-31 a `vendor/`, con el
  identificador del commit en la primera línea.
- [ ] **Paso 2: pruebas que fallan.**
  - `ProfileRules.spec`: `it("template is version 1 with no beasts")`;
    `it("migrate fills missing fields and keeps existing beasts")`;
    `it("migrate throws on a version newer than CURRENT_VERSION")`.
  - `Persistence.spec`, con `FakeProfileStore`: `it("marks the session ready after a successful load")`;
    `it("kicks the player after three failed loads and writes nothing")`;
    `it("kicks the player when another server takes the session")`;
    `it("ends the session when the player leaves")`;
    `it("ends every session on server close")`.
- [ ] **Paso 3: correr.** Se espera FAIL.
- [ ] **Paso 4: implementar** con `StartSessionAsync`, `Reconcile`, `OnSessionEnd` y `EndSession`.
  El mensaje de expulsión por carga fallida es
  `"We couldn't load your data. Your progress is safe. Please rejoin."`.
- [ ] **Paso 5: correr** `lune run tools/check`. Se espera PASS.
- [ ] **Paso 6, prueba técnica:** publicar en el universo de pruebas. Con un atajo solo de Studio
  o del lugar de pruebas que añade una bestia al perfil: añadirla, salir, volver a entrar y
  comprobar que sigue. Repetir entrando con la misma cuenta desde dos dispositivos: el primero es
  expulsado. Es bloqueante: si no pasa, se resuelve antes de seguir con `R001-T019`.
- [ ] **Paso 7:** anotar el recorrido en `trials/D41-profilestore.md`.
- [ ] **Paso 8: commit** `feat(001): guardado con ProfileStore (R001-T017)`.

### R001-T018 · Piezas base de la interfaz, con acabado

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T010, R001-T008 · **Recorte:** no
- **Conducta:** El tema y las piezas con las que se montan todas las pantallas: un porte de Stud
  UI Clean a nuestro estándar, sin librería de interfaz (D44). Nacen con textura, estados y
  animación, para que ninguna pantalla posterior sea plana.
- **Verificación:** `lune run tools/check` completo; capturas de la galería

**Archivos:**
- Crear: `src/client/UI/Theme.luau`, `src/client/UI/Assets.luau`, `src/client/UI/Motion.luau`;
  `Button`, `Window`, `Label`, `ProgressBar`, `ItemSlot`, `Icon` y `Toast` en
  `src/client/UI/Primitives/`; `src/client/UI/Gallery.luau`; pruebas en `tests/client/UI/`
- Modificar: `src/client/UI/App.luau`
- Leer antes: `docs/kit-auditoria/05-interfaz.md` y, en la copia auditada del kit
  (`kit-folk/_audit/stud-ui-clean/`), `src/StudUI.luau`, `src/StudMotion.luau`,
  `references/design-tokens.md` y `references/components.md`

**Interfaces:**
- Produce `Theme`: tabla congelada con `Colors`, `ButtonThemes`, `Rarities`, `Fonts`, `Sizes` y
  `Motion`.
- Produce `Assets`: tabla congelada de identificadores propios, `Textures` e `Icons`.
- Produce las piezas. Cada una es `Pieza.new(parent: Instance, props) -> Handle`, y todo asa tiene
  `instance` y `destroy()`:
  `Button.new(parent, { text: string, theme: string, style: "Stud" | "Glossy" | "Chunky", icon: string?, onActivated: () -> () })`
  con `setText`, `setDisabled` y `setTheme`;
  `Window.new(parent, { title: string, header: string, icon: string?, onClose: (() -> ())? })`
  con `body`, `open()` y `close()`;
  `Label.new(parent, { text: string, size: "small" | "body" | "title" })` con `setText`;
  `ProgressBar.new(parent, { tone: "calm" | "warn" | "danger" })` con `setValue(0..1)` y `setText`;
  `ItemSlot.new(parent, { icon: string, rarity: string? })` con `setQuantity` y `setSelected`;
  `Icon.new(parent, { name: string, size: number })`;
  `Toast.show(text: string, tone: "info" | "good" | "bad")`.
- Produce `Motion`: `bindButton(handle)`, `openWindow(handle)`, `closeWindow(handle)`,
  `spin(instance)`, `pulse(instance)` y `start()`, con un único bucle.
- Produce `App.screens`: lista de
  `{ name: string, layer: "hud" | "panel", build: (parent: Instance, ctx) -> Handle }`, que es el
  único sitio donde se registran pantallas.

- [ ] **Paso 1: texturas propias.** Crear las texturas de bloques, destello, cabecera y los ocho
  paneles de rareza con las herramientas del equipo, subirlas bajo el grupo y anotar sus
  identificadores en `Assets.luau`. El kit trae solo identificadores de la cuenta de su autor.
- [ ] **Paso 2: pruebas que fallan.**
  - `it("Button calls onActivated once per activation and not while disabled")`;
  - `it("Button shows its pressed state while held and returns to rest")`;
  - `it("ProgressBar.setValue moves the fill without creating instances")`;
  - `it("Window calls onClose from its close button")`;
  - `it("every interactive primitive is selectable with a gamepad")`;
  - `it("every interactive primitive has a touch area of at least 44 px")`;
  - `it("destroy leaves no connection and no instance behind")`;
  - `it("Motion drives every spinning and pulsing instance from one connection")`.
- [ ] **Paso 3: correr.** Se espera FAIL.
- [ ] **Paso 4: portar** `Theme` desde los tokens del kit y las siete piezas desde sus
  constructores, cada una en `--!strict`, en 200 líneas o menos y con nombres de instancia en
  inglés. Conservar las capas que dan el aspecto: contorno, borde inferior, cara con degradado,
  brillos, textura de bloques y texto con contorno teñido y copia desplazada.
- [ ] **Paso 5: portar** `Motion` con los tiempos de `Theme.Motion`, un solo bucle y foco de mando
  (`Selectable`, imagen de selección y orden de navegación).
- [ ] **Paso 6:** `App.luau` monta `App.screens` por capas, y `Gallery.luau` muestra todas las
  piezas en todos sus estados, solo en Studio.
- [ ] **Paso 7: correr** `lune run tools/check`. Se espera PASS. Comprobar con
  `grep -rn "rbxassetid" src/` que todo identificador sale de `Assets.luau`.
- [ ] **Paso 8:** comparar la galería con las capturas de referencia del kit; capturarla en
  teléfono vertical y horizontal y enviar los PNG al usuario como archivo.
- [ ] **Paso 9: commit** `feat(001): piezas base de la interfaz, portadas de Stud UI Clean (R001-T018)`.

### R001-T019 · Capturar, cargar en brazos y entregar en el corral

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T012, R001-T015, R001-T016, R001-T017 · **Recorte:** no
- **Conducta:** El primer jugable en el servidor: una bestia dormida en Meadow se captura
  manteniendo pulsado, viaja en brazos y pasa al corral al entrar en la zona de entrega.
- **Verificación:** `lune run tools/check` completo; Play en Studio con dos clientes

**Archivos:**
- Modificar: `src/server/Services/Beasts.luau`, `src/server/Services/Trip.luau`,
  `src/shared/Infra/Net/Actions.luau`
- Crear: `tests/server/Services/Beasts.spec.luau`, `tests/server/Services/Trip.spec.luau`

**Interfaces:**
- Consume `CaptureRules`, `BeastFsm`, `Config.Trip`, `Movement.positionOf`,
  `World.isInDeliveryZone`, `PlayerStateSync.set` y `Persistence.saveNow`.
- Produce en `Actions`: `CaptureStart = { args = { beastId = Schema.id() }, rate = { 4, 2 }, mutating = true }`,
  `CaptureFinish` con los mismos argumentos y `CaptureCancel = { args = {}, rate = { 4, 2 }, mutating = false }`.
- Produce `Beasts.spawn(speciesId: string, position: Vector3): string`, que devuelve el id;
  `Beasts.get(beastId: string): BeastRecord?`, con
  `BeastRecord = { id: string, species: string, mutation: string?, state: Beast.State, position: Vector3 }`;
  `Beasts.apply(beastId: string, event: Beast.Event): boolean`.
- Produce `Trip.cargoOf(session: Session): { string }` y las señales
  `BeastLoaded(session, beastId)` y `BeastDelivered(session, beastId)`.
- Cada bestia del mundo es un modelo con la etiqueta `Beast` y los atributos `BeastId`, `Species`
  y `State`.

- [ ] **Paso 1: pruebas que fallan.**
  - `Beasts.spec`: `it("spawn creates a Sleeping beast and get returns it")`;
    `it("apply refuses a transition BeastFsm does not allow and changes nothing")`.
  - `Trip.spec`, con `FakeClock` y posiciones falsas:
    - `it("CaptureFinish loads the beast after 2 s of a valid CaptureStart")`;
    - `it("CaptureFinish before 2 s is refused and the beast stays Sleeping")`;
    - `it("moving beyond 8 studs cancels the capture in progress")`;
    - `it("a second capture with a beast in arms is refused with no_room")`;
    - `it("CaptureStart from 9 studs is refused with too_far, using the server position")`;
    - `it("entering the own delivery zone with a beast moves it to the profile and fires BeastDelivered")`;
    - `it("entering another player's delivery zone delivers nothing")`;
    - `it("a delivered beast is Penned and is no longer in the cargo")`.
- [ ] **Paso 2: correr.** Se espera FAIL.
- [ ] **Paso 3: implementar.** `Trip` comprueba la zona de entrega en un único ciclo de cinco
  veces por segundo sobre los jugadores con carga. Al entregar, añade la bestia a
  `session.profile.beasts`, publica `cargo` y `pen`, y pide `Persistence.saveNow`.
- [ ] **Paso 4:** al arrancar, `Beasts` crea seis bestias de la especie del sprint en puntos fijos
  de Meadow.
- [ ] **Paso 5: correr** `lune run tools/check` y Play con dos clientes. Se espera PASS, y que cada
  cliente capture y entregue sin afectar al otro.
- [ ] **Paso 6: commit** `feat(001): capturar, cargar en brazos y entregar (R001-T019)`.

### R001-T020 · Cliente: bestia dormida, bestia en brazos y botón Capture

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T019, R001-T018 · **Recorte:** no
- **Conducta:** Lo que el jugador ve y toca en el primer jugable.
- **Verificación:** `lune run tools/check` completo; recorrido en el teléfono: capturar, llevar y
  entregar

**Archivos:**
- Modificar: `src/client/Controllers/BeastView.luau`, `src/client/Controllers/Carry.luau`,
  `src/client/UI/App.luau`
- Crear: `src/client/UI/Hud/CaptureButton.luau`, `tests/client/Controllers/BeastView.spec.luau`

**Interfaces:**
- Consume la etiqueta `Beast` y sus atributos, `ClientState` (`cargo`, `pen`), `Input` y
  `NetClient.request`.
- Produce `BeastView.nearestCapturable(): string?`, el id de la bestia capturable más cercana a
  8 studs o menos.

- [ ] **Paso 1: pruebas que fallan.**
  - `it("nearestCapturable returns the closest Sleeping beast within 8 studs")`;
  - `it("nearestCapturable ignores Carried and Penned beasts")`;
  - `it("survives a tagged model whose children have not streamed in yet")`.
- [ ] **Paso 2: correr.** Se espera FAIL.
- [ ] **Paso 3: implementar** `BeastView`: un modelo de bloques por bestia, con el «Zzz» solo para
  las que están a menos de 60 studs de la cámara.
- [ ] **Paso 4: implementar** `Carry`: la bestia cargada se ve en los brazos de su portador, para
  todos los clientes, a partir del atributo `State` y de quién la lleva.
- [ ] **Paso 5: implementar** `CaptureButton` con `Button` y su `progress`: al pulsar envía
  `CaptureStart`, a los 2 s `CaptureFinish`, y al soltar antes `CaptureCancel`. Registrarlo en
  `App.screens`.
- [ ] **Paso 6: correr** `lune run tools/check` y el recorrido en el teléfono: capturar, llevar y
  entregar. Se espera PASS y la bestia dentro del corral.
- [ ] **Paso 7: commit** `feat(001): cliente del primer jugable (R001-T020)`.

### R001-T021 · Cierre del sprint 1

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T020, R001-T007, R001-T009, R001-T011 · **Recorte:** no
- **Conducta:** Aplica la definición de terminado de sprint de la guía y consolida las seis
  decisiones de las pruebas técnicas.
- **Verificación:** Entrada del sprint 1 en acceptance-evidence.md con la salida real de `lune run
  tools/check` completo y el recorrido de los cuatro niveles

**Archivos:**
- Crear: `specs/001-lanzamiento/acceptance-evidence.md`, `docs/rendimiento.md`
- Modificar: `specs/001-lanzamiento/decisions.md`, `docs/guia-de-ingenieria.md`

- [ ] **Paso 1:** correr `lune run tools/check` en la rama principal y pegar la salida en
  `acceptance-evidence.md`.
- [ ] **Paso 2: protocolo de cuatro niveles**, anotando qué se probó y qué pasó:
  solo en Studio (10 min); tres clientes en Studio (10 min), con uno que sale llevando una bestia;
  teléfono de referencia (10 min); lugar de pruebas publicado (15 min), con guardar, salir y
  volver.
- [ ] **Paso 3:** medir en el teléfono, con el lugar publicado: fotogramas por segundo andando y
  cargando, memoria de Luau a los 2 y a los 10 min, y número de instancias. Abrir
  `docs/rendimiento.md` con la primera fila de la tabla.
- [ ] **Paso 4:** pasar a `decisions.md` las seis decisiones de `trials/` como D36 a D41, con el
  formato de la casa, y poner al día la tabla de elecciones de la guía: cada «por probar» pasa a
  «verificado» o a su reserva.
- [ ] **Paso 5:** enviar al usuario, como archivo, las capturas PNG del sprint: galería de piezas,
  HUD con el botón Capture y el corral con una bestia.
- [ ] **Paso 6:** clasificar los defectos abiertos como bloqueantes o aplazados y anotar los
  aplazados como tareas para el plan del sprint 2.
- [ ] **Paso 7: commit** `docs(001): cierre del sprint 1 (R001-T021)`.

---

## Sprint 2 · El viaje a pie

Hito `001·S2`, del 2026-12-15 a 2026-12-17. Al terminar:

- Viaje completo en Meadow: barra, peso, baches, Sprint, Calm y bestias sueltas.
- Control del viaje hecho por los tres en un teléfono.

| Línea | Tareas, en orden |
|---|---|
| A | R001-T022, R001-T023, R001-T024, R001-T027, R001-T028 |
| B | R001-T100, R001-T025, R001-T026, R001-T029, R001-T030 |
| C | R001-T099, R001-T031, R001-T032, R001-T033 |

Los pasos de estas tareas están en [plan-s2.md](plan-s2.md), escrito en R001-T022. Ese archivo
manda sobre las fichas de abajo en archivos, dependencias y criterios: añade R001-T099 y
R001-T100 con aplazados del sprint 1 y anota en «Conflictos» cada cambio frente a estas fichas.

### R001-T022 · Plan detallado del sprint 2

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T021 · **Recorte:** no
- **Conducta:** Escribe, con superpowers:writing-plans, los pasos de cada tarea del sprint 2:
  pruebas con sus valores, firmas exactas y comandos. Parte de lo que dejó el sprint anterior y de
  las decisiones tomadas.
- **Archivos:** `specs/001-lanzamiento/plan-s2.md`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - plan-s2.md tiene, por cada tarea del sprint, sus archivos, sus interfaces y sus pasos con
    casillas
  - Cada valor numérico viene de la spec o queda anotado como valor de partida en Config
  - Los tres desarrolladores lo leyeron y el alcance del sprint queda fijado
  - Números de partida del viaje fijados: ritmo de la barra, peso y Speed de prueba de las cuatro
    especies de Meadow
- **Verificación:** Autorrevisión de writing-plans hecha: cobertura de la spec, pasos sin
  ambigüedad y nombres coherentes con los sprints anteriores

### R001-T023 · Contratos del sprint 2: acciones, claves de estado, tipos y módulos

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T022 · **Recorte:** no
- **Conducta:** Declara primero todo lo que comparten las tareas del sprint, para que después cada
  una toque solo sus archivos: acciones de red con su esquema, claves de estado, tipos, y el
  registro de los módulos y pantallas nuevos como esqueletos.
- **Archivos:** `src/shared/Infra/Net/Actions.luau`, `src/shared/Infra/StateKeys.luau`,
  `src/shared/Types/`, `src/server/Main.server.luau`, `src/client/Main.client.luau`,
  `src/client/UI/App.luau`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Acciones CalmStart (con jugador destino opcional), CalmCancel y SprintSet declaradas con esquema
    y límite de frecuencia
  - Claves de estado trip (carga con valor, instante y ritmo de cada barra) y calmCharges
  - Tipos Trip.Cargo y Trip.SleepState; señal Hazards.Bumped declarada en su esqueleto
  - Cada módulo y cada pantalla nuevos existen como esqueleto registrado y el juego arranca sin
    errores
  - ServerContext y ClientContext incluyen los módulos nuevos, tipados
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores en la consola

### R001-T024 · SleepRules: barra en función del tiempo, tropiezos y estados

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T023 · **Recorte:** no
- **Conducta:** La regla central del viaje como funciones puras: valor de la barra en un instante,
  efecto de un tropiezo y de Calm, y estado de la bestia.
- **Archivos:** `src/shared/Rules/SleepRules.luau`, `src/shared/Config/Trip.luau`,
  `tests/shared/Rules/SleepRules.spec.luau`
- **Escenarios:** E02, E03, E04
- **Terminado cuando:**
  - meterAt(state, now) = valor − ritmo × (now − instante), nunca menor que 0
  - bump(state, now, loss) y calm(state, now) devuelven un estado nuevo con el instante al día; Calm
    suma 35 con tope en 100
  - stateOf(meter): dormida por encima de 30, inquieta de 30 a más de 0, despierta en 0
  - pause y resume congelan y reanudan la barra, para la zona de entrega
  - El ritmo admite un factor de reducción, que usará Soft Grip
  - Mismas entradas, misma salida: ninguna lectura de reloj ni de azar dentro del módulo
- **Verificación:** `lune run tools/check` completo

### R001-T025 · MovementRules: Speed, peso, Sprint e indicador de tres estados

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T023 · **Recorte:** no
- **Conducta:** Convierte Speed y peso en velocidad real y decide qué indicador muestra cada
  bestia. En este sprint el Speed sale de un valor fijo de configuración.
- **Archivos:** `src/shared/Rules/MovementRules.luau`, `src/shared/Config/Movement.luau`,
  `tests/shared/Rules/MovementRules.spec.luau`
- **Escenarios:** E13
- **Terminado cuando:**
  - walkSpeed(speed) crece con Speed y nunca pasa del triple de la velocidad normal
  - loadFactor(speed, weight) nunca baja de 0,35; una Common de Meadow frena a un jugador con Speed
    0 un 10 % como mucho
  - Sprint multiplica por 1,4 y una bestia inquieta resta un 15 %
  - indicator(speed, weight, drain, distance) devuelve reach, tight o heavy según el Sleep estimado
    al llegar
  - Config.Movement.FixedSpeed fija el Speed de todos los jugadores durante el sprint 2
- **Verificación:** `lune run tools/check` completo

### R001-T026 · Las cuatro especies de Meadow, su registro y la validación de Config

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T025 · **Recorte:** no
- **Conducta:** El contenido del primer bioma como datos, con un validador que impide arrancar con
  datos rotos.
- **Archivos:** `src/shared/Config/Beasts.luau`, `src/shared/Config/Validate.luau`,
  `src/shared/Rules/BeastRegistry.luau`, `tests/shared/Config/Validate.spec.luau`,
  `tests/shared/Rules/BeastRegistry.spec.luau`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Cuatro especies de Meadow: Common, Uncommon, Rare y Epic, con nombre original, peso, ritmo de
    barra, daño a la jaula y monedas por segundo
  - A más rareza: más monedas, más peso, barra más rápida y más daño
  - Config.Validate falla el arranque del servidor con un mensaje que nombra el campo que falta o es
    inválido
  - BeastRegistry.get(id) devuelve la especie o lanza error con un id desconocido
- **Verificación:** `lune run tools/check` completo

### R001-T027 · Servicio del viaje: barra, Calm, Sprint, tropiezos y escape

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T024, R001-T026 · **Recorte:** no
- **Conducta:** El servidor lleva el estado del viaje con su propio reloj y aplica las reglas.
  Hasta el sprint 6, todo escape suelta la carga al instante.
- **Archivos:** `src/server/Services/Trip.luau`, `src/shared/Rules/HazardRules.luau`,
  `tests/server/Services/Trip.spec.luau`, `tests/shared/Rules/HazardRules.spec.luau`
- **Escenarios:** E02, E03, E04, E07
- **Terminado cuando:**
  - Un viaje empieza al cargar una bestia con la carga vacía y termina cuando la carga queda vacía
  - HazardRules.loss(kind, sprinting, reduction): bache 8, roca 12, embestida 20, salto 5; el doble
    con Sprint
  - Calm exige 2 s quieto: moverse lo cancela sin gastar carga; al terminar suma 35 a la barra más
    baja y gasta una carga
  - Dos cargas de Calm al empezar, que se rellenan al entrar en la zona de entrega propia
  - Dentro de la zona de entrega propia las barras se detienen
  - Con la barra en 0 en brazos, la bestia queda suelta en ese punto
  - Al desconectarse el jugador, su carga queda suelta en ese punto y las bestias de su corral
    siguen en su perfil
  - Trip.cancel(session) hace desaparecer la carga sin soltarla
  - El cliente recibe valor, instante y ritmo de cada barra solo cuando cambian
  - CalmStart con otro jugador como destino, a 8 studs o menos, gasta una carga propia y suma 35 a
    la barra más baja de la carga de ese jugador; ninguna acción baja la barra de otro
- **Verificación:** `lune run tools/check` completo; Play con dos clientes

### R001-T028 · Bestias sueltas, exclusión de quien la perdió y aviso por Sprint

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T027 · **Recorte:** no
- **Conducta:** La única interacción entre jugadores sobre una bestia: atrapar la que se le escapó
  a otro.
- **Archivos:** `src/server/Services/Beasts.luau`, `src/shared/Rules/CaptureRules.luau`,
  `tests/server/Services/Beasts.spec.luau`, `tests/shared/Rules/CaptureRules.spec.luau`
- **Escenarios:** E05, E06
- **Terminado cuando:**
  - Una bestia suelta dura 10 s y desaparece; si estaba despierta corre por la zona, si no se queda
    donde cayó
  - La captura quien esté a 8 studs o menos con los brazos libres, manteniendo pulsado 1,5 s; queda
    cargada con Sleep a 50
  - Quien la perdió recibe un rechazo si intenta capturarla
  - Si dos jugadores terminan la captura a la vez, uno la recibe y el otro recibe un rechazo; la
    bestia existe una sola vez
  - Llegar con Sprint a menos de 12 studs de una bestia dormida impide a ese jugador capturarla
    durante 10 s y no cambia nada para los demás
  - Una captura en curso no la interrumpe otro jugador
  - Una bestia capturada reaparece en su bioma 45 s después, en otro punto
  - Terminar una captura en el mismo instante en que la bestia suelta expira la deja en un solo
    estado: cargada o desaparecida
- **Verificación:** `lune run tools/check` completo; Play con tres clientes para E05 y E06

### R001-T029 · Meadow: puntos de aparición, baches y detección en el servidor

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T026 · **Recorte:** no
- **Conducta:** Puebla Meadow desde una semilla y detecta los tropiezos con la posición que ve el
  servidor.
- **Archivos:** `src/shared/Rules/SpawnRules.luau`, `src/shared/Config/Biomes.luau`,
  `src/server/Services/World.luau`, `src/server/Services/Hazards.luau`,
  `tests/shared/Rules/SpawnRules.spec.luau`, `tests/server/Services/Hazards.spec.luau`
- **Escenarios:** E03
- **Terminado cuando:**
  - SpawnRules.points(seed, biome) devuelve los mismos puntos con la misma semilla; las especies más
    raras quedan más lejos de la entrada
  - SpawnRules.potholes(seed, biome) coloca los baches del camino de vuelta
  - Hazards emite Bumped(session, kind) una vez por cruce de bache, usando zonas y no colisiones
    físicas
  - Un salto con carga emite Bumped con kind jump
  - Los jugadores no chocan entre sí
  - La colocación se reparte en lotes de 3 ms por fotograma como máximo
- **Verificación:** `lune run tools/check` completo; Play en el teléfono

### R001-T030 · Velocidad real en el servidor y rechazo del movimiento imposible

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T029 · **Recorte:** no
- **Conducta:** Aplica a cada jugador la velocidad que dictan las reglas y, según el modo elegido
  en D40, corrige o impide el movimiento que no es posible.
- **Archivos:** `src/server/Services/Movement.luau`, `tests/server/Services/Movement.spec.luau`
- **Escenarios:** E09
- **Terminado cuando:**
  - La velocidad del personaje sale de MovementRules con el Speed, el peso de la carga, Sprint y el
    estado inquieto
  - SprintSet cambia el estado de Sprint en el servidor
  - Un desplazamiento imposible se corrige y suma un aviso; tres avisos en 10 s llaman a Trip.cancel
    y quedan registrados
  - Los primeros instantes tras reaparecer no cuentan como aviso
- **Verificación:** `lune run tools/check` completo; prueba con un cliente que fuerza su posición

### R001-T031 · HUD del viaje: barra Sleep, Calm, Sprint e indicador de peso

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T023 · **Recorte:** no
- **Conducta:** Lo que el jugador mira durante el viaje. La barra se calcula en el cliente con la
  misma regla que el servidor.
- **Archivos:** `src/client/UI/Hud/SleepBar.luau`, `src/client/UI/Hud/CalmButton.luau`,
  `src/client/UI/Hud/SprintButton.luau`, `src/client/UI/World/WeightIndicator.luau`,
  `tests/client/UI/Hud/`
- **Escenarios:** E04, E13
- **Terminado cuando:**
  - La barra Sleep baja de forma continua usando SleepRules.meterAt y cambia de aspecto al pasar a
    inquieta
  - El botón Calm muestra las cargas y el progreso de los 2 s; sin cargas aparece apagado
  - El botón Sprint se mantiene pulsado y muestra que está activo
  - Cada bestia dormida muestra el indicador de tres estados con icono y color, no solo color
  - Montado con las piezas base, con sus estados y animaciones
  - Sin carga propia y con otro jugador con carga a 8 studs o menos, el botón Calm ofrece ayudarle
- **Verificación:** `lune run tools/check` completo; capturas en teléfono vertical y horizontal

### R001-T032 · Cliente del viaje: bestia inquieta, tropiezo, escape, bestia suelta y aspecto de las especies

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T031 · **Recorte:** no
- **Conducta:** La parte cómica y legible del viaje: que se vea y se oiga lo que pasa.
- **Archivos:** `src/client/Controllers/Carry.luau`, `src/client/Controllers/BeastView.luau`,
  `src/client/Controllers/Effects.luau`, `src/client/Controllers/Audio.luau`,
  `src/shared/Config/BeastLook.luau`
- **Escenarios:** E05
- **Terminado cuando:**
  - Las cuatro especies de Meadow tienen un aspecto propio de bloques con neón, generado desde
    Config.BeastLook
  - Una bestia inquieta se retuerce en los brazos; un tropiezo sacude la cámara y suena
  - El escape tiene su animación de rabieta y la bestia suelta se ve correr o quedarse donde cayó
  - Una bestia suelta que otro puede atrapar se distingue a distancia
  - Quien pierde la carrera por una bestia ve un aviso
  - Los efectos repetidos se reciclan en vez de crearse cada vez
- **Verificación:** `lune run tools/check` completo; recorrido en el teléfono

### R001-T033 · Cierre del sprint 2

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T028, R001-T030, R001-T032 · **Recorte:** no
- **Conducta:** Aplica la definición de terminado de sprint de la guía.
- **Archivos:** `specs/001-lanzamiento/acceptance-evidence.md`, `docs/rendimiento.md`
- **Escenarios:** E02, E03, E04, E05, E06, E07
- **Terminado cuando:**
  - Todas las tareas del sprint terminadas y la suite en verde en la rama principal
  - Protocolo de cuatro niveles hecho y anotado: solo en Studio, varios clientes en Studio, teléfono
    de referencia y lugar de pruebas publicado
  - Versión del sprint publicada en el universo de pruebas; migración ensayada si cambió el perfil
  - Medición de rendimiento en el teléfono de referencia anotada en docs/rendimiento.md y comparada
    con la del sprint anterior
  - Capturas PNG de las pantallas nuevas enviadas al usuario como archivo; sus correcciones entran
    como tareas del sprint siguiente
  - Defectos abiertos clasificados como bloqueantes o aplazados
  - Control del viaje: los tres juegan cinco viajes cada uno en un teléfono; pasa si los tres
    quieren otro viaje y cada uno vivió un «casi la pierdo»
  - Si no pasa: un día como máximo de ajuste de números y reglas, y sale alcance según D28; si sigue
    sin pasar, el equipo decide antes de abrir el sprint 3
- **Verificación:** Entrada del sprint 2 en acceptance-evidence.md con la salida real de `lune run
  tools/check` completo y el recorrido de los cuatro niveles

---

## Sprint 3 · Corral y monedas

Hito `001·S3`, del 2026-12-18 a 2026-12-20. Al terminar:

- Cobrar monedas, comprar mejoras y conservar el progreso entre sesiones.
- Primera mejora antes de 3 min en la simulación.

| Línea | Tareas, en orden |
|---|---|
| A | R001-T034, R001-T035, R001-T036, R001-T037, R001-T038 |
| B | R001-T102, R001-T039, R001-T040, R001-T041 |
| C | R001-T101, R001-T042, R001-T103, R001-T043, R001-T044 |

Los pasos de estas tareas están en [plan-s3.md](plan-s3.md), escrito en R001-T034. Ese archivo
manda sobre las fichas de abajo en archivos, dependencias y criterios: añade R001-T101, R001-T102 y
R001-T103 con aplazados de los sprints 1 y 2, fija D62 a D67 y anota en «Conflictos» cada cambio
frente a estas fichas.

### R001-T034 · Plan detallado del sprint 3

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T033 · **Recorte:** no
- **Conducta:** Escribe, con superpowers:writing-plans, los pasos de cada tarea del sprint 3:
  pruebas con sus valores, firmas exactas y comandos. Parte de lo que dejó el sprint anterior y de
  las decisiones tomadas.
- **Archivos:** `specs/001-lanzamiento/plan-s3.md`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - plan-s3.md tiene, por cada tarea del sprint, sus archivos, sus interfaces y sus pasos con
    casillas
  - Cada valor numérico viene de la spec o queda anotado como valor de partida en Config
  - Los tres desarrolladores lo leyeron y el alcance del sprint queda fijado
  - Precios de partida en monedas de Pen, Feeder, Calm Kit y Soft Grip fijados
- **Verificación:** Autorrevisión de writing-plans hecha: cobertura de la spec, pasos sin
  ambigüedad y nombres coherentes con los sprints anteriores

### R001-T035 · Contratos del sprint 3: acciones, claves de estado, tipos y módulos

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T034 · **Recorte:** no
- **Conducta:** Declara primero todo lo que comparten las tareas del sprint, para que después cada
  una toque solo sus archivos: acciones de red con su esquema, claves de estado, tipos, y el
  registro de los módulos y pantallas nuevos como esqueletos.
- **Archivos:** `src/shared/Infra/Net/Actions.luau`, `src/shared/Infra/StateKeys.luau`,
  `src/shared/Types/`, `src/server/Main.server.luau`, `src/client/Main.client.luau`,
  `src/client/UI/App.luau`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Acciones SellBeast, ResolveFullPen y BuyUpgrade declaradas; no hay CollectCoins: el cobro lo
    detecta el servidor en la placa (D62)
  - Claves de estado coins, pen, penCapacity, uncollected (valor, instante y ritmo), upgrades,
    fullPen y offlineEarned
  - Perfil versión 2 completo: tipo, plantilla y migración 1 → 2 con su prueba y sus fixtures (D64)
  - Cada módulo y cada pantalla nuevos existen como esqueleto registrado y el juego arranca sin
    errores
  - ServerContext y ClientContext incluyen los módulos nuevos, tipados
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores en la consola

### R001-T036 · EconomyRules: producción, liquidación por tiempo, tope sin conexión y venta

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T035 · **Recorte:** no
- **Conducta:** Las cuentas del corral como funciones puras, por marca de tiempo.
- **Archivos:** `src/shared/Rules/EconomyRules.luau`, `src/shared/Config/Validate.luau`,
  `tests/shared/Rules/EconomyRules.spec.luau` (`Config.Economy` y `Config.Mutations` los escribe
  R001-T035)
- **Escenarios:** E08, E16
- **Terminado cuando:**
  - rate(beasts, feederLevel, multipliers) suma monedas por segundo por especie y mutación: Golden
    ×2, Crystal ×4 y Shadow ×8, y +10 % por nivel de Feeder
  - accrued(stored, rate, last, now) = stored + rate × (now − last), sin tope con el jugador
    conectado
  - offline(rate, last, now) limita el tiempo contado a 7.200 s
  - sellValue(beast) = 60 × su producción por segundo
  - Config.Mutations declara las probabilidades 5 %, 1 % y 0,2 %
  - offline con now anterior a last devuelve 0: el saldo nunca baja por un reloj atrasado
- **Verificación:** `lune run tools/check` completo

### R001-T037 · Wallet y servicio del corral: entregar, cobrar y vender

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T036 · **Recorte:** no
- **Conducta:** El único punto que cambia monedas, y el corral que las produce.
- **Archivos:** `src/server/Services/Wallet.luau`, `src/server/Services/Pen/`,
  `src/server/Services/Trip/init.luau`, `src/server/Services/Trip/Delivery.luau`,
  `src/server/Services/DevTools.luau`, `tests/server/Services/Wallet.spec.luau`,
  `tests/server/Services/Pen/`, `tests/server/Services/Trip/FullPen.spec.luau`
- **Escenarios:** E08, E16, E09
- **Terminado cuando:**
  - Wallet.change(session, delta, reason) es la única función que toca el saldo; un cambio que lo
    dejaría negativo se rechaza y no cambia nada
  - Al entregar, cada bestia dormida o inquieta pasa al corral; Trip delega en Pen
  - Corral de 10 bestias; con el corral lleno, la entrega pide elegir una para vender, que puede ser
    la que llega, y la carga espera con las barras detenidas; si vendida una del corral la que llega
    sigue sin caber (corral cargado por encima de su capacidad), se rechaza con `still_full` (D66)
  - El dueño cobra la parte entera de lo acumulado al entrar en su placa y, mientras sigue en ella,
    como mucho cada 0,5 s; la placa ajena no cobra (D62); elegir qué vender con el corral lleno se
    rechaza fuera de la zona propia
  - Con 10.000 monedas acumuladas, cobrar sube el saldo exactamente 10.000
  - SellBeast paga el valor de venta y quita la bestia del corral
  - SellBeast o ResolveFullPen repetidos con el mismo opId cambian el saldo y el corral una sola vez
  - Pen pone al día el perfil cada 60 s: 3 h en línea y un cierre del servidor conservan las 3 h (D63)
- **Verificación:** `lune run tools/check` completo; Play con dos clientes

### R001-T038 · Mejoras con monedas: Pen, Feeder, Calm Kit y Soft Grip

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T037 · **Recorte:** no
- **Conducta:** La compra de mejoras, con precios y efectos en datos. Cage y Suspension quedan
  definidas y bloqueadas hasta tener carro.
- **Archivos:** `src/shared/Rules/UpgradeRules.luau`, `src/server/Services/Upgrades.luau`,
  `src/server/Services/Trip/Calm.luau`, `src/server/Services/Trip/Meters.luau`,
  `src/server/Services/Trip/Holds.luau` (nuevo, partido de `Meters`),
  `tests/shared/Rules/UpgradeRules.spec.luau`, `tests/server/Services/Upgrades.spec.luau`
  (`Config.Upgrades` lo escribe R001-T035)
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Niveles máximos: Pen 4, Feeder 5, Calm Kit 3, Soft Grip 5, Cage 5 y Suspension 5
  - Efectos: Pen +5 de capacidad, Calm Kit +1 carga hasta 5, Soft Grip −5 % de ritmo de barra por
    nivel
  - BuyUpgrade calcula el precio en el servidor, cobra por Wallet y sube un nivel; sin saldo o en el
    nivel máximo se rechaza
  - Cage y Suspension se rechazan mientras el jugador no tenga carro
  - Upgrades.effect(session, name) es lo que consultan los demás servicios
- **Verificación:** `lune run tools/check` completo

### R001-T039 · Perfil del corral: guardado, cierre y vuelta tras una desconexión

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T035, R001-T102 · **Recorte:** no
- **Conducta:** Perfil versión 2 con monedas, corral y mejoras, y la liquidación de lo producido
  sin conexión. El esquema y la migración los hace R001-T035; la liquidación al cargar y el cierre
  con monedas sin cobrar, R001-T037 (plan-s3.md, conflictos C7 y C8).
- **Archivos:** `src/shared/Rules/ProfileRules.luau`, `src/server/Services/Persistence.luau`,
  `src/server/Services/PlayerSession.luau`, `tests/shared/Rules/ProfileRules.spec.luau`,
  `tests/server/Services/PersistenceProfile.spec.luau`, `tests/fixtures/ProfileV1.luau` (existe
  desde el sprint 1)
- **Escenarios:** E12 (en su forma general; `Swamp` llega en el sprint 5)
- **Terminado cuando** (lo que pasó a otras tareas está en plan-s3.md, C7 y C8):
  - ProfileRules.validate comprueba lo anidado del perfil versión 2, con especies conocidas y
    mutaciones válidas; migrate rellena lo anidado que falte antes de validar; un perfil inválido no
    se carga y queda intacto
  - Un jugador que sale y vuelve conserva monedas, mejoras y corral (forma general de E12)
  - El cierre del servidor termina todas las sesiones y guarda las monedas de cada una (lo hace el
    BindToClose de ProfileStore, D41)
  - Una sesión cuyo perfil terminó sin pedirlo expulsa al jugador y después pasa a closing y
    rechaza cambios de monedas
  - Los avisos de ProfileStore (OnError, OnOverwrite, OnCriticalToggle) se cuentan y llegan al
    registro
  - Migración ensayada en el universo de pruebas con un perfil del sprint anterior, con los
    servidores reiniciados tras publicar, y conteos y revisiones anotados en
    trials/D64-migracion-perfil-v2.md
- **Verificación:** `lune run tools/check` completo; ensayo de la migración en staging anotado (el
  recorrido publicado de E08 pasa a R001-T044)

### R001-T040 · Mutaciones al aparecer

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T035, R001-T039 · **Recorte:** no
- **Conducta:** Cada bestia tira su mutación al aparecer, con azar sembrado, y la lleva a la
  vista.
- **Archivos:** `src/shared/Rules/SpawnRules.luau`, `src/server/Services/Beasts/`,
  `src/client/Controllers/BeastView/`, `tests/shared/Rules/SpawnRules.spec.luau`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - SpawnRules.rollMutation(random) devuelve Golden, Crystal, Shadow o nada con 5 %, 1 % y 0,2 %
  - Con una semilla fija y 10.000 tiradas, las frecuencias caen dentro de la tolerancia anotada en
    la prueba
  - La mutación viaja con la bestia del mundo a la carga y al corral, y se pierde con ella
  - Ninguna acción del cliente influye en la tirada
- **Verificación:** `lune run tools/check` completo

### R001-T041 · Corral en el mundo: bestias a la vista, monedas dibujadas, placa y cartel

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T040, R001-T037 · **Recorte:** no
- **Conducta:** Lo que se ve de un corral, propio o ajeno, con un número limitado de monedas
  dibujadas.
- **Archivos:** `src/shared/Rules/CoinPileRules.luau`, `src/server/Services/World/`,
  `src/client/Controllers/PenView/`, `tests/shared/Rules/CoinPileRules.spec.luau`
- **Escenarios:** E16
- **Terminado cuando:**
  - CoinPileRules.pile(value) devuelve cuántas monedas dibujar, nunca más de 20, y su escala, que
    crece con el valor
  - Un rótulo sobre el corral muestra el total acumulado
  - Las bestias del corral se ven, con su mutación, para el dueño y para los visitantes
  - La placa de cobro está marcada y responde al pisarla
  - El cartel muestra el nombre del dueño y su producción por segundo
  - Al salir el dueño, su corral se vacía a la vista antes de que la parcela pase a otro jugador
- **Verificación:** `lune run tools/check` completo; captura con 10.000 monedas acumuladas

### R001-T042 · Paneles de corral y de mejoras, contador de monedas y aviso de regreso

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T035, R001-T036, R001-T038 · **Recorte:** no
- **Conducta:** Las pantallas de la economía. Los paneles calculan producción, venta y precios con
  `EconomyRules` y `UpgradeRules` (plan-s3.md, C16).
- **Archivos:** `src/client/UI/Panels/PenPanel.luau`, `src/client/UI/Panels/UpgradesPanel.luau`,
  `src/client/UI/Panels/FullPenPrompt.luau`, `src/client/UI/Hud/CoinsCounter.luau`,
  `src/client/UI/Hud/WelcomeBack.luau`, `tests/client/UI/Panels/PenPanel.spec.luau`,
  `tests/client/UI/Panels/UpgradesPanel.spec.luau`
- **Escenarios:** E08
- **Terminado cuando:**
  - El panel del corral lista las bestias con su producción y permite vender, con confirmación
  - El panel de mejoras muestra nivel, efecto del siguiente nivel y precio; una mejora que no se
    puede pagar se ve apagada
  - Con el corral lleno aparece la elección de qué bestia vender
  - El contador de monedas anima cada cambio
  - Al volver con monedas producidas en la ausencia, un aviso dice cuántas esperan en el corral
- **Verificación:** `lune run tools/check` completo; capturas en horizontal (D51)

### R001-T043 · Simulación de balance: primera mejora antes de 3 minutos

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T042, R001-T038, R001-T040 · **Recorte:** no
- **Conducta:** Una simulación determinista del jugador nuevo que convierte las metas de ritmo en
  pruebas. Tira las mutaciones con `SpawnRules.rollMutation` de R001-T040 (plan-s3.md, C17).
- **Archivos:** `tests/balance/`, `docs/balance.md`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - BalanceSim juega con reloj falso y semilla fija a un jugador que captura la mejor bestia a su
    alcance y compra la mejora más barata
  - La primera mejora llega antes de 180 s; si un cambio de números lo rompe, la prueba falla
  - Invariantes comprobados en la simulación: el saldo nunca es negativo y el precio de cada mejora
    crece con el nivel
  - docs/balance.md recoge los números y el resultado
- **Verificación:** `lune run tools/check` completo

### R001-T044 · Cierre del sprint 3

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T043, R001-T041, R001-T038, R001-T103 · **Recorte:** no
- **Conducta:** Aplica la definición de terminado de sprint de la guía.
- **Archivos:** `specs/001-lanzamiento/acceptance-evidence.md`, `docs/rendimiento.md`
- **Escenarios:** E08, E09, E16
- **Terminado cuando:**
  - Todas las tareas del sprint terminadas y la suite en verde en la rama principal
  - Protocolo de cuatro niveles hecho y anotado: solo en Studio, varios clientes en Studio, teléfono
    de referencia y lugar de pruebas publicado
  - Versión del sprint publicada en el universo de pruebas; migración ensayada si cambió el perfil
  - Medición de rendimiento en el teléfono de referencia anotada en docs/rendimiento.md y comparada
    con la del sprint anterior
  - Capturas PNG de las pantallas nuevas enviadas al usuario como archivo; sus correcciones entran
    como tareas del sprint siguiente
  - Defectos abiertos clasificados como bloqueantes o aplazados
- **Verificación:** Entrada del sprint 3 en acceptance-evidence.md con la salida real de `lune run
  tools/check` completo y el recorrido de los cuatro niveles

---

## Sprint 4 · Caminadora y renacimientos

Hito `001·S4`, del 2026-12-21 a 2026-12-23. Al terminar:

- Entrenar Speed en la caminadora propia y renacer.
- Primer renacimiento hacia el minuto 15 y segundo hacia el 40 en la simulación.

| Línea | Tareas, en orden |
|---|---|
| A | R001-T045, R001-T046, R001-T049, R001-T050, R001-T104, R001-T051 (`progresion-tardia`) |
| B | R001-T047, R001-T048, R001-T052, R001-T053, R001-T054 |
| C | R001-T055, R001-T056, R001-T057 |

Los pasos de estas tareas están en [plan-s4.md](plan-s4.md), escrito en R001-T045. Ese archivo
manda sobre las fichas de abajo en archivos, dependencias y criterios: añade R001-T104 con aplazados
del sprint 3, fija D71 a D75 y anota en «Conflictos» cada cambio frente a estas fichas.

### R001-T045 · Plan detallado del sprint 4

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T044 · **Recorte:** no
- **Conducta:** Escribe, con superpowers:writing-plans, los pasos de cada tarea del sprint 4:
  pruebas con sus valores, firmas exactas y comandos. Parte de lo que dejó el sprint anterior y de
  las decisiones tomadas.
- **Archivos:** `specs/001-lanzamiento/plan-s4.md`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - plan-s4.md tiene, por cada tarea del sprint, sus archivos, sus interfaces y sus pasos con
    casillas
  - Cada valor numérico viene de la spec o queda anotado como valor de partida en Config
  - Los tres desarrolladores lo leyeron y el alcance del sprint queda fijado
  - Tabla de partida de Speed por segundo por nivel y de requisitos de los renacimientos 1 a 6
- **Verificación:** Autorrevisión de writing-plans hecha: cobertura de la spec, pasos sin
  ambigüedad y nombres coherentes con los sprints anteriores

### R001-T046 · Contratos del sprint 4: acciones, claves de estado, tipos y módulos

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T045 · **Recorte:** no
- **Conducta:** Declara primero todo lo que comparten las tareas del sprint, para que después cada
  una toque solo sus archivos: acciones de red con su esquema, claves de estado, tipos, y el
  registro de los módulos y pantallas nuevos como esqueletos.
- **Archivos:** `src/shared/Types/`, `src/shared/Config/Treadmill.luau`,
  `src/shared/Config/Rebirth.luau`, `src/shared/Config/ValidateProgress.luau`,
  `src/shared/Config/Validate.luau`, `src/shared/Infra/Net/Actions.luau`,
  `src/shared/Infra/StateKeys.luau`, `src/shared/Rules/ProfileRules.luau`,
  `src/server/Services/Treadmill.luau`, `src/server/Services/Rebirth.luau`,
  `src/server/Services/Upgrades.luau`, `src/server/Services/Pen/init.luau`,
  `src/server/Services/Persistence.luau`, `src/server/Services/DevTools.luau`,
  `src/server/Main.server.luau`, `src/client/Main.client.luau`, `src/client/UI/App.luau`,
  `src/client/Controllers/ProgressControls.luau`, `src/client/Controllers/TreadmillView.luau`,
  `src/client/UI/Hud/SpeedCounter.luau`, `src/client/UI/Hud/TreadmillPrompt.luau`,
  `src/client/UI/Hud/EnergyDrinkButton.luau`, `src/client/UI/Panels/RebirthPanel.luau`,
  `tests/fixtures/ProfileV3.luau`, `tests/shared/Config/ValidateProgress.spec.luau`,
  `tests/server/ServerHarness.luau`, `tests/client/ClientHarness.luau`,
  `tests/shared/Infra/Net.spec.luau`, `tests/shared/Rules/ProfileRules.spec.luau`,
  `tests/client/UI/AppScreens.spec.luau`, `tests/server/Services/Persistence.spec.luau`,
  `tests/server/Services/PersistenceMigration.spec.luau`,
  `tests/server/Services/NetRouter.spec.luau`, `tests/server/Services/NetRouterChecks.spec.luau`,
  `tests/server/Services/PlayerSession.spec.luau`, `tests/shared/Infra/PlayerStateSync.spec.luau`,
  `tests/shared/Infra/PlayerStateSyncResend.spec.luau`,
  `tests/shared/Infra/PlayerStateSyncSend.spec.luau`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Acciones TreadmillMount, TreadmillDismount, BuyEnergyDrink y Rebirth declaradas con su ritmo
  - Claves de estado speed, rebirths, drinkUntil, training y carts
  - Perfil versión 3 entero: tipo, plantilla, migración 2 → 3 con su prueba y el fixture ProfileV3
    (D74)
  - Config.Treadmill y Config.Rebirth con los valores de partida de los niveles 0 a 6 y los
    renacimientos 1 a 6, validados al arrancar (D72, D73)
  - Cada módulo y cada pantalla nuevos existen como esqueleto registrado y el juego arranca sin
    errores, con los rellenos de Upgrades.restore, Pen.resetCoins, Persistence.saveSoon y
    DevTools.addSpeed
  - ServerContext y ClientContext incluyen los módulos nuevos, tipados, y Types/Context.luau queda
    por debajo de 300 líneas
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores en la consola

### R001-T047 · TreadmillRules: Speed por segundo y multiplicadores

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T046 · **Recorte:** no
- **Conducta:** Cuánto Speed gana un jugador por segundo de caminadora.
- **Archivos:** `src/shared/Rules/TreadmillRules.luau`,
  `tests/shared/Rules/TreadmillRules.spec.luau`
- **Escenarios:** E13, E17
- **Terminado cuando:**
  - gainPerSecond(level, ladder, vip, drinkActive) = base del nivel × escalón × 1,1 con VIP × 2 con
    Energy Drink
  - El escalón admite 1, 2, 4, 8 y 16; con el x4, el entrenamiento se multiplica por 4 (E17)
  - speedAt calcula el Speed de quien entrena como función del tiempo, partiendo lo ganado donde
    acaba la bebida (D71)
  - extendDrink alarga una bebida activa desde su fin y drinkPrice da el precio del nivel
- **Verificación:** `lune run tools/check` completo

### R001-T048 · Servicio de la caminadora y Energy Drink

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T047 · **Recorte:** no
- **Conducta:** Entrenar en la caminadora propia, con un único ciclo por segundo para todos los
  jugadores.
- **Archivos:** `src/server/Services/Treadmill.luau`, `src/server/Services/DevTools.luau`,
  `src/shared/Config/DevTools.luau`, `tests/server/Services/Treadmill.spec.luau`,
  `tests/server/Services/TreadmillDrink.spec.luau`, `tests/server/Services/DevTools.spec.luau`
- **Escenarios:** E13, E09
- **Terminado cuando:**
  - TreadmillMount se acepta solo en la caminadora de la parcela propia y a su distancia; en la de
    otro se rechaza con too_far (E09)
  - Con carga se rechaza con carrying
  - Un solo ciclo de 1 s suma Speed a todos los que entrenan
  - El jugador sigue ganando Speed sin pulsar nada mientras siga encima; salta, muere, se baja, sale
    de la cinta o carga una bestia y deja de entrenar
  - BuyEnergyDrink cobra por Wallet y duplica la ganancia durante 300 s; comprar otra con una activa
    alarga el tiempo
  - El Speed nunca crece con el jugador desconectado
  - DevTools tiene un aviso que suma 5.000 de Speed
- **Verificación:** `lune run tools/check` completo; Play con dos clientes

### R001-T049 · RebirthRules: requisitos, qué reinicia y qué conserva

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T046 · **Recorte:** no
- **Conducta:** El renacimiento como una función pura que recibe un perfil y devuelve otro.
- **Archivos:** `src/shared/Rules/RebirthRules.luau`, `tests/shared/Rules/RebirthRules.spec.luau`
- **Escenarios:** E14
- **Terminado cuando:**
  - canRebirth(profile) exige el Speed mínimo y las monedas del siguiente renacimiento, y rechaza
    con max_rebirths tras el último
  - apply(profile, now) deja Speed 0, saldo 0, monedas sin cobrar 0 y las mejoras a nivel 0 salvo
    Pen, en un perfil nuevo
  - Conserva todo lo demás: bestias, capacidad del corral, bebida y cualquier campo que no reinicia
    (colección, pases, escalón, Second Chance y tutorial cuando existan)
  - Suma un renacimiento; cartsFor da un carro por cada renacimiento con carro hecho (2, 4 y 6)
    (D74)
- **Verificación:** `lune run tools/check` completo

### R001-T050 · Servicio de renacimiento

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T049, R001-T048 · **Recorte:** no
- **Conducta:** Aplica el renacimiento en un bloque sin esperas y lo guarda.
- **Archivos:** `src/server/Services/Rebirth.luau`, `src/server/Services/Upgrades.luau`,
  `src/server/Services/Pen/init.luau`, `src/server/Services/Trip/init.luau`,
  `tests/server/Services/Rebirth.spec.luau`, `tests/server/Services/RebirthKeeps.spec.luau`
- **Escenarios:** E14, E15
- **Terminado cuando:**
  - Rebirth se rechaza sin los requisitos, con carga o entrenando, y tras el último renacimiento,
    sin cambiar nada
  - El perfil cambia en un solo bloque, queda igual que RebirthRules.apply y se guarda con saveNow
    (D73)
  - Las monedas salen por Wallet; las mejoras, el Speed y las monedas del corral los cambia su dueño
  - Treadmill.levelOf sube un nivel y el cliente recibe rebirths y carts; el carro del renacimiento
    2 cuenta
  - Las cargas de Calm vuelven al máximo del Calm Kit nuevo
  - Emite Rebirthed(session, count)
- **Verificación:** `lune run tools/check` completo; recorrido en Play: renacer y comprobar cada
  punto de E14

### R001-T051 · Renacimientos 7 a 10 y niveles de caminadora 7 a 10

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T050 · **Recorte:** `progresion-tardia`
- **Conducta:** Las filas de datos del tramo final del juego. Es el último bloque del orden de
  recorte.
- **Archivos:** `src/shared/Config/Rebirth.luau`, `src/shared/Config/Treadmill.luau`,
  `tests/shared/Config/LateProgression.spec.luau`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Renacimientos 7 a 10 con requisitos crecientes; los carros de los renacimientos 8 y 10 se
    conceden
  - Niveles de caminadora 7 a 10 con su Speed por segundo y el precio de la bebida
  - Sin estas filas el juego termina en el renacimiento 6 sin errores
- **Verificación:** `lune run tools/check` completo

### R001-T052 · Velocidad real desde el Speed del perfil e indicador vivo

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T046, R001-T048 · **Recorte:** no
- **Conducta:** Sustituye el Speed fijo del sprint 2 por el del jugador.
- **Archivos:** `src/server/Services/Movement/init.luau`, `src/shared/Config/Movement.luau`,
  `src/client/UI/World/WeightIndicator.luau`, `tests/balance/BalanceSim.luau`,
  `tests/server/Services/MovementSpeed.spec.luau`, `tests/shared/Rules/MovementRules.spec.luau`,
  `tests/client/UI/World/WeightIndicator.spec.luau`
- **Escenarios:** E13
- **Terminado cuando:**
  - La velocidad del personaje usa el Speed del perfil; Config.Movement.FixedSpeed desaparece,
    también de BalanceSim
  - Al cambiar el Speed, el indicador de cada bestia se recalcula
  - Una bestia marcada heavy pasa a tight o reach tras entrenar lo suficiente
  - La velocidad real nunca pasa del triple de la normal, con cualquier Speed
  - Quien entrena se queda quieto (WalkSpeed 0) y vuelve a andar al bajarse
- **Verificación:** `lune run tools/check` completo

### R001-T053 · Perfil con Speed, renacimientos y bebida: migración y ensayo

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T052 · **Recorte:** no
- **Conducta:** Perfil versión 3.
- **Archivos:** `src/shared/Rules/ProfileRules.luau`,
  `tests/shared/Rules/ProfileRulesValidate.spec.luau`,
  `tests/server/Services/PersistenceProfile.spec.luau`,
  `specs/001-lanzamiento/trials/D74-migracion-perfil-v3.md`,
  `specs/001-lanzamiento/trials/D64-migracion-perfil-v2.md`
- **Escenarios:** E14
- **Terminado cuando:**
  - ProfileRules.validate comprueba Speed, renacimientos, fin de la bebida y monedas enteras
  - Speed, renacimientos y fin de la bebida se guardan y vuelven; los carros salen de los
    renacimientos (D74)
  - Migración ensayada en el universo de pruebas con un perfil del sprint anterior y anotada en
    trials/D74-migracion-perfil-v3.md
- **Verificación:** `lune run tools/check` completo; ensayo en el lugar publicado

### R001-T054 · Caminadora en el mundo: aspecto por nivel, correr en el sitio y cartel

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T053 · **Recorte:** no
- **Conducta:** La caminadora frente a cada corral, con un aspecto por nivel generado desde datos.
- **Archivos:** `src/shared/Config/TreadmillLooks.luau`, `src/shared/Config/ValidateProgress.luau`,
  `src/server/Services/World/init.luau`, `src/server/Services/World/Map.luau`,
  `src/server/Services/World/PenShow.luau`, `src/server/Services/World/TreadmillShow.luau`,
  `src/server/Services/World/Characters.luau`, `src/client/Controllers/TreadmillView.luau`,
  `tests/server/Services/World/TreadmillShow.spec.luau`,
  `tests/server/Services/World/PenShow.spec.luau`, `tests/shared/Config/ValidateProgress.spec.luau`,
  `tests/client/Controllers/TreadmillView.spec.luau`, `tests/server/Services/World/Map.spec.luau`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Cada parcela tiene su caminadora en el punto que marca WorldLayout
  - Once aspectos, del nivel 0 al 10, de bloques con neón, generados desde Config.TreadmillLooks
  - Al subirse, el personaje corre en el sitio y la cinta se anima; los demás jugadores lo ven
  - El cartel del corral muestra los renacimientos del dueño
  - La parcela se libera aunque lo que muestra lance, y colocar un personaje pasa por
    Movement.teleport
- **Verificación:** `lune run tools/check` completo; capturas de tres niveles distintos

### R001-T055 · Contador de Speed, aviso de caminadora, panel de renacimiento y Energy Drink

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T046, R001-T047, R001-T049 · **Recorte:** no
- **Conducta:** Las pantallas del entrenamiento y del renacimiento.
- **Archivos:** `src/client/Controllers/ProgressControls.luau`,
  `src/client/Controllers/EconomyControls/init.luau`, `src/client/UI/Hud/SpeedCounter.luau`,
  `src/client/UI/Hud/TreadmillPrompt.luau`, `src/client/UI/Hud/EnergyDrinkButton.luau`,
  `src/client/UI/Hud/PanelButtons.luau`, `src/client/UI/Hud/CoinsCounter.luau`,
  `src/client/UI/Panels/RebirthPanel.luau`, `src/client/UI/Theme.luau`, `src/client/UI/Assets.luau`,
  `tests/client/Controllers/ProgressControls.spec.luau`,
  `tests/client/Controllers/EconomyControls.spec.luau`,
  `tests/client/UI/Hud/SpeedCounter.spec.luau`, `tests/client/UI/Hud/TreadmillPrompt.spec.luau`,
  `tests/client/UI/Hud/EnergyDrinkButton.spec.luau`, `tests/client/UI/Hud/PanelButtons.spec.luau`,
  `tests/client/UI/Hud/CoinsCounter.spec.luau`, `tests/client/UI/Panels/RebirthPanel.spec.luau`
- **Escenarios:** E14
- **Terminado cuando:**
  - El contador de Speed sube de forma continua mientras se entrena
  - El panel de renacimiento muestra los dos requisitos con su progreso, lo que se pierde y lo que
    se conserva
  - Antes de confirmar avisa de que se borran todas las monedas, también las compradas
  - El botón de Energy Drink muestra el tiempo que queda
  - Una petición no se envía dos veces mientras espera respuesta, cada rechazo tiene su texto y un
    estado roto de la economía se ignora con aviso
- **Verificación:** `lune run tools/check` completo; capturas en horizontal (D51)

### R001-T056 · Balance del progreso: primer renacimiento hacia el minuto 15 y segundo hacia el 40

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T055, R001-T047, R001-T049, R001-T052 · **Recorte:** no
- **Conducta:** Amplía la simulación con entrenamiento y renacimientos.
- **Archivos:** `tests/balance/`, `docs/balance.md`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - El jugador simulado renace por primera vez entre los minutos 12 y 18 y por segunda entre los
    minutos 35 y 45
  - Cada renacimiento tarda más que el anterior
  - La primera mejora sigue antes de 3 min y hay prueba de que cada bestia tira su mutación del
    mismo Random (C17 del sprint 3)
  - docs/balance.md recoge las tablas, la política del jugador simulado y el resultado
- **Verificación:** `lune run tools/check` completo

### R001-T057 · Cierre del sprint 4

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T056, R001-T054, R001-T051, R001-T104 · **Recorte:** no
- **Conducta:** Aplica la definición de terminado de sprint de la guía.
- **Archivos:** `specs/001-lanzamiento/acceptance-evidence.md`, `docs/rendimiento.md`
- **Escenarios:** E13, E14
- **Terminado cuando:**
  - Todas las tareas del sprint terminadas y la suite en verde en la rama principal
  - Protocolo de cuatro niveles hecho y anotado: solo en Studio, varios clientes en Studio, teléfono
    de referencia y lugar de pruebas publicado
  - Versión del sprint publicada en el universo de pruebas; migración ensayada si cambió el perfil
  - Medición de rendimiento en el teléfono de referencia anotada en docs/rendimiento.md y comparada
    con la del sprint anterior
  - Capturas PNG de las pantallas nuevas enviadas al usuario como archivo; sus correcciones entran
    como tareas del sprint siguiente
  - Defectos abiertos clasificados como bloqueantes o aplazados
- **Verificación:** Entrada del sprint 4 en acceptance-evidence.md con la salida real de `lune run
  tools/check` completo y el recorrido de los cuatro niveles

---

## Sprint 5 · Carros y biomas

Hito `001·S5`, del 2026-12-24 a 2026-12-26. Al terminar:

- Tirar de un carro y jugar los biomas del alcance.
- E11 medido en el teléfono de referencia.

| Línea | Tareas, en orden |
|---|---|
| A | R001-T058, R001-T059, R001-T060, R001-T062, R001-T067 (`legendary`), R001-T068 (`progresion-tardia`) |
| B | R001-T061, R001-T063, R001-T105, R001-T066 (`canyon`) |
| C | R001-T106, R001-T064, R001-T065, R001-T107, R001-T069, R001-T070 |

Los pasos de estas tareas están en [plan-s5.md](plan-s5.md), escrito en R001-T058. Ese archivo manda
sobre las fichas de abajo en archivos, dependencias y criterios: añade R001-T105 a R001-T107 (barro,
aplazados de los sprints 2 a 4 y balance de biomas y carros), fija D77 a D82 y anota en «Conflictos»
cada cambio frente a estas fichas.

### R001-T058 · Plan detallado del sprint 5

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T057 · **Recorte:** no
- **Conducta:** Escribe, con superpowers:writing-plans, los pasos de cada tarea del sprint 5:
  pruebas con sus valores, firmas exactas y comandos. Parte de lo que dejó el sprint anterior y de
  las decisiones tomadas.
- **Archivos:** `specs/001-lanzamiento/plan-s5.md`, `specs/001-lanzamiento/decisions.md`,
  `specs/001-lanzamiento/plan.md`, `specs/001-lanzamiento/tasks.json`,
  `specs/001-lanzamiento/tasks.md`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - plan-s5.md tiene, por cada tarea del sprint, sus archivos, sus interfaces y sus pasos con
    casillas
  - Cada valor numérico viene de la spec o queda anotado como valor de partida en Config
  - Los tres desarrolladores lo leyeron y el alcance del sprint queda fijado
  - Precios de partida de Swamp y de Canyon, y números de partida de las ocho especies nuevas
  - Perfil versión 4 con su migración y su ensayo encadenado con D64 y D74 (D79); D77 a D82 escritas
- **Verificación:** Autorrevisión de writing-plans hecha: cobertura de la spec, pasos sin ambigüedad
  y nombres coherentes con los sprints anteriores

### R001-T059 · Contratos del sprint 5: acciones, claves de estado, tipos y módulos

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T058 · **Recorte:** no
- **Conducta:** Declara todo lo que comparten las tareas del sprint, para que después cada una toque
  solo sus archivos: acciones, claves, tipos, el perfil versión 4 entero, los Config nuevos con su
  validación y el registro de los módulos y pantallas nuevos como esqueletos. Deja reales las piezas
  pequeñas que otras tareas necesitan antes de su dueño. Tres entregas.
- **Archivos:** `src/shared/Types/`, `src/shared/Config/Carts.luau`,
  `src/shared/Config/CartLooks.luau`, `src/shared/Config/BiomePrices.luau`,
  `src/shared/Config/Legendary.luau`, `src/shared/Config/ValidateWorld.luau`,
  `src/shared/Config/Validate.luau`, `src/shared/Config/World.luau`,
  `src/shared/Config/Biomes.luau`, `src/shared/Config/Trip.luau`, `src/shared/Config/DevTools.luau`,
  `src/shared/Rules/BeastRegistry.luau`, `src/shared/Rules/ProfileRules.luau`,
  `src/shared/Infra/Net/Actions.luau`, `src/shared/Infra/StateKeys.luau`,
  `src/server/Services/Carts/`, `src/server/Services/Biomes.luau`,
  `src/server/Services/WildBeasts.luau`, `src/server/Services/Legendary.luau`,
  `src/server/Services/Rebirth.luau`, `src/server/Services/World/init.luau`,
  `src/server/Services/Beasts/init.luau`, `src/server/Services/Beasts/Models.luau`,
  `src/server/Services/Hazards.luau`, `src/server/Services/Movement/init.luau`,
  `src/server/Services/DevTools.luau`, `src/server/Main.server.luau`,
  `src/client/Controllers/CartControls.luau`, `src/client/Controllers/BiomeControls.luau`,
  `src/client/Controllers/CartView.luau`, `src/client/Controllers/WildBeastView.luau`,
  `src/client/Controllers/Carry/init.luau`, `src/client/UI/Hud/CartHud.luau`,
  `src/client/UI/Hud/BarrierHint.luau`, `src/client/UI/Hud/Announcement.luau`,
  `src/client/UI/Panels/BiomesPanel.luau`, `src/client/Main.client.luau`, `src/client/UI/App.luau`,
  `tests/fixtures/ProfileV4.luau`, `tests/shared/Config/ValidateWorld.spec.luau`,
  `tests/server/HarnessModules.luau`, `tests/server/ServerHarness.luau`,
  `tests/client/ClientHarness.luau`, `tests/server/Services/WorldContracts.spec.luau`,
  `tests/server/Services/DevToolsWorld.spec.luau`,
  `tests/client/Controllers/WorldContracts.spec.luau`, `tests/balance/BalanceSim.luau`,
  `tests/shared/Infra/Net.spec.luau`, `tests/shared/Rules/ProfileRules.spec.luau`,
  `tests/shared/Rules/BeastRegistry.spec.luau`, `tests/client/UI/AppScreens.spec.luau`,
  `tests/server/Services/NetRouter.spec.luau`, `tests/server/Services/NetRouterChecks.spec.luau`,
  `tests/server/Services/PlayerSession.spec.luau`, `tests/shared/Infra/PlayerStateSync.spec.luau`,
  `tests/shared/Infra/PlayerStateSyncResend.spec.luau`,
  `tests/shared/Infra/PlayerStateSyncSend.spec.luau`,
  `tests/server/Services/PersistenceMigration.spec.luau`,
  `tests/server/Services/PersistenceProfile.spec.luau`,
  `tests/server/Services/ProgressContracts.spec.luau`,
  `tests/shared/Rules/ProfileRulesMigrate.spec.luau`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Acciones CartTakeOut, CartPark, CartRepair y BuyBiome declaradas con su ritmo
  - Claves de estado cart, biomes y legendary
  - Perfil versión 4 entero: tipo, plantilla, migración 3 → 4 con su prueba y el fixture ProfileV4
    (D79)
  - Config.Carts, Config.CartLooks, Config.BiomePrices y Config.Legendary con los valores de
    partida, validados al arrancar por ValidateWorld
  - Cada módulo y cada pantalla nuevos existen como esqueleto registrado y el juego arranca sin
    errores; Biomes.isOpen/open, Rebirth.grant, World.isInOwnPlot, Beasts.setSlot, Hazards.bump,
    Movement.Teleported y tres atajos de DevTools son reales
  - ServerContext y ClientContext incluyen los módulos nuevos, tipados, y los dos archivos quedan
    por debajo de 300 líneas
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores en la consola salvo
  los cuatro avisos de acciones sin manejador

### R001-T060 · CartRules: huecos, jaula, peso a la mitad y bestia despierta

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T059 · **Recorte:** no
- **Conducta:** Las reglas del carro como funciones puras: el carro de cada número de carros, la
  vida máxima de la jaula, el peso a la mitad, el ritmo de las barras y de la jaula con una bestia
  despierta, y la jaula como función del tiempo (D77).
- **Archivos:** `src/shared/Rules/CartRules.luau`, `tests/shared/Rules/CartRules.spec.luau`
- **Escenarios:** E15
- **Terminado cuando:**
  - cartFor da la fila del carro más avanzado y la última fila pasada la tabla
  - La jaula máxima suma 25 por nivel de Cage
  - El peso de la carga del carro cuenta la mitad
  - Con una bestia despierta las demás barras bajan un 50 % más rápido y la jaula pierde la suma del
    cageDamage de las despiertas
  - La jaula es una función del tiempo que no baja de 0, y emptyAt dice cuándo se acaba
  - El carro roto vuelve 20 s después de que llegue su dueño
- **Verificación:** `lune run tools/check` completo

### R001-T061 · Carro en el mundo: enganche, movimiento y tres aspectos

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T059 · **Recorte:** no
- **Conducta:** El carro físico del servidor, enganchado como el de la prueba D40, y su dibujo en
  cada cliente con las bestias en sus huecos (D77).
- **Archivos:** `src/server/Services/Carts/Rig.luau`, `src/server/Services/World/Characters.luau`,
  `src/shared/Rules/WorldLayout.luau`, `src/client/Controllers/CartView.luau`,
  `src/client/Controllers/Carry/init.luau`, `src/client/Controllers/Carry/Follow.luau`,
  `tests/server/Services/Carts/Rig.spec.luau`, `tests/shared/Rules/WorldLayout.spec.luau`,
  `tests/client/Controllers/CartView.spec.luau`, `tests/client/Controllers/Carry/Follow.spec.luau`,
  `tests/client/Controllers/CarryCart.spec.luau`
- **Escenarios:** E15, E11
- **Terminado cuando:**
  - El carro va detrás del personaje con un RodConstraint de 4 studs, sin saltos andando, girando y
    con Sprint
  - Los carros no chocan con personajes ni con otros carros
  - Cada cliente dibuja los tres primeros carros con su aspecto, y el dibujo tiembla con una bestia
    inquieta
  - Las bestias cargadas se ven en los huecos del carro
  - Carry cuenta los huecos del carro fuera y los brazos si no
- **Verificación:** `lune run tools/check` completo; vídeo en el teléfono de referencia o, sin él,
  en el Galaxy A06 simulado con 4G

### R001-T062 · Servicio de carros: sacar, aparcar, cargar, jaula, rotura y reparación

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T060, R001-T061 · **Recorte:** no
- **Conducta:** El carro en el servidor, de la salida del corral a la rotura, y la carga que va en
  él (D77, D79). Recoge «Pen.settle tras el cobro» y «ayudante que sale a mitad del Calm» del sprint
  3, y «Pruebas de entrega múltiple» y el Calm de un muerto del sprint 2.
- **Archivos:** `src/server/Services/Carts/init.luau`, `src/server/Services/Trip/init.luau`,
  `src/server/Services/Trip/Meters.luau`, `src/server/Services/Trip/Delivery.luau`,
  `src/server/Services/Trip/Calm.luau`, `src/server/Services/Trip/Cage.luau`,
  `src/server/Services/Upgrades.luau`, `tests/server/Services/Carts/CartSteps.luau`,
  `tests/server/Services/Carts/Carts.spec.luau`, `tests/server/Services/Carts/CartRepair.spec.luau`,
  `tests/server/Services/Trip/CartCargo.spec.luau`,
  `tests/server/Services/Trip/CalmCancel.spec.luau`, `tests/server/Services/Upgrades.spec.luau`,
  `src/server/Services/Trip/MeterViews.luau`
- **Escenarios:** E15
- **Terminado cuando:**
  - El carro sale enganchado al entrar; sacarlo y aparcarlo solo en la parcela propia y sin carga
  - Con el carro fuera la carga admite sus huecos y su peso cuenta la mitad
  - Una bestia despierta sigue en el carro, la jaula pierde su cageDamage por segundo y las demás
    barras bajan un 50 % más rápido (E15)
  - Calm sobre la despierta la deja dormida a 35 (E15)
  - Jaula a 0: el carro se rompe, la carga queda suelta y cartBroken se guarda
  - El roto reaparece 20 s después de que su dueño llegue a su parcela, o al momento pagando su
    precio
  - Cage y Suspension se venden a quien tiene carro; Suspension solo reduce con el carro fuera
  - Las acciones de un jugador no cambian la jaula de otro
- **Verificación:** `lune run tools/check` completo; recorrido en Play: dos bestias en el carro, una
  despierta, la jaula baja, Calm, entrega

### R001-T063 · Swamp: franja, barrera, cuatro especies y paso máximo

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T061 · **Recorte:** no
- **Conducta:** Los biomas en línea según BiomeOrder, la franja de Swamp con sus baches y sus cuatro
  especies, y la barrera que solo deja pasar a quien lo abrió (D78). Recoge el paso máximo de
  Hazards (D80) y las pruebas de la costura del Humanoid.
- **Archivos:** `src/shared/Config/Biomes.luau`, `src/shared/Config/Beasts.luau`,
  `src/shared/Config/World.luau`, `src/shared/Config/Validate.luau`,
  `src/shared/Rules/WorldLayout.luau`, `src/shared/Rules/SpawnRules.luau`,
  `src/server/Services/World/init.luau`, `src/server/Services/World/Map.luau`,
  `src/server/Services/World/Strips.luau`, `src/server/Services/World/Characters.luau`,
  `src/server/Services/Beasts/Population.luau`, `src/server/Services/Hazards.luau`,
  `tests/shared/Rules/WorldLayout.spec.luau`, `tests/shared/Rules/WorldLayoutBiomes.spec.luau`,
  `tests/shared/Rules/SpawnRules.spec.luau`, `tests/shared/Rules/BeastRegistry.spec.luau`,
  `tests/server/Services/World/Gates.spec.luau`, `tests/server/Services/HazardsBiomes.spec.luau`,
  `tests/server/Services/Hazards.spec.luau`, `src/server/Services/Hazards/`
- **Escenarios:** E12
- **Terminado cuando:**
  - Swamp empieza donde acaba Meadow, conserva sus baches y tiene cuatro especies de Common a Epic
  - La barrera de Swamp para a quien no lo abrió y deja pasar a quien sí, también tras recargar el
    perfil (E12)
  - Abrir un bioma cambia el grupo de colisión del personaje en el acto
  - Hazards no cuenta un paso más largo de lo que un fotograma puede andar (D80)
  - Con Canyon fuera de Config.Biomes, el mundo tiene dos biomas
  - Los grupos de personaje no chocan entre sí, y los carros no chocan con personajes ni con
    barreras
- **Verificación:** `lune run tools/check` completo; recorrido en Play con dos clientes: la barrera
  para a uno y deja pasar al otro

### R001-T064 · Interfaz del carro, de las barreras y del panel de biomas

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T106, R001-T060, R001-T063 · **Recorte:** no
- **Conducta:** El HUD del carro (jaula, sacar y aparcar, reparar, cuenta atrás), las filas del
  Sleep por hueco, el aviso de la barrera y el panel Biomes, en horizontal (D51). Recoge «Robustez
  del HUD del viaje» (sprint 2) y «Robustez de las pantallas de progreso» (sprint 4).
- **Archivos:** `src/client/Controllers/CartControls.luau`, `src/client/UI/Hud/CartHud.luau`,
  `src/client/UI/Hud/BarrierHint.luau`, `src/client/UI/Panels/BiomesPanel.luau`,
  `src/client/UI/Hud/SleepBar.luau`, `src/client/UI/Hud/CalmButton.luau`,
  `src/client/UI/World/WeightIndicator.luau`, `src/client/UI/Hud/PanelButtons.luau`,
  `src/client/UI/Hud/EnergyDrinkButton.luau`, `src/client/UI/Panels/RebirthPanel.luau`,
  `src/client/UI/Motion/Pulse.luau`, `src/client/Controllers/TripControls.luau`,
  `src/client/UI/Theme.luau`, `src/client/UI/Assets.luau`, `src/shared/Rules/SleepRules.luau`,
  `tests/client/UI/Hud/CartHud.spec.luau`, `tests/client/UI/Hud/BarrierHint.spec.luau`,
  `tests/client/UI/Panels/BiomesPanel.spec.luau`, `tests/client/Controllers/CartControls.spec.luau`,
  `tests/client/UI/Motion/Pulse.spec.luau`, `tests/client/UI/Hud/SleepBar.spec.luau`,
  `tests/client/UI/Hud/CalmButton.spec.luau`, `tests/client/UI/World/WeightIndicator.spec.luau`,
  `tests/client/UI/Hud/PanelButtons.spec.luau`, `tests/client/UI/Panels/RebirthPanel.spec.luau`,
  `tests/client/Controllers/TripControls.spec.luau`, `tests/shared/Rules/SleepRules.spec.luau`,
  `src/client/UI/Hud/TreadmillPrompt.luau`, `specs/001-lanzamiento/acceptance-evidence.md`
- **Escenarios:** E15
- **Terminado cuando:**
  - Barra de la jaula con su vida y su máximo, en rojo por debajo del 30 %
  - Botones Park cart y Take cart en la parcela propia; con el carro roto, cuenta atrás y Repair con
    su precio
  - Una fila del Sleep por bestia del carro, con la despierta marcada
  - Cerca de una barrera cerrada se ve su precio
  - Panel Biomes con cada bioma, sus obstáculos y su estado (abierto, precio o necesita el anterior)
  - El pulso de los botones vive en un solo módulo; SleepRules.lowest y el estado del viaje en el
    cliente rechazan un NaN; Sprint se suelta al morir
  - Capturas en horizontal
- **Verificación:** `lune run tools/check` completo; capturas en horizontal

### R001-T065 · Compra de biomas, captura en bioma cerrado y ensayo D79

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T064 · **Recorte:** no
- **Conducta:** Comprar un bioma con monedas desde el panel, que la compra sobreviva entre
  servidores (E12) y que capturar en un bioma no abierto se rechace; valida los campos de la versión
  4 y escribe el ensayo de la migración (D78, D79).
- **Archivos:** `src/shared/Rules/BiomeRules.luau`, `src/server/Services/Biomes.luau`,
  `src/server/Services/Trip/Capture.luau`, `src/shared/Rules/ProfileRules.luau`,
  `src/client/Controllers/BiomeControls.luau`, `src/client/UI/Hud/CaptureButton.luau`,
  `tests/shared/Rules/BiomeRules.spec.luau`, `tests/server/Services/BuyBiome.spec.luau`,
  `tests/client/Controllers/BiomeControls.spec.luau`,
  `tests/shared/Rules/ProfileRulesValidate.spec.luau`,
  `tests/server/Services/PersistenceProfile.spec.luau`,
  `tests/server/Services/Trip/Capture.spec.luau`,
  `specs/001-lanzamiento/trials/D79-migracion-perfil-v4.md`,
  `specs/001-lanzamiento/acceptance-evidence.md`
- **Escenarios:** E12
- **Terminado cuando:**
  - BuyBiome cobra 40.000 por Swamp y 750.000 por Canyon, que exige Swamp, con el motivo biome
  - Rechaza con not_available, already_open, needs_previous y no_coins, en ese orden
  - Un bioma comprado sigue abierto al volver en otro servidor (E12)
  - Capturar en un bioma no abierto se rechaza con locked
  - ProfileRules.validate acepta biomes y cartBroken de la versión 4 y rechaza listas con Meadow,
    repetidos o nombres desconocidos
  - Ensayo D79 escrito; su paso 1 hecho o anotado como pendiente
- **Verificación:** `lune run tools/check` completo; ensayo D79 escrito y su paso 1 hecho o anotado

### R001-T066 · Canyon: franja, barrera, rocas, bestias salvajes y sus cuatro especies

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T105, R001-T063 · **Recorte:** `canyon`
- **Conducta:** El tercer bioma, con baches, barro, rocas y bestias salvajes (D80). Es el cuarto
  bloque del orden de recorte.
- **Archivos:** `src/shared/Config/Biomes.luau`, `src/shared/Config/Beasts.luau`,
  `src/shared/Rules/SpawnRules.luau`, `src/shared/Rules/PatrolRules.luau`,
  `src/server/Services/WildBeasts.luau`, `src/server/Services/Hazards.luau`,
  `src/server/Services/World/Strips.luau`, `src/client/Controllers/WildBeastView.luau`,
  `tests/shared/Rules/PatrolRules.spec.luau`, `tests/shared/Rules/SpawnRules.spec.luau`,
  `tests/server/Services/WildBeasts.spec.luau`, `tests/server/Services/Rocks.spec.luau`,
  `tests/server/Services/World/Gates.spec.luau`, `tests/client/Controllers/WildBeastView.spec.luau`,
  `src/server/Services/Hazards/`, `tests/server/Services/BuyBiome.spec.luau`
- **Escenarios:** E11
- **Terminado cuando:**
  - Canyon empieza donde acaba Swamp y su barrera se abre solo para quien lo compró
  - Las rocas bloquean el paso; chocar con una quita 12 de Sleep
  - Las bestias salvajes patrullan un tramo fijo y embisten a quien lleva carga a 6 studs: quitan
    20, una vez cada 5 s
  - Las bestias salvajes no usan Humanoid, el servidor no las mueve y no atacan a quien va sin carga
  - Canyon conserva los baches y el barro
  - Cuatro especies de Canyon, de Common a Epic
  - Con Canyon fuera de Config.Biomes, el juego funciona con dos biomas
- **Verificación:** `lune run tools/check` completo; E11 con 8 clientes en Studio; viaje de vuelta
  desde Canyon en el teléfono de referencia o anotado como pendiente

### R001-T067 · Bestia Legendary: aparición cada 10 a 15 minutos y aviso al servidor

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T065, R001-T063, R001-T062 · **Recorte:** `legendary`
- **Conducta:** Una Legendary por bioma; cada 600 a 900 s aparece una en un bioma al azar, se
  anuncia a todo el servidor y, si nadie la capturó cuando toca la siguiente, desaparece (D81). Es
  el primer bloque del orden de recorte.
- **Archivos:** `src/shared/Config/Legendary.luau`, `src/shared/Rules/LegendaryRules.luau`,
  `src/shared/Rules/BeastFsm.luau`, `src/server/Services/Legendary.luau`,
  `src/client/UI/Hud/Announcement.luau`, `tests/shared/Rules/LegendaryRules.spec.luau`,
  `tests/shared/Rules/BeastFsm.spec.luau`, `tests/server/Services/Legendary.spec.luau`,
  `tests/client/UI/Hud/Announcement.spec.luau`, `tests/shared/Rules/BeastRegistry.spec.luau`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Aparece una Legendary cada 600 a 900 s en un bioma que existe, con su mutación tirada
  - Todo el servidor ve el aviso, también quien entra después
  - La dormida desaparece al llegar la siguiente; la que alguien lleva sigue
  - Solo la captura quien tiene su bioma abierto
- **Verificación:** `lune run tools/check` completo

### R001-T068 · Carros cuarto y quinto

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T062, R001-T061 · **Recorte:** `progresion-tardia`
- **Conducta:** Las filas 4 y 5 de Config.Carts y Config.CartLooks. Sin ellas, los renacimientos 8 y
  10 de R001-T051 siguen dando el tercer carro. Sale con el bloque progresion-tardia.
- **Archivos:** `src/shared/Config/Carts.luau`, `src/shared/Config/CartLooks.luau`,
  `tests/server/Services/Carts/CartRepair.spec.luau`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - El renacimiento 8 da un carro de 5 huecos y jaula 250, y el 10 uno de 6 huecos y jaula 300
  - ValidateWorld acepta las filas nuevas
- **Verificación:** `lune run tools/check` completo

### R001-T069 · Aspecto y sonido de los biomas, especies y carros

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T107, R001-T064, R001-T063 · **Recorte:** no
- **Conducta:** Las once especies nuevas con su aspecto de bloques (D17) y los sonidos del carro.
  Los aspectos se mudan a Config/SpeciesLooks.luau.
- **Archivos:** `src/shared/Config/SpeciesLooks.luau`, `src/shared/Config/BeastLook.luau`,
  `src/client/Controllers/Audio.luau`, `tests/client/Controllers/BeastView/Looks.spec.luau`,
  `tests/client/Controllers/Audio.spec.luau`, `src/client/UI/Assets.luau`,
  `specs/001-lanzamiento/acceptance-evidence.md`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Cada especie del registro, las Legendary incluidas, tiene su aspecto
  - Suenan sacar y aparcar el carro, la jaula baja y la rotura
  - Capturas de las especies y de los carros en horizontal
- **Verificación:** `lune run tools/check` completo; capturas de las especies

### R001-T070 · Cierre del sprint 5

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T069, R001-T062, R001-T066, R001-T067, R001-T068 · **Recorte:** no
- **Conducta:** Aplica la definición de terminado de sprint de la guía, con el ensayo D79 encadenado
  a D64 y D74.
- **Archivos:** `specs/001-lanzamiento/acceptance-evidence.md`, `docs/rendimiento.md`
- **Escenarios:** E11, E12, E15
- **Terminado cuando:**
  - Todas las tareas del sprint terminadas y la suite en verde en la rama principal
  - Protocolo de cuatro niveles hecho y anotado: solo en Studio, varios clientes en Studio, teléfono
    de referencia y lugar de pruebas publicado
  - Versión del sprint publicada en el universo de pruebas después del paso 1 del ensayo D79, y el
    ensayo hecho o anotado con su motivo
  - Medición de rendimiento en el teléfono de referencia anotada en docs/rendimiento.md y comparada
    con la del sprint anterior
  - Capturas PNG de las pantallas nuevas enviadas al usuario como archivo; sus correcciones entran
    como tareas del sprint siguiente
  - Defectos abiertos clasificados como bloqueantes o aplazados
  - E11 medido: viaje de vuelta desde Canyon con 8 jugadores en el teléfono de referencia
- **Verificación:** Entrada del sprint 5 en acceptance-evidence.md con la salida real de `lune run
  tools/check` completo y el recorrido de los cuatro niveles

---

## Sprint 6 · Tienda y tutorial

Hito `001·S6`, del 2026-12-27 a 2026-12-29. Al terminar:

- Comprar con Robux sin duplicados, completar el tutorial y ver los embudos en la analítica.
- Recursos con moderación subidos y aprobados.

| Línea | Tareas, en orden |
|---|---|
| A | R001-T071, R001-T073, R001-T075, R001-T076, R001-T077, R001-T078 (`vip`) |
| B | R001-T079, R001-T080, R001-T081 |
| C | R001-T072 (usuario), R001-T074, R001-T082, R001-T083, R001-T084 |

Los pasos de estas tareas se escriben en `plan-s6.md`, en R001-T071.

### R001-T071 · Plan detallado del sprint 6

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T070 · **Recorte:** no
- **Conducta:** Escribe, con superpowers:writing-plans, los pasos de cada tarea del sprint 6:
  pruebas con sus valores, firmas exactas y comandos. Parte de lo que dejó el sprint anterior y de
  las decisiones tomadas.
- **Archivos:** `specs/001-lanzamiento/plan-s6.md`, `docs/precios.md`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - plan-s6.md tiene, por cada tarea del sprint, sus archivos, sus interfaces y sus pasos con
    casillas
  - Cada valor numérico viene de la spec o queda anotado como valor de partida en Config
  - Los tres desarrolladores lo leyeron y el alcance del sprint queda fijado
  - Propuesta de precios en Robux de cada pase y producto escrita en docs/precios.md, con su
    razonamiento
- **Verificación:** Autorrevisión de writing-plans hecha: cobertura de la spec, pasos sin
  ambigüedad y nombres coherentes con los sprints anteriores

### R001-T072 · Aprobar los precios en Robux

- **Línea:** C · **Dueño:** usuario · **Depende de:** R001-T071 · **Recorte:** no
- **Conducta:** El usuario aprueba o corrige la propuesta de precios. Sin precios no se pueden
  crear los pases ni los productos.
- **Archivos:** `docs/precios.md`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - docs/precios.md tiene el precio aprobado de: los cuatro escalones de Speed, 2x Coins, Auto
    Collect, VIP, los tres paquetes de monedas, Calm Refill, Instant Repair y Second Chance
  - El usuario lo confirma en el chat
- **Verificación:** Mensaje del usuario que aprueba la tabla, citado en docs/precios.md

### R001-T073 · Contratos del sprint 6: acciones, claves de estado, tipos y módulos

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T071 · **Recorte:** no
- **Conducta:** Declara primero todo lo que comparten las tareas del sprint, para que después cada
  una toque solo sus archivos: acciones de red con su esquema, claves de estado, tipos, y el
  registro de los módulos y pantallas nuevos como esqueletos.
- **Archivos:** `src/shared/Infra/Net/Actions.luau`, `src/shared/Infra/StateKeys.luau`,
  `src/shared/Types/`, `src/server/Main.server.luau`, `src/client/Main.client.luau`,
  `src/client/UI/App.luau`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Acciones SecondChanceRequest y TutorialAdvance declaradas
  - Claves de estado shop (escalón de Speed y pases), escape (ventana abierta y hasta cuándo) y
    tutorial
  - Tipo Profile con los campos del perfil versión 5; Config.Shop con la estructura de pases y
    productos y los identificadores a 0
  - Trip.setEscapeProtection(session, on) declarado en el esqueleto
  - Cada módulo y cada pantalla nuevos existen como esqueleto registrado y el juego arranca sin
    errores
  - ServerContext y ClientContext incluyen los módulos nuevos, tipados
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores en la consola

### R001-T074 · Crear los pases y productos en el universo de pruebas

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T072, R001-T073 · **Recorte:** no
- **Conducta:** Da de alta el catálogo con los precios aprobados y lleva sus identificadores a la
  configuración.
- **Archivos:** `src/shared/Config/Shop.luau`, `docs/entorno.md`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Pases 2x Coins y Auto Collect, y productos de los cuatro escalones de Speed, los tres paquetes
    de monedas, Calm Refill, Instant Repair y Second Chance, creados en el universo de pruebas con
    los precios de docs/precios.md
  - Las pruebas gratuitas de pases quedan desactivadas
  - Config.Shop tiene los identificadores del universo de pruebas; los de producción quedan a 0
    hasta el sprint 7
  - Config.Validate falla el arranque si un identificador del entorno activo es 0
- **Verificación:** `lune run tools/check` completo; lista de pases y productos leída de vuelta
  del universo de pruebas

### R001-T075 · ShopRules: escalera de Speed y multiplicadores

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T073 · **Recorte:** no
- **Conducta:** Las reglas de la tienda como funciones puras.
- **Archivos:** `src/shared/Rules/ShopRules.luau`, `tests/shared/Rules/ShopRules.spec.luau`
- **Escenarios:** E17
- **Terminado cuando:**
  - canBuyStep(currentStep, step) es cierto solo para el escalón siguiente al que el jugador tiene:
    x2 sin nada, x4 con x2, x8 con x4 y x16 con x8
  - speedMultiplier(step) devuelve 1, 2, 4, 8 o 16: vale el más alto comprado
  - coinsMultiplier(has2x, hasVip) devuelve el factor de producción
  - Ninguna función de la tienda recibe ni devuelve un resultado al azar
- **Verificación:** `lune run tools/check` completo

### R001-T076 · Compras: recibos sin duplicados y pases consultados en el servidor

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T075 · **Recorte:** no
- **Conducta:** El manejo de recibos de los productos y la aplicación de los pases en tiempo de
  ejecución.
- **Archivos:** `src/server/Services/Shop.luau`, `src/server/Services/Pen.luau`,
  `tests/server/Services/Shop.spec.luau`, `tests/fakes/FakeMarketplace.luau`
- **Escenarios:** E10, E17
- **Terminado cuando:**
  - Un solo ProcessReceipt, con un manejador por producto
  - Concede y anota el PurchaseId en el perfil en el mismo bloque, guarda, y responde
    PurchaseGranted cuando el guardado termina
  - El mismo recibo procesado dos veces entrega una sola vez
  - Con el jugador ausente o el perfil sin cargar responde NotProcessedYet
  - Un recibo de un escalón de Speed cuyo anterior no está comprado no se concede ni se marca; el
    botón no se ofrece
  - Manejadores: paquetes de monedas por Wallet, Calm Refill, Instant Repair junto al jugador y
    escalones de Speed
  - 2x Coins y Auto Collect se consultan con GetPassOwnershipAsync, exigen Owned y se aplican en
    tiempo de ejecución; con Auto Collect las monedas pasan al saldo sin pisar la placa
  - Cada compra entregada emite Purchased(session, productKey)
- **Verificación:** `lune run tools/check` completo; compra real de un producto con una cuenta de
  prueba en el lugar publicado

### R001-T077 · Ventana de escape y Second Chance

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T076 · **Recorte:** no
- **Conducta:** Sustituye el escape inmediato por la ventana de la spec cuando la carga lo merece.
- **Archivos:** `src/shared/Rules/EscapeRules.luau`, `src/server/Services/Trip.luau`,
  `src/server/Services/Carts.luau`, `tests/shared/Rules/EscapeRules.spec.luau`,
  `tests/server/Services/Trip.spec.luau`
- **Escenarios:** E18
- **Terminado cuando:**
  - EscapeRules.opensWindow(cargo, usedThisTrip) es cierto si alguna bestia es Rare o superior o
    tiene mutación y no se usó Second Chance en el viaje
  - Ventana de 5 s con la carga en su sitio y las barras detenidas; nadie puede capturar esa carga
    entretanto
  - Si el jugador pide la compra, la ventana dura hasta que se resuelve, con un máximo de 30 s
  - Con la compra dentro de la ventana, la carga queda dormida con Sleep a 50 y, con carro, la jaula
    con 50 de vida
  - Al cerrarse sin compra, la carga queda suelta
  - Un recibo que llega con la ventana cerrada se guarda en el perfil y se aplica solo en el
    siguiente escape que cumpla la condición, contando como el uso de ese viaje
  - Trip.setEscapeProtection impide el escape de la carga mientras esté activo
  - Si el jugador se desconecta con la ventana abierta y la compra en curso, la carga queda suelta y
    el recibo, al llegar, se guarda como Second Chance
- **Verificación:** `lune run tools/check` completo; recorrido en el lugar publicado con una
  bestia Rare

### R001-T078 · Pase VIP: etiqueta en el chat y +10 % de Speed y de producción

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T077, R001-T074 · **Recorte:** `vip`
- **Conducta:** El tercer bloque del orden de recorte.
- **Archivos:** `src/server/Services/Vip.luau`, `tests/server/Services/Vip.spec.luau`,
  `src/shared/Config/Shop.luau`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - El pase VIP existe en el universo de pruebas con su precio aprobado
  - Con el pase: etiqueta VIP en el chat, +10 % de Speed ganado en la caminadora y +10 % de
    producción
  - Se consulta en el servidor y se aplica en tiempo de ejecución
  - Con el servicio sin registrar, el resto de la tienda funciona igual
- **Verificación:** `lune run tools/check` completo

### R001-T079 · Tutorial de seis pasos

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T073 · **Recorte:** no
- **Conducta:** La primera sesión guiada, como una máquina de estados que escucha al resto del
  juego.
- **Archivos:** `src/shared/Rules/TutorialRules.luau`, `src/shared/Config/Tutorial.luau`,
  `src/server/CrossCutting/Tutorial.luau`, `src/client/Controllers/TutorialView.luau`,
  `tests/shared/Rules/TutorialRules.spec.luau`, `tests/server/CrossCutting/Tutorial.spec.luau`
- **Escenarios:** E01
- **Terminado cuando:**
  - Seis pasos en orden: capturar, entregar en brazos, cobrar e ir a la caminadora, entrenar 30 s,
    traer una bestia más rara con Calm y comprar una mejora
  - TutorialRules.next(step, event) avanza solo con el hecho que corresponde al paso
  - Los servicios de dominio no conocen al tutorial: escucha sus señales y usa sus funciones
    públicas
  - La bestia del paso 2 no puede escapar
  - Una flecha señala el destino de cada paso
  - Un jugador que ya lo terminó no lo vuelve a ver
  - Un jugador nuevo entrega su primera bestia en menos de 2 min
- **Verificación:** `lune run tools/check` completo; tres recorridos cronometrados con perfil
  nuevo en el teléfono

### R001-T080 · Analítica: embudo de la primera sesión, economía y eventos del viaje

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T079 · **Recorte:** no
- **Conducta:** Lo que hay que medir desde el primer día del lanzamiento.
- **Archivos:** `src/shared/Rules/AnalyticsMap.luau`, `src/server/CrossCutting/Analytics.luau`,
  `tests/shared/Rules/AnalyticsMap.spec.luau`, `tests/server/CrossCutting/Analytics.spec.luau`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Cada paso del tutorial emite su paso del embudo de entrada con LogOnboardingFunnelStepEvent
  - Cada cambio de Wallet emite LogEconomyEvent como fuente o sumidero, con su tipo de transacción
  - Eventos propios con campos: TripEnd (resultado y bioma), Breakout (bioma) y Rebirth (número)
  - En Studio no se llama al servicio de analítica: los eventos van a un registro local que las
    pruebas leen
  - Ningún evento lleva datos personales
- **Verificación:** `lune run tools/check` completo; eventos vistos en el panel de analítica tras
  jugar en el lugar publicado

### R001-T081 · Perfil con compras, escalón, Second Chance guardado y tutorial: migración y ensayo

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T080 · **Recorte:** no
- **Conducta:** Perfil versión 5.
- **Archivos:** `src/shared/Rules/ProfileRules.luau`, `src/server/Services/Persistence.luau`,
  `tests/shared/Rules/ProfileRules.spec.luau`, `tests/fixtures/profile-v4.json`
- **Escenarios:** E10
- **Terminado cuando:**
  - Migración de la versión 4 a la 5 con su prueba y su fixture
  - Identificadores de compras entregadas, con recorte a los 300 más recientes, escalón de Speed,
    Second Chance guardados y paso del tutorial se guardan y vuelven
  - Persistence.saveNow(session) devuelve si el guardado terminó, que es lo que espera el manejo de
    recibos
  - Migración ensayada en el universo de pruebas con un perfil del sprint anterior
- **Verificación:** `lune run tools/check` completo; recorrido en el lugar publicado

### R001-T082 · Panel de tienda, botón Second Chance e indicaciones del tutorial

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T074 · **Recorte:** no
- **Conducta:** Las pantallas de la tienda y de la primera sesión.
- **Archivos:** `src/client/UI/Panels/ShopPanel.luau`,
  `src/client/UI/Hud/SecondChanceButton.luau`, `src/client/UI/Hud/TutorialHint.luau`,
  `tests/client/UI/Panels/ShopPanel.spec.luau`
- **Escenarios:** E17, E18, E01
- **Terminado cuando:**
  - El panel de tienda muestra cada producto con su efecto y su precio leído de Roblox
  - La escalera de Speed muestra el escalón actual y ofrece solo el siguiente
  - El botón Second Chance aparece durante la ventana, con la cuenta atrás
  - Cada paso del tutorial muestra una indicación corta, sin bloquear el juego
  - Un pase ya comprado se muestra como activo
- **Verificación:** `lune run tools/check` completo; capturas en teléfono vertical y horizontal

### R001-T083 · Subir a Roblox los iconos y sonidos que pasan por moderación

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T082 · **Recorte:** no
- **Conducta:** Todo lo que Roblox revisa antes de mostrarlo se sube aquí, para que la moderación
  no bloquee el lanzamiento.
- **Archivos:** `src/shared/Config/Assets.luau`, `assets/`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Iconos de la interfaz, de los pases y de los productos, y los sonidos del juego, subidos bajo el
    grupo
  - Config.Assets tiene sus identificadores y ningún archivo de src/ usa un identificador suelto
  - Cada recurso está aprobado por la moderación o sustituido
  - Los archivos de origen están en assets/
- **Verificación:** Lista de recursos con su estado de moderación en la nota de la tarea

### R001-T084 · Cierre del sprint 6

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T078, R001-T081, R001-T083 · **Recorte:** no
- **Conducta:** Aplica la definición de terminado de sprint de la guía.
- **Archivos:** `specs/001-lanzamiento/acceptance-evidence.md`, `docs/rendimiento.md`
- **Escenarios:** E01, E10, E17, E18
- **Terminado cuando:**
  - Todas las tareas del sprint terminadas y la suite en verde en la rama principal
  - Protocolo de cuatro niveles hecho y anotado: solo en Studio, varios clientes en Studio, teléfono
    de referencia y lugar de pruebas publicado
  - Versión del sprint publicada en el universo de pruebas; migración ensayada si cambió el perfil
  - Medición de rendimiento en el teléfono de referencia anotada en docs/rendimiento.md y comparada
    con la del sprint anterior
  - Capturas PNG de las pantallas nuevas enviadas al usuario como archivo; sus correcciones entran
    como tareas del sprint siguiente
  - Defectos abiertos clasificados como bloqueantes o aplazados
  - Cada producto comprado una vez con una cuenta de prueba en el lugar publicado, y un recibo
    repetido a propósito
- **Verificación:** Entrada del sprint 6 en acceptance-evidence.md con la salida real de `lune run
  tools/check` completo y el recorrido de los cuatro niveles

---

## Sprint 7 · Acabado y lanzamiento

Hito `001·S7`, del 2026-12-30 a 2027-01-01. Al terminar:

- E01 a E18 con evidencia.
- Experiencia publicada y vigilada a los 15 min, a la hora y a las 24 h.

| Línea | Tareas, en orden |
|---|---|
| A | R001-T085, R001-T087, R001-T088 (`coleccion`), R001-T089, R001-T097 |
| B | R001-T090, R001-T091, R001-T092, R001-T093 |
| C | R001-T086 (usuario), R001-T094 (`coleccion`), R001-T095, R001-T096, R001-T098 |

Los pasos de estas tareas se escriben en `plan-s7.md`, en R001-T085.

### R001-T085 · Plan detallado del sprint 7

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T084 · **Recorte:** no
- **Conducta:** Escribe, con superpowers:writing-plans, los pasos de cada tarea del sprint 7:
  pruebas con sus valores, firmas exactas y comandos. Parte de lo que dejó el sprint anterior y de
  las decisiones tomadas.
- **Archivos:** `specs/001-lanzamiento/plan-s7.md`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - plan-s7.md tiene, por cada tarea del sprint, sus archivos, sus interfaces y sus pasos con
    casillas
  - Cada valor numérico viene de la spec o queda anotado como valor de partida en Config
  - Los tres desarrolladores lo leyeron y el alcance del sprint queda fijado
  - Lista de defectos aplazados de los sprints 1 a 6 repartida entre arreglar antes de publicar y
    dejar para después
- **Verificación:** Autorrevisión de writing-plans hecha: cobertura de la spec, pasos sin
  ambigüedad y nombres coherentes con los sprints anteriores

### R001-T086 · Universo de producción y cuestionario de madurez

- **Línea:** C · **Dueño:** usuario · **Depende de:** R001-T085 · **Recorte:** no
- **Conducta:** El usuario crea lo que hace falta para publicar de verdad.
- **Archivos:** `docs/entorno.md`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Universo de producción creado bajo el grupo, con su lugar; identificadores anotados en
    docs/entorno.md
  - Clave de Open Cloud de usuario con permiso sobre el universo de producción, guardada como
    secreto del entorno production de GitHub
  - Cuestionario de madurez de la experiencia completado
  - Servidores de 8 jugadores configurados en el lugar de producción
  - «Studio Access to API Services» desactivado en producción
- **Verificación:** docs/entorno.md con los identificadores de producción y sin ningún secreto

### R001-T087 · Contratos del sprint 7: acciones, claves de estado, tipos y módulos

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T085 · **Recorte:** no
- **Conducta:** Declara primero todo lo que comparten las tareas del sprint, para que después cada
  una toque solo sus archivos: acciones de red con su esquema, claves de estado, tipos, y el
  registro de los módulos y pantallas nuevos como esqueletos.
- **Archivos:** `src/shared/Infra/Net/Actions.luau`, `src/shared/Infra/StateKeys.luau`,
  `src/shared/Types/`, `src/server/Main.server.luau`, `src/client/Main.client.luau`,
  `src/client/UI/App.luau`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Acción ClaimCollectionReward declarada
  - Clave de estado collection
  - Tipo Profile con los campos del perfil versión 6
  - Cada módulo y cada pantalla nuevos existen como esqueleto registrado y el juego arranca sin
    errores
  - ServerContext y ClientContext incluyen los módulos nuevos, tipados
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores en la consola

### R001-T088 · Colección: registro, recompensa por bioma y guardado

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T087 · **Recorte:** `coleccion`
- **Conducta:** El segundo bloque del orden de recorte.
- **Archivos:** `src/shared/Rules/CollectionRules.luau`, `src/server/Services/Collection.luau`,
  `src/shared/Rules/ProfileRules.luau`, `src/server/Services/Persistence.luau`,
  `tests/shared/Rules/CollectionRules.spec.luau`, `tests/server/Services/Collection.spec.luau`,
  `tests/fixtures/profile-v5.json`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Cada especie y cada mutación entregadas quedan anotadas en el perfil
  - Completar las cuatro especies de un bioma permite cobrar una recompensa de monedas, una sola vez
    por bioma
  - isComplete(collection) es cierto con las doce especies; las Legendary y las mutaciones no
    cuentan
  - Migración de la versión 5 a la 6 con su prueba y su fixture; las bestias ya en el corral cuentan
    para la colección
  - Con el servicio sin registrar, el resto del juego funciona igual
- **Verificación:** `lune run tools/check` completo

### R001-T089 · Balance final y tablas de precios en monedas

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T087 · **Recorte:** no
- **Conducta:** Ajuste final de números contra las metas de ritmo de la spec.
- **Archivos:** `src/shared/Config/Economy.luau`, `src/shared/Config/Upgrades.luau`,
  `src/shared/Config/Rebirth.luau`, `src/shared/Config/Treadmill.luau`,
  `src/shared/Config/Trip.luau`, `tests/balance/`, `docs/balance.md`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - La simulación cumple: primera mejora antes de 3 min, primer renacimiento hacia el minuto 15,
    segundo hacia el 40, Swamp tras el primero y Canyon tras el tercero
  - Cada renacimiento tarda más que el anterior hasta el último que quede en el alcance
  - Ningún paquete de monedas compra de golpe más que el coste del renacimiento siguiente del
    jugador medio
  - Cada cambio de número queda anotado con su motivo en docs/balance.md
- **Verificación:** `lune run tools/check` completo

### R001-T090 · Rendimiento en el teléfono de referencia

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T087 · **Recorte:** no
- **Conducta:** Mide y arregla lo que impida los 30 fotogramas por segundo.
- **Archivos:** `src/server/Services/World.luau`, `src/client/Controllers/BeastView.luau`,
  `src/client/Controllers/PenView.luau`, `src/client/Controllers/CartView.luau`,
  `docs/rendimiento.md`
- **Escenarios:** E11
- **Terminado cuando:**
  - Con 8 jugadores, un viaje de vuelta desde el bioma más lejano del alcance se mantiene en 30
    fotogramas por segundo o más en el teléfono de referencia
  - Ningún fotograma de más de 100 ms durante el viaje
  - La memoria de Luau no crece tras 10 min de partida
  - Cada sistema aparece con su etiqueta en el MicroProfiler y ninguno pasa de 1,5 ms en el teléfono
  - Medición anotada en docs/rendimiento.md, con lo que se arregló
- **Verificación:** Sesión de 10 min con 8 jugadores medida con MicroProfiler y la consola de
  desarrollador

### R001-T091 · Sonido y efectos finales

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T090 · **Recorte:** no
- **Conducta:** El repaso sonoro y de efectos de todo el juego.
- **Archivos:** `src/client/Controllers/Audio.luau`, `src/client/Controllers/Effects.luau`,
  `src/shared/Config/Sounds.luau`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Suenan: ronquido, tropiezo, bestia inquieta, rabieta de escape, captura, entrega, cobro de
    monedas, caminadora, renacimiento y compra
  - Música de fondo con volumen propio, y un ajuste para silenciar música y efectos por separado
  - Los efectos cosméticos corren solo en el cliente y se reciclan
- **Verificación:** `lune run tools/check` completo; recorrido completo en el teléfono con sonido

### R001-T092 · Teclado y mando

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T091 · **Recorte:** no
- **Conducta:** El juego se puede jugar entero sin pantalla táctil.
- **Archivos:** `src/client/Controllers/Input.luau`, `tests/client/Controllers/Input.spec.luau`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Capture, Sprint y Calm tienen tecla y botón de mando, y cada botón de pantalla muestra el que
    corresponde al dispositivo en uso
  - Todos los paneles se recorren y se cierran con teclado y con mando, con el foco siempre visible
- **Verificación:** `lune run tools/check` completo; recorrido completo con teclado y con mando

### R001-T093 · Repaso de autoridad: cada rechazo de E09 con su prueba

- **Línea:** B · **Dueño:** equipo · **Depende de:** R001-T092 · **Recorte:** no
- **Conducta:** Recorre todas las acciones de red y comprueba que ninguna acepta lo que no debe.
- **Archivos:** `tests/security/`, `src/server/Services/NetRouter.luau`
- **Escenarios:** E09
- **Terminado cuando:**
  - Una prueba por acción de Infra/Net/Actions con: argumentos de tipo erróneo, fuera de rango,
    desde lejos, sobre algo ajeno y repetida
  - Entregar desde lejos, capturar con los brazos ocupados, entrenar en la caminadora de otro,
    cobrar el corral de otro y comprar sin saldo dejan el estado igual
  - Cien peticiones por segundo de la misma acción no cambian el estado más que una dentro del
    límite
  - Cada rechazo queda contado por motivo, sin datos personales
- **Verificación:** `lune run tools/check` completo; sesión con un cliente modificado en el lugar
  publicado

### R001-T094 · Panel de colección

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T087 · **Recorte:** `coleccion`
- **Conducta:** Sale con el servicio de colección.
- **Archivos:** `src/client/UI/Panels/CollectionPanel.luau`,
  `tests/client/UI/Panels/CollectionPanel.spec.luau`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Muestra cada especie por bioma, conseguida o en silueta, y cada mutación con su probabilidad
  - Muestra el progreso por bioma y el botón de cobrar la recompensa cuando toca
- **Verificación:** `lune run tools/check` completo; capturas en teléfono vertical y horizontal

### R001-T095 · Repaso final de la interfaz

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T087 · **Recorte:** no
- **Conducta:** Todas las pantallas, una por una, contra el anti-objetivo de la interfaz plana.
- **Archivos:** `src/client/UI/`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Cada pantalla y cada elemento del HUD tiene textura, estados de pulsación y de foco, animación y
    efectos
  - Nada queda tapado por el recorte de la pantalla ni por los controles de Roblox, en teléfono
    vertical y horizontal, tableta y PC
  - Las correcciones del usuario a las capturas de los sprints 1 a 6 están aplicadas o respondidas
  - Todo el texto del jugador sale de una sola tabla y está en inglés de EE. UU.
- **Verificación:** `lune run tools/check` completo; capturas de todas las pantallas en los cuatro
  tamaños, enviadas al usuario

### R001-T096 · Página del juego, traducción automática y búsqueda del nombre

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T095, R001-T086 · **Recorte:** no
- **Conducta:** Lo que ve alguien antes de entrar.
- **Archivos:** `docs/lanzamiento.md`, `assets/page/`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - Icono y tres miniaturas hechos con escenas reales del juego, subidos y aprobados por la
    moderación
  - Descripción en inglés que nombra solo lo que el juego tiene
  - Traducción automática activada para español y portugués
  - Búsqueda de «Don't Wake the Beast» repetida dentro de Roblox y su resultado anotado; si hay un
    juego con ese nombre, el usuario decide antes de publicar
  - Todo queda descrito en docs/lanzamiento.md
- **Verificación:** Página del universo de producción revisada por el usuario

### R001-T097 · Evidencia de aceptación E01 a E18

- **Línea:** A · **Dueño:** equipo · **Depende de:** R001-T093, R001-T092, R001-T095 · **Recorte:** no
- **Conducta:** Recorre los dieciocho escenarios en el lugar de pruebas publicado y anota el
  resultado de cada uno.
- **Archivos:** `specs/001-lanzamiento/acceptance-evidence.md`
- **Escenarios:** E01, E02, E03, E04, E05, E06, E07, E08, E09, E10, E11, E12, E13, E14, E15, E16, E17, E18
- **Terminado cuando:**
  - E01 a E18 con PASA, PARCIAL o FALLA y su evidencia; los escenarios de un bloque recortado quedan
    anotados como fuera del alcance
  - Los ocho invariantes de la spec comprobados, cada uno con la prueba que lo cubre
  - Protocolo de cuatro niveles hecho sobre la versión candidata
- **Verificación:** acceptance-evidence.md completo; `lune run tools/check` completo sobre la
  versión candidata

### R001-T098 · Publicar y vigilar el lanzamiento

- **Línea:** C · **Dueño:** equipo · **Depende de:** R001-T097, R001-T096 · **Recorte:** no
- **Conducta:** La apertura al público. Solo se ejecuta cuando el usuario la pide.
- **Archivos:** `src/shared/Config/Shop.luau`, `docs/lanzamiento.md`, `docs/entorno.md`
- **Escenarios:** ninguno
- **Terminado cuando:**
  - El usuario pide publicar en el chat para esta ejecución
  - Pases y productos creados en el universo de producción con los precios aprobados, y sus
    identificadores en Config.Shop
  - Migraciones ensayadas, plan de reversión escrito y un desarrollador disponible las dos horas
    siguientes
  - Versión candidata publicada en producción y experiencia abierta al público
  - Revisión a los 15 min, a la hora y a las 24 h: errores de servidor y de cliente, fallos de
    guardado, embudo de entrada y compras con error
  - Si los fallos de guardado pasan del 1 % de las sesiones, se revierte a la versión anterior
- **Verificación:** Entrada de lanzamiento en docs/lanzamiento.md con la hora de publicación y las
  tres revisiones
