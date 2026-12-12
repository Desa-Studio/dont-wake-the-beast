# Etapa 4: red, seguridad, persistencia y compras

Fecha de la investigación: 2026-12-11. Convención: **[F]** = confirmado en fuente (ver sección Fuentes, consultada el 2026-12-11); **[J]** = juicio propio; **[sv]** = sin verificar en fuente (viene de memoria o no pude abrir la página).

## Resumen

- Red: un único capa de red tipada generada con **Zap** (IDL → Luau strict) para todo lo que va cliente→servidor; el servidor **nunca** invoca al cliente con RemoteFunction. Movimiento continuo y efectos usan eventos *unreliable*; órdenes con efecto (recoger, cargar, entregar, comprar) usan eventos fiables con `opId`.
- Validación: Zap valida forma y rango en el borde; encima va una capa fina propia (rate limit por jugador y acción, idempotencia, propiedad, distancia, cooldown). No hace falta `t` si se usa Zap.
- Viaje autoritativo: el cliente solo envía *intención* (recoger, soltar, entregar). El servidor posee el estado del viaje (sueño, daño, escape, entrega) y lo calcula con la posición **observada** del carro, con sanidad de velocidad/teletransporte. El carro se queda con propiedad de red del servidor, o del jugador solo mientras lo arrastra y con tope de pérdida.
- Guardado: **ProfileStore** (MadStudio, sucesor de ProfileService) con session lock, autosave por defecto de 300 s, `BindToClose` y una transacción de recibo que guarda antes de conceder. Sin MemoryStore ni OrderedDataStore para el lanzamiento salvo ranking opcional.
- Compras: `ProcessReceipt` idempotente por `PurchaseId` guardado en el perfil; `PurchaseGranted` solo tras la concesión aplicada en el perfil y con el perfil guardado (o `NotProcessedYet`). Pases se consultan en servidor, no se guardan como booleano. Mutaciones de pago implican política de objetos aleatorios de pago (odds y PolicyService).
- Economía: monedas y producción por segundo solo en servidor, calculadas con marcas de tiempo del servidor; intercambio de dueño de criaturas con un único punto de transferencia síncrono (sin `wait` entre quitar y dar).
- Analítica día 1: eventos económicos (Source/Sink), embudo de primera sesión y de primera entrega, y pocos eventos custom con campos.

## Reglas recomendadas

### Red

1. **R-RED-01. Solo `RemoteEvent` fiable para acciones; `UnreliableRemoteEvent` para datos efímeros y reemplazables.** Un evento fiable perdido o reordenado rompería el estado; uno unreliable perdido se sustituye por el siguiente. Ejemplos unreliable: posición/pose del carro enviada por el dueño, pings de UI. Ejemplos fiables: `PickUp`, `LoadCart`, `Deliver`, `Purchase`. [J]. Límite de carga útil de los unreliable (≈900 bytes) **[sv]**: la página de la clase no lo documenta [F]; mantén cada paquete muy por debajo de 1 KB.
2. **R-RED-02. Prohibido `RemoteFunction` del servidor al cliente (`InvokeClient`).** Un cliente que no responde o se desconecta deja el hilo del servidor colgado o lo hace fallar; el cliente controla cuándo (o si) responde. Si el cliente necesita pedir datos al servidor, usa un evento de petición y otro de respuesta, o un `RemoteFunction` cliente→servidor sin esperas largas (y aun así prefiere eventos: Zap soporta `function`). [J, práctica comunitaria; la página de seguridad confirma que el cliente es hostil [F]].
3. **R-RED-03. Toda la superficie de red se define en un único archivo IDL (`net.zap`) y se compila a Luau; no se crean `RemoteEvent` a mano.** Un revisor lee un solo archivo para ver qué puede hacer un exploiter. [J]
4. **R-RED-04. Los handlers del servidor nunca confían en el primer argumento salvo `player`.** Todo lo demás es hostil: [F] la guía de seguridad dice que un exploiter puede disparar remotes a cualquier ritmo con argumentos arbitrarios salvo el `Player`.
5. **R-RED-05. Servidor→cliente: estado mínimo y solo para quien lo necesita.** No replicar al cliente valores que permitan hacer trampa (por ejemplo el umbral exacto de despertar). Principio de exposición mínima [F].
6. **R-RED-06. Lógica y datos sensibles en `ServerScriptService`/`ServerStorage`, no en `ReplicatedStorage` ni `Workspace`.** [F] los módulos replicados se pueden decompilar.

Forma de una definición (Zap; sintaxis de memoria, **[sv]** contra zap.redblox.dev, que no pude abrir; verificar con `zap --help` y el ejemplo de la documentación antes del primer commit):

```
opt server_output = "src/server/Net.luau"
opt client_output = "src/client/Net.luau"
opt typescript = false

type OpId = string(8..36)

event PickUpCreature = {
	from: Client,
	type: Reliable,
	call: SingleSync,
	data: struct { opId: OpId, creatureId: u32 },
}

event CartPose = {
	from: Client,
	type: Unreliable,
	call: SingleSync,
	data: struct { cf: CFrame, seq: u16 },
}

event TripState = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct { sleep: f32(0..100), cartHp: f32(0..100), state: u8(0..4) },
}
```

### Validación

7. **R-VAL-01. Capa de validación por acción, en este orden:** (1) forma/rango (Zap), (2) rate limit por jugador+acción, (3) idempotencia por `opId`, (4) estado del jugador (¿vivo, ¿en sesión cargada?), (5) propiedad (¿es suyo el objeto?), (6) distancia, (7) cooldown, (8) ejecución, (9) log. [J, basado en la guía de seguridad: "confirmar que es posible y permitido antes de ejecutar" [F]].
8. **R-VAL-02. Rate limit con token bucket por jugador y por acción, con tope definido para cada remote** (pregunta de la guía: ¿qué pasa si se llama 1000 veces por segundo? [F]). Al superar el tope: descartar en silencio, contar infracciones, y a las N infracciones registrar y patear/`Player:Kick` solo en casos extremos (falsos positivos por mala red móvil).

```luau
--!strict
local Limiter = {}
type Bucket = { tokens: number, last: number }
local buckets: { [Player]: { [string]: Bucket } } = {}

function Limiter.take(player: Player, action: string, rate: number, burst: number): boolean
	local perPlayer = buckets[player]
	if not perPlayer then
		perPlayer = {}
		buckets[player] = perPlayer
	end
	local now = os.clock()
	local b = perPlayer[action]
	if not b then
		b = { tokens = burst, last = now }
		perPlayer[action] = b
	end
	b.tokens = math.min(burst, b.tokens + (now - b.last) * rate)
	b.last = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

game:GetService("Players").PlayerRemoving:Connect(function(p) buckets[p] = nil end)
return Limiter
```

9. **R-VAL-03. Idempotencia: toda acción con efecto lleva `opId` generado por el cliente; el servidor guarda los últimos N (p. ej. 64) por jugador en memoria y descarta repetidos devolviendo el resultado anterior.** Los reintentos del cliente por mala red móvil no deben duplicar una entrega ni un gasto. El `opId` no autentica nada; solo evita dobles. [J]
10. **R-VAL-04. Propiedad y distancia siempre re-verificadas en servidor** (`Touched` y `ProximityPrompt` se pueden disparar a cualquier distancia [F]). Distancia usando la posición **del servidor** del `HumanoidRootPart`, con margen por latencia (p. ej. rango nominal + velocidad máxima × 0,3 s). [J]
11. **R-VAL-05. Cooldowns en servidor por acción y jugador**, con `os.clock()`; no usar `wait`/`task.wait` para "cooldown". [J]
12. **R-VAL-06. Qué registrar:** `userId`, acción, motivo del rechazo (`rate`, `range`, `owner`, `state`, `dup`), y valores observados; contadores por sesión, no un log por evento válido. Enviar el resumen de sospechosos al final de sesión. Nunca registrar datos personales ni tokens. [J]

### Movimiento y anti-exploit

Qué puede y qué no puede confiar el servidor [F]: la propiedad de red del personaje y de partes sin anclar corresponde al cliente, que puede teletransportar, atravesar paredes e informar `Touched` falsos; Roblox no puede verificar esa física. Anclar = propiedad servidor.

13. **R-MOV-01. El servidor es dueño del *estado del viaje*, no de la física.** Estado por viaje en una tabla del servidor: `creatureId`, `sleep`, `cartHp`, `phase`, `startedAt`, `lastPos`. El cliente nunca envía "mi sueño es X", "me han golpeado" ni "entregué". [J]
14. **R-MOV-02. Qué decide el servidor y con qué dato:**
   - **Sueño:** `sleep -= drain·dt` con `dt` de reloj del servidor; baches = eventos derivados de la velocidad/aceleración **observada** del carro (ver 15), con tope de pérdida por segundo.
   - **Escape:** cuando `sleep <= 0` o `cartHp <= 0`, el servidor cambia el estado, quita el vínculo carro-criatura y ancla/libera la criatura. Sin mensaje del cliente.
   - **Entrega:** el servidor comprueba, en su propio `Heartbeat` o al recibir `Deliver`, que la distancia carro↔zona de entrega (posición observada en servidor) está dentro de rango y que el viaje sigue `phase = Carrying`. Ante `Deliver` fuera de rango: rechazar y registrar.
15. **R-MOV-03. Detección de baches en servidor desde la posición replicada, no desde `Touched` del cliente.** Muestrea el carro a 10–20 Hz y compara con la velocidad esperada; un bache = cambio brusco de velocidad/golpe contra un obstáculo marcado con `CollectionService` detectado con `GetPartBoundsInRadius`/raycast en servidor. Aviso: con propiedad de red del cliente, la posición del servidor llega con retraso e interpolación; usa tolerancias. [J]
16. **R-MOV-04. Sanidad de personaje y carro (pragmática):** cada 0,25 s compara desplazamiento con `maxSpeed·dt·1.5 + margen`; si se supera, no patees: **corrige** (reubica al jugador en la última posición válida, `PivotTo`) y suma un contador; a los 3 incidentes en 10 s, desvincula la criatura y registra. Ignora la comprobación durante 1 s tras respawn, teletransportes legítimos del propio juego y `Humanoid.Sit`/vehículos. [J]. Hay una página "Movement Validation" en la documentación; la URL que probé devolvió 404 **[sv]**.
17. **R-MOV-05. Propiedad de red del carro: decisión.**
   - **Recomendado: carro con `SetNetworkOwner(nil)` (servidor) mientras no lo arrastra nadie y, mientras se arrastra, dejar la propiedad en `Auto`/jugador solo si la prueba de sensación en móvil lo exige.** El carro se *arrastra a pie*: el jugador es el que se mueve; el carro sigue vía restricción (`RopeConstraint`/`SpringConstraint`/`AlignPosition`) y simulación del cliente dueño del personaje. Tener el carro y el personaje en el mismo dueño evita jitter y desincronización entre ambos; es lo que hacen los vehículos ("asignar el vehículo al conductor y devolverlo a Auto al terminar" [F]).
   - Consecuencia de exploit con carro del cliente: puede teletransportarlo a la zona de entrega o hacerlo "volar" evitando baches. Mitigación: sanidad de velocidad (16), entrega solo por la distancia **acumulada recorrida validada** (el servidor suma distancia entre muestras; se exige un mínimo de metros recorridos por viaje) y tope de velocidad del carro. [J]
   - Alternativa más segura y más cara: carro anclado, movido por el servidor por *input* del jugador (autoridad servidor). Peor sensación con latencia móvil; no para 3 semanas. [J]
18. **R-MOV-06. No sobre-ingeniería para el lanzamiento:** sin predicción/reconciliación propia, sin detección por IA, sin banear automáticamente. Sí: registro, corrección suave, cancelar el viaje en incumplimientos graves, y un dashboard sencillo de incidentes. [J]
19. **R-MOV-07. Device Trust:** la API informa un nivel de confianza al unirse y Roblox no actúa por sí; el juego decide (por ejemplo limitar comercio) y no sustituye la validación en servidor [F]. Úsalo, como mucho, para ajustar umbrales o restringir funciones de intercambio. [J]
20. **R-MOV-08. Criatura escapada capturable por cualquiera:** la criatura suelta es un modelo/estado del **servidor** (propiedad servidor, anclada o con IA en servidor); "capturar" es una petición con las mismas validaciones (distancia, cooldown, estado `Free`, `opId`). Ver Economía.

### Guardado

21. **R-DAT-01. Usar ProfileStore (MadStudio) para el perfil del jugador; una sesión por jugador.** [F] Envoltorio de DataStore con autosave y session lock en un único ModuleScript, API con `StartSessionAsync` y `Profile.Data`, perfiles compatibles hacia atrás con ProfileService, autosave por defecto 300 s (ProfileService: 30 s), `MessageAsync` para mensajes entre servidores, tipos Luau, `Profile.LastSavedData`. Último commit del repositorio: 2025-07-31 [F, API de GitHub]; sin releases publicadas, **fijar el commit** en el repositorio (vendorizado o Wally/pesto con hash). [sv]: `EndSession`, `Reconcile`, `OnSessionEnd`, `Profile.Data` y firmas exactas: la web de documentación solo me dio un resumen parcial; leer la fuente del ModuleScript antes de usarlo.
22. **R-DAT-02. No usar ProfileStore para clasificaciones ni estado global** [F: "never will be"]. Para ranking, ver regla 29.
23. **R-DAT-03. Estructura de datos con `version` numérico y migraciones lineales; `Reconcile` de plantilla por defecto tras cargar.** [J]

```luau
--!strict
local TEMPLATE = {
	version = 3,
	coins = 0,
	unlockedBiomes = { forest = true } :: { [string]: boolean },
	creatures = {} :: { [string]: { species: string, mutation: string?, born: number } },
	receipts = {} :: { [string]: number }, -- PurchaseId -> os.time()
	lastTick = 0, -- os.time() of the last income settlement
	flags = {} :: { [string]: boolean },
}

local migrations: { [number]: (data: any) -> () } = {
	[1] = function(d) d.creatures = d.creatures or {} end, -- 1 -> 2
	[2] = function(d) d.receipts = d.receipts or {} end, -- 2 -> 3
}

local function migrate(data: any)
	data.version = data.version or 1
	while data.version < TEMPLATE.version do
		local m = migrations[data.version]
		assert(m, "missing migration")
		m(data)
		data.version += 1
	end
end
```

24. **R-DAT-04. Carga: si falla o la sesión devuelve `nil`, el jugador no entra al juego** (`player:Kick("Could not load your data, please rejoin")`) tras reintentos con backoff (3 intentos). Nunca jugar con datos por defecto que luego se guarden encima. [J, práctica estándar de session lock]
25. **R-DAT-05. Autosave:** el valor por defecto de ProfileStore (300 s) es razonable [F]; los cambios críticos (compra, hito de desbloqueo de bioma) fuerzan un guardado extra (ver 33). Con ≈1.000 CCU y escrituras cada 5 min el presupuesto sobra: el límite de escritura de experiencia es `300 + CCU × 20` por minuto [F].
26. **R-DAT-06. Límites a recordar [F] (página error-codes-and-limits):** clave/almacén/scope ≤ 50 caracteres; valor por clave ≤ 4.194.304 caracteres (JSON serializado); por clave, 25 MB/min lectura y 4 MB/min escritura entre todos los servidores; presupuesto de experiencia leer `300 + CCU × 40`, escribir `300 + CCU × 20`, listar `300 + CCU × 2`; por servidor, lectura/escritura estándar `60 + jugadores × 40` (ordered: escritura `30 + jugadores × 5`); colas de 30 peticiones, error 301–306 si se desborda; almacenamiento total `500 MB + 1 MB × usuarios`. Mantener el perfil ≪ 100 KB (no hay peligro con criaturas como diccionarios pequeños; no guardar historiales sin tope). [J]
27. **R-DAT-07. `BindToClose`:** cerrar la sesión de cada perfil activo y esperar a que terminen los guardados con tope de tiempo (≈25 s; Roblox cierra el servidor a los ~30 s) [J, sv límite exacto]; ProfileStore ya gestiona `PlayerRemoving`. No hacer nada más pesado en `BindToClose`.
28. **R-DAT-08. Pruebas de persistencia:** activar *Enable Studio Access to API Services* **solo en una experiencia de pruebas**, no en la de producción, porque Studio escribe en los mismos DataStores [F]. Tests: (a) unir/salir y reunir; (b) dos clientes con la misma cuenta (session lock); (c) fallo simulado de DataStore con un mock; (d) migración v1→actual con fixtures. [J]
29. **R-DAT-09. Clasificaciones:** no son necesarias para el lanzamiento; si se quiere un ranking de "monedas totales/mejor entrega", un `OrderedDataStore` global actualizado cada ≥60 s por servidor con una sola escritura por jugador. MemoryStore solo si hay ranking por temporadas con muchos cambios. Los presupuestos de ordered son menores en escritura por servidor `30 + jugadores × 5` [F]. [J]
30. **R-DAT-10. `UpdateAsync` en vez de `SetAsync` para cualquier clave compartida entre servidores** (SetAsync puede dejar datos inconsistentes si dos servidores escriben a la vez [F]). Con ProfileStore esto ya lo hace la librería. No usar `GetAsync` para decidir una escritura (carreras).

### Compras

31. **R-BUY-01. `ProcessReceipt` único, en `ServerScriptService`, con tabla de manejadores por `ProductId`.** [F] solo un script puede asignar el callback; retorna `PurchaseGranted` cuando se concedió, `NotProcessedYet` para reintentar al siguiente ingreso. La documentación **no** habla de `PurchaseId` ni de deduplicación [F]: es nuestra responsabilidad. No usar `PromptProductPurchaseFinished` para conceder [F].
32. **R-BUY-02. Idempotencia por `receiptInfo.PurchaseId` guardado en el perfil (`receipts`), con recorte periódico (p. ej. conservar 200–500 recientes).** Conceder y registrar el id deben ocurrir de forma síncrona sobre `profile.Data` (sin yield entre ambas). [J]
33. **R-BUY-03. Guardar antes de decir `PurchaseGranted`.** Tras mutar `profile.Data`, forzar un guardado y solo si tuvo éxito devolver `PurchaseGranted`; si falla, devolver `NotProcessedYet` (el recibo se reintenta y el `PurchaseId` ya anotado evita doble concesión si el guardado sí llegó). Si ProfileStore no expone un guardado forzado en la versión fijada, usar el autosave y marcar el perfil con el id **antes** de conceder; asumir el compromiso. **[sv]** (API de guardado forzado: comprobar en la fuente).
34. **R-BUY-04. Jugador ausente (salió o no tiene perfil cargado):** devolver `NotProcessedYet`; el recibo vuelve al siguiente ingreso [F: el ejemplo oficial devuelve `NotProcessedYet` cuando no encuentra al jugador].

```luau
--!strict
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

type Handler = (player: Player, profile: Profile, receipt: ReceiptInfo) -> boolean
local handlers: { [number]: Handler } = {} -- productId -> handler, filled by Products module

local function processReceipt(receipt: ReceiptInfo): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local profile = Sessions.get(player) -- nil if not loaded
	if not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local id = tostring(receipt.PurchaseId)
	if profile.Data.receipts[id] then
		return Enum.ProductPurchaseDecision.PurchaseGranted -- already granted and saved earlier
	end
	local handler = handlers[receipt.ProductId]
	if not handler then
		warn("unknown product", receipt.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	-- Grant and mark in the same synchronous block (no yields between them).
	local ok, granted = pcall(handler, player, profile, receipt)
	if not ok or granted ~= true then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	profile.Data.receipts[id] = os.time()
	local saved = Sessions.saveNow(profile) -- yields; must succeed before we acknowledge
	if not saved then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	Analytics.logPurchase(player, receipt)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

MarketplaceService.ProcessReceipt = processReceipt
```

Nota del esqueleto: el handler no debe tener yields antes de mutar los datos; `Sessions.saveNow` es la parte que yield. Si el servidor cae tras `saveNow` pero antes de devolver, el reintento ve el id y devuelve `PurchaseGranted` sin duplicar. Si cae antes del guardado, la concesión no persistió y el reintento la repite. Una carrera entre dos recibos del mismo producto es segura porque cada uno tiene su `PurchaseId`.

35. **R-BUY-05. Pases:** consultar en servidor con `pcall` al unirse y cuando importe, **no guardar `ownsPass` en el perfil** y no conceder permanentes por `PromptGamePassPurchaseFinished` a ciegas: también dispara `purchaseSuccess = true` al empezar una prueba gratuita; confirmar con `GetPassOwnershipAsync` (`Owned` frente a `Active`) [F]. Aplicar beneficios en tiempo de ejecución (multiplicadores) en lugar de escribir en datos guardados [F]. Roblox cachea internamente el resultado, las llamadas repetidas son baratas [F].
36. **R-BUY-06. Productos de desarrollador: separar consumibles (monedas, rerolls) y permanentes (pases).** Mutaciones/rerolls pagados = **objetos aleatorios de pago**: política [F]: mostrar todos los resultados y las probabilidades reales en porcentaje sumando 100 % antes de la compra, botón "Info/Details" (no solo un icono), actualizar las probabilidades si hay objetos que las modifican (suerte, pity) y mostrar su efecto numérico; consultar `PolicyService:GetPolicyInfoForPlayerAsync()` y la propiedad **`ArePaidRandomItemsRestricted`**; si es `true`, ofrecer una alternativa (camino gratuito, orden fijo, venta directa por valor esperado, ocultar o bloquear la compra); `IsPaidItemTradingAllowed` gobierna el comercio de objetos obtenidos con Robux. Recompensas aleatorias ganadas jugando sin gasto no requieren divulgación [F]. **Decisión de diseño:** las mutaciones raras **no** se venden directamente en lanzamiento como tirada aleatoria de pago; son resultado de juego (sin Robux). Si se añade un "potenciador de suerte" de pago, es un objeto aleatorio de pago. [J]
37. **R-BUY-07. Suscripciones:** opcionales para después del lanzamiento; Robux mínimo 49, hasta 50 suscripciones por juego, `GetUserSubscriptionStatusAsync` en servidor, comprobar en `PlayerAdded` y en `UserSubscriptionStatusChanged`; 70 % de ingresos en Robux, no reembolsables, beneficios idénticos entre plataformas y no revocables durante el periodo [F]. Para un lanzamiento de 3 semanas: pases y productos; suscripción tipo "VIP" en una segunda iteración. [J]
38. **R-BUY-08. Ventas fuera del juego:** los productos listados pueden venderse fuera del juego y Roblox verifica de forma continua las implementaciones de `ProcessReceipt`; un producto marcado pierde la venta externa hasta corregirse [F]. Otro cambio: desde el **30-05-2026** se desactivan las ventas de productos entre juegos [F]; no aplica a un juego nuevo.

### Economía

39. **R-ECO-01. El cliente nunca envía cantidades de moneda; solo identificadores de acción.** El servidor calcula el precio de un catálogo propio y comprueba saldo y distancia [F: la guía lo indica para compras]. [J]
40. **R-ECO-02. Ingreso por segundo calculado en servidor a partir de `lastTick` y el reloj del servidor.** Liquidar `coins += rate × (now − lastTick)` (con tope de offline, p. ej. 8–24 h) al cargar, al entregar, al comprar y al salir; no hay temporizador por jugador ni dependencia del cliente. Usar `os.time()` (UTC) para offline y `os.clock()` para intervalos. [J]
41. **R-ECO-03. Transferencias de propiedad (criatura escapada capturada por otro jugador) = una única función síncrona sin yields** que (a) comprueba que el estado es `Free` y `owner == nil`, (b) cambia el estado a `Captured` **antes** de nada, (c) mueve el registro de criatura entre perfiles/o la coloca en el viaje del capturador. Si el origen ya no existe (el dueño salió y su perfil cerró), la criatura escapada no estaba en su perfil: vive como entidad del servidor hasta capturarse. **Una criatura solo existe en un lugar a la vez:** o en `profile.Data.creatures` o en el estado del servidor (viaje/libre). [J]
42. **R-ECO-04. Atomicidad de concesiones de varios pasos:** hacer todas las mutaciones del perfil en un bloque síncrono (sin `task.wait`, sin llamadas a servicios que cedan) o con un rollback manual; una sola llamada a `saveNow` al final. Entre dos perfiles distintos (intercambio jugador-jugador) no hay transacción nativa: **no incluir intercambios entre jugadores en el lanzamiento**. [J]
43. **R-ECO-05. Todo cambio de moneda pasa por una función `Wallet.change(profile, delta, reason)`** que impide negativos, registra el evento económico y es el único sitio que toca `coins`. [J]

### Analítica

44. **R-ANA-01. Eventos económicos con `AnalyticsService:LogEconomyEvent` en servidor** [F]: jugador, tipo de flujo (`Source`/`Sink`), moneda, cantidad, saldo tras la operación, tipo de transacción (`Gameplay`, `Shop`, `IAP`, `TimedReward`, `Onboarding` o nombres propios) y SKU opcional. Solo en servidor y en juegos publicados [F]. Fuentes: ingreso por segundo (agregado cada ~60 s por jugador, no por tick), entrega; sumideros: mejoras, desbloqueo de bioma. 
45. **R-ANA-02. Embudo de primera sesión** con `LogOnboardingFunnelStepEvent` / `LogFunnelStepEvent` **[sv]** (la página de eventos económicos no los documenta; confirmar firma en la referencia de `AnalyticsService`). Pasos sugeridos: entra → primer movimiento → primer sueño recogido → primera entrega → primera compra de mejora → segunda sesión.
46. **R-ANA-03. Pocos eventos custom con campos** (límite de 100 eventos por juego; la página recomienda un evento con campo "plant" en lugar de muchos nombres [F]): `Breakout` (campo `biome`), `TripEnd` (campo `result`: `delivered|woke|abandoned|cancelled`), `PurchasePrompt`. Agrupar valores para respetar los límites de velocidad (la página no da números [F]).
47. **R-ANA-04. Texto y contenido de jugadores:** si hay nombres de criaturas o de bases escritos por jugadores, pasar por `TextService:FilterStringAsync` (y `FilterAsync` para mostrar a otros) en servidor **[sv]** en la guía de texto; no guardar texto sin filtrar para mostrarlo a otros. Para el lanzamiento: **sin texto libre** (nombres predefinidos) y se evita todo el problema. El chat ya lo filtra Roblox. [J]

## Librerías recomendadas

| Necesidad | Librería | Versión / fecha | Por qué | Riesgo |
| --- | --- | --- | --- | --- |
| Red tipada, buffers, validación | **Zap** (red-blox/zap) | v0.6.29, 2026-06-23 [F, API GitHub] | IDL → Luau, validación en el receptor, eventos unreliable, muy usada y bien documentada para agentes | Rama 0.6.x mantenida por la comunidad y hay una reescritura en curso [F]; fijar versión y no actualizar en las 3 semanas |
| Persistencia | **ProfileStore** (MadStudioRoblox) | último commit 2025-07-31, sin releases [F] | Session lock, autosave, compatible con ProfileService, un solo módulo | Sin versiones etiquetadas: vendorizar y fijar commit; leer su fuente (API exacta [sv]) |
| Validación extra | Tipos Luau + guards propios | — | Zap ya valida; los guards cubren reglas de estado (propiedad, distancia) | Escribir lo mínimo; no añadir `t` salvo para datos no cubiertos por Zap |
| Limitador/idempotencia | Módulo propio ≈60 líneas | — | Trivial y auditable (ver regla 8) | Bucle de pruebas unitarias necesario |
| Pruebas de persistencia | Mock propio o el mock de ProfileStore **[sv]** | — | Simular fallos sin tocar producción | La documentación consultada no menciona mock |

## Alternativas consideradas

- **Blink (1Axen)** v0.18.9, 2026-09-19 [F]: IDL parecido a Zap, release más reciente, plugin de Studio con autocompletado. Perdió por: menos ejemplos disponibles para agentes y menos conocimiento previo del equipo; es un buen plan B y la migración es casi mecánica. [J]
- **ByteNet, Red:** no los verifiqué en fuente **[sv]**; descartados por no ser IDL con salida tipada generada. [J]
- **Capa a mano delgada (la del proyecto anterior):** control total pero cero tiempo en producción y sin buffers; solo si Zap falla en una prueba temprana. Su router (esquemas, token bucket, `opId`) se reutiliza en la capa de validación encima de Zap. [J]
- **Lapis, DocumentService, `UpdateAsync` en crudo:** no verificados en fuente **[sv]**. Perdieron frente a ProfileStore por tener más piezas propias (session lock manual) o por ser más recientes/menos usados. [J]
- **Carro anclado y movido por el servidor:** más seguro, peor sensación en móvil (ver R-MOV-05). [J]
- **Venta directa de mutaciones por tirada de pago:** descartada por los requisitos de la política de objetos aleatorios (R-BUY-06). [J]

## Dudas abiertas

1. API exacta de ProfileStore (`Reconcile`, cierre de sesión, guardado forzado, evento de sesión terminada) y si trae mock: leer el `ModuleScript` del commit fijado.
2. Sintaxis actual del IDL de Zap 0.6.29 (el snippet es de memoria) y su estado con la rama de reescritura.
3. Tamaño máximo de carga útil y orden de entrega de `UnreliableRemoteEvent` (la página de clase no lo documenta).
4. Firmas de `LogFunnelStepEvent`/`LogOnboardingFunnelStepEvent`, límites de eventos y límites de frecuencia de AnalyticsService.
5. Umbrales de velocidad/teletransporte: calibrar con una prueba en móvil real; los valores de este documento son punto de partida.
6. Guía de filtrado de texto (`TextService`) y reglas de contenido: no abrí la página; el lanzamiento evita texto libre.
7. Página "Movement Validation" y la referencia de `RemoteEvent`: las URL probadas devolvieron 404; buscar la ruta actual.
8. Lapis, DocumentService, ByteNet y Red: sin consultar.

## Fuentes

Todas consultadas el 2026-12-11 (excepto las que devolvieron 404).

- Roblox Creator Docs, Data store error codes and limits: https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits
- Roblox Creator Docs, Data stores: https://create.roblox.com/docs/cloud-services/data-stores
- Roblox Creator Docs, Developer products (ProcessReceipt): https://create.roblox.com/docs/production/monetization/developer-products
- Roblox Creator Docs, Game passes: https://create.roblox.com/docs/production/monetization/game-passes
- Roblox Creator Docs, Subscriptions: https://create.roblox.com/docs/production/monetization/subscriptions
- Roblox Creator Docs, Paid random items: https://create.roblox.com/docs/production/monetization/paid-random-items
- Roblox Creator Docs, Security tactics: https://create.roblox.com/docs/scripting/security/security-tactics
- Roblox Creator Docs, Network ownership: https://create.roblox.com/docs/physics/network-ownership
- Roblox Creator Docs, Custom events (LogCustomEvent): https://create.roblox.com/docs/production/analytics/custom-events
- Roblox Creator Docs, Economy events: https://create.roblox.com/docs/production/analytics/economy-events
- Roblox Creator Docs, UnreliableRemoteEvent (referencia de clase, solo API): https://create.roblox.com/docs/reference/engine/classes/UnreliableRemoteEvent
- ProfileStore, documentación: https://madstudioroblox.github.io/ProfileStore/
- ProfileStore, repositorio: https://github.com/MadStudioRoblox/ProfileStore (commits vía API de GitHub)
- Zap, repositorio y releases: https://github.com/red-blox/zap (API de releases: v0.6.29, 2026-06-23)
- Blink, repositorio y releases: https://github.com/1Axen/blink (API de releases: v0.18.9, 2026-09-19)
- No abiertas (404): https://create.roblox.com/docs/scripting/security/movement-validation, https://create.roblox.com/docs/projects/data-model/remote-event-and-function
