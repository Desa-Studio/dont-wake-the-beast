# 03 - Arquitectura y patrones (Luau, servidor, cliente y UI)

Fecha de la investigación: 2026-12-11. Convención: "Confirmado" = visto en una fuente abierta en esta sesión
(con fecha y estado de mantenimiento). "Criterio propio" = mi juicio. "Sin verificar en fuente" = no pude abrirlo.

## Resumen

- Estructura: un único `Script` de servidor y un único `LocalScript` de cliente que arrancan un **ciclo de vida
  propio de ~60 líneas** (`init(ctx)` → `start()`), con una lista ordenada y explícita de módulos. Sin Knit ni
  framework: Knit está archivado y su autor ya no lo recomienda.
- Capas con dependencias en un solo sentido: `Types/Config` → `Rules` (puras) → `Infra` → `Services/Controllers`
  → `CrossCutting` (tutorial, analítica, misiones, que solo escuchan). Un script de CI comprueba el sentido.
- Reglas del juego (sueño, daño, economía, máquinas de estado) como funciones puras en `shared/Rules`, testeables
  sin Roblox. El contenido (criaturas, biomas, mejoras) son tablas tipadas validadas al arrancar.
- ECS: **no**. Con 8-12 jugadores y decenas de criaturas, servicios simples bastan; jecs sigue marcado beta (1.0.15,
  2-dic-2026) y con cambios de comportamiento.
- Estado: por jugador, `Charm` + `charm-sync` (átomos con deltas por jugador) detrás de una interfaz propia; mundo
  (criaturas, carros): Instances + Attributes + tags, replicando **parámetros** (inicio y tasa de drenaje) y no el
  valor del medidor cada tick.
- Ciclo de vida: `Trove` + `Signal` (RbxUtil), `task` en lugar de Promises, un objeto `PlayerSession` por jugador.
- UI: **react-lua** (mantenido, lo conoce la IA) con un sistema de diseño mínimo de primitivas y tokens de tema.
  Vide es el segundo; Fusion queda fuera.

## Arquitectura recomendada

### Diagrama de capas

```
src/
  shared/                       (ReplicatedStorage.Shared)
    Types/        tipos y aliases                                  [capa 0]
    Config/       tablas de contenido + Validate.luau              [capa 1]
    Rules/        lógica pura: SleepRules, CartRules, EconomyRules,
                  CreatureFsm, CartFsm, UpgradeRules               [capa 2]
    Infra/        Signal, Trove, Log, Net (wrapper), StateSync     [capa 3]
  server/
    Main.server.luau          arranque: lista ordenada de servicios
    Services/                 PlayerSession, Persistence, Creature,
                              Cart, Base, Economy, Biome, Shop     [capa 4]
    CrossCutting/             Tutorial, Analytics, Quests          [capa 5]
  client/
    Main.client.luau          arranque: lista ordenada de controllers
    Controllers/              Input, Camera, Effects, Cart, Audio  [capa 4]
    State/                    átomos de solo lectura (ClientState)
    UI/                       Theme, Primitives/, Hud/, Panels/    [capa 4]
    CrossCutting/             TutorialUi, AnalyticsClient          [capa 5]
```

Flujo: acción del jugador → remoto validado (servicio) → `Rules` calculan el siguiente estado (función pura) →
servicio aplica el resultado y emite una señal de dominio → `StateSync`/Instances replican → cliente lee átomos →
UI reacciona. Tutorial, analítica y misiones solo se suscriben a señales de dominio.

### Reglas numeradas (cada una comprobable en revisión o por script)

1. **Un solo punto de entrada por lado.** `Main.server.luau` y `Main.client.luau` son los únicos `Script`/
   `LocalScript` con código ejecutable. Todo lo demás son `ModuleScript`. Comprobable: el script de CI cuenta
   archivos `*.server.luau`/`*.client.luau` (debe ser 1 y 1, más los de tests si existen).
2. **Ciclo de vida explícito.** Todo servicio/controller devuelve una tabla con `init(ctx)` y `start()`. `init` solo
   guarda dependencias y crea estado interno (no yield, no conecta eventos de Roblox); `start` conecta eventos y
   arranca bucles. El arranque llama `init` a todos y después `start` a todos, en el orden de la lista.
3. **Dependencias por `ctx`, no por `require` entre servicios.** Un servicio no hace `require` de otro servicio;
   recibe sus dependencias en `init(ctx)`, tipadas. Esto elimina los ciclos de `require` por construcción y deja
   los servicios sustituibles en tests. Sí se permite `require` de `Types`, `Config`, `Rules` e `Infra`.
4. **Sentido único de capas.** Una capa solo importa capas de número menor (o iguales en la misma carpeta sin
   ciclos). `Rules` no importa nada de capa ≥3. `CrossCutting` importa dominio; el dominio nunca importa
   `CrossCutting`. Un script de CI lee los `require(...)` y falla si se viola el orden.
5. **`Rules` no toca el motor.** Prohibido en `shared/Rules` y `shared/Config`: `game`, `workspace`, `Instance`,
   `task`, `os.clock`, `Random.new` sin semilla inyectada, `Vector3`/`CFrame` (usar números y tablas). El tiempo y el
   azar entran como parámetros. Comprobable por búsqueda de texto.
6. **Un único dueño de cada dato.** Cada pieza de estado (coins, creatura, carro) tiene un servicio dueño que es el
   único que la modifica; los demás piden cambios por su API pública (`Economy.spend(session, cost)`).
7. **Eventos de dominio como señales tipadas del servicio dueño**, no un bus global. Se nombran en pasado
   (`CreatureDelivered`, `CartBroke`). Los consumidores transversales se conectan en su propio `start()`.
8. **Los handlers de señales no ceden ni lanzan hacia el emisor.** Un handler que necesite esperar usa
   `task.spawn`. Una señal nunca se emite dentro de un bucle sobre una colección que el handler pueda modificar.
9. **Los remotos solo entran por una capa `Net`** (la define el agente de redes) y cada handler valida tipo,
   rango, propiedad y estado antes de llamar al servicio. Los servicios no saben que existe un remoto.
10. **Contenido en datos, validado al arrancar.** Nada de números mágicos de balance dentro de servicios: viven en
    `Config/*.luau` con tipo exportado, y `Config/Validate.luau` falla el arranque (en servidor) con un mensaje
    claro si falta o es inválido un campo.
11. **Todo `Connection`, hilo, `Instance` creado y tween tiene dueño y se limpia** vía `Trove` (regla 14).
12. **Sin estado global oculto.** Un módulo no guarda tablas mutables a nivel de módulo salvo que sea un servicio
    registrado en el arranque. Las utilidades (`Infra`) son funciones puras o clases con instancia explícita.
13. **Tamaño**: módulo ≤ 400 líneas, función ≤ 60. Un módulo que crece se parte por responsabilidad. Lo hace
    cumplir el script de CI (aviso a 300, error a 500). Es la defensa contra los "god modules".
14. **Un objeto `PlayerSession` por jugador** posee un `Trove`; los servicios cuelgan su estado por jugador de la
    sesión y se limpian al destruirla (ver ciclo de vida más abajo).
15. **Estado de la UI no se duplica.** La UI lee átomos de solo lectura y envía intenciones a controllers; nunca
    calcula reglas de juego ni guarda copias de coins/medidor.
16. **Nada de `Instance.new` fuera de `UI/Primitives` y de fábricas de mundo/efectos** (regla de UI, ver abajo).

### Ciclo de vida (ejemplo mínimo, ~40 líneas; la lista es el único "registro")

```luau
--!strict
-- server/Main.server.luau
local ServerScriptService = game:GetService("ServerScriptService")
local Services = ServerScriptService.Server.Services
local CrossCutting = ServerScriptService.Server.CrossCutting

type Lifecycle = {
	name: string,
	init: (ctx: any) -> (),
	start: () -> (),
}

-- Order matters: infra first, domain next, cross-cutting last.
local modules: { Lifecycle } = {
	require(Services.Persistence),
	require(Services.PlayerSession),
	require(Services.Economy),
	require(Services.Creature),
	require(Services.Cart),
	require(Services.Base),
	require(Services.Biome),
	require(Services.Shop),
	require(CrossCutting.Tutorial),
	require(CrossCutting.Analytics),
}

local ctx = {} -- filled by name: ctx.Economy = module
for _, m in modules do
	ctx[m.name] = m
end

for _, m in modules do
	local ok, err = pcall(m.init, ctx)
	if not ok then error(`init {m.name} failed: {err}`) end
end
for _, m in modules do
	task.spawn(function()
		local ok, err = pcall(m.start)
		if not ok then warn(`start {m.name} failed: {err}`) end
	end)
end
```

Nota (criterio propio): `ctx: any` es el atajo para empezar; la mejora recomendada es un tipo `ServerContext`
con un campo por servicio, definido en `Types/`, para que el análisis estricto compruebe cada dependencia.

### Plantilla de servicio de servidor

```luau
--!strict
-- server/Services/Economy.luau
local Shared = game:GetService("ReplicatedStorage").Shared
local EconomyRules = require(Shared.Rules.EconomyRules)
local Signal = require(Shared.Infra.Signal)
local Types = require(Shared.Types)

local Economy = {}
Economy.name = "Economy"

-- Public events (past tense, typed).
Economy.CoinsSpent = Signal.new() :: Signal.Signal<Player, number, string>

local ctx: { Session: any, Persistence: any } -- dependencies, set in init

function Economy.init(context)
	ctx = context
end

function Economy.start()
	-- connect Roblox events and start loops here, never in init
	task.spawn(function()
		while true do
			task.wait(1)
			-- only call into rules; no balance math in the service
		end
	end)
end

-- Public API: validate, ask the rules, apply, emit.
function Economy.spend(session: Types.PlayerSession, cost: number, reason: string): boolean
	local result = EconomyRules.trySpend(session.data.coins, cost)
	if not result.ok then
		return false
	end
	session.data.coins = result.coins
	Economy.CoinsSpent:Fire(session.player, cost, reason)
	return true
end

return Economy
```

### Plantilla de módulo de reglas puras

```luau
--!strict
-- shared/Rules/SleepRules.luau  (no Roblox services, no os.clock, no Random without a seed)
local SleepRules = {}

export type SleepParams = {
	drainPerSecond: number,
	bumpPenalty: number,
	wakeThreshold: number, -- meter <= this => awake
}

export type SleepState = { meter: number, atTime: number }

-- Meter is a pure function of (state, now, bumps): same input => same output.
function SleepRules.meterAt(state: SleepState, now: number, params: SleepParams, bumpsSince: number): number
	local drained = (now - state.atTime) * params.drainPerSecond + bumpsSince * params.bumpPenalty
	return math.max(0, state.meter - drained)
end

function SleepRules.isAwake(meter: number, params: SleepParams): boolean
	return meter <= params.wakeThreshold
end

return SleepRules
```

Máquina de estados como función pura (criterio propio, patrón recomendado):

```luau
--!strict
-- shared/Rules/CreatureFsm.luau
export type State = "Sleeping" | "Carried" | "Awake" | "Escaped" | "Delivered"
export type Event = "Loaded" | "Woke" | "Escaped" | "Caught" | "Delivered"

local transitions: { [State]: { [Event]: State } } = {
	Sleeping = { Loaded = "Carried" },
	Carried = { Woke = "Awake", Delivered = "Delivered" },
	Awake = { Escaped = "Escaped" },
	Escaped = { Caught = "Carried" },
}

local CreatureFsm = {}
function CreatureFsm.next(state: State, event: Event): State?
	local row = transitions[state]
	return row and row[event] -- nil => illegal transition, caller rejects it
end
return CreatureFsm
```

### Dónde enganchar tutorial, analítica y misiones (pregunta 2)

Cada servicio de dominio expone señales de hecho (`Creature.Loaded`, `Creature.Delivered`, `Cart.Broke`,
`Economy.CoinsSpent`, `Shop.Purchased`, `Biome.Unlocked`). Los módulos de `CrossCutting` se conectan a ellas en
`start()` y solo leen o llaman API públicas. Ventaja frente al bus síncrono de la versión anterior: los tipos
de cada evento viven junto a su emisor, el análisis estático los comprueba, y no hay un canal global
donde cualquier cosa emita cualquier cosa. El tutorial es una máquina de estados por jugador
(`TutorialRules`, pura) alimentada por esas señales; la analítica traduce señal → evento en una tabla.

### Qué comprueba el script de arquitectura (CI)

- Un `Main.*` por lado; ningún `Script` extra.
- Grafo de `require` sin ciclos y respetando el orden de capas (regla 4).
- Prohibiciones de texto en `Rules/Config` (regla 5) y `Instance.new` fuera de las carpetas permitidas (16).
- Tamaño de módulo (13). Cada archivo `Rules/*.luau` tiene su `*.spec.luau`.
- Plantilla: todo servicio exporta `name`, `init`, `start` y empieza con `--!strict`.
Herramienta concreta: la decide el agente de tooling (un script de Luau o de Node que analice texto es suficiente;
sin verificar en fuente qué linter ya soporta reglas de capas).

## Librerías recomendadas

| Necesidad | Librería | Versión / última fecha | Por qué | Riesgo |
| --- | --- | --- | --- | --- |
| Ciclo de vida / carga | Propio (~60 líneas) | n/a | Control total, sin dependencia, orden explícito | Hay que mantenerlo (mínimo) |
| Limpieza | `Trove` (RbxUtil) | 1.8.0 (módulo; fecha de release sin verificar) | Del autor de Knit, API pequeña, conocida por la IA | Bajo |
| Señales | `Signal` (RbxUtil) | 2.0.3 | Mismo paquete que Trove; alternativa GoodSignal | Bajo; verificar rendimiento con muchos listeners |
| Estado por jugador | `Charm` + `charm-sync` | Repo con 135 commits, v0.11 citado en el README; sin releases publicados en GitHub; fecha **sin verificar** | Átomos reactivos con deltas y filtrado por jugador | **Medio**: mantenimiento incierto, fue pensado para roblox-ts |
| UI | `react-lua` (jsdotlua) | v17.2.1, publicada el 04-dic (año no mostrado, presumo 2026) | Mantenida, usada por la propia Roblox, la IA la conoce | Medio: curva y coste de reconciliación |
| ECS | jecs (NO usar) | 1.0.15 beta, 2-dic-2026 | n/a para este juego | n/a |
| Datos/redes | Otros agentes | n/a | Fuera de mi etapa | n/a |

Notas: `Loader` de RbxUtil 2.0.0 existe, ver "Alternativas". `Promise` **no** aparece en el README de RbxUtil que abrí.
Si el agente de redes elige una librería que devuelve promesas, se adopta solo en esa frontera.

## Patrones a usar y a evitar

### Usar

1. **Funcional core / shell imperativo.** `Rules` (puro) calcula; el servicio (shell) lee del motor, llama a la
   regla y escribe el resultado. Los tests unitarios solo cubren `Rules` y `Config.Validate`.
2. **Medidor de sueño como función del tiempo, no como bucle.** El servidor guarda `{meter, atTime, drainRate}` y
   solo lo reescribe en eventos (carga, golpe, cambio de pendiente). El cliente calcula el medidor visible con el
   mismo `SleepRules.meterAt` y la hora de servidor. Esto evita replicar por tick y ahorra ancho de banda móvil.
   El servidor revisa "¿despierta?" con un único bucle de 5-10 Hz sobre carros cargados (criterio propio).
3. **Máquinas de estado puras** para criatura (`Sleeping/Carried/Awake/Escaped/Delivered`) y carro
   (`Intact/Damaged/Broken`). Una transición ilegal devuelve `nil` y el servicio la rechaza (útil también contra
   exploits).
4. **Estrategia por configuración.** `Config/Creatures.luau` define parámetros por tipo (`sleepDrain`, `wakeDamage`,
   `coinsPerSecond`, `rarity`, `canMutate`); un comportamiento distinto se escoge con un campo (`escapeBehavior =
   "Flee" | "Charge"`) que apunta a una función en una tabla registro, no con subclases.
5. **Fábrica/registro de tipos de criatura**: `CreatureRegistry.get(id)` devuelve definición validada; añadir una
   criatura es añadir una entrada de datos y su modelo, sin tocar servicios.
6. **Observer con señales tipadas** (reglas 7-8) para efectos transversales.
7. **Economía calculada bajo demanda**: `coins = stored + rate * (now - lastSettle)`; se "liquida" en eventos
   (entrega, compra, salida). Evita un bucle por criatura cada segundo y simplifica el cálculo offline.
8. **Objeto por sesión** (`PlayerSession`) con `Trove`; todo lo que es "por jugador" cuelga de él.
9. **Pooling solo en cliente y efectos** (partículas de golpe, números flotantes, sonidos): reutilizar Instances
   con un pool simple. En servidor, no empezar con pooling; solo si el perfil lo pide (perfilado: otro agente).
10. **Etiquetas de CollectionService como contrato mundo↔código**: `Creature`, `CartSlot`, `Pen`, `BiomeGate`,
    `Pickup`. Un servicio/controller usa `CollectionService:GetInstanceAddedSignal` y procesa también los ya
    existentes (`GetTagged`). Cada etiqueta tiene un propietario en el código y una línea en la lista de reglas.

### Evitar

- **Herencia profunda** (`Creature → Sleeper → Wild → Rare...`). Composición: datos + funciones.
- **Módulos dios** (`GameService`, `Utils` de 2000 líneas, el kit de UI de 4300 líneas de antes). Regla 13.
- **Singletons con estado oculto** accedidos con `require` desde cualquier sitio. Dependencias por `ctx` (regla 3).
- **Bus de eventos global síncrono y sin tipos.** Señales por dominio.
- **Bucles `while true` por entidad.** Uno por servicio, sobre colecciones.
- **Reglas dentro de handlers de remotos o de la UI.**
- **Promises por defecto.** Complican trazas y limpieza; `task.spawn`/`task.delay` bastan.
- **Replicar el medidor cada tick** o poner valores calculados en Attributes por frame.
- **`Instance.new` suelto en la UI** (regla 16); `WaitForChild` encadenado en lugar de tags/atributos.

### Ciclo de vida y limpieza (pregunta 6)

- **Trove** (RbxUtil 1.8.0) para conexiones, Instances, hilos y tweens; `trove:Add(...)`, `trove:Destroy()` al terminar.
  Janitor y Maid son equivalentes; no hay motivo para dos. Elijo Trove por ser del mismo paquete que Signal.
- **Signal** de RbxUtil. GoodSignal/LemonSignal serían válidos (sin verificar en fuente cuál es más rápido hoy).
- **PlayerSession**: se crea en `Players.PlayerAdded` **y** para `Players:GetPlayers()` ya presentes al hacer `start`;
  contiene `player`, `data` (perfil), `trove`, `loaded: boolean`. En `PlayerRemoving`: marcar `closing`, liquidar
  economía, guardar, `trove:Destroy()`, quitar de la tabla. Si un jugador sale con una criatura en el carro, el
  servicio de criatura decide la regla (devolver al mundo como "Escaped" o perderla); hay que decidirla (ver dudas).
- **BindToClose**: recorrer todas las sesiones y guardarlas en paralelo con `task.spawn` + un contador, esperando a
  que terminen o hasta ~25 s (el límite real de Roblox es 30 s; cifra sin verificar en fuente en esta sesión). La
  persistencia concreta es del agente de datos.
- **Coroutines/`task`**: `task.spawn` para trabajo independiente, `task.defer` para emitir señales sin reentrada,
  `task.delay` para temporizadores. Guardar el hilo en el `Trove` si debe cancelarse (`trove:Add(task.delay(...))`).

## Estado y replicación (pregunta 5)

**Por jugador (coins, mejoras, inventario de criaturas, biomas desbloqueados, tutorial): `Charm` + `charm-sync`**, detrás de una
interfaz propia `PlayerStateSync` (`publish(session, key, value)`) para poder cambiarla sin tocar servicios. Razones:
fuente confirmada de que charm-sync envía deltas, soporta señales por jugador (`addSignalsToClient`,
`removeClient`) y se conecta a cualquier transporte (`server.connect`); en el cliente un átomo es una fuente de verdad
que React o cualquier consumidor puede leer. Riesgo: la página de GitHub no muestra releases ni fechas; hay que verificar
que el paquete Wally `littensy/charm-sync` esté al día y que funcione desde Luau puro.
*Plan B si falla en la primera semana:* replicación propia de ~150 líneas (snapshot inicial + delta por clave por
RemoteEvent), que es lo que charm-sync hace en esencia.

**Mundo (criaturas, carros): Instances + Attributes + tags, sin librería.** El servidor crea o mueve el modelo (Roblox lo
replica), y escribe pocos atributos escalares (`State` como enum string, `OwnerUserId`, `SleepStart`, `SleepDrain`,
`Hp`). La UI de cada carro y el efecto de cada criatura los leen con `GetAttributeChangedSignal`. Motivo: es el
mecanismo nativo, funciona con streaming, y son pocos campos. Ojo: los Attributes solo admiten tipos simples y cada
cambio se replica; por eso solo cambian en eventos (regla del medidor-función-del-tiempo).

Descartado como principal: ReplicaService (selectivo y probado, documentación abierta, pero la página no indica fecha de
última actualización ni sucesor; **sin verificar su mantenimiento**), Reflex (sin verificar en fuente; pensado para roblox-ts+Rodux style),
remotos a mano para todo (más código y más errores para la IA).

## UI y cliente (pregunta 8)

### Recomendación: react-lua para HUD y paneles

Confirmado: el repo `jsdotlua/react-lua` publicó v17.2.1 el 04-dic (año no visible en la página; presumo 2026) y v17.2.0
el 27-sep, con 17 incidencias abiertas: parece activo. Criterio propio (resumen de por qué gana): (1) los agentes
de IA producen código React con muchísimo más acierto que Solid-like o Fusion; (2) la propia Roblox y muchos plugins
lo usan, lo que reduce riesgo de abandono; (3) los hooks son un modelo conocido por cualquier desarrollador web.
Su coste (curva, pesos de reconciliación) es aceptable en un HUD de pocas decenas de componentes si se respetan estas
reglas:

1. Valores que cambian por frame (medidor de sueño, barras, números de coins) usan **bindings** (`React.createBinding`)
   o se escriben directamente en una Instance desde un controller, **nunca `setState` por frame**.
2. El estado del juego entra por un hook propio `useAtom(atom)` (suscripción a un átomo de Charm con `useState` +
   `useEffect`). El hook se escribe una vez (10-15 líneas); no depender de un paquete `react-charm` para Luau
   (solo vi `@rbxts/react-charm` para roblox-ts; **sin verificar** que exista equivalente Luau).
3. Los componentes no importan servicios ni remotos: reciben props de un "contenedor" que llama a un controller de
   cliente (`CartController.requestRelease()`).
4. Estructura: `UI/Theme.luau` (tokens: colores, tamaños en `UDim2`/escala, fuentes, radios, tiempos de animación),
   `UI/Primitives/` (Frame, Button, Label, Panel, ProgressBar, Icon; máx. ~12, cada uno ≤ 150 líneas; son los únicos
   que llaman `Instance.new` indirectamente vía React), `UI/Hud/` (CoinsBadge, SleepMeter, CartStatus, CatchPrompt),
   `UI/Panels/` (Shop, Upgrades, Biomes, Tutorial). El kit **no** crece sin una incidencia; si hace falta un
   componente nuevo, se compone a partir de primitivas.
5. Móvil primero: diseñar a 360-400 px de ancho lógico, zonas seguras (`GuiService:GetGuiInset`, `IgnoreGuiInset`
   y márgenes), objetivos táctiles ≥ 44 px, nada que dependa de hover. Detalle de rendimiento: otro agente.
6. Estados visuales (hover/press/focus/animaciones) viven en el primitivo, no en cada pantalla (preferencia del
   equipo: la UI nunca es plana).

### Controllers de cliente

`InputController` (traduce `ContextActionService`/táctil en acciones abstractas `Action.Interact`, `Action.Release`),
`CameraController`, `EffectsController` (suscrito a cambios de estado y a atributos; pooling de VFX), `CartController`
(estado local del carro que arrastro, predicción visual del medidor), `AudioController`. Misma plantilla `init/start`
y mismo árbol de capas. Los controllers no se llaman entre sí salvo por `ctx`. Se comunican con la UI mediante
átomos de lectura y funciones de intención.

## Alternativas consideradas

| Decisión | Elegida | Subcampeona | Por qué perdió la subcampeona |
| --- | --- | --- | --- |
| Estructura | Lifecycle propio | `Loader` de RbxUtil 2.0.0 | Valida y funciona, pero esconde el orden (carga por carpeta/predicado) y añade una dependencia; el orden explícito ayuda a revisar. Aceptable como Plan B. |
| Framework | Ninguno | Knit | **Confirmado**: archivado por su dueño el 31-jul-2024 ("no longer receive updates"); el autor (post 14-abr-2025, editado 25-may-2025) dice que seguirá funcionando pero recomienda aprender ModuleScripts y elegir cargador y red por separado. Nada que justifique aprenderlo ahora. |
| Frameworks comunitarios | Ninguno | OwlKnit, BadFramework, Kernel, Nevermore | Aparecen en las búsquedas de DevForum como proyectos de autor único; no los abrí a fondo (**sin verificar en fuente**). Para 3 semanas, una dependencia que el equipo no domina pesa más que su valor. Nevermore: gran ecosistema, pero grande y pensado para buscar paquetes por nombre; **sin verificar**. |
| ECS | No ECS | jecs, Matter | Ver abajo. |
| UI | react-lua | Vide | Vide: tipado completo, Solid-like y ligero (repo con 218 commits, 375 estrellas, sin releases visibles en GitHub); excelente si el equipo ya lo conociera, pero hay menos código y menos ejemplos para la IA y no pude confirmar su ritmo de mantenimiento. |
| UI | react-lua | Fusion | La última versión que vi es 0.3 (beta, 30-ago; año no visible). Menos adopción y API aún en cambio. |
| Estado jugador | Charm + charm-sync | ReplicaService | Muy usado, pero sin pruebas de mantenimiento reciente en lo que abrí; API orientada a objeto "réplica" con más ceremonia. Es el siguiente candidato si charm-sync falla. |
| Estado mundo | Instances + Attributes | Réplicas/átomos por entidad | Añade una capa donde el motor ya replica; solo si Attributes no basta. |
| Señales | RbxUtil Signal | GoodSignal / LemonSignal | Equivalentes; la elección es sobre todo de consistencia (un solo paquete con Trove). |
| Limpieza | Trove | Janitor, Maid | Equivalentes. |
| Asincronía | `task` | Promise | Menos dependencias, trazas legibles. Solo en una frontera que lo exija. |

### ECS: respuesta clara (pregunta 4)

**No.** Razones: (1) escala: 8-12 jugadores, decenas de criaturas y 8-12 carros; el trabajo por entidad es trivial y no
hay presión de datos que justifique archetypes; (2) el cuello de botella real será la física y la replicación de
modelos, no el bucle de lógica; (3) jecs es la opción más viva (confirmado: **v1.0.15 "beta", 2-dic-2026**; una versión 0.11.0 de marzo
introdujo un cambio de comportamiento que ahora produce errores) pero la etiqueta beta y el ritmo de cambios son un riesgo para un
lanzamiento en 3 semanas; (4) un ECS fuerza otro modelo mental a un equipo que revisa código escrito por IA; (5) no trae
replicación a cliente incorporada (en las fuentes solo vi experimentos individuales de replicación sobre jecs). Se revisaría
si hubiera cientos de entidades simuladas a la vez (enjambres, hordas) o un sistema de IA masivo.
Mitigación para no cerrarse la puerta: mantener las reglas puras sobre datos planos (`{ meter, atTime }`), que se
trasladan a componentes sin reescribir.

## Dudas abiertas

1. **Estado de charm-sync/Charm**: sin releases ni fechas visibles. Antes del día 3, comprobar el paquete Wally, que funciona
   en Luau puro y con la librería de red elegida (`fixArrays` debe desactivarse si la red serializa argumentos, según su README).
2. **Autoridad de física del carro**: quién tiene la propiedad de red de carro y criatura (¿cliente del jugador que tira o
   servidor?) cambia dónde se detectan los "golpes". Existe una beta "Server Authority" de Roblox que vi solo como título
   en DevForum (**sin verificar en fuente**). Decisión conjunta con el agente de redes/rendimiento.
3. **Salida de un jugador con criatura en el carro**: ¿vuelve al mundo como "Escaped" (cualquiera puede atraparla) o se
   conserva? Es una regla de diseño que condiciona `PlayerSession` y `Creature`.
4. **Medidor en cliente con la hora del servidor**: hace falta una fuente de tiempo común (`workspace:GetServerTimeNow()`);
   verificar la deriva en móvil. Criterio propio, sin prueba.
5. **`useAtom` para react-lua**: escribir y probar el hook; confirmar el comportamiento con renders concurrentes.
6. **Qué herramienta hace cumplir las capas** (regla 4): la define el agente de tooling.
7. **Número de versión y año exactos** de react-lua, Trove, Signal y Fusion: las páginas abiertas no muestran el año.
8. **Verificación de Nevermore, Replica, Reflex y de los loaders comunitarios**: no abiertos.
9. ¿Un solo lugar o varios para `ctx`? Con 10-15 servicios, un tipo `ServerContext` tipado basta; revisar si crece.

## Fuentes

Abiertas en esta sesión (fecha de consulta 2026-12-11 salvo indicación):

- Knit, README (repositorio Sleitnick/Knit): archivado el 31-jul-2024, "No Longer Maintained".
  https://github.com/Sleitnick/Knit/blob/main/README.md
- DevForum, "Life after Knit. Should I use it? is it Outdated? & How to move on" (autor: arbi; 14-abr-2025, editado
  25-may-2025; acceso vía `.json`).
  https://devforum.roblox.com/t/life-after-knit-should-i-use-it-is-it-outdated-how-to-move-on/3605691
- Charm (littensy/charm): README con sección de sync, `charm-sync` (Wally `littensy/charm-sync`); sin releases visibles; 135 commits.
  https://github.com/littensy/charm
- Vide (centau/vide): 218 commits, 375 estrellas, MIT, "fully Luau typecheckable"; sin releases visibles.
  https://github.com/centau/vide
- jecs, releases: v1.0.15 "beta", 2-dic-2026; v0.11.0 (marzo) con cambio de comportamiento.
  https://github.com/Ukendio/jecs/releases
- react-lua, releases: v17.2.1 (04-dic, año no mostrado), v17.2.0 (27-sep).
  https://github.com/jsdotlua/react-lua/releases
- RbxUtil (Sleitnick): 31 módulos; Trove 1.8.0, Signal 2.0.3, Loader 2.0.0; sin Promise en la tabla.
  https://github.com/Sleitnick/RbxUtil
- Fusion, releases: 0.3 (v0.3-beta), 30-ago (año no mostrado).
  https://github.com/dphfox/Fusion/releases
- ReplicaService, documentación (fecha no mostrada).
  https://madstudioroblox.github.io/ReplicaService/

Solo títulos o resúmenes de búsqueda (no abiertas; sin verificar en fuente):

- DevForum, "Is the Knit framework still reliable?" https://devforum.roblox.com/t/is-the-knit-framework-still-reliable/3386821
- DevForum, "Fusion VS React-lua; which one to use for long-term development?"
  https://devforum.roblox.com/t/fusion-vs-react-lua-which-one-to-use-for-long-term-development/2781328
- DevForum, "How To: React + Roblox" https://devforum.roblox.com/t/how-to-react-roblox/2964543
- DevForum, "[Studio Beta] Build Fair, Responsive Games with Server Authority"
  https://devforum.roblox.com/t/studio-beta-build-fair-responsive-games-with-server-authority/4139157
- DevForum, "Jecs - Optimizing declarative scene graphs with ECS"
  https://devforum.roblox.com/t/jecs-optimizing-declarative-scene-graphs-with-ecs/3263203
- DevForum, "OwlKnit" y "Roblox - Kernel Framework v1.0.1" (frameworks comunitarios, 2026).
  https://devforum.roblox.com/t/owlknit-a-modern-and-knit-inspired-framework-v112/4761632
  https://devforum.roblox.com/t/roblox-kernel-framework-v101/4548382
