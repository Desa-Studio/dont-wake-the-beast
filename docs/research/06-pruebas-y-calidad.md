# 06 · Pruebas, revisión y proceso de calidad

Investigación de escritorio, 2026-12-11. Etiquetas: **[Fuente]** = confirmado en una página abierta (ver `## Fuentes`); **[Juicio]** = criterio propio; **[Sin verificar]** = no pude abrirlo o confirmarlo.

## Resumen

- Un solo framework: **Jest-Lua (jsdotlua/jest-lua)**, instalado con Wally como dependencia de desarrollo. TestEZ está archivado y no se usa.
- Jest-Lua solo corre dentro de Roblox [Fuente]. La línea de comandos en Windows la da **jest-roblox-cli** (backend `studio-cli` en local, `open-cloud` en CI). Es un proyecto pequeño de un solo mantenedor: el riesgo es real y tiene plan B.
- La lógica de juego va en módulos Luau puros (sin `game`, sin servicios) que se prueban con Jest-Lua; el resto se prueba con inyección de dependencias y dobles hechos a mano (DataStore, Marketplace, Players).
- Simulación de tiempo con reloj falso propio y `Random.new(seed)`; el balance económico se valida con simulaciones deterministas, no con intuición.
- Cada tarea del sprint lleva su prueba en rojo primero, y cada sprint cierra con un playtest de 4 niveles (solo, multi-cliente, teléfono real, lugar de prueba publicado).
- Revisión: lista de 8 puntos, diffs de menos de 400 líneas, un agente revisor con contexto limpio antes del humano.
- Lanzamiento: lugar de prueba separado, interruptores de configuración, migraciones de datos versionadas y ensayadas con copia, y reversión por historial de versiones.
- Decisión que el equipo debe tomar el día 1: spike de medio día para medir la latencia de `jest-roblox-cli`; si supera ~15 s por ejecución, añadir `lute test` solo para los módulos puros.

## Montaje de pruebas recomendado

### Framework: Jest-Lua + jest-roblox-cli

- **Jest-Lua** (`jsdotlua/jest-lua`): port de Jest alineado con Jest v27.4.7; el README afirma "battle-tested and ready for production use" y que Roblox lo usa internamente; ejemplo de instalación `jsdotlua/jest-globals` 3.10.0 en `dev-dependencies` de Wally [Fuente: repo, página sin fechas de release visibles]. Incluye `expect`, `describe`/`it`, mocks (`jest.fn`, `spyOn`), opciones `clearMocks`/`resetMocks`, `testNamePattern`, `json`, `ci` [Fuente: docs runCLI]. Fake timers de Jest: **[Sin verificar]** que funcionen en Luau; no los usaremos (ver reloj falso abajo).
- Limitación confirmada: "solo puede correr dentro de Roblox"; se pide ayuda para otros entornos Lua [Fuente: repo]. Por eso no corre en Lune.
- **jest-roblox-cli** (`christopher-buss/jest-roblox-cli`): ejecuta tests roblox-ts **y Luau puro**; backends `studio-cli` (abre un Studio oculto, corre y cierra, con cobertura), `open-cloud` (sube el lugar y lo ejecuta como tarea Luau, con cobertura), `studio` (Studio ya abierto vía plugin) y `auto` (studio-cli si hay Studio, si no open-cloud). Hay binario independiente para Windows x64. Requiere `rojo` en el PATH, Jest Roblox en el lugar (Wally `roblox/jest`) y, para `jest.config.luau` con código, `lute` 1.x. Formateadores: humano, agente, JSON, GitHub Actions [Fuente: README; página sin fechas de release; 37 estrellas, 760 commits]. La versión de Node que pide el paquete npm (26+) hace preferible el binario.
- **Riesgo [Juicio]**: proyecto joven, un mantenedor, sin releases visibles en la página abierta. Mitigación: (1) fijar versión del binario en el repo; (2) plan B sin dependencia externa: un script `runCLI` mínimo (`runCLI(root, options, projects):awaitStatus()`, patrón documentado en las docs de Jest-Lua) lanzado con Studio MCP `execute_luau` o con Luau Execution.

### Cómo corre

| Dónde | Comando (esquema) | Para qué |
| --- | --- | --- |
| Local, agente o humano | `jest-roblox --backend studio-cli --testNamePattern <x>` | bucle rojo-verde, una prueba o un archivo |
| Local, todo | `jest-roblox --backend studio-cli` | antes de abrir PR |
| CI (PR) | `jest-roblox --backend open-cloud --ci --formatter github-actions` | puerta de fusión |
| Playtest interactivo | Studio con Rojo + MCP (`start_stop_play`, `execute_luau`, `get_console_output`) | pruebas de motor guiadas por agente |

Nota: los nombres exactos de flags de jest-roblox-cli son **[Sin verificar]**; confirmar con `--help` en el spike del día 1.

### Límites y costes de Open Cloud Luau Execution [Fuente: create.roblox.com, `last_updated` 2026-12-11]

- Tarea máx. 5 min (`DEADLINE_EXCEEDED` si se pasa); script ≤ 4 MB; retorno ≤ 4 MB; logs retenidos 450 KB; tarea consultable 24 h.
- Por propietario de la clave API: crear tarea 5/min; 10 tareas incompletas por lugar (HTTP 429); get task 200/min.
- Scope `universe.place.luau-execution-session:write`.
- No corre física; los scripts de servidor/cliente del lugar no arrancan solos; los cambios en el DataModel son locales a la tarea. Los DataStores **sí** se pueden invocar (con cuidado: es dato real del universo).
- Coste en Robux: ninguno documentado en la página abierta **[Sin verificar]** (no vi tarifa). La clave API es un secreto: solo en variables secretas del CI, nunca en el repo.
- Consecuencia [Juicio]: 5 tareas/min obliga a **una sola ejecución por PR** que contenga toda la suite (no una por archivo) y a no paralelizar matrices.

### Estructura

```
src/shared/rules/        -- pure Luau, no Roblox globals (tested)
src/server/services/     -- engine glue, takes dependencies as arguments
tests/                   -- *.spec.luau, mirrors src/
tests/fakes/             -- FakeClock, FakeDataStore, FakeMarketplace, FakePlayers
jest.config.luau
```

Regla [Juicio]: un módulo en `rules/` no puede hacer `require` de nada que use `game`, `workspace`, `task`, `os.clock` ni `Random.new()` sin semilla. El linter (otro agente) puede imponerlo con una regla de importaciones; si no, una prueba de arquitectura que busque esas palabras en `rules/`.

### Ejemplo de prueba

```luau
--!strict
local JestGlobals = require("@Packages/JestGlobals")
local SleepMeter = require("@Shared/rules/SleepMeter")

local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

describe("SleepMeter.tick", function()
	it("drains by the base rate per second when the cart is still", function()
		-- Arrange
		local state = SleepMeter.new({ max = 100, baseDrainPerSecond = 2 })

		-- Act
		local after = SleepMeter.tick(state, { dt = 5, bumpImpulse = 0 })

		-- Assert
		expect(after.value).toBe(90)
	end)

	it("never goes below zero and reports the creature as awake", function()
		local state = SleepMeter.new({ max = 100, baseDrainPerSecond = 50 })

		local after = SleepMeter.tick(state, { dt = 10, bumpImpulse = 0 })

		expect(after.value).toBe(0)
		expect(after.awake).toBe(true)
	end)
end)
```

Reloj falso (inyectado, sin `os.clock`):

```luau
--!strict
export type Clock = { now: () -> number }

local function newFakeClock(start: number): Clock & { advance: (seconds: number) -> () }
	local t = start
	return {
		now = function() return t end,
		advance = function(seconds: number) t += seconds end,
	}
end
return { new = newFakeClock }
```

## Qué probar y cómo

| Tipo de código | Dónde | Cómo | Notas |
| --- | --- | --- | --- |
| Reglas puras: medidor de sueño, daño al carro, escape | `rules/` | Unitaria, valores exactos | Una conducta por prueba; tablas de casos con `it.each` **[Sin verificar en Luau]**, si no un bucle `for` con nombre |
| Economía: monedas/s, costes de mejoras, desbloqueo de biomas | `rules/` | Unitaria + simulación determinista | Simular 1 h de juego con reloj falso en un paso grueso (dt=1) y comprobar curvas (tiempo hasta cada mejora dentro de rango) |
| Mutaciones y azar | `rules/` | `Random.new(seed)` inyectado; 10 000 muestras con semilla fija y comprobar la frecuencia con tolerancia | La semilla fija vuelve la prueba determinista; documentar la tolerancia |
| Máquinas de estados (criatura: dormida→cargada→despierta→escapada) | `rules/` | Tabla transición × evento, incluidas las inválidas | Probar que lo inválido no cambia el estado |
| Migraciones de perfil | `rules/` | Una prueba por salto de versión + cadena v1→vN + datos corruptos | Fixtures JSON versionados en `tests/fixtures/` |
| Validadores de entrada de remotos | `rules/` | Unitaria con tipos erróneos, NaN, inf, strings largas | El servidor valida; el cliente no es autoridad |
| Orquestación de servicios (carga de perfil, compra) | `services/` | Integración con dobles: `FakeDataStore`, `FakeMarketplace`, `FakePlayers` | Se corre en Jest-Lua dentro del motor, sin red |
| Remotes y replicación real | Motor | Playtest multi-cliente en Studio (manual guiado, o MCP `execute_luau` con `datamodel_type` Server/Client) | No se automatiza en CI al principio [Juicio] |
| Persistencia real | Lugar de prueba | Un script de humo (Luau Execution) que guarda/lee/migra un perfil con un `userId` de prueba y borra la clave | Solo contra el universo de pruebas, nunca el de producción |
| Compras Robux | Lugar de prueba / Studio | `ProcessReceipt` con doble; compra real solo manual con cuenta de prueba | Probar idempotencia (mismo recibo dos veces) con doble |
| Sensación: carro, golpes, física, rendimiento en móvil | Manual | Playtest con lista | No hay sustituto |
| UI, tutorial, analítica | Manual + humo | Checklist; para analítica, comprobar el panel tras publicar | |

### Determinismo y balance

- Toda aleatoriedad entra como `Random` inyectado; la capa de servicio crea `Random.new()` una sola vez y lo pasa. En pruebas: `Random.new(12345)`. [Juicio]
- Todo "por segundo" recibe `dt` como argumento; el servicio llama con `dt` real, la prueba con `dt` simulado. Nunca `os.clock()` dentro de `rules/`.
- Pruebas de balance [Juicio]: "un jugador que compra siempre la mejora más barata alcanza el bioma 2 entre el minuto 20 y 40"; si un cambio de números rompe la ventana, la prueba falla y el cambio exige decisión. Propiedades útiles: monedas nunca negativas, el medidor nunca sube sin evento, el coste de mejora es monótono creciente, migración idempotente.
- Property-based: no hay librería madura confirmada para Luau **[Sin verificar]**. Basta un bucle con `Random.new(seed)` generando 1 000 casos y comprobando invariantes.

### Dobles (mocking) y costuras

- Los servicios reciben sus dependencias en un parámetro `deps` (tabla tipada), nunca `game:GetService` dentro de la lógica:

```luau
--!strict
export type ProfileStoreLike = {
	load: (key: string) -> (boolean, any?),
	save: (key: string, data: any) -> boolean,
}
export type Deps = { store: ProfileStoreLike, clock: { now: () -> number }, random: Random }
```

- `FakeDataStore`: tabla en memoria con `GetAsync/SetAsync/UpdateAsync` y modos de fallo programables (`failNext(n)`, latencia simulada con reloj falso). Probar reintentos y cierre del servidor con guardado pendiente.
- `FakeMarketplace`: registra `PromptProductPurchase` y permite disparar `ProcessReceipt` con el mismo `PurchaseId` dos veces.
- `FakePlayers`: tabla con `UserId`, `Name` y evento `PlayerRemoving` falso.
- Anti-patrón: no usar `jest.fn` para reemplazar `game`; si necesitas mockear el DataModel, la costura está mal puesta.

## Definición de terminado

### Tarea

- [ ] La prueba que describe la conducta se escribió primero y se vio fallar (rojo registrado en la nota de la tarea).
- [ ] Verde local con `jest-roblox` y verde en CI.
- [ ] `luau-lsp analyze`, formateador y linter sin avisos nuevos (herramientas: otro agente).
- [ ] Revisión con la lista de abajo (agente con contexto limpio y luego humano); sin hallazgos bloqueantes abiertos.
- [ ] Si toca motor: playtest solo de la conducta, anotado (qué, cómo, resultado).
- [ ] Doc comment en cada función pública nueva y, si hay decisión, una línea en el registro de decisiones.
- [ ] Evidencia en el PR: salida real de los comandos, no "debería pasar".

### Sprint

- [ ] Todas las tareas terminadas según lo anterior; ninguna "casi".
- [ ] Suite completa verde en CI sobre `main`.
- [ ] Playtest de 4 niveles hecho (protocolo abajo) y resultados anotados.
- [ ] Lugar de prueba publicado con la versión del sprint; migraciones ensayadas si hubo cambio de datos.
- [ ] Defectos abiertos clasificados: bloqueante (se arregla antes del cierre) o aplazado (issue con etiqueta).
- [ ] Demo de la función de 5 minutos entre los 3.
- [ ] Notas de sprint: qué se hizo, qué se aplazó, cifras de balance cambiadas.

### Protocolo de playtest

1. **Solo, Studio (10 min)**: Play Solo; recorrer el bucle completo: recoger criatura, cargar, tirar del carro, medidor, entregar, ganar monedas, comprar mejora. Consola sin errores ni warnings nuevos.
2. **Multi-cliente, Studio (10 min)**: Test > Clients and Servers con 2-3 clientes. Dos jugadores en el mismo biome; uno sale a mitad de carga; ver que el estado de la criatura y el carro se replica y que no hay duplicación de monedas.
3. **Teléfono real (10 min)**: instalar Roblox, abrir el lugar de prueba; controles táctiles, legibilidad de la UI, FPS aproximados, carga inicial, sin cortes al volver a la app.
4. **Lugar de prueba publicado (15 min)**: guardar, salir, volver a entrar (perfil cargado); comprar un producto con cuenta de prueba; tutorial desde perfil nuevo; comprobar que los eventos de analítica aparecen.

Checklist corta de cada playtest: [ ] arranca sin errores · [ ] bucle central completo · [ ] guardado y recarga · [ ] compra · [ ] salida de jugador a mitad · [ ] sin pérdida de monedas · [ ] móvil usable · [ ] rendimiento aceptable.

## Lista de revisión de código

Se aplica a todo diff; un agente la pasa primero con contexto limpio, el humano revisa el resto.

1. **Alcance y tamaño**: el diff hace una tarea; <400 líneas de cambio real; sin refactors mezclados. Si no, se devuelve para dividir.
2. **Pruebas**: hay prueba nueva que falla sin el cambio; describe una conducta, no una implementación; sin dobles que reimplementen la lógica probada.
3. **Tipado**: `--!strict`; sin `any` salvo en el borde de datos con validación; tipos exportados reutilizados, no copiados.
4. **Autoridad del servidor**: ningún valor del cliente se acepta sin validar tipo, rango y dueño; monedas, medidor y compras solo en servidor; remotes con validador.
5. **Legibilidad y duplicación**: nombres de dominio (cart, creature, sleep), funciones cortas, sin números mágicos (constantes de configuración), sin copia de lógica que ya existe en `rules/`.
6. **Limpieza de recursos**: toda conexión, `task.spawn` en bucle, instancia temporal y estado por jugador se libera en `PlayerRemoving` o `Destroy`; sin conexiones anónimas sin guardar.
7. **Rendimiento (alertas)**: bucles por frame sin necesidad, `GetDescendants`/`FindFirstChild` repetidos, creación de instancias en caliente, replicar a todos lo que es de uno, `wait()` en vez de `task.wait()`, DataStore dentro de bucles.
8. **Datos y seguridad de lanzamiento**: cambia el esquema de perfil → migración + prueba; cambia un valor de balance → decisión anotada; sin secretos, ids de producción ni claves en el código.

Para mantener las revisiones pequeñas [Juicio]: una tarea por rama; PR borrador desde el primer commit; el agente autor adjunta qué probó y qué no; los hallazgos menores se anotan y no abren rondas (regla de bucle acotado del kit: 2 rondas, luego worker más capaz, 4 y se detiene); revisores solo con `git diff`/`git show`, nunca con `checkout` en el repo principal (Rojo sirve a Studio desde él).

## Práctica de sprints

### Cómo cortar una función en tareas

Cada función entrega 5 tipos de tarea, cada uno con criterio verificable [Juicio]:

1. **Regla pura** (`rules/` + pruebas): independiente del motor, probable en CLI.
2. **Costura de servicio** (deps + dobles + prueba de integración).
3. **Capa de motor** (remote, carga de modelo, UI): playtest con lista.
4. **Datos** (esquema, migración, fixture).
5. **Humo y evidencia** (script de humo, playtest, nota).

Orden: 1 → 2 → 3 en cadena corta; 4 en paralelo con 1; 5 al final. Una tarea que no puede probarse sola se corta de nuevo. Ejemplo para "medidor de sueño": regla de drenaje, regla de golpes, regla de despertar, servicio que aplica `dt`, replicación al HUD, playtest.

### Congelación de alcance dentro del sprint

- Al cerrar la planificación (día 1), el alcance queda fijado; cambiarlo exige que los 3 lo acepten y que algo de igual tamaño salga.
- Todo cambio de reglas de diseño se anota como decisión con un número (registro ligero, una línea: fecha, qué, por qué, quién). La experiencia previa (~200 decisiones) sugiere un tope: si una decisión no cambia código ni balance, no se registra [Juicio].
- Colchón: reservar ~20 % de la capacidad del sprint para lo descubierto.

### Trabajo descubierto

- Se anota como issue en el momento, con una línea y la etiqueta `descubierto`; no se hace en la tarea en curso.
- Triaje diario de 5 min: bloqueante para el sprint → entra y sale otra cosa; si no → cola del siguiente sprint; si es una trampa de lanzamiento (datos, dinero) → se promueve.
- Un fallo encontrado en playtest nace con su prueba en rojo.

### Documentación mínima

- **ADR de una página** solo para decisiones difíciles de revertir (esquema de perfil, modelo de economía, estructura de servicios): contexto, decisión, consecuencias. Máximo ~10 en total.
- **README por carpeta** (`rules/`, `services/`): propósito, qué puede importar, cómo se prueba, tres líneas.
- **Comentarios de documentación** `---` en funciones públicas. **Moonwave** (`evaera/moonwave`) genera sitio desde ellos y lee los tipos de Luau [Fuente: docs]; pero la crate publicada que vi es 1.3.0 y el último release con fecha visible es 1.2.1 de 2024-11-26, y no pude confirmar actividad reciente. Veredicto [Juicio]: **no lo adoptamos** en 3 semanas; usamos el formato de comentarios compatible por si se quiere después.
- La spec/plan vive en el repo; las notas de sprint, en el propio sprint.

### Qué medir en el soft launch

Solo lo que cambia una decisión [Juicio]:

- Retención D1 y D7; duración media de sesión.
- Embudo del tutorial: cada paso (recoger, cargar, entregar, comprar mejora); abandono por paso.
- Primer minuto: tiempo hasta la primera entrega.
- Economía: monedas por hora y tiempo hasta la primera mejora/bioma (contra la simulación).
- Conducta de carro: % de criaturas que despiertan, % que escapan, tiempo medio de trayecto.
- Conversión de la tienda, ARPDAU; compras con error de recibo.
- Errores: tasa de errores de servidor y de cliente por sesión; fallos de carga/guardado de perfil.
- Rendimiento en móvil (FPS, memoria) y tiempo de carga.

## Seguridad de lanzamiento

- **Lugares**: producción y prueba en universos distintos [Juicio]: al ser DataStores por universo, un universo de pruebas aísla los datos de forma real; dentro de un mismo universo, un segundo lugar comparte DataStores. Las pruebas de persistencia y las claves de Open Cloud apuntan al universo de pruebas, nunca al de producción.
- **Interruptores**: valores de balance y funciones (tienda, mutaciones, biomas) detrás de configuración remota para apagar sin publicar. En el entorno hay una skill de Studio `rbx-configs-experimentation` que habla de `ConfigService` (cambios sin reinicio, flags, A/B) [Fuente: lista de skills de Studio; docs oficiales **sin verificar en fuente**]. Valor por defecto seguro en código si falla la lectura.
- **Migraciones**: perfil con `schemaVersion`; migraciones puras `vN → vN+1`, cada una con prueba y fixture; ensayo antes de publicar: copiar perfiles de muestra (del universo de pruebas) y migrar; migración idempotente y que conserve el original hasta confirmar [Juicio].
- **Reversión**: historial de versiones del lugar; restaurar crea una versión nueva y **no** se publica sola, hay que publicar [Fuente: docs Version History]. Un informe de la comunidad indica que revertir la experiencia no siempre revierte un lugar secundario [Fuente: DevForum, caso aislado]. Por eso: un solo lugar principal; probar la reversión una vez en el universo de pruebas. Los datos no se revierten: **lo que se revierte es el código, no los perfiles**; de ahí que las migraciones sean aditivas y compatibles hacia atrás durante una versión.
- **Antes de publicar**: lista de 6 puntos: suite verde en CI, playtest de 4 niveles, migración ensayada, interruptores en valores de lanzamiento, plan de reversión escrito, alguien disponible las 2 h siguientes.
- **Después de publicar**: revisar a los 15 min, 1 h y 24 h: errores de servidor/cliente en el panel de Creator Hub (**ruta exacta sin verificar en fuente**), embudo de analítica, fallos de guardado, quejas en comentarios. Umbral para apagar con interruptor o revertir: definirlo antes (por ejemplo, fallos de guardado >1 % de sesiones).

## Alternativas consideradas

| Opción | Estado verificado | Por qué no |
| --- | --- | --- |
| **TestEZ** | Repo `Roblox/TestEZ` archivado por el propietario el 2024-09-14, solo lectura [Fuente] | Archivado; sin mantenimiento |
| **`lute test`** (Lute) | Descubre `.test.luau`/`.spec.luau`; filtros `--suite`/`--case`; soporte Windows y mocking no mencionados [Fuente] | Runner-up. Fuera de Roblox y rápido, pero API de aserciones, mocks y madurez **sin verificar**; dos sintaxis de prueba si se mezcla con Jest-Lua. Se adopta solo si el spike muestra latencia alta |
| **Lune** (v0.11.2, "30 Nov", año no visible; crate 0.10.4 vista) | Runtime Luau independiente con librería `roblox` para manipular lugares y fs/net [Fuente]; Jest-Lua no corre en él | No ejecuta Jest-Lua; haría falta un framework distinto |
| **frktest** | No pude abrir su repo | **Sin verificar** |
| **run-in-roblox** | La URL `Roblox/run-in-roblox` dio 404; las docs de Jest-Lua lo nombran como requisito de CLI [Fuente: búsqueda] | Fuente de estado no confirmada; jest-roblox-cli lo sustituye |
| **jest-rodeo** (`revvy02`) | Descrito como CLI de jest-luau con objetivo cloud y modo `--ci`; no pude abrir la página | Sin verificar; menos documentado que jest-roblox-cli |
| **Open Cloud Luau Execution sin CLI** | Documentado, límites arriba | Plan B: script `runCLI` propio; más trabajo de pegamento |
| **Studio MCP `execute_luau`** | Incluido en el servidor MCP oficial; `datamodel_type` Edit/Client/Server, `start_stop_play`, consola [Fuente] | Ideal para el agente en local y playtests; no sirve como puerta de CI |

## Dudas abiertas

1. Latencia real de `jest-roblox-cli --backend studio-cli` en Windows y su estabilidad (spike día 1; criterio: ≤15 s por suite pequeña, 0 fallos aleatorios en 10 ejecuciones).
2. Nombres de flags y requisito de Node/lute del CLI (¿el binario basta sin Node?).
3. Si Jest-Lua + fake timers funcionan sin motor completo, o hay que fiarse del reloj propio (la propuesta ya lo evita).
4. Si Open Cloud Luau Execution tiene coste o cuota adicional en 2026 (no aparece en la página abierta).
5. Estado y madurez de `lute test` y de Lute 1.x para tipos/config; decide el runner-up.
6. Opción de entorno de pruebas de Roblox (universo separado vs lugar secundario) y rutas exactas de errores y analítica en Creator Hub.
7. Confirmar año/fecha de releases de Lune y fechas de releases de Jest-Lua y jest-roblox-cli (las páginas no los mostraron).
8. Decisión del equipo: ¿se acepta el tope de ~10 ADR y el 20 % de colchón?

## Fuentes

- Jest-Lua, `https://github.com/jsdotlua/jest-lua`: README (jest-globals 3.10.0, "only inside Roblox", alineado Jest 27.4.7), consultado 2026-12-11; sin fecha de release visible.
- Jest-Lua docs runCLI, `https://jsdotlua.github.io/jest-lua/cli`: opciones `ci`, `clearMocks`, `testNamePattern`, `json`; consultado 2026-12-11; leído solo ~100 000 de 126 433 caracteres.
- jest-roblox-cli, `https://github.com/christopher-buss/jest-roblox-cli`: backends, requisitos, binario Windows; consultado 2026-12-11; sin versión/fecha visible. Resumen npm `https://socket.dev/npm/package/%40isentinel%2Fjest-roblox` (HTTP 403, solo vía snippet de búsqueda).
- Roblox Luau Execution (referencia), `https://create.roblox.com/docs/cloud/reference/features/luau-execution.md`, `last_updated` 2026-12-11: límites, scopes, tasas.
- DevForum, "[Beta] Open Cloud Engine API for Executing Luau", `https://devforum.roblox.com/t/beta-open-cloud-engine-api-for-executing-luau/3172185` (solo vía búsqueda; cifras antiguas del beta, superadas por las docs).
- TestEZ, `https://github.com/Roblox/TestEZ`: archivado el 2024-09-14; consultado 2026-12-11.
- Lune, `https://github.com/lune-org/lune` y `/releases`: 0.11.2 (30 Nov), 0.11.1 (21 Oct), 0.11.0 (11 Oct), año no visible; crate 0.10.4 en `https://docs.rs/crate/lune/latest`.
- Lute `test`, `https://lute.luau.org/cli/test.html`: consultado 2026-12-11; sin versión visible.
- Studio MCP server, `https://create.roblox.com/docs/studio/mcp` y `https://github.com/Roblox/studio-rust-mcp-server`: solo vía resultados de búsqueda; consultadas las herramientas `execute_luau`, `start_stop_play`, consola.
- Version History, `https://create.roblox.com/docs/projects/version-history`: restauración crea versión nueva, no se publica sola (vía búsqueda); consultado 2026-12-11.
- Moonwave, `https://github.com/evaera/moonwave`, `https://eryn.io/moonwave/`, `https://lib.rs/crates/moonwave`: crate 1.3.0 en docs.rs; 1.2.1 el 2024-11-26 en lib.rs; actividad reciente sin confirmar.
- run-in-roblox: `https://github.com/Roblox/run-in-roblox` devolvió 404; **sin verificar**.
- jest-rodeo (`revvy02/jest-rodeo`), frktest: **sin verificar en fuente**.
- Lista de skills del Studio MCP del entorno (`rbx-configs-experimentation`, `rbx-unit-test`, `rbx-network-simulator`, `rbx-device-simulator-lua`): útil para el agente local, no consultadas en detalle.
