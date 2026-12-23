# 001 · Tareas (versión 9)

Contrato autoritativo: [tasks.json](tasks.json). Esta página lo resume para leerlo; si difieren, manda el JSON. Plan de ejecución: [plan.md](plan.md) (2026-12-11); pasos del sprint 2 en [plan-s2.md](plan-s2.md) (2026-12-13), del sprint 3 en [plan-s3.md](plan-s3.md) (2026-12-13), del sprint 4 en [plan-s4.md](plan-s4.md) (2026-12-13), del sprint 5 en [plan-s5.md](plan-s5.md) (2026-12-13), del sprint 6 en [plan-s6.md](plan-s6.md) (2026-12-22, provisional) y del sprint 7 en [plan-s7.md](plan-s7.md) (2026-12-22, provisional).

Plan escrito el 2026-12-11 tras aprobar la spec versión 2 (D01–D31); decisiones de constructor D32–D35.

## Contrato de ejecución

Tres líneas en paralelo (A, B y C), una por desarrollador, cada uno con sus agentes; dentro de una línea, en orden de número. Dos tareas de líneas distintas que pueden correr a la vez no tocan los mismos archivos. Cada sprint abre con su plan detallado (plan-s<N>.md) y su tarea de contratos, y cierra con la definición de terminado de la guía. Una tarea con cut_block sale entera si el tiempo no alcanza, en el orden legendary, coleccion, vip, canyon, progresion-tardia (D28). Las tareas con owner usuario las hace el usuario. Push, merge y PR, solo cuando el desarrollador lo pide; publicar en producción, solo cuando el usuario lo pide.

## Hitos

- **S1 · Cimientos y carga en brazos** (planned, 2026-12-12 a 2026-12-14): R001-T001 a R001-T021. Puerta: R001-T021. Salida: Capturar una bestia y llevarla en brazos al corral en un mapa gris, en el teléfono de referencia; Puerta de calidad e integración continua en marcha; Las seis pruebas técnicas resueltas, cada una con su decisión (D36 a D41); Kit de trabajo con IA definido.
- **S2 · El viaje a pie** (planned, 2026-12-15 a 2026-12-17): R001-T022 a R001-T033, R001-T099 y R001-T100. Puerta: R001-T033. Salida: Viaje completo en Meadow: barra, peso, baches, Sprint, Calm y bestias sueltas; Control del viaje hecho por los tres en un teléfono.
- **S3 · Corral y monedas** (planned, 2026-12-18 a 2026-12-20): R001-T034 a R001-T044 y R001-T101 a R001-T103. Puerta: R001-T044. Salida: Cobrar monedas, comprar mejoras y conservar el progreso entre sesiones; Primera mejora antes de 3 min en la simulación.
- **S4 · Caminadora y renacimientos** (planned, 2026-12-21 a 2026-12-23): R001-T045 a R001-T057 y R001-T104. Puerta: R001-T057. Salida: Entrenar Speed en la caminadora propia y renacer; Primer renacimiento hacia el minuto 15 y segundo hacia el 40 en la simulación.
- **S5 · Carros y biomas** (planned, 2026-12-24 a 2026-12-26): R001-T058 a R001-T070 y R001-T105 a R001-T107. Puerta: R001-T070. Salida: Tirar de un carro y jugar los biomas del alcance; E11 medido en el teléfono de referencia.
- **S6 · Tienda y tutorial** (planned, 2026-12-27 a 2026-12-29): R001-T071 a R001-T084, R001-T108 y R001-T109. Puerta: R001-T084. Salida: Comprar con Robux sin duplicados, completar el tutorial y ver los embudos en la analítica; Recursos con moderación subidos y aprobados.
- **S7 · Acabado y lanzamiento** (planned, 2026-12-30 a 2027-01-01): R001-T085 a R001-T098 y R001-T110 a R001-T124. Puerta: R001-T098. Salida: E01 a E18 con evidencia, y dicho lo que pide personas; Cada pantalla mirada en tres tamaños y en sus cinco estados; Experiencia publicada y vigilada a los 15 min, a la hora y a las 24 h.

## Tareas

### R001-T001 · Cuentas, claves y teléfono de referencia

- **Hito:** S1 · **Línea:** C · **Dueño:** usuario · **Estado:** planned · **Depende de:** nada
- **Recorte:** no
- **Aprobación:** user_action. La hace el usuario; el equipo no puede sustituirlo.
- **Alcance:** `docs/entorno.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - Repositorio creado en la organización del estudio en GitHub, con acceso de escritura para los tres desarrolladores
  - Universo de pruebas creado bajo el grupo, con su lugar inicial; identificadores de universo y de lugar anotados en docs/entorno.md
  - Clave de Open Cloud creada con el usuario, no con el grupo, con permiso para publicar el lugar, ejecutar Luau y usar los DataStores del universo de pruebas
  - La clave está guardada como secreto ROBLOX_OPEN_CLOUD_API_KEY del entorno staging de GitHub; su valor no aparece en el repositorio ni en el chat
  - «Studio Access to API Services» activado solo en el universo de pruebas
  - Teléfono Android de gama baja elegido y su modelo anotado en docs/entorno.md
- **Verificación:** Los tres desarrolladores confirman acceso al repositorio y al universo de pruebas; docs/entorno.md no contiene ningún secreto

### R001-T002 · Esqueleto del repositorio y cadena de herramientas

- **Hito:** S1 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** nada
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `rokit.toml`, `wally.toml`, `wally.lock`, `default.project.json`, `test.project.json`, `.luaurc`, `selene.toml`, `stylua.toml`, `.gitignore`, `.gitattributes`, `README.md`, `src/shared/Config/Game.luau`, `specs/001-lanzamiento/trials/D36-rojo-y-wally.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - rokit.toml fija rojo 7.7.1, luau-lsp 1.70.1, selene 0.33.0, StyLua 2.6.0, lune 0.11.2, wally 0.3.2 y jest-roblox 0.4.12
  - wally.toml declara Trove 1.8.0 y Signal 2.0.3 y, como dependencias de desarrollo, jest y jest-globals 3.10.0; wally.lock está en git
  - default.project.json construye el juego con src/shared, src/server, src/client, Packages y vendor; test.project.json añade tests
  - `rojo build default.project.json -o build/game.rbxl` termina con código 0
  - Config.Game expone Title = "Don't Wake the Beast!" y MaxPlayers = 8, congelado
  - Resultado de la prueba anotado en trials/D36-rojo-y-wally.md: pasa, o se cambia a pesde con el registro de Wally
- **Verificación:** `rokit install`, `wally install` y `rojo build` sin errores; salida pegada en la nota de la tarea

### R001-T003 · Pruebas con Jest-Lua y jest-roblox

- **Hito:** S1 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T002
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `jest.config.luau`, `tests/smoke.spec.luau`, `tests/fakes/FakeClock.luau`, `tests/fakes/FakeClock.spec.luau`, `specs/001-lanzamiento/trials/D38-jest-roblox.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - `jest-roblox --backend studio-cli` corre tests/ contra test.project.json y termina con código 0
  - Una prueba que falla a propósito hace terminar el comando con código distinto de 0
  - FakeClock.new(start) expone now() y advance(seconds), con sus pruebas
  - La suite corre en 15 s o menos y diez corridas seguidas dan el mismo resultado
  - Resultado anotado en trials/D38-jest-roblox.md: pasa, o se usa un script runCLI propio lanzado en Studio
- **Verificación:** Diez corridas cronometradas de `jest-roblox --backend studio-cli`; tiempos y resultados en la nota del ensayo

### R001-T004 · Comprobaciones de arquitectura: tools/arch

- **Hito:** S1 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T002
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `tools/arch.luau`, `tools/lib/`, `tools/tests/`
- **Escenarios:** ninguno
- **Aceptación:**
  - Falla si hay más de un *.server.luau o más de un *.client.luau en src/
  - Falla si un archivo importa una capa de número mayor que la suya, o si hay un ciclo de require
  - Avisa con 300 líneas por archivo y falla con más de 400; falla con una función de más de 50 líneas
  - Falla si un archivo de src/ o tests/ no empieza por --!strict
  - Falla si src/shared/Rules o src/shared/Config contienen game, workspace, Instance, task., os.clock o Random.new() sin semilla
  - Falla si un módulo de src/shared/Rules no tiene su archivo de pruebas con el mismo nombre en tests/shared/Rules
  - Cada comprobación tiene un caso que pasa y uno que falla en tools/tests/
- **Verificación:** `lune run tools/tests/arch.test` sin fallos; `lune run tools/arch` sobre el repo termina con código 0

### R001-T005 · Puerta de calidad: tools/check y hooks de git

- **Hito:** S1 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T004, R001-T003
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `tools/check.luau`, `.luau-analyze.json`, `.githooks/pre-commit`, `.githooks/pre-push`, `specs/001-lanzamiento/trials/D37-analizador-de-tipos.md`, `README.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - `lune run tools/check` ejecuta en orden: formato, linter, análisis de tipos en estricto, tools/arch, pruebas y construcción del lugar, y se detiene en el primer fallo con código distinto de 0
  - `lune run tools/check -- --fast` ejecuta solo formato y linter
  - El análisis usa el analizador nuevo y da cero errores sobre el esqueleto
  - pre-commit llama a la versión rápida y pre-push a la completa; core.hooksPath queda documentado en README.md
  - Resultado anotado en trials/D37-analizador-de-tipos.md: pasa, o se usa el analizador antiguo con --flag:LuauSolverV2=false
- **Verificación:** `lune run tools/check` completo sobre el repo limpio, y con un error de tipo sembrado a mano que lo hace fallar

### R001-T006 · Publicación al universo de pruebas por Open Cloud

- **Hito:** S1 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T002, R001-T001
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `tools/publish.luau`, `.github/workflows/publish.yml`, `specs/001-lanzamiento/trials/D39-publicacion-open-cloud.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - `lune run tools/publish -- staging` construye build/game.rbxl y lo publica en el lugar de pruebas de docs/entorno.md
  - La clave se lee de la variable de entorno ROBLOX_OPEN_CLOUD_API_KEY; el script nunca la imprime
  - publish.yml publica al entorno staging solo al lanzarlo a mano
  - La versión publicada aparece en el historial del lugar de pruebas
  - Resultado anotado en trials/D39-publicacion-open-cloud.md: pasa, o se publica a mano desde Studio hasta resolverlo
- **Verificación:** Número de versión del lugar de pruebas antes y después de publicar, anotado en la nota del ensayo

### R001-T007 · Integración continua en GitHub Actions

- **Hito:** S1 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T005, R001-T006
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `.github/workflows/ci.yml`
- **Escenarios:** ninguno
- **Aceptación:**
  - ci.yml instala las herramientas con Rokit y los paquetes con Wally, y ejecuta `lune run tools/check`
  - Las pruebas corren en una sola tarea de Open Cloud por ejecución, contra el universo de pruebas
  - Un push con una prueba rota deja la ejecución en rojo; el mismo push corregido la deja en verde
  - Rokit se instala en CI desde una versión fijada, por acción con su SHA o por release con su suma; ningún paso descarga y ejecuta un instalador de una rama sin fijar
- **Verificación:** Dos ejecuciones de CI enlazadas en la nota: una en rojo provocada y una en verde

### R001-T008 · Kit de trabajo con IA: instrucciones, skills y MCP

- **Hito:** S1 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T002
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `CLAUDE.md`, `AGENTS.md`, `.mcp.json`, `docs/plantillas/`
- **Escenarios:** ninguno
- **Aceptación:**
  - AGENTS.md apunta a docs/guia-de-ingenieria.md como norma, nombra `lune run tools/check` como puerta y enumera las skills que se cargan para planificar, probar primero, depurar, verificar y revisar; CLAUDE.md lo importa
  - AGENTS.md fija: una tarea por rama, commits sin atribución a asistentes, y push, merge y PR solo cuando el desarrollador lo pide
  - .mcp.json declara los MCP comunes (Roblox Studio y Linear) sin ningún secreto
  - docs/plantillas/ contiene la plantilla de servicio, de módulo de reglas, de máquina de estados, de componente de interfaz y de archivo de pruebas, las cinco en --!strict
  - Un agente nuevo, sin más contexto que el repositorio, crea un módulo de reglas con su prueba siguiendo las plantillas y pasa la puerta
- **Verificación:** Sesión de agente con contexto limpio que crea Rules/Example con su prueba y pasa `lune run tools/check` completo; el módulo de ejemplo se borra después

### R001-T009 · Kit de recursos FOLK: instalación auditada y dos pruebas de recursos

- **Hito:** S1 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T008, R001-T006
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `docs/kit-recursos-folk.md`, `docs/kit-auditoria/`, `spikes/kit/`, `specs/001-lanzamiento/trials/D43-recursos-folk.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - Los tres desarrolladores tienen el plugin LihFolk Vault V2 en la versión 2.5.0, instalado desde la copia auditada de kit-folk/ y con las notas extraídas; AGENTS.md dice que las dudas de plataforma se buscan en el vault y que la guía manda donde difieran
  - AGENTS.md recoge las condiciones de docs/kit-auditoria/README.md: paquetes fuera del repositorio, instalación a mano sin pegar al agente los textos de instalación, Blender con --factory-startup desde una carpeta de trabajo, y el Luau de terceros como referencia que se reescribe en --!strict
  - `git ls-files kit-folk` no devuelve nada y ningún archivo de un paquete está en el historial
  - En la copia de kit-folk/ están hechas las dos ediciones de docs/kit-auditoria/README.md: sin respaldo de sys.path hacia ~/.claude/skills en los 23 scripts del paquete de modelos y sin la línea 5 de scripts/forest_props.py de las caminadoras
  - Una bestia de prueba, exportada como una sola malla de 2.500 triángulos o menos con textura de 512 px, se ve en el teléfono de referencia dormida y con rabieta, animada desde el cliente y sin Humanoid
  - La caminadora Boxcar del paquete está en el universo de pruebas, subida bajo el grupo, con la cinta solo visual, el atlas reducido a 512 px y sin bucles por instancia; se ve en el teléfono de referencia
  - trials/D43-recursos-folk.md anota el resultado de las dos pruebas con sus capturas, los triángulos y el tiempo de fotograma medidos
  - El código de las dos pruebas queda en spikes/kit/ y no se importa desde src/
- **Verificación:** `git ls-files kit-folk` sin salida; capturas del teléfono de la bestia y de la caminadora enlazadas en trials/D43-recursos-folk.md; `lune run tools/check` completo

### R001-T010 · Ciclo de vida, contexto y sesión de jugador

- **Hito:** S1 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T005
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Main.server.luau`, `src/client/Main.client.luau`, `src/shared/Types/Context.luau`, `src/shared/Types/Result.luau`, `src/shared/Infra/Lifecycle.luau`, `src/shared/Infra/Log.luau`, `src/server/Services/PlayerSession.luau`, `tests/shared/Infra/Lifecycle.spec.luau`, `tests/server/Services/PlayerSession.spec.luau`, `tests/fakes/FakePlayers.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Lifecycle.run llama a init de todos los módulos en el orden de la lista y después a start de todos
  - Un init que falla detiene el arranque nombrando el módulo; un start que falla se registra y los demás arrancan
  - PlayerSession crea una sesión por jugador presente o que entra, con su Trove, y la destruye al salir
  - ServerContext y ClientContext tienen un campo tipado por módulo del sprint
  - Main.server y Main.client listan todos los módulos del sprint; los que aún no están hechos son esqueletos con name, init y start
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores en la consola

### R001-T011 · Capa de red: acciones, validación, límite de frecuencia y repetición

- **Hito:** S1 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T010
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Infra/Net/`, `src/shared/Infra/RateLimiter.luau`, `src/shared/Infra/OpLog.luau`, `src/server/Services/NetRouter.luau`, `src/client/Controllers/NetClient.luau`, `tests/shared/Infra/Net/`, `tests/shared/Infra/RateLimiter.spec.luau`, `tests/shared/Infra/OpLog.spec.luau`, `tests/server/Services/NetRouter.spec.luau`
- **Escenarios:** E09
- **Aceptación:**
  - Infra/Net/Actions declara cada acción con su esquema de argumentos, su límite de frecuencia y si cambia estado
  - NetRouter valida en orden: forma y rango, límite de frecuencia, repetición por opId y sesión cargada; después ejecuta
  - Rechaza argumentos de tipo erróneo, NaN, infinito, cadenas de más de 64 caracteres y claves que el esquema no declara
  - Una acción repetida con el mismo opId devuelve el resultado anterior sin ejecutarse otra vez; se recuerdan los últimos 64 por jugador
  - Un manejador que lanza error devuelve server_error al cliente y lo registra
  - Ningún otro archivo de src/ crea RemoteEvent ni RemoteFunction
- **Verificación:** `lune run tools/check` completo; búsqueda de texto que confirma que solo Infra/Net crea remotos

### R001-T012 · Estado del jugador hacia el cliente: PlayerStateSync

- **Hito:** S1 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T011
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Infra/PlayerStateSync.luau`, `src/shared/Infra/StateKeys.luau`, `src/client/State/`, `tests/shared/Infra/PlayerStateSync.spec.luau`, `tests/client/State/`
- **Escenarios:** ninguno
- **Aceptación:**
  - PlayerStateSync.set(session, key, value) marca la clave y el envío agrupa los cambios cada 0,1 s como máximo
  - Al quedar lista la sesión, el cliente recibe una foto completa
  - Solo el dueño recibe su estado
  - Una clave que no está en StateKeys se rechaza con error
  - ClientState.get(key) y ClientState.changed(key) dan el valor actual y su señal; useClientState(key) lo expone a la interfaz
- **Verificación:** `lune run tools/check` completo

### R001-T013 · Prueba de Server Authority con carga en brazos y carro de prueba

- **Hito:** S1 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T006, R001-T003
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `spikes/authority/`, `specs/001-lanzamiento/trials/D40-server-authority.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - Lugar de prueba con Workspace.AuthorityMode = Server donde el personaje camina con una caja soldada a los brazos y, aparte, tira de un carro de un solo ensamble
  - Probado en el teléfono de referencia con el lugar publicado en el universo de pruebas
  - Anotado: si el personaje y el carro se mueven sin saltos visibles, latencia percibida al girar y al frenar, y si un cliente modificado puede mover al personaje más rápido de lo permitido
  - Decisión anotada en trials/D40-server-authority.md con la evidencia: Server Authority, o el cliente mueve y el servidor vigila con las reglas R-MOV del informe 04
  - La nota dice qué ajustes del proyecto exige el modo elegido
- **Verificación:** Vídeo o capturas del teléfono enviados al equipo; decisión firmada por los tres en la nota del ensayo

### R001-T014 · Movimiento y entrada según el modo elegido

- **Hito:** S1 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T013, R001-T010
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Movement.luau`, `src/client/Controllers/Input.luau`, `src/shared/Config/Movement.luau`, `default.project.json`, `tests/server/Services/Movement.spec.luau`, `tests/client/Controllers/Input.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Movement.positionOf(session) devuelve la posición que ve el servidor
  - Movement.setWalkFactor(session, factor) cambia la velocidad del personaje; factor fuera de 0,35 a 3 se rechaza con error
  - Input traduce toque, teclado y mando en las acciones abstractas Capture, Sprint y Calm, con sus señales de inicio y fin
  - default.project.json fija los ajustes del proyecto que pide el modo elegido
- **Verificación:** `lune run tools/check` completo; Play en Studio y en el teléfono con el lugar publicado

### R001-T015 · Mundo gris: fila de corrales, plaza y franja de Meadow

- **Hito:** S1 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T014
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/World.luau`, `src/shared/Rules/WorldLayout.luau`, `src/server/Services/World.luau`, `tests/shared/Rules/WorldLayout.spec.luau`, `tests/server/Services/World.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - WorldLayout.plot(index) devuelve, solo con números, el origen, el centro del corral, la zona de entrega, el punto de la caminadora, el punto del cartel y el punto de aparición de las parcelas 1 a 8
  - Las ocho parcelas no se solapan y van en fila
  - World genera el mundo desde Config.World repartiendo el trabajo en lotes de 3 ms por fotograma como máximo
  - Cada jugador recibe una parcela libre al entrar y la libera al salir; el cartel muestra su nombre
  - World.isInDeliveryZone(session, position) es cierto solo dentro de la zona de entrega de la parcela propia
  - Todo lo generado va anclado, con CanTouch y CanQuery activos solo donde se usan
- **Verificación:** `lune run tools/check` completo; Play en Studio con dos clientes: cada uno aparece en su parcela

### R001-T016 · Reglas mínimas de bestia y de captura

- **Hito:** S1 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T005
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Types/Beast.luau`, `src/shared/Config/Beasts.luau`, `src/shared/Config/Trip.luau`, `src/shared/Rules/BeastFsm.luau`, `src/shared/Rules/CaptureRules.luau`, `tests/shared/Rules/BeastFsm.spec.luau`, `tests/shared/Rules/CaptureRules.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - BeastFsm.next(state, event) devuelve el estado siguiente o nil si la transición no existe
  - Estados: Sleeping, Carried, Loose, Penned y Gone
  - CaptureRules.canCapture rechaza con su código: a más de 8 studs, sin hueco, bestia que no está Sleeping ni Loose, jugador avisado por Sprint y jugador que la perdió
  - CaptureRules.holdSeconds devuelve 2 para una bestia dormida y 1,5 para una suelta
  - Config.Beasts tiene una especie Common de Meadow para el sprint, con todos sus campos
- **Verificación:** `lune run tools/check` completo

### R001-T017 · Guardado con ProfileStore y prueba en servidor publicado

- **Hito:** S1 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T010, R001-T006
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `vendor/ProfileStore.luau`, `src/shared/Types/Profile.luau`, `src/shared/Rules/ProfileRules.luau`, `src/server/Services/Persistence.luau`, `tests/shared/Rules/ProfileRules.spec.luau`, `tests/server/Services/Persistence.spec.luau`, `tests/fakes/FakeProfileStore.luau`, `specs/001-lanzamiento/trials/D41-profilestore.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - vendor/ProfileStore.luau es el módulo del commit del 2025-07-31, con el commit anotado en su cabecera
  - ProfileRules.template() devuelve el perfil versión 1 y ProfileRules.migrate(data) lo lleva a la versión actual
  - Si la carga falla tres veces, el jugador sale con un mensaje y nada se escribe
  - Si otro servidor toma la sesión, el jugador es expulsado
  - Al salir el jugador y al cerrar el servidor, la sesión se cierra dentro de 30 s
  - En un servidor publicado del universo de pruebas: una bestia entregada sigue en el perfil al volver a entrar
  - Resultado anotado en trials/D41-profilestore.md
- **Verificación:** `lune run tools/check` completo; recorrido en el lugar publicado: entregar, salir, volver a entrar

### R001-T018 · Piezas base de la interfaz, con acabado

- **Hito:** S1 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T010, R001-T008
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/UI/`, `tests/client/UI/`
- **Escenarios:** ninguno
- **Aceptación:**
  - Theme reúne en una tabla congelada los colores, los temas de botón, las ocho rarezas, las fuentes, los tamaños y los tiempos de animación, portados de los tokens de Stud UI Clean
  - Primitives contiene Button (estilos Stud, Glossy y Chunky), Window, Label, ProgressBar, ItemSlot, Icon y Toast; cada archivo va en --!strict, tiene 200 líneas o menos y nombra sus instancias en inglés
  - Cada pieza se crea con una función que devuelve un asa tipada con sus funciones de actualización y destroy(); ProgressBar.setValue mueve la barra sin reconstruir la pieza
  - Motion aplica pulsación, soltado, apertura con rebote y cierre con los tiempos de Theme, y anima desde un único bucle todo lo que gira o late
  - Cada pieza interactiva tiene textura, estado de reposo, de pulsación y de foco, y todas se recorren con mando
  - Tras destroy() no queda ninguna conexión ni instancia de la pieza
  - Las texturas (bloques, destello, cabecera y paneles de rareza) son copias propias subidas bajo el grupo, con sus identificadores en UI/Assets.luau; en src/ no queda ningún identificador de recurso ajeno
  - App.luau monta las pantallas de una lista declarada en un solo sitio
  - Áreas táctiles de 44 px o más; nada depende de pasar el cursor por encima
  - Capturas PNG de la galería de piezas en teléfono vertical y horizontal, enviadas al usuario como archivo
- **Verificación:** `lune run tools/check` completo; capturas de la galería

### R001-T019 · Capturar, cargar en brazos y entregar en el corral

- **Hito:** S1 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T012, R001-T015, R001-T016, R001-T017
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Beasts.luau`, `src/server/Services/Trip.luau`, `tests/server/Services/Beasts.spec.luau`, `tests/server/Services/Trip.spec.luau`, `src/shared/Infra/Net/Actions.luau`
- **Escenarios:** E01, E09
- **Aceptación:**
  - Beasts mantiene las bestias del mundo en una tabla; cada una existe en un solo estado
  - CaptureStart valida con CaptureRules usando la posición del servidor; CaptureFinish la concede si pasaron 2 s y sigue siendo válida
  - Alejarse a más de 8 studs o llamar a CaptureCancel anula la captura en curso
  - Con una bestia en brazos, una segunda captura se rechaza con no_room
  - Al entrar con carga en la zona de entrega propia, la bestia pasa al perfil y Trip emite BeastDelivered
  - Pedir la entrega o la captura desde lejos no cambia nada
  - El cliente recibe el estado de la carga por PlayerStateSync y el de las bestias del mundo por atributos
- **Verificación:** `lune run tools/check` completo; Play en Studio con dos clientes

### R001-T020 · Cliente: bestia dormida, bestia en brazos y botón Capture

- **Hito:** S1 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T019, R001-T018
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/Controllers/BeastView.luau`, `src/client/Controllers/Carry.luau`, `src/client/UI/Hud/CaptureButton.luau`, `tests/client/Controllers/BeastView.spec.luau`, `src/client/UI/App.luau`
- **Escenarios:** E01
- **Aceptación:**
  - Cada bestia dormida se dibuja con bloques y un «Zzz» animado, solo para las que están cerca de la cámara
  - El botón Capture aparece a 8 studs o menos de una bestia capturable y muestra el progreso de los 2 s
  - La bestia capturada se ve en los brazos del personaje, para su dueño y para los demás
  - Al entregar, la bestia aparece dentro del corral
  - El cliente tolera que una instancia aún no haya llegado por streaming
- **Verificación:** `lune run tools/check` completo; recorrido en el teléfono: capturar, llevar y entregar

### R001-T021 · Cierre del sprint 1

- **Hito:** S1 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T020, R001-T007, R001-T009, R001-T011
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/001-lanzamiento/acceptance-evidence.md`, `specs/001-lanzamiento/decisions.md`, `docs/rendimiento.md`, `docs/guia-de-ingenieria.md`
- **Escenarios:** E01
- **Aceptación:**
  - Todas las tareas del sprint terminadas y la suite en verde en la rama principal
  - Protocolo de cuatro niveles hecho y anotado: solo en Studio, varios clientes en Studio, teléfono de referencia y lugar de pruebas publicado
  - Versión del sprint publicada en el universo de pruebas
  - Primera medición de rendimiento en el teléfono de referencia anotada en docs/rendimiento.md
  - D36 a D41 escritas en decisions.md a partir de los archivos de trials/, y la tabla de elecciones de la guía actualizada con el resultado de cada prueba
  - Capturas PNG de las pantallas del sprint enviadas al usuario como archivo
  - Defectos abiertos clasificados como bloqueantes o aplazados
- **Verificación:** Entrada del sprint 1 en acceptance-evidence.md con la salida real de `lune run tools/check` completo y el recorrido de los cuatro niveles

### R001-T022 · Plan detallado del sprint 2

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T021
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/001-lanzamiento/plan-s2.md`, `specs/001-lanzamiento/tasks.json`, `specs/001-lanzamiento/tasks.md`, `specs/001-lanzamiento/plan.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - plan-s2.md tiene, por cada tarea del sprint, sus archivos, sus interfaces y sus pasos con casillas
  - Cada valor numérico viene de la spec o queda anotado como valor de partida en Config
  - Los tres desarrolladores lo leyeron y el alcance del sprint queda fijado
  - Números de partida del viaje fijados: ritmo de la barra, peso y Speed de prueba de las cuatro especies de Meadow
- **Verificación:** Autorrevisión de writing-plans hecha: cobertura de la spec, pasos sin ambigüedad y nombres coherentes con los sprints anteriores

### R001-T023 · Contratos del sprint 2: acciones, claves de estado, tipos y módulos

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T022, R001-T100
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Infra/Net/Actions.luau`, `src/shared/Infra/StateKeys.luau`, `src/shared/Types/`, `src/shared/Config/Trip.luau`, `src/shared/Config/Movement.luau`, `src/server/Services/Hazards.luau`, `src/server/Services/Movement.luau`, `src/server/Services/Beasts.luau`, `src/server/Services/Trip.luau`, `src/client/Controllers/NetClient.luau`, `src/client/Controllers/BeastView/init.luau`, `src/client/Controllers/Carry.luau`, `src/client/Controllers/TripControls.luau`, `src/client/Controllers/Effects.luau`, `src/client/Controllers/Audio.luau`, `src/client/UI/Hud/SleepBar.luau`, `src/client/UI/Hud/CalmButton.luau`, `src/client/UI/Hud/SprintButton.luau`, `src/client/UI/World/WeightIndicator.luau`, `src/server/Main.server.luau`, `src/client/Main.client.luau`, `src/client/UI/App.luau`, `tests/client/ClientHarness.luau`, `tests/server/ServerHarness.luau`, `tests/server/Services/Movement.spec.luau`, `tests/client/Controllers/NetClient.spec.luau`, `tests/shared/Infra/Net.spec.luau`, `tests/client/UI/App.spec.luau`, `specs/001-lanzamiento/decisions.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - Acciones CalmStart (con jugador destino opcional), CalmCancel y SprintSet declaradas con esquema y límite de frecuencia
  - Claves de estado trip (carga con valor, instante y ritmo de cada barra), calmCharges, calm y plot
  - Tipos Trip.SleepState, Trip.TripBeast, Trip.CalmView, Trip.Load, Trip.Hazard y Trip.Notice en Types/Trip.luau; señal Hazards.Bumped declarada en su esqueleto
  - Todos los valores del sprint 2 en Config.Trip y Config.Movement, de la spec o marcados como valor de partida en plan-s2.md
  - Types/Context.luau partido por dominio (Types/ProfileStore.luau y Types/Wire.luau) y por debajo de 300 líneas
  - serverTime (Workspace:GetServerTimeNow) en ServerDeps y ClientDeps, anotado como D53
  - Cada módulo y cada pantalla nuevos existen como esqueleto registrado, con sus rellenos tipados, y el juego arranca sin errores
  - ServerContext y ClientContext incluyen los módulos nuevos, tipados
  - Movement.setSprint e isSprinting guardan la bandera de Sprint por sesión; NetClient.Noticed entrega los avisos de tropiezo válidos
  - Hazards en el BOOT_ORDER de tests/server/ServerHarness.luau, con serverTime y seed en sus dependencias
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores en la consola

### R001-T024 · SleepRules: barra en función del tiempo, tropiezos y estados

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T023
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/SleepRules.luau`, `tests/shared/Rules/SleepRules.spec.luau`
- **Escenarios:** E02, E03, E04
- **Aceptación:**
  - meterAt(state, now) = valor − ritmo × (now − instante), nunca menor que 0 ni mayor que 100; con now anterior al instante devuelve el valor
  - bump(state, now, loss) y calm(state, now) devuelven un estado nuevo con el instante al día; Calm suma 35 con tope en 100
  - stateOf(meter): dormida por encima de 30, inquieta de 30 a más de 0, despierta en 0
  - pause y resume congelan y reanudan la barra, para la zona de entrega y para Calm (D58)
  - El ritmo admite un factor de reducción, que usará Soft Grip
  - Mismas entradas, misma salida: ninguna lectura de reloj ni de azar dentro del módulo
- **Verificación:** `lune run tools/check` completo

### R001-T025 · MovementRules: Speed, peso, Sprint e indicador de tres estados

- **Hito:** S2 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T023
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/MovementRules.luau`, `tests/shared/Rules/MovementRules.spec.luau`
- **Escenarios:** E13
- **Aceptación:**
  - walkSpeed(speed) crece con Speed, vale 16 con Speed 0 y 32 con Speed 2000, y nunca llega al triple de la velocidad normal
  - loadFactor(speed, weight) nunca baja de 0,35; una Common de Meadow frena a un jugador con Speed 0 un 10 % como mucho
  - Sprint multiplica por 1,4 y una bestia inquieta resta un 15 %; el factor total queda entre 0,35 y 3
  - indicator(speed, weight, drain, distance) devuelve reach, tight o heavy según el Sleep estimado al llegar, y una bestia heavy deja de serlo con más Speed (E13)
  - Config.Movement.FixedSpeed (0) fija el Speed de todos los jugadores durante el sprint 2
- **Verificación:** `lune run tools/check` completo

### R001-T026 · Las cuatro especies de Meadow, su registro y la validación de Config

- **Hito:** S2 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T025
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/Beasts.luau`, `src/shared/Config/Validate.luau`, `src/shared/Rules/BeastRegistry.luau`, `src/server/Main.server.luau`, `tests/shared/Config/Validate.spec.luau`, `tests/shared/Rules/BeastRegistry.spec.luau`, `docs/balance.md`, `specs/001-lanzamiento/decisions.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - Cuatro especies de Meadow: Common, Uncommon, Rare y Epic, con nombre original, peso, ritmo de barra, daño a la jaula y monedas por segundo, con los valores de partida de plan-s2.md
  - A más rareza: más monedas, más peso, barra más rápida y más daño
  - Config.Validate falla el arranque del servidor con un mensaje que nombra el campo que falta o es inválido
  - BeastRegistry.get(id) devuelve la especie o lanza error con un id desconocido
  - docs/balance.md abierto con los valores de partida y D54 anotada
- **Verificación:** `lune run tools/check` completo

### R001-T027 · Servicio del viaje: barra, Calm, Sprint, tropiezos y escape

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T024, R001-T026, R001-T100
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Trip/`, `src/server/Services/Beasts.luau`, `src/shared/Rules/HazardRules.luau`, `tests/server/Services/Trip/`, `tests/shared/Rules/HazardRules.spec.luau`, `specs/001-lanzamiento/decisions.md`
- **Escenarios:** E02, E03, E04, E07
- **Aceptación:**
  - Un viaje empieza al cargar una bestia con la carga vacía y termina cuando la carga queda vacía
  - HazardRules.loss(kind, sprinting, reduction): bache 8, roca 12, embestida 20, salto 5; el doble con Sprint
  - Calm exige 2 s quieto: moverse lo cancela sin gastar carga; al terminar suma 35 a la barra más baja y gasta una carga
  - Dos cargas de Calm al empezar, que se rellenan al entrar en la zona de entrega propia
  - Dentro de la zona de entrega propia las barras se detienen
  - Con la barra en 0 en brazos, la bestia queda suelta en ese punto
  - Al desconectarse el jugador, su carga queda suelta en ese punto y las bestias de su corral siguen en su perfil
  - Trip.cancel(session) hace desaparecer la carga sin soltarla
  - El cliente recibe valor, instante y ritmo de cada barra solo cuando cambian
  - CalmStart con otro jugador como destino, a 8 studs o menos, gasta una carga propia y suma 35 a la barra más baja de la carga de ese jugador; ninguna acción baja la barra de otro
  - Mientras dura un Calm, la barra de la carga calmada (propia o del jugador al que se ayuda) se detiene y vuelve a bajar al completarse o cancelarse: con la barra en 20 al empezar, Calm la deja en 55 (E04, D58)
  - El servidor deja ayudar con Calm aunque quien ayuda lleve carga (D58)
  - CalmStart con todas las barras de la carga calmada en 100 se rechaza con nothing_to_calm sin gastar carga
  - Las cargas de Calm no se guardan en el perfil, anotado como D55
  - Quien tropieza con carga recibe un aviso de tropiezo
  - Aplazados del sprint 1: pen publicado con copia de cada entrada, lastCheck desde el start, captura en curso comprobada cada fotograma, guardado fallido contado y distancia de captura medida en el plano XZ
- **Verificación:** `lune run tools/check` completo; Play con dos clientes

### R001-T028 · Bestias sueltas, exclusión de quien la perdió y aviso por Sprint

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T027, R001-T029
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Beasts/`, `src/server/Services/Trip/init.luau`, `src/server/Services/Trip/Capture.luau`, `src/shared/Rules/CaptureRules.luau`, `src/shared/Rules/BeastFsm.luau`, `src/shared/Rules/LooseRules.luau`, `tests/server/Services/Beasts.spec.luau`, `tests/server/Services/Beasts/`, `tests/server/Services/Trip/Loose.spec.luau`, `tests/shared/Rules/CaptureRules.spec.luau`, `tests/shared/Rules/LooseRules.spec.luau`, `specs/001-lanzamiento/decisions.md`
- **Escenarios:** E05, E06
- **Aceptación:**
  - Una bestia suelta dura 10 s y desaparece; si estaba despierta corre por la zona, si no se queda donde cayó
  - La captura quien esté a 8 studs o menos con los brazos libres, manteniendo pulsado 1,5 s; queda cargada con Sleep a 50
  - Quien la perdió recibe un rechazo si intenta capturarla
  - Si dos jugadores terminan la captura a la vez, uno la recibe y el otro recibe un rechazo; la bestia existe una sola vez
  - Llegar con Sprint a menos de 12 studs de una bestia dormida impide a ese jugador capturarla durante 10 s y no cambia nada para los demás
  - Una captura en curso no la interrumpe otro jugador
  - Una bestia capturada reaparece en su bioma 45 s después, en otro punto
  - Terminar una captura en el mismo instante en que la bestia suelta expira la deja en un solo estado: cargada o desaparecida
  - Una bestia suelta despierta corre y nunca sale del mapa
  - Al morir con carga, la carga queda suelta y dormida donde murió el jugador
  - Meadow empieza con 5, 3, 2 y 1 bestias de sus cuatro especies, y los registros de bestias entregadas o desaparecidas se borran pasado un minuto
  - CaptureRules: el orden de comprobaciones tiene su prueba y holdSeconds no da una espera para un estado que no se captura
  - Reaparición por punto con id nuevo anotada como D56
- **Verificación:** `lune run tools/check` completo; Play con tres clientes para E05 y E06

### R001-T029 · Meadow: puntos de aparición, baches y detección en el servidor

- **Hito:** S2 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T026, R001-T100
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/SpawnRules.luau`, `src/shared/Rules/ZoneRules.luau`, `src/shared/Rules/WorldLayout.luau`, `src/shared/Config/Biomes.luau`, `src/shared/Config/World.luau`, `src/server/Services/World/`, `src/server/Services/Hazards.luau`, `tests/shared/Rules/SpawnRules.spec.luau`, `tests/shared/Rules/ZoneRules.spec.luau`, `tests/shared/Rules/WorldLayout.spec.luau`, `tests/server/Services/Hazards.spec.luau`, `tests/server/Services/World.spec.luau`, `tests/server/Services/World/`, `tests/server/Services/Beasts.spec.luau`
- **Escenarios:** E03
- **Aceptación:**
  - SpawnRules.points(seed, biome) devuelve los mismos puntos con la misma semilla; las especies más raras quedan más lejos de la entrada
  - SpawnRules.potholes(seed, biome) coloca los baches del camino de vuelta
  - Hazards emite Bumped(session, kind) una vez por cruce de bache, usando zonas y no colisiones físicas
  - Un salto con carga emite Bumped con kind jump
  - Los jugadores no chocan entre sí
  - La colocación se reparte en lotes de 3 ms por fotograma como máximo
  - Meadow tiene el ancho de la fila de corrales y el mapa tiene un muro invisible en cada borde
  - Hay un SpawnLocation de reserva en la plaza
  - World publica a cada cliente el número de su parcela y suelta su conexión de fotograma al terminar de construir
  - Los baches forman un pasillo de filas entre las bandas y la plaza: un camino recto desde cualquier banda hasta la plaza cruza al menos 4, con cualquier semilla
- **Verificación:** `lune run tools/check` completo; Play en el teléfono

### R001-T030 · Velocidad real en el servidor y rechazo del movimiento imposible

- **Hito:** S2 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T029, R001-T100
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Movement/`, `tests/server/Services/Movement.spec.luau`, `tests/server/Services/Movement/`, `tests/fakes/FakeTrip.luau`, `tests/fakes/FakePlayers.luau`, `specs/001-lanzamiento/decisions.md`
- **Escenarios:** E09
- **Aceptación:**
  - La velocidad del personaje sale de MovementRules con el Speed fijo, el peso de la carga, Sprint y el estado inquieto, y se escribe solo cuando cambia
  - SprintSet cambia el estado de Sprint en el servidor
  - Un desplazamiento imposible con carga se corrige y suma un aviso; tres avisos en 10 s llaman a Trip.cancel y quedan registrados
  - Los primeros instantes tras reaparecer y los teletransportes de Movement.teleport no cuentan como aviso
  - Un Humanoid que llega tarde recibe la velocidad de la sesión
  - Vigía de movimiento anotado como D57; cubre solo la parte de movimiento de E09, con desplazamientos hechos por el servidor
- **Verificación:** `lune run tools/check` completo; Play: un personaje con carga empujado 60 studs desde el servidor tres veces en 10 s pierde la carga

### R001-T031 · HUD del viaje: barra Sleep, Calm, Sprint e indicador de peso

- **Hito:** S2 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T023, R001-T025, R001-T026, R001-T099
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/Controllers/TripControls.luau`, `src/client/Controllers/BeastView/init.luau`, `src/client/UI/Hud/SleepBar.luau`, `src/client/UI/Hud/CalmButton.luau`, `src/client/UI/Hud/SprintButton.luau`, `src/client/UI/World/WeightIndicator.luau`, `src/client/UI/Primitives/ProgressBar.luau`, `src/client/UI/Assets.luau`, `tests/client/Controllers/TripControls.spec.luau`, `tests/client/Controllers/BeastView.spec.luau`, `tests/client/UI/Hud/`, `tests/client/UI/World/`, `tests/client/UI/Primitives/ProgressBar.spec.luau`, `assets/ui/make-icons.ps1`, `assets/ui/README.md`, `assets/ui/`, `default.project.json`
- **Escenarios:** E04, E13
- **Aceptación:**
  - La barra Sleep baja de forma continua usando SleepRules.meterAt y cambia de aspecto al pasar a inquieta
  - El botón Calm muestra las cargas y el progreso de los 2 s; sin cargas aparece apagado
  - El botón Sprint se mantiene pulsado y muestra que está activo
  - Cada bestia dormida muestra el indicador de tres estados con icono y color, no solo color
  - Montado con las piezas base, con sus estados y animaciones
  - Sin carga propia y con otro jugador con carga a 8 studs o menos, el botón Calm ofrece ayudarle
  - TripControls manda SprintSet, CalmStart y CalmCancel por NetClient.request y entrega al HUD la carga, las cargas de Calm y el Calm en curso ya validados
  - Los iconos del viaje (Sleep, Sprint, Calm, Reach, Tight, Heavy y Help) están dibujados y subidos bajo el grupo, con sus identificadores en Assets.luau
  - Sprint sigue en LeftShift; si la prueba en Studio muestra que activa el bloqueo del ratón de Roblox, default.project.json apaga StarterPlayer.EnableMouseLockOption (D58)
- **Verificación:** `lune run tools/check` completo; capturas en teléfono en horizontal (D51; la ficha pedía también vertical)

### R001-T032 · Cliente del viaje: bestia inquieta, tropiezo, escape, bestia suelta y aspecto de las especies

- **Hito:** S2 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T031
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/BeastLook.luau`, `src/client/Controllers/Carry/`, `src/client/Controllers/BeastView/`, `src/client/Controllers/Effects.luau`, `src/client/Controllers/Audio.luau`, `src/client/UI/Hud/CaptureButton.luau`, `src/client/UI/Assets.luau`, `tests/client/Controllers/`, `tests/client/UI/Hud/CaptureButton.spec.luau`, `assets/audio/README.md`
- **Escenarios:** E05
- **Aceptación:**
  - Las cuatro especies de Meadow tienen un aspecto propio de bloques con neón, generado desde Config.BeastLook
  - Una bestia inquieta se retuerce en los brazos; un tropiezo sacude la cámara y suena
  - El escape tiene su animación de rabieta y la bestia suelta se ve correr o quedarse donde cayó
  - Una bestia suelta que otro puede atrapar se distingue a distancia; quien la perdió no la ve como capturable
  - Quien pierde la carrera por una bestia ve un aviso
  - Los efectos repetidos se reciclan en vez de crearse cada vez
  - Aplazados del sprint 1: Carry.follow sin lecturas por fotograma, alcance medido en el plano XZ como el servidor, botón Capture sin parpadeo y pruebas de BeastView y Carry por estado
- **Verificación:** `lune run tools/check` completo; recorrido en el teléfono

### R001-T033 · Cierre del sprint 2

- **Hito:** S2 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T028, R001-T030, R001-T032
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/001-lanzamiento/acceptance-evidence.md`, `docs/rendimiento.md`, `docs/balance.md`, `specs/001-lanzamiento/decisions.md`
- **Escenarios:** E02, E03, E04, E05, E06, E07
- **Aceptación:**
  - Todas las tareas del sprint terminadas y la suite en verde en la rama principal
  - Protocolo de cuatro niveles hecho y anotado: solo en Studio, varios clientes en Studio, teléfono de referencia y lugar de pruebas publicado
  - Versión del sprint publicada en el universo de pruebas; migración ensayada si cambió el perfil
  - Medición de rendimiento en el teléfono de referencia anotada en docs/rendimiento.md y comparada con la del sprint anterior
  - Capturas PNG de las pantallas nuevas enviadas al usuario como archivo; sus correcciones entran como tareas del sprint siguiente
  - Defectos abiertos clasificados como bloqueantes o aplazados
  - Control del viaje: los tres juegan cinco viajes cada uno en un teléfono; pasa si los tres quieren otro viaje y cada uno vivió un «casi la pierdo»
  - Si no pasa: un día como máximo de ajuste de números y reglas, y sale alcance según D28; si sigue sin pasar, el equipo decide antes de abrir el sprint 3
  - Issues de Linear terminadas de 001·S1 y 001·S2 en Done
- **Verificación:** Entrada del sprint 2 en acceptance-evidence.md con la salida real de `lune run tools/check` completo y el recorrido de los cuatro niveles

### R001-T034 · Plan detallado del sprint 3

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T033
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/001-lanzamiento/plan-s3.md`, `specs/001-lanzamiento/tasks.json`, `specs/001-lanzamiento/tasks.md`, `specs/001-lanzamiento/plan.md`, `specs/001-lanzamiento/decisions.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - plan-s3.md tiene, por cada tarea del sprint, sus archivos, sus interfaces y sus pasos con casillas
  - Cada valor numérico viene de la spec o queda anotado como valor de partida en Config
  - Los tres desarrolladores lo leyeron y el alcance del sprint queda fijado
  - Precios de partida en monedas de Pen, Feeder, Calm Kit y Soft Grip fijados (D65)
  - Aplazados de los sprints 1 y 2 repartidos: los que entran, en R001-T101 a R001-T103 o en una ficha; los demás, con su motivo
  - Decisiones del plan anotadas como D62 a D67
- **Verificación:** Autorrevisión de writing-plans hecha: cobertura de la spec, pasos sin ambigüedad y nombres coherentes con los sprints anteriores

### R001-T035 · Contratos del sprint 3: acciones, claves de estado, tipos y módulos

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T034
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Types/Session.luau`, `src/shared/Types/Deps.luau`, `src/shared/Types/Economy.luau`, `src/shared/Types/Context.luau`, `src/shared/Types/ClientContext.luau`, `src/shared/Types/Profile.luau`, `src/shared/Types/Beast.luau`, `src/shared/Config/Economy.luau`, `src/shared/Config/Mutations.luau`, `src/shared/Config/Upgrades.luau`, `src/shared/Infra/Format.luau`, `src/shared/Infra/Net/Actions.luau`, `src/shared/Infra/StateKeys.luau`, `src/shared/Rules/ProfileRules.luau`, `src/shared/Rules/WorldLayout.luau`, `src/server/Services/Wallet.luau`, `src/server/Services/Upgrades.luau`, `src/server/Services/Pen/init.luau`, `src/server/Services/World/init.luau`, `src/server/Services/Movement/init.luau`, `src/server/Services/Beasts/init.luau`, `src/server/Services/DevTools.luau`, `src/client/Controllers/EconomyControls.luau`, `src/client/Controllers/PanelControls.luau`, `src/client/Controllers/PenView/init.luau`, `src/client/Controllers/BeastView/init.luau`, `src/client/UI/Hud/CoinsCounter.luau`, `src/client/UI/Hud/PanelButtons.luau`, `src/client/UI/Hud/WelcomeBack.luau`, `src/client/UI/Panels/PenPanel.luau`, `src/client/UI/Panels/UpgradesPanel.luau`, `src/client/UI/Panels/FullPenPrompt.luau`, `src/server/Main.server.luau`, `src/client/Main.client.luau`, `src/client/UI/App.luau`, `tests/server/ServerHarness.luau`, `tests/client/ClientHarness.luau`, `tests/fixtures/ProfileV2.luau`, `tests/shared/Infra/Net.spec.luau`, `tests/shared/Infra/Format.spec.luau`, `tests/shared/Rules/ProfileRules.spec.luau`, `tests/shared/Rules/WorldLayout.spec.luau`, `tests/server/Services/World/Plate.spec.luau`, `tests/client/UI/AppScreens.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Acciones SellBeast, ResolveFullPen y BuyUpgrade declaradas con esquema y límite de frecuencia; no hay CollectCoins: el cobro lo detecta el servidor en la placa (D62)
  - Claves de estado coins, pen, penCapacity, uncollected (valor, instante y ritmo), upgrades, fullPen y offlineEarned
  - Perfil versión 2 completo: tipo Profile, plantilla, CURRENT_VERSION 2 y migración 1 → 2 con su prueba sobre ProfileV1 y el fixture ProfileV2 (D64)
  - Config.Economy, Config.Mutations y Config.Upgrades con todos los valores del sprint, de la spec o marcados como valor de partida en plan-s3.md
  - Types/Session.luau y Types/Deps.luau separados de Context.luau, que queda por debajo de 300 líneas; Types/Economy.luau con PenEntry, Uncollected, UpgradeName, UpgradeLevels y CoinReason
  - La placa de cobro en WorldLayout y World.isOnCollectPlate, con su prueba; Infra/Format.thousands con su prueba
  - Cada módulo y cada pantalla nuevos existen como esqueleto registrado, con sus rellenos tipados, y el juego arranca sin errores
  - ServerContext y ClientContext incluyen los módulos nuevos, tipados; ServerDeps.wallTime y ClientDeps.setTouchControls declarados; el arnés da una hora de pared realista (WALL_START más el reloj falso)
  - Entregada en tres commits revisados uno a uno: tipos, Config y perfil; esqueletos de servicios y placa; esqueletos de cliente y pantallas
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores en la consola, salvo los tres avisos esperados de acciones sin manejador

### R001-T036 · EconomyRules: producción, liquidación por tiempo, tope sin conexión y venta

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T035
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/EconomyRules.luau`, `src/shared/Config/Validate.luau`, `tests/shared/Rules/EconomyRules.spec.luau`, `tests/shared/Config/Validate.spec.luau`
- **Escenarios:** E08, E16
- **Aceptación:**
  - rate(entries, feederLevel, bonus) suma monedas por segundo por especie y mutación: Golden ×2, Crystal ×4 y Shadow ×8, y +10 % por nivel de Feeder
  - accrued(state, now) = valor + ritmo × (now − instante), sin tope con el jugador conectado; settle liquida y cambia el ritmo
  - offline(rate, last, now) limita el tiempo contado a 7.200 s; 10 min con 3 Common dan 1.800 (E08)
  - collect devuelve la parte entera y deja la fracción: 10.000 acumuladas dan exactamente 10.000 (E16)
  - sellValue(entry) = 60 × la producción por segundo de la bestia, sin Feeder (D63)
  - offline con now anterior a last, o sin liquidación previa, devuelve 0: el saldo nunca baja por un reloj atrasado
  - Config/Validate comprueba Economy y Mutations al arrancar
- **Verificación:** `lune run tools/check` completo

### R001-T037 · Wallet y servicio del corral: entregar, cobrar y vender

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T036
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Wallet.luau`, `src/server/Services/Pen/`, `src/server/Services/Trip/init.luau`, `src/server/Services/Trip/Delivery.luau`, `src/server/Services/DevTools.luau`, `src/shared/Config/DevTools.luau`, `tests/server/Services/Wallet.spec.luau`, `tests/server/Services/Pen/`, `tests/server/Services/Trip/Delivery.spec.luau`, `tests/server/Services/Trip/FullPen.spec.luau`, `tests/server/Services/DevTools.spec.luau`
- **Escenarios:** E08, E16, E09
- **Aceptación:**
  - Wallet.change(session, delta, reason) es la única función que toca el saldo; un cambio que lo dejaría negativo se rechaza y no cambia nada; emite CoinsChanged
  - Al entregar, cada bestia dormida o inquieta pasa al corral; Trip delega en Pen; la entrega vive en Trip/Delivery.luau y Trip/init.luau baja de 300 líneas
  - Corral de 10 bestias; con el corral lleno, la bestia que llega espera en brazos con la barra detenida y ResolveFullPen vende una, que puede ser la que llega (D66); si vendida una del corral la que llega sigue sin caber, se rechaza con still_full sin tocar nada; fuera de la zona propia se rechaza (E09)
  - El dueño cobra la parte entera de lo acumulado al entrar en su placa y, mientras sigue en ella, como mucho cada 0,5 s; con menos de una moneda no hace nada; la placa ajena no cobra (D62)
  - Con 10.000 monedas acumuladas, cobrar sube el saldo exactamente 10.000 (E16)
  - Al cargar el perfil, las monedas sin cobrar suman lo producido en la ausencia con el tope de 2 h, y offlineEarned lo dice (E08)
  - SellBeast paga el valor de venta, quita la bestia del corral y guarda; una entrada que ya no coincide se rechaza
  - SellBeast o ResolveFullPen repetidos con el mismo opId cambian el saldo y el corral una sola vez
  - Al cerrarse el servidor con un jugador a mitad de viaje, sus monedas sin cobrar se conservan y su carga no; Pen pone al día la pareja del perfil cada 60 s, así que 3 h en línea y un cierre conservan las 3 h (D63)
  - Un perfil por encima de su capacidad conserva todas sus bestias; DevTools añade bestias por Pen.admit y monedas sin cobrar por Pen.credit
  - Pen exige deps.wallTime, es el único que publica la clave pen y su bucle aísla cada sesión con pcall
  - Las specs que arrancan su propia lista de módulos arrancan lo que Trip, DevTools y Pen necesitan
- **Verificación:** `lune run tools/check` completo; Play con dos clientes (o un cliente y teletransportes desde el servidor): entregar, cobrar en la placa, vender y corral lleno

### R001-T038 · Mejoras con monedas: Pen, Feeder, Calm Kit y Soft Grip

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T037
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/UpgradeRules.luau`, `src/shared/Config/Validate.luau`, `src/server/Services/Upgrades.luau`, `src/server/Services/Pen/init.luau`, `src/server/Services/Trip/init.luau`, `src/server/Services/Trip/Calm.luau`, `src/server/Services/Trip/Meters.luau`, `src/server/Services/Trip/Holds.luau`, `tests/shared/Rules/UpgradeRules.spec.luau`, `tests/shared/Config/Validate.spec.luau`, `tests/server/Services/Upgrades.spec.luau`, `tests/server/Services/Trip/Holds.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Niveles máximos: Pen 4, Feeder 5, Calm Kit 3, Soft Grip 5, Cage 5 y Suspension 5, con los precios de partida de D65, crecientes con el nivel
  - Efectos: Pen +5 de capacidad, Feeder +10 % de producción, Calm Kit +1 carga hasta 5, Soft Grip −5 % de ritmo de barra por nivel
  - BuyUpgrade calcula el precio en el servidor, cobra por Wallet, sube un nivel, liquida el corral al ritmo viejo y guarda; sin saldo o en el nivel máximo se rechaza
  - Cage y Suspension se rechazan mientras el jugador no tenga carro
  - Upgrades.levelOf y Upgrades.effect son lo que consultan los demás servicios
  - Dos compras seguidas con saldo para una: la segunda se rechaza y el saldo nunca es negativo; el mismo opId compra una vez
  - Un Calm cancelado resta solo el tiempo en que fue la única causa que detenía la barra (cierra el hueco de D59)
  - Trip/Meters.luau se parte en Meters y Holds antes de cambiar conducta; hold(session, cause, on) sustituye a hold(session, delta) en sus tres llamadas
- **Verificación:** `lune run tools/check` completo

### R001-T039 · Perfil del corral: guardado, cierre y vuelta tras una desconexión

- **Hito:** S3 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T035, R001-T102
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/ProfileRules.luau`, `src/server/Services/Persistence.luau`, `src/server/Services/PlayerSession.luau`, `src/shared/Types/Context.luau`, `src/shared/Types/Deps.luau`, `src/shared/Types/ProfileStore.luau`, `src/server/Main.server.luau`, `tests/server/ServerHarness.luau`, `tests/shared/Rules/ProfileRules.spec.luau`, `tests/server/Services/PersistenceProfile.spec.luau`, `tests/server/Services/PlayerSession.spec.luau`, `specs/001-lanzamiento/trials/D64-migracion-perfil-v2.md`
- **Escenarios:** E12
- **Aceptación:**
  - ProfileRules.validate comprueba lo anidado del perfil versión 2, con especies conocidas y mutaciones válidas; migrate rellena lo anidado que falte antes de validar; un perfil inválido no se carga y queda intacto
  - Un jugador que sale y vuelve conserva monedas, mejoras y corral (forma general de E12)
  - El cierre del servidor termina todas las sesiones y guarda las monedas de cada una (lo hace el BindToClose de ProfileStore, D41)
  - Una sesión cuyo perfil terminó sin pedirlo expulsa al jugador y después pasa a closing y rechaza cambios de monedas
  - Los avisos de ProfileStore (OnError, OnOverwrite, OnCriticalToggle) se cuentan y llegan al registro
  - Migración ensayada en el universo de pruebas con un perfil del sprint anterior, con los servidores reiniciados tras publicar, y conteos y revisiones anotados en trials/D64-migracion-perfil-v2.md
- **Verificación:** `lune run tools/check` completo; ensayo de la migración en staging anotado

### R001-T040 · Mutaciones al aparecer

- **Hito:** S3 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T035, R001-T039
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/SpawnRules.luau`, `src/server/Services/Beasts/`, `src/shared/Config/BeastLook.luau`, `src/client/Controllers/BeastView/`, `src/client/Controllers/Carry/Follow.luau`, `tests/shared/Rules/SpawnRules.spec.luau`, `tests/server/Services/Beasts/`, `tests/server/Services/Trip/Mutation.spec.luau`, `tests/client/Controllers/BeastView/Looks.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - SpawnRules.rollMutation(random) devuelve Golden, Crystal, Shadow o nada con 5 %, 1 % y 0,2 %, de la más rara a la más común (D67)
  - Con una semilla fija y 10.000 tiradas, las frecuencias caen dentro de la tolerancia anotada en la prueba
  - La mutación la tira Population al poblar un punto; Beasts.spawn no tira
  - La mutación viaja con la bestia del mundo a la carga y al corral, se ve en el mundo y en brazos, y se pierde con ella
  - Ninguna acción del cliente influye en la tirada
  - Aplazados del sprint 2: pruebas pendientes de Population y Loose, y un punto cuyo respawnPoint lanza se vuelve a intentar
- **Verificación:** `lune run tools/check` completo; Play en Studio: una bestia con mutación se distingue en el mundo y en brazos

### R001-T041 · Corral en el mundo: bestias a la vista, monedas dibujadas, placa y cartel

- **Hito:** S3 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T040, R001-T037
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/CoinPileRules.luau`, `src/shared/Rules/WorldLayout.luau`, `src/shared/Config/World.luau`, `src/server/Services/World/init.luau`, `src/server/Services/World/Map.luau`, `src/server/Services/World/PenShow.luau`, `src/client/Controllers/PenView/`, `tests/shared/Rules/CoinPileRules.spec.luau`, `tests/shared/Rules/WorldLayout.spec.luau`, `tests/server/Services/World/PenShow.spec.luau`, `tests/client/Controllers/PenView.spec.luau`
- **Escenarios:** E16
- **Aceptación:**
  - CoinPileRules.pile(value) devuelve cuántas monedas dibujar, nunca más de 20, y su escala, que crece con el valor
  - Un rótulo sobre el corral muestra el total acumulado, calculado en el cliente con el reloj compartido
  - Las bestias del corral se ven, con su mutación, para el dueño y para los visitantes
  - La placa de cobro está marcada y responde al pisarla
  - El cartel muestra el nombre del dueño y su producción por segundo
  - Al salir el dueño, su corral se vacía a la vista antes de que la parcela pase a otro jugador
  - Se dibujan el corral propio y los que están a menos de PenViewDistance de la cámara; entregada en dos commits, servidor y cliente
- **Verificación:** `lune run tools/check` completo; captura con 10.000 monedas acumuladas

### R001-T042 · Paneles de corral y de mejoras, contador de monedas y aviso de regreso

- **Hito:** S3 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T035, R001-T036, R001-T038
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/Controllers/EconomyControls.luau`, `src/client/Controllers/PanelControls.luau`, `src/client/UI/Hud/CoinsCounter.luau`, `src/client/UI/Hud/PanelButtons.luau`, `src/client/UI/Hud/WelcomeBack.luau`, `src/client/UI/Panels/PenPanel.luau`, `src/client/UI/Panels/UpgradesPanel.luau`, `src/client/UI/Panels/FullPenPrompt.luau`, `src/client/UI/Theme.luau`, `src/client/UI/Assets.luau`, `assets/ui/`, `tests/client/Controllers/EconomyControls.spec.luau`, `tests/client/Controllers/PanelControls.spec.luau`, `tests/client/UI/Hud/`, `tests/client/UI/Panels/`
- **Escenarios:** E08
- **Aceptación:**
  - El panel del corral lista las bestias con su producción y permite vender, con confirmación
  - El panel de mejoras muestra nivel, efecto del siguiente nivel y precio; una mejora que no se puede pagar se ve apagada
  - Con el corral lleno aparece la elección de qué bestia vender, la que llega incluida
  - El contador de monedas anima cada cambio
  - Al volver con monedas producidas en la ausencia, un aviso dice cuántas esperan en el corral
  - Con un panel abierto, los controles táctiles de Roblox se ocultan (aplazado del sprint 1)
- **Verificación:** `lune run tools/check` completo; capturas en horizontal (D51)

### R001-T043 · Simulación de balance: primera mejora antes de 3 minutos

- **Hito:** S3 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T042, R001-T038, R001-T040
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `tests/balance/`, `docs/balance.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - BalanceSim juega con reloj falso y semilla fija a un jugador que captura la mejor bestia a su alcance y compra la mejora más barata
  - La primera mejora llega antes de 180 s; si un cambio de números lo rompe, la prueba falla
  - Invariantes comprobados en la simulación: el saldo nunca es negativo y el precio de cada mejora crece con el nivel
  - docs/balance.md recoge los números y el resultado
- **Verificación:** `lune run tools/check` completo

### R001-T044 · Cierre del sprint 3

- **Hito:** S3 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T043, R001-T041, R001-T038, R001-T103
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/001-lanzamiento/acceptance-evidence.md`, `docs/rendimiento.md`
- **Escenarios:** E08, E09, E16
- **Aceptación:**
  - Todas las tareas del sprint terminadas y la suite en verde en la rama principal
  - Protocolo de cuatro niveles hecho y anotado: solo en Studio, varios clientes en Studio, teléfono de referencia y lugar de pruebas publicado
  - Versión del sprint publicada en el universo de pruebas; migración del perfil versión 2 ensayada
  - E08 recorrido en el lugar publicado: 3 bestias, salir 10 min, volver y cobrar en la placa
  - Prueba de Server Authority con varios jugadores hecha (revisión de D40)
  - Publicación probada con el lugar abierto por otro desarrollador
  - Peor caso a la vista medido con el MicroProfiler (corrales al alcance llenos y con 10.000 monedas) y, con teléfono de referencia, medición en él; anotado en docs/rendimiento.md y comparado con la del sprint anterior
  - Capturas PNG de las pantallas nuevas enviadas al usuario como archivo; sus correcciones entran como tareas del sprint siguiente
  - Defectos abiertos clasificados como bloqueantes o aplazados
- **Verificación:** Entrada del sprint 3 en acceptance-evidence.md con la salida real de `lune run tools/check` completo y el recorrido de los cuatro niveles

### R001-T045 · Plan detallado del sprint 4

- **Hito:** S4 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T044
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/001-lanzamiento/plan-s4.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - plan-s4.md tiene, por cada tarea del sprint, sus archivos, sus interfaces y sus pasos con casillas
  - Cada valor numérico viene de la spec o queda anotado como valor de partida en Config
  - Los tres desarrolladores lo leyeron y el alcance del sprint queda fijado
  - Tabla de partida de Speed por segundo por nivel y de requisitos de los renacimientos 1 a 6
- **Verificación:** Autorrevisión de writing-plans hecha: cobertura de la spec, pasos sin ambigüedad y nombres coherentes con los sprints anteriores

### R001-T046 · Contratos del sprint 4: acciones, claves de estado, tipos y módulos

- **Hito:** S4 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T045
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Types/`, `src/shared/Config/Treadmill.luau`, `src/shared/Config/Rebirth.luau`, `src/shared/Config/ValidateProgress.luau`, `src/shared/Config/Validate.luau`, `src/shared/Infra/Net/Actions.luau`, `src/shared/Infra/StateKeys.luau`, `src/shared/Rules/ProfileRules.luau`, `src/server/Services/Treadmill.luau`, `src/server/Services/Rebirth.luau`, `src/server/Services/Upgrades.luau`, `src/server/Services/Pen/init.luau`, `src/server/Services/Persistence.luau`, `src/server/Services/DevTools.luau`, `src/server/Main.server.luau`, `src/client/Main.client.luau`, `src/client/UI/App.luau`, `src/client/Controllers/ProgressControls.luau`, `src/client/Controllers/TreadmillView.luau`, `src/client/UI/Hud/SpeedCounter.luau`, `src/client/UI/Hud/TreadmillPrompt.luau`, `src/client/UI/Hud/EnergyDrinkButton.luau`, `src/client/UI/Panels/RebirthPanel.luau`, `tests/fixtures/ProfileV3.luau`, `tests/shared/Config/ValidateProgress.spec.luau`, `tests/server/ServerHarness.luau`, `tests/client/ClientHarness.luau`, `tests/shared/Infra/Net.spec.luau`, `tests/shared/Rules/ProfileRules.spec.luau`, `tests/client/UI/AppScreens.spec.luau`, `tests/server/Services/Persistence.spec.luau`, `tests/server/Services/PersistenceMigration.spec.luau`, `tests/server/Services/NetRouter.spec.luau`, `tests/server/Services/NetRouterChecks.spec.luau`, `tests/server/Services/PlayerSession.spec.luau`, `tests/shared/Infra/PlayerStateSync.spec.luau`, `tests/shared/Infra/PlayerStateSyncResend.spec.luau`, `tests/shared/Infra/PlayerStateSyncSend.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Acciones TreadmillMount, TreadmillDismount, BuyEnergyDrink y Rebirth declaradas con su ritmo
  - Claves de estado speed, rebirths, drinkUntil, training y carts
  - Perfil versión 3 entero: tipo, plantilla, migración 2 → 3 con su prueba y el fixture ProfileV3 (D74)
  - Config.Treadmill y Config.Rebirth con los valores de partida de los niveles 0 a 6 y los renacimientos 1 a 6, validados al arrancar (D72, D73)
  - Cada módulo y cada pantalla nuevos existen como esqueleto registrado y el juego arranca sin errores, con los rellenos de Upgrades.restore, Pen.resetCoins, Persistence.saveSoon y DevTools.addSpeed
  - ServerContext y ClientContext incluyen los módulos nuevos, tipados, y Types/Context.luau queda por debajo de 300 líneas
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores en la consola

### R001-T047 · TreadmillRules: Speed por segundo y multiplicadores

- **Hito:** S4 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T046
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/TreadmillRules.luau`, `tests/shared/Rules/TreadmillRules.spec.luau`
- **Escenarios:** E13, E17
- **Aceptación:**
  - gainPerSecond(level, ladder, vip, drinkActive) = base del nivel × escalón × 1,1 con VIP × 2 con Energy Drink
  - El escalón admite 1, 2, 4, 8 y 16; con el x4, el entrenamiento se multiplica por 4 (E17)
  - speedAt calcula el Speed de quien entrena como función del tiempo, partiendo lo ganado donde acaba la bebida (D71)
  - extendDrink alarga una bebida activa desde su fin y drinkPrice da el precio del nivel
- **Verificación:** `lune run tools/check` completo

### R001-T048 · Servicio de la caminadora y Energy Drink

- **Hito:** S4 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T047
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Treadmill.luau`, `src/server/Services/DevTools.luau`, `src/shared/Config/DevTools.luau`, `tests/server/Services/Treadmill.spec.luau`, `tests/server/Services/TreadmillDrink.spec.luau`, `tests/server/Services/DevTools.spec.luau`
- **Escenarios:** E13, E09
- **Aceptación:**
  - TreadmillMount se acepta solo en la caminadora de la parcela propia y a su distancia; en la de otro se rechaza con too_far (E09)
  - Con carga se rechaza con carrying
  - Un solo ciclo de 1 s suma Speed a todos los que entrenan
  - El jugador sigue ganando Speed sin pulsar nada mientras siga encima; salta, muere, se baja, sale de la cinta o carga una bestia y deja de entrenar
  - BuyEnergyDrink cobra por Wallet y duplica la ganancia durante 300 s; comprar otra con una activa alarga el tiempo
  - El Speed nunca crece con el jugador desconectado
  - DevTools tiene un aviso que suma 5.000 de Speed
- **Verificación:** `lune run tools/check` completo; Play con dos clientes

### R001-T049 · RebirthRules: requisitos, qué reinicia y qué conserva

- **Hito:** S4 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T046
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/RebirthRules.luau`, `tests/shared/Rules/RebirthRules.spec.luau`
- **Escenarios:** E14
- **Aceptación:**
  - canRebirth(profile) exige el Speed mínimo y las monedas del siguiente renacimiento, y rechaza con max_rebirths tras el último
  - apply(profile, now) deja Speed 0, saldo 0, monedas sin cobrar 0 y las mejoras a nivel 0 salvo Pen, en un perfil nuevo
  - Conserva todo lo demás: bestias, capacidad del corral, bebida y cualquier campo que no reinicia (colección, pases, escalón, Second Chance y tutorial cuando existan)
  - Suma un renacimiento; cartsFor da un carro por cada renacimiento con carro hecho (2, 4 y 6) (D74)
- **Verificación:** `lune run tools/check` completo

### R001-T050 · Servicio de renacimiento

- **Hito:** S4 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T049, R001-T048
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Rebirth.luau`, `src/server/Services/Upgrades.luau`, `src/server/Services/Pen/init.luau`, `src/server/Services/Trip/init.luau`, `tests/server/Services/Rebirth.spec.luau`, `tests/server/Services/RebirthKeeps.spec.luau`
- **Escenarios:** E14, E15
- **Aceptación:**
  - Rebirth se rechaza sin los requisitos, con carga o entrenando, y tras el último renacimiento, sin cambiar nada
  - El perfil cambia en un solo bloque, queda igual que RebirthRules.apply y se guarda con saveNow (D73)
  - Las monedas salen por Wallet; las mejoras, el Speed y las monedas del corral los cambia su dueño
  - Treadmill.levelOf sube un nivel y el cliente recibe rebirths y carts; el carro del renacimiento 2 cuenta
  - Las cargas de Calm vuelven al máximo del Calm Kit nuevo
  - Emite Rebirthed(session, count)
- **Verificación:** `lune run tools/check` completo; recorrido en Play: renacer y comprobar cada punto de E14

### R001-T051 · Renacimientos 7 a 10 y niveles de caminadora 7 a 10

- **Hito:** S4 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T050
- **Recorte:** `progresion-tardia`
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/Rebirth.luau`, `src/shared/Config/Treadmill.luau`, `tests/shared/Config/LateProgression.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Renacimientos 7 a 10 con requisitos crecientes; los carros de los renacimientos 8 y 10 se conceden
  - Niveles de caminadora 7 a 10 con su Speed por segundo y el precio de la bebida
  - Sin estas filas el juego termina en el renacimiento 6 sin errores
- **Verificación:** `lune run tools/check` completo

### R001-T052 · Velocidad real desde el Speed del perfil e indicador vivo

- **Hito:** S4 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T046, R001-T048
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Movement/init.luau`, `src/shared/Config/Movement.luau`, `src/client/UI/World/WeightIndicator.luau`, `tests/balance/BalanceSim.luau`, `tests/server/Services/MovementSpeed.spec.luau`, `tests/shared/Rules/MovementRules.spec.luau`, `tests/client/UI/World/WeightIndicator.spec.luau`
- **Escenarios:** E13
- **Aceptación:**
  - La velocidad del personaje usa el Speed del perfil; Config.Movement.FixedSpeed desaparece, también de BalanceSim
  - Al cambiar el Speed, el indicador de cada bestia se recalcula
  - Una bestia marcada heavy pasa a tight o reach tras entrenar lo suficiente
  - La velocidad real nunca pasa del triple de la normal, con cualquier Speed
  - Quien entrena se queda quieto (WalkSpeed 0) y vuelve a andar al bajarse
- **Verificación:** `lune run tools/check` completo

### R001-T053 · Perfil con Speed, renacimientos y bebida: migración y ensayo

- **Hito:** S4 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T052
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/ProfileRules.luau`, `tests/shared/Rules/ProfileRulesValidate.spec.luau`, `tests/server/Services/PersistenceProfile.spec.luau`, `specs/001-lanzamiento/trials/D74-migracion-perfil-v3.md`, `specs/001-lanzamiento/trials/D64-migracion-perfil-v2.md`
- **Escenarios:** E14
- **Aceptación:**
  - ProfileRules.validate comprueba Speed, renacimientos, fin de la bebida y monedas enteras
  - Speed, renacimientos y fin de la bebida se guardan y vuelven; los carros salen de los renacimientos (D74)
  - Migración ensayada en el universo de pruebas con un perfil del sprint anterior y anotada en trials/D74-migracion-perfil-v3.md
- **Verificación:** `lune run tools/check` completo; ensayo en el lugar publicado

### R001-T054 · Caminadora en el mundo: aspecto por nivel, correr en el sitio y cartel

- **Hito:** S4 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T053
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/TreadmillLooks.luau`, `src/shared/Config/ValidateProgress.luau`, `src/server/Services/World/init.luau`, `src/server/Services/World/Map.luau`, `src/server/Services/World/PenShow.luau`, `src/server/Services/World/TreadmillShow.luau`, `src/server/Services/World/Characters.luau`, `src/client/Controllers/TreadmillView.luau`, `tests/server/Services/World/TreadmillShow.spec.luau`, `tests/server/Services/World/PenShow.spec.luau`, `tests/shared/Config/ValidateProgress.spec.luau`, `tests/client/Controllers/TreadmillView.spec.luau`, `tests/server/Services/World/Map.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Cada parcela tiene su caminadora en el punto que marca WorldLayout
  - Once aspectos, del nivel 0 al 10, de bloques con neón, generados desde Config.TreadmillLooks
  - Al subirse, el personaje corre en el sitio y la cinta se anima; los demás jugadores lo ven
  - El cartel del corral muestra los renacimientos del dueño
  - La parcela se libera aunque lo que muestra lance, y colocar un personaje pasa por Movement.teleport
- **Verificación:** `lune run tools/check` completo; capturas de tres niveles distintos

### R001-T055 · Contador de Speed, aviso de caminadora, panel de renacimiento y Energy Drink

- **Hito:** S4 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T046, R001-T047, R001-T049
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/Controllers/ProgressControls.luau`, `src/client/Controllers/EconomyControls/init.luau`, `src/client/UI/Hud/SpeedCounter.luau`, `src/client/UI/Hud/TreadmillPrompt.luau`, `src/client/UI/Hud/EnergyDrinkButton.luau`, `src/client/UI/Hud/PanelButtons.luau`, `src/client/UI/Hud/CoinsCounter.luau`, `src/client/UI/Panels/RebirthPanel.luau`, `src/client/UI/Theme.luau`, `src/client/UI/Assets.luau`, `tests/client/Controllers/ProgressControls.spec.luau`, `tests/client/Controllers/EconomyControls.spec.luau`, `tests/client/UI/Hud/SpeedCounter.spec.luau`, `tests/client/UI/Hud/TreadmillPrompt.spec.luau`, `tests/client/UI/Hud/EnergyDrinkButton.spec.luau`, `tests/client/UI/Hud/PanelButtons.spec.luau`, `tests/client/UI/Hud/CoinsCounter.spec.luau`, `tests/client/UI/Panels/RebirthPanel.spec.luau`
- **Escenarios:** E14
- **Aceptación:**
  - El contador de Speed sube de forma continua mientras se entrena
  - El panel de renacimiento muestra los dos requisitos con su progreso, lo que se pierde y lo que se conserva
  - Antes de confirmar avisa de que se borran todas las monedas, también las compradas
  - El botón de Energy Drink muestra el tiempo que queda
  - Una petición no se envía dos veces mientras espera respuesta, cada rechazo tiene su texto y un estado roto de la economía se ignora con aviso
- **Verificación:** `lune run tools/check` completo; capturas en horizontal (D51)

### R001-T056 · Balance del progreso: primer renacimiento hacia el minuto 15 y segundo hacia el 40

- **Hito:** S4 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T055, R001-T047, R001-T049, R001-T052
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `tests/balance/`, `docs/balance.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - El jugador simulado renace por primera vez entre los minutos 12 y 18 y por segunda entre los minutos 35 y 45
  - Cada renacimiento tarda más que el anterior
  - La primera mejora sigue antes de 3 min y hay prueba de que cada bestia tira su mutación del mismo Random (C17 del sprint 3)
  - docs/balance.md recoge las tablas, la política del jugador simulado y el resultado
- **Verificación:** `lune run tools/check` completo

### R001-T057 · Cierre del sprint 4

- **Hito:** S4 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T056, R001-T054, R001-T051, R001-T104
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/001-lanzamiento/acceptance-evidence.md`, `docs/rendimiento.md`
- **Escenarios:** E13, E14
- **Aceptación:**
  - Todas las tareas del sprint terminadas y la suite en verde en la rama principal
  - Protocolo de cuatro niveles hecho y anotado: solo en Studio, varios clientes en Studio, teléfono de referencia y lugar de pruebas publicado
  - Versión del sprint publicada en el universo de pruebas; migración ensayada si cambió el perfil
  - Medición de rendimiento en el teléfono de referencia anotada en docs/rendimiento.md y comparada con la del sprint anterior
  - Capturas PNG de las pantallas nuevas enviadas al usuario como archivo; sus correcciones entran como tareas del sprint siguiente
  - Defectos abiertos clasificados como bloqueantes o aplazados
- **Verificación:** Entrada del sprint 4 en acceptance-evidence.md con la salida real de `lune run tools/check` completo y el recorrido de los cuatro niveles

### R001-T058 · Plan detallado del sprint 5

- **Hito:** S5 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T057
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/001-lanzamiento/plan-s5.md`, `specs/001-lanzamiento/decisions.md`, `specs/001-lanzamiento/plan.md`, `specs/001-lanzamiento/tasks.json`, `specs/001-lanzamiento/tasks.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - plan-s5.md tiene, por cada tarea del sprint, sus archivos, sus interfaces y sus pasos con casillas
  - Cada valor numérico viene de la spec o queda anotado como valor de partida en Config
  - Los tres desarrolladores lo leyeron y el alcance del sprint queda fijado
  - Precios de partida de Swamp y de Canyon, y números de partida de las ocho especies nuevas
  - Perfil versión 4 con su migración y su ensayo encadenado con D64 y D74 (D79); D77 a D82 escritas
- **Verificación:** Autorrevisión de writing-plans hecha: cobertura de la spec, pasos sin ambigüedad y nombres coherentes con los sprints anteriores

### R001-T059 · Contratos del sprint 5: acciones, claves de estado, tipos y módulos

- **Hito:** S5 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T058
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Types/`, `src/shared/Config/Carts.luau`, `src/shared/Config/CartLooks.luau`, `src/shared/Config/BiomePrices.luau`, `src/shared/Config/Legendary.luau`, `src/shared/Config/ValidateWorld.luau`, `src/shared/Config/Validate.luau`, `src/shared/Config/World.luau`, `src/shared/Config/Biomes.luau`, `src/shared/Config/Trip.luau`, `src/shared/Config/DevTools.luau`, `src/shared/Rules/BeastRegistry.luau`, `src/shared/Rules/ProfileRules.luau`, `src/shared/Infra/Net/Actions.luau`, `src/shared/Infra/StateKeys.luau`, `src/server/Services/Carts/`, `src/server/Services/Biomes.luau`, `src/server/Services/WildBeasts.luau`, `src/server/Services/Legendary.luau`, `src/server/Services/Rebirth.luau`, `src/server/Services/World/init.luau`, `src/server/Services/Beasts/init.luau`, `src/server/Services/Beasts/Models.luau`, `src/server/Services/Hazards.luau`, `src/server/Services/Movement/init.luau`, `src/server/Services/DevTools.luau`, `src/server/Main.server.luau`, `src/client/Controllers/CartControls.luau`, `src/client/Controllers/BiomeControls.luau`, `src/client/Controllers/CartView.luau`, `src/client/Controllers/WildBeastView.luau`, `src/client/Controllers/Carry/init.luau`, `src/client/UI/Hud/CartHud.luau`, `src/client/UI/Hud/BarrierHint.luau`, `src/client/UI/Hud/Announcement.luau`, `src/client/UI/Panels/BiomesPanel.luau`, `src/client/Main.client.luau`, `src/client/UI/App.luau`, `tests/fixtures/ProfileV4.luau`, `tests/shared/Config/ValidateWorld.spec.luau`, `tests/server/HarnessModules.luau`, `tests/server/ServerHarness.luau`, `tests/client/ClientHarness.luau`, `tests/server/Services/WorldContracts.spec.luau`, `tests/server/Services/DevToolsWorld.spec.luau`, `tests/client/Controllers/WorldContracts.spec.luau`, `tests/balance/BalanceSim.luau`, `tests/shared/Infra/Net.spec.luau`, `tests/shared/Rules/ProfileRules.spec.luau`, `tests/shared/Rules/BeastRegistry.spec.luau`, `tests/client/UI/AppScreens.spec.luau`, `tests/server/Services/NetRouter.spec.luau`, `tests/server/Services/NetRouterChecks.spec.luau`, `tests/server/Services/PlayerSession.spec.luau`, `tests/shared/Infra/PlayerStateSync.spec.luau`, `tests/shared/Infra/PlayerStateSyncResend.spec.luau`, `tests/shared/Infra/PlayerStateSyncSend.spec.luau`, `tests/server/Services/PersistenceMigration.spec.luau`, `tests/server/Services/PersistenceProfile.spec.luau`, `tests/server/Services/ProgressContracts.spec.luau`, `tests/shared/Rules/ProfileRulesMigrate.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Acciones CartTakeOut, CartPark, CartRepair y BuyBiome declaradas con su ritmo
  - Claves de estado cart, biomes y legendary
  - Perfil versión 4 entero: tipo, plantilla, migración 3 → 4 con su prueba y el fixture ProfileV4 (D79)
  - Config.Carts, Config.CartLooks, Config.BiomePrices y Config.Legendary con los valores de partida, validados al arrancar por ValidateWorld
  - Cada módulo y cada pantalla nuevos existen como esqueleto registrado y el juego arranca sin errores; Biomes.isOpen/open, Rebirth.grant, World.isInOwnPlot, Beasts.setSlot, Hazards.bump, Movement.Teleported y tres atajos de DevTools son reales
  - ServerContext y ClientContext incluyen los módulos nuevos, tipados, y los dos archivos quedan por debajo de 300 líneas
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores en la consola salvo los cuatro avisos de acciones sin manejador

### R001-T060 · CartRules: huecos, jaula, peso a la mitad y bestia despierta

- **Hito:** S5 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T059
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/CartRules.luau`, `tests/shared/Rules/CartRules.spec.luau`
- **Escenarios:** E15
- **Aceptación:**
  - cartFor da la fila del carro más avanzado y la última fila pasada la tabla
  - La jaula máxima suma 25 por nivel de Cage
  - El peso de la carga del carro cuenta la mitad
  - Con una bestia despierta las demás barras bajan un 50 % más rápido y la jaula pierde la suma del cageDamage de las despiertas
  - La jaula es una función del tiempo que no baja de 0, y emptyAt dice cuándo se acaba
  - El carro roto vuelve 20 s después de que llegue su dueño
- **Verificación:** `lune run tools/check` completo

### R001-T061 · Carro en el mundo: enganche, movimiento y tres aspectos

- **Hito:** S5 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T059
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Carts/Rig.luau`, `src/server/Services/World/Characters.luau`, `src/shared/Rules/WorldLayout.luau`, `src/client/Controllers/CartView.luau`, `src/client/Controllers/Carry/init.luau`, `src/client/Controllers/Carry/Follow.luau`, `tests/server/Services/Carts/Rig.spec.luau`, `tests/shared/Rules/WorldLayout.spec.luau`, `tests/client/Controllers/CartView.spec.luau`, `tests/client/Controllers/Carry/Follow.spec.luau`, `tests/client/Controllers/CarryCart.spec.luau`
- **Escenarios:** E15, E11
- **Aceptación:**
  - El carro va detrás del personaje con un RodConstraint de 4 studs, sin saltos andando, girando y con Sprint
  - Los carros no chocan con personajes ni con otros carros
  - Cada cliente dibuja los tres primeros carros con su aspecto, y el dibujo tiembla con una bestia inquieta
  - Las bestias cargadas se ven en los huecos del carro
  - Carry cuenta los huecos del carro fuera y los brazos si no
- **Verificación:** `lune run tools/check` completo; vídeo en el teléfono de referencia o, sin él, en el Galaxy A06 simulado con 4G

### R001-T062 · Servicio de carros: sacar, aparcar, cargar, jaula, rotura y reparación

- **Hito:** S5 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T060, R001-T061
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Carts/init.luau`, `src/server/Services/Trip/init.luau`, `src/server/Services/Trip/Meters.luau`, `src/server/Services/Trip/Delivery.luau`, `src/server/Services/Trip/Calm.luau`, `src/server/Services/Trip/Cage.luau`, `src/server/Services/Upgrades.luau`, `tests/server/Services/Carts/CartSteps.luau`, `tests/server/Services/Carts/Carts.spec.luau`, `tests/server/Services/Carts/CartRepair.spec.luau`, `tests/server/Services/Trip/CartCargo.spec.luau`, `tests/server/Services/Trip/CalmCancel.spec.luau`, `tests/server/Services/Upgrades.spec.luau`, `src/server/Services/Trip/MeterViews.luau`
- **Escenarios:** E15
- **Aceptación:**
  - El carro sale enganchado al entrar; sacarlo y aparcarlo solo en la parcela propia y sin carga
  - Con el carro fuera la carga admite sus huecos y su peso cuenta la mitad
  - Una bestia despierta sigue en el carro, la jaula pierde su cageDamage por segundo y las demás barras bajan un 50 % más rápido (E15)
  - Calm sobre la despierta la deja dormida a 35 (E15)
  - Jaula a 0: el carro se rompe, la carga queda suelta y cartBroken se guarda
  - El roto reaparece 20 s después de que su dueño llegue a su parcela, o al momento pagando su precio
  - Cage y Suspension se venden a quien tiene carro; Suspension solo reduce con el carro fuera
  - Las acciones de un jugador no cambian la jaula de otro
- **Verificación:** `lune run tools/check` completo; recorrido en Play: dos bestias en el carro, una despierta, la jaula baja, Calm, entrega

### R001-T063 · Swamp: franja, barrera, cuatro especies y paso máximo

- **Hito:** S5 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T061
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/Biomes.luau`, `src/shared/Config/Beasts.luau`, `src/shared/Config/World.luau`, `src/shared/Config/Validate.luau`, `src/shared/Rules/WorldLayout.luau`, `src/shared/Rules/SpawnRules.luau`, `src/server/Services/World/init.luau`, `src/server/Services/World/Map.luau`, `src/server/Services/World/Strips.luau`, `src/server/Services/World/Characters.luau`, `src/server/Services/Beasts/Population.luau`, `src/server/Services/Hazards.luau`, `tests/shared/Rules/WorldLayout.spec.luau`, `tests/shared/Rules/WorldLayoutBiomes.spec.luau`, `tests/shared/Rules/SpawnRules.spec.luau`, `tests/shared/Rules/BeastRegistry.spec.luau`, `tests/server/Services/World/Gates.spec.luau`, `tests/server/Services/HazardsBiomes.spec.luau`, `tests/server/Services/Hazards.spec.luau`, `src/server/Services/Hazards/`
- **Escenarios:** E12
- **Aceptación:**
  - Swamp empieza donde acaba Meadow, conserva sus baches y tiene cuatro especies de Common a Epic
  - La barrera de Swamp para a quien no lo abrió y deja pasar a quien sí, también tras recargar el perfil (E12)
  - Abrir un bioma cambia el grupo de colisión del personaje en el acto
  - Hazards no cuenta un paso más largo de lo que un fotograma puede andar (D80)
  - Con Canyon fuera de Config.Biomes, el mundo tiene dos biomas
  - Los grupos de personaje no chocan entre sí, y los carros no chocan con personajes ni con barreras
- **Verificación:** `lune run tools/check` completo; recorrido en Play con dos clientes: la barrera para a uno y deja pasar al otro

### R001-T064 · Interfaz del carro, de las barreras y del panel de biomas

- **Hito:** S5 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T106, R001-T060, R001-T063
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/Controllers/CartControls.luau`, `src/client/UI/Hud/CartHud.luau`, `src/client/UI/Hud/BarrierHint.luau`, `src/client/UI/Panels/BiomesPanel.luau`, `src/client/UI/Hud/SleepBar.luau`, `src/client/UI/Hud/CalmButton.luau`, `src/client/UI/World/WeightIndicator.luau`, `src/client/UI/Hud/PanelButtons.luau`, `src/client/UI/Hud/EnergyDrinkButton.luau`, `src/client/UI/Panels/RebirthPanel.luau`, `src/client/UI/Motion/Pulse.luau`, `src/client/Controllers/TripControls.luau`, `src/client/UI/Theme.luau`, `src/client/UI/Assets.luau`, `src/shared/Rules/SleepRules.luau`, `tests/client/UI/Hud/CartHud.spec.luau`, `tests/client/UI/Hud/BarrierHint.spec.luau`, `tests/client/UI/Panels/BiomesPanel.spec.luau`, `tests/client/Controllers/CartControls.spec.luau`, `tests/client/UI/Motion/Pulse.spec.luau`, `tests/client/UI/Hud/SleepBar.spec.luau`, `tests/client/UI/Hud/CalmButton.spec.luau`, `tests/client/UI/World/WeightIndicator.spec.luau`, `tests/client/UI/Hud/PanelButtons.spec.luau`, `tests/client/UI/Panels/RebirthPanel.spec.luau`, `tests/client/Controllers/TripControls.spec.luau`, `tests/shared/Rules/SleepRules.spec.luau`, `src/client/UI/Hud/TreadmillPrompt.luau`, `specs/001-lanzamiento/acceptance-evidence.md`
- **Escenarios:** E15
- **Aceptación:**
  - Barra de la jaula con su vida y su máximo, en rojo por debajo del 30 %
  - Botones Park cart y Take cart en la parcela propia; con el carro roto, cuenta atrás y Repair con su precio
  - Una fila del Sleep por bestia del carro, con la despierta marcada
  - Cerca de una barrera cerrada se ve su precio
  - Panel Biomes con cada bioma, sus obstáculos y su estado (abierto, precio o necesita el anterior)
  - El pulso de los botones vive en un solo módulo; SleepRules.lowest y el estado del viaje en el cliente rechazan un NaN; Sprint se suelta al morir
  - Capturas en horizontal
- **Verificación:** `lune run tools/check` completo; capturas en horizontal

### R001-T065 · Compra de biomas, captura en bioma cerrado y ensayo D79

- **Hito:** S5 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T064
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/BiomeRules.luau`, `src/server/Services/Biomes.luau`, `src/server/Services/Trip/Capture.luau`, `src/shared/Rules/ProfileRules.luau`, `src/client/Controllers/BiomeControls.luau`, `src/client/UI/Hud/CaptureButton.luau`, `tests/shared/Rules/BiomeRules.spec.luau`, `tests/server/Services/BuyBiome.spec.luau`, `tests/client/Controllers/BiomeControls.spec.luau`, `tests/shared/Rules/ProfileRulesValidate.spec.luau`, `tests/server/Services/PersistenceProfile.spec.luau`, `tests/server/Services/Trip/Capture.spec.luau`, `specs/001-lanzamiento/trials/D79-migracion-perfil-v4.md`, `specs/001-lanzamiento/acceptance-evidence.md`
- **Escenarios:** E12
- **Aceptación:**
  - BuyBiome cobra 40.000 por Swamp y 750.000 por Canyon, que exige Swamp, con el motivo biome
  - Rechaza con not_available, already_open, needs_previous y no_coins, en ese orden
  - Un bioma comprado sigue abierto al volver en otro servidor (E12)
  - Capturar en un bioma no abierto se rechaza con locked
  - ProfileRules.validate acepta biomes y cartBroken de la versión 4 y rechaza listas con Meadow, repetidos o nombres desconocidos
  - Ensayo D79 escrito; su paso 1 hecho o anotado como pendiente
- **Verificación:** `lune run tools/check` completo; ensayo D79 escrito y su paso 1 hecho o anotado

### R001-T066 · Canyon: franja, barrera, rocas, bestias salvajes y sus cuatro especies

- **Hito:** S5 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T105, R001-T063
- **Recorte:** `canyon`
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/Biomes.luau`, `src/shared/Config/Beasts.luau`, `src/shared/Rules/SpawnRules.luau`, `src/shared/Rules/PatrolRules.luau`, `src/server/Services/WildBeasts.luau`, `src/server/Services/Hazards.luau`, `src/server/Services/World/Strips.luau`, `src/client/Controllers/WildBeastView.luau`, `tests/shared/Rules/PatrolRules.spec.luau`, `tests/shared/Rules/SpawnRules.spec.luau`, `tests/server/Services/WildBeasts.spec.luau`, `tests/server/Services/Rocks.spec.luau`, `tests/server/Services/World/Gates.spec.luau`, `tests/client/Controllers/WildBeastView.spec.luau`, `src/server/Services/Hazards/`, `tests/server/Services/BuyBiome.spec.luau`
- **Escenarios:** E11
- **Aceptación:**
  - Canyon empieza donde acaba Swamp y su barrera se abre solo para quien lo compró
  - Las rocas bloquean el paso; chocar con una quita 12 de Sleep
  - Las bestias salvajes patrullan un tramo fijo y embisten a quien lleva carga a 6 studs: quitan 20, una vez cada 5 s
  - Las bestias salvajes no usan Humanoid, el servidor no las mueve y no atacan a quien va sin carga
  - Canyon conserva los baches y el barro
  - Cuatro especies de Canyon, de Common a Epic
  - Con Canyon fuera de Config.Biomes, el juego funciona con dos biomas
- **Verificación:** `lune run tools/check` completo; E11 con 8 clientes en Studio; viaje de vuelta desde Canyon en el teléfono de referencia o anotado como pendiente

### R001-T067 · Bestia Legendary: aparición cada 10 a 15 minutos y aviso al servidor

- **Hito:** S5 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T065, R001-T063, R001-T062
- **Recorte:** `legendary`
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/Legendary.luau`, `src/shared/Rules/LegendaryRules.luau`, `src/shared/Rules/BeastFsm.luau`, `src/server/Services/Legendary.luau`, `src/client/UI/Hud/Announcement.luau`, `tests/shared/Rules/LegendaryRules.spec.luau`, `tests/shared/Rules/BeastFsm.spec.luau`, `tests/server/Services/Legendary.spec.luau`, `tests/client/UI/Hud/Announcement.spec.luau`, `tests/shared/Rules/BeastRegistry.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Aparece una Legendary cada 600 a 900 s en un bioma que existe, con su mutación tirada
  - Todo el servidor ve el aviso, también quien entra después
  - La dormida desaparece al llegar la siguiente; la que alguien lleva sigue
  - Solo la captura quien tiene su bioma abierto
- **Verificación:** `lune run tools/check` completo

### R001-T068 · Carros cuarto y quinto

- **Hito:** S5 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T062, R001-T061
- **Recorte:** `progresion-tardia`
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/Carts.luau`, `src/shared/Config/CartLooks.luau`, `tests/server/Services/Carts/CartRepair.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - El renacimiento 8 da un carro de 5 huecos y jaula 250, y el 10 uno de 6 huecos y jaula 300
  - ValidateWorld acepta las filas nuevas
- **Verificación:** `lune run tools/check` completo

### R001-T069 · Aspecto y sonido de los biomas, especies y carros

- **Hito:** S5 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T107, R001-T064, R001-T063
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/SpeciesLooks.luau`, `src/shared/Config/BeastLook.luau`, `src/client/Controllers/Audio.luau`, `tests/client/Controllers/BeastView/Looks.spec.luau`, `tests/client/Controllers/Audio.spec.luau`, `src/client/UI/Assets.luau`, `specs/001-lanzamiento/acceptance-evidence.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - Cada especie del registro, las Legendary incluidas, tiene su aspecto
  - Suenan sacar y aparcar el carro, la jaula baja y la rotura
  - Capturas de las especies y de los carros en horizontal
- **Verificación:** `lune run tools/check` completo; capturas de las especies

### R001-T070 · Cierre del sprint 5

- **Hito:** S5 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T069, R001-T062, R001-T066, R001-T067, R001-T068
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/001-lanzamiento/acceptance-evidence.md`, `docs/rendimiento.md`
- **Escenarios:** E11, E12, E15
- **Aceptación:**
  - Todas las tareas del sprint terminadas y la suite en verde en la rama principal
  - Protocolo de cuatro niveles hecho y anotado: solo en Studio, varios clientes en Studio, teléfono de referencia y lugar de pruebas publicado
  - Versión del sprint publicada en el universo de pruebas después del paso 1 del ensayo D79, y el ensayo hecho o anotado con su motivo
  - Medición de rendimiento en el teléfono de referencia anotada en docs/rendimiento.md y comparada con la del sprint anterior
  - Capturas PNG de las pantallas nuevas enviadas al usuario como archivo; sus correcciones entran como tareas del sprint siguiente
  - Defectos abiertos clasificados como bloqueantes o aplazados
  - E11 medido: viaje de vuelta desde Canyon con 8 jugadores en el teléfono de referencia
- **Verificación:** Entrada del sprint 5 en acceptance-evidence.md con la salida real de `lune run tools/check` completo y el recorrido de los cuatro niveles

### R001-T071 · Plan detallado del sprint 6

- **Hito:** S6 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T070
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/001-lanzamiento/plan-s6.md`, `specs/001-lanzamiento/decisions.md`, `specs/001-lanzamiento/tasks.json`, `specs/001-lanzamiento/tasks.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - plan-s6.md tiene, por cada tarea del sprint, sus archivos, sus interfaces y sus pasos con casillas
  - Cada valor numérico viene de la spec o queda anotado como valor de partida en Config
  - Los tres desarrolladores lo leyeron y el alcance del sprint queda fijado
  - Propuesta de precios en Robux de cada pase y producto en plan-s6.md, con su razonamiento; R001-T073 la lleva a docs/precios.md
  - Decisiones D85 a D94 escritas en decisions.md como provisionales
- **Verificación:** Autorrevisión de writing-plans hecha: cobertura de la spec, pasos sin ambigüedad y nombres coherentes con los sprints anteriores

### R001-T072 · Aprobar los precios en Robux

- **Hito:** S6 · **Línea:** C · **Dueño:** usuario · **Estado:** planned · **Depende de:** R001-T071
- **Recorte:** no
- **Aprobación:** user_action. La hace el usuario; el equipo no puede sustituirlo.
- **Alcance:** `docs/precios.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - docs/precios.md tiene el precio aprobado de: los cuatro escalones de Speed, 2x Coins, Auto Collect, VIP, los tres paquetes de monedas, Calm Refill, Instant Repair y Second Chance
  - El usuario lo confirma en el chat
- **Verificación:** Mensaje del usuario que aprueba la tabla, citado en docs/precios.md

### R001-T073 · Contratos del sprint 6: acciones, claves de estado, tipos y módulos

- **Hito:** S6 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T071, R001-T064, R001-T065, R001-T113, R001-T114
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Types/`, `src/shared/Config/`, `src/shared/Infra/`, `src/shared/Rules/ProfileRules.luau`, `src/server/Services/`, `src/server/CrossCutting/`, `src/server/Main.server.luau`, `src/client/Controllers/`, `src/client/UI/`, `src/client/Main.client.luau`, `docs/precios.md`, `docs/guia-de-ingenieria.md`, `tests/fakes/`, `tests/fixtures/ProfileV5.luau`, `tests/server/HarnessModules.luau`, `tests/server/ServerHarness.luau`, `tests/client/ClientHarness.luau`, `tests/server/Services/WorldContracts.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Acciones BuyProduct, BuyPass y SecondChanceRequest declaradas; no existe TutorialAdvance (D90)
  - Claves de estado shop, escape y tutorial, con sus tipos en Types/Shop.luau y Types/Tutorial.luau
  - Perfil versión 5 entero: tipo, plantilla y migración 4 → 5; quien ya jugó tiene el tutorial por hecho (D92)
  - Config.Shop con pases, productos, paquetes y precios provisionales, y todos los Id a 0; el servidor arranca así
  - Trip.setEscapeProtection, holdsCage, rescue y refillCalm, y Carts.repairHere, setCage e isBroken declarados
  - Cada módulo y cada pantalla nuevos existen como esqueleto registrado, los dos Main cableados, y el juego se comporta como antes
  - docs/precios.md con la tabla provisional de plan-s6.md
  - Reglas 7 y 8 de «Datos y compras» de la guía al día, marcadas como provisionales con D86 y D87
  - Config.Shop.Packs lleva Share, el tope de cada paquete por renacimiento (D105), y cada Id se escribe como número
- **Verificación:** `lune run tools/check` completo en cada una de las tres entregas; Play en Studio sin errores, salvo los tres avisos esperados de acciones sin manejador

### R001-T074 · Crear los pases y productos en el universo de pruebas

- **Hito:** S6 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T072, R001-T073
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/Shop.luau`, `docs/entorno.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - Pases 2x Coins, Auto Collect y VIP, y productos de los cuatro escalones de Speed, los tres paquetes de monedas, Calm Refill, Instant Repair y Second Chance, creados en el universo de pruebas con los precios aprobados de docs/precios.md
  - Las pruebas gratuitas de pases quedan desactivadas y ningún producto queda como Listed
  - Config.Shop tiene los identificadores del universo de pruebas; los de producción quedan a 0 hasta el sprint 7
- **Verificación:** `lune run tools/check` completo; lista de pases y productos leída de vuelta del universo de pruebas

### R001-T075 · ShopRules: escalera de Speed y multiplicadores

- **Hito:** S6 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T073
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/ShopRules.luau`, `tests/shared/Rules/ShopRules.spec.luau`, `docs/balance.md`
- **Escenarios:** E17
- **Aceptación:**
  - canBuyStep(currentStep, step) es cierto solo para el escalón siguiente al que el jugador tiene: x2 sin nada, x4 con x2, x8 con x4 y x16 con x8
  - speedMultiplier(step) devuelve 1, 2, 4, 8 o 16: vale el más alto comprado
  - coinsMultiplier(has2x, hasVip) devuelve el factor de producción
  - Ninguna función de la tienda recibe ni devuelve un resultado al azar
  - remember conserva los 300 identificadores más recientes
  - packForOwnedStep da el paquete con el que se paga un escalón repetido: x2 y x4, CoinsMedium; x8 y x16, CoinsLarge
  - packCoins(paquete, producción, renacimientos) da los segundos de producción del paquete, con su mínimo y sin pasar de su parte del siguiente renacimiento, en monedas enteras (D88, D105)
  - unusedCoins nunca paga más que CoinsSmall, y un escalón repetido paga con el mismo tope
- **Verificación:** `lune run tools/check` completo

### R001-T076 · Compras: recibos sin duplicados y pases consultados en el servidor

- **Hito:** S6 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T075, R001-T081, R001-T109
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Shop/`, `src/shared/Infra/Marketplace.luau`, `src/server/Services/Pen/init.luau`, `src/server/Services/Pen/Plate.luau`, `src/server/Services/Treadmill/init.luau`, `src/server/Services/Treadmill/Training.luau`, `src/server/Services/Carts/init.luau`, `src/server/Services/Carts/Repair.luau`, `src/server/Services/Trip/init.luau`, `src/server/Services/Trip/Calm.luau`, `tests/server/Services/Shop/`
- **Escenarios:** E10, E17
- **Aceptación:**
  - Un solo ProcessReceipt, asignado en Infra/Marketplace.luau también con todos los Id a 0, con una entrega por producto
  - Entrega y anota el PurchaseId en el mismo bloque sin esperas, y responde PurchaseGranted cuando el almacén guardó ese PurchaseId
  - El mismo recibo entrega una sola vez: repetido, a la vez y en otra sesión (E10)
  - Con el perfil cargando espera; con el jugador ausente o la carga fallida responde NotProcessedYet (D86)
  - Si el jugador se va durante el guardado, el último guardado de la sesión confirma la compra
  - Un recibo de un escalón cuyo anterior no está comprado no se concede ni se marca, se le dice al jugador y se entrega solo en cuanto tiene el anterior (E17)
  - Calm Refill con las cargas llenas e Instant Repair sin carro roto pagan monedas
  - Los pases se consultan con GetPassOwnershipAsync (Active, D87), se aplican en tiempo de ejecución, no se guardan y cuentan para la ausencia
  - Con Auto Collect las monedas pasan al saldo sin pisar la placa
  - Con un Id a 0 responde coming_soon y no abre ningún aviso
  - Cada compra entregada emite Purchased(session, productKey)
  - Un recibo pagado da siempre algo visible, exactamente una vez, o queda sin confirmar para que Roblox lo vuelva a entregar; nunca acaba en nada para siempre, tampoco el de un escalón que ya se tiene, que paga monedas
  - Un producto pagado no se vuelve a vender hasta que su recibo se procesa
  - Un pase recién comprado no se pierde por una lectura atrasada, y la ausencia se paga una vez con el factor correcto aunque los pases se lean de uno en uno
- **Verificación:** `lune run tools/check` completo; compras de prueba de R001-T109 en Play. Compra real pendiente de R001-T074

### R001-T077 · Ventana de escape y Second Chance

- **Hito:** S6 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T076, R001-T079
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/EscapeRules.luau`, `src/server/Services/Trip/`, `src/server/Services/Carts/init.luau`, `tests/shared/Rules/EscapeRules.spec.luau`, `tests/server/Services/Trip/Window.spec.luau`, `tests/server/Services/Trip/WindowCart.spec.luau`, `tests/server/Services/Trip/Protection.spec.luau`, `tests/server/CrossCutting/Tutorial.spec.luau`
- **Escenarios:** E18, E01
- **Aceptación:**
  - EscapeRules.opensWindow(cargo, usedThisTrip) es cierto si alguna bestia es Rare o superior o tiene mutación y no se usó Second Chance en el viaje
  - Ventana de 5 s con la carga en su sitio y las barras detenidas; nadie puede capturar esa carga entretanto
  - Si el jugador pide la compra, la ventana dura hasta que se resuelve, con un máximo de 30 s
  - Con la compra dentro de la ventana, la carga queda dormida con Sleep a 50 y, con carro, la jaula con 50 de vida
  - Al cerrarse sin compra, la carga queda suelta
  - Un recibo que llega con la ventana cerrada se guarda en el perfil y se aplica solo en el siguiente escape que cumpla la condición, contando como el uso de ese viaje
  - Trip.setEscapeProtection impide el escape de la carga mientras esté activo
  - Si el jugador se desconecta con la ventana abierta y la compra en curso, la carga queda suelta y el recibo, al llegar, se guarda como Second Chance
  - La ventana se abre solo si Second Chance está a la venta; si no, el escape es inmediato y Escape.spec sigue verde sin tocarla (D89)
  - Al terminar el viaje, por lo que sea, no queda ninguna causa que detenga la barra de la bestia siguiente
  - Trip.cancel con la ventana abierta deja el carro entero
  - La primera Common del tutorial no despierta, probado con el Trip real
- **Verificación:** `lune run tools/check` completo; recorrido en Play, sin el botón, con una bestia valiosa y la compra de prueba en Buy, Cancel, Late y Twice

### R001-T078 · Pase VIP: etiqueta en el chat y +10 % de Speed y de producción

- **Hito:** S6 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T076
- **Recorte:** `vip`
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Vip.luau`, `src/client/Controllers/ChatTags.luau`, `src/shared/Config/Shop.luau`, `tests/server/Services/Vip.spec.luau`, `tests/client/Controllers/ChatTags.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - La fila Vip de Config.Shop.Passes, con Id a 0, es todo lo que hay que quitar para recortarlo: sus dos módulos quedan como esqueletos
  - Con el pase: etiqueta VIP en el chat, +10 % de Speed ganado en la caminadora y +10 % de producción
  - Se consulta en el servidor y se aplica en tiempo de ejecución
  - Con el servicio sin registrar, el resto de la tienda funciona igual
- **Verificación:** `lune run tools/check` completo; la etiqueta vista en el chat de Studio con el pase de prueba

### R001-T079 · Tutorial de seis pasos (servidor)

- **Hito:** S6 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T073
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/TutorialRules.luau`, `src/shared/Config/Tutorial.luau`, `src/server/CrossCutting/Tutorial.luau`, `tests/shared/Rules/TutorialRules.spec.luau`, `tests/server/CrossCutting/Tutorial.spec.luau`, `tests/server/CrossCutting/TutorialGoals.spec.luau`
- **Escenarios:** E01
- **Aceptación:**
  - Seis pasos en orden: capturar, entregar en brazos, cobrar, llegar a 150 de Speed (30 s de caminadora), entregar una Rare o mejor y comprar una mejora (D90)
  - TutorialRules.next(done, fact) avanza solo con el hecho que corresponde al paso
  - Los servicios de dominio no conocen al tutorial: escucha sus señales y usa sus funciones públicas
  - El tutorial pide a Trip que proteja la primera Common; la prueba con el Trip real es de R001-T077
  - El servidor publica la meta y el destino de cada paso, y solo cuando cambian
  - Cada paso cumplido se anuncia una vez y en orden, también los que se saltan; un jugador que ya lo terminó no lo vuelve a ver, y quien sale a medias sigue donde estaba
  - Un jugador nuevo entrega su primera bestia en menos de 2 min
- **Verificación:** `lune run tools/check` completo; los seis pasos en Play con perfil nuevo. El recorrido cronometrado es de R001-T084; los tres en teléfono, pendientes

### R001-T080 · Analítica: embudo de la primera sesión, economía y eventos del viaje

- **Hito:** S6 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T073
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/AnalyticsMap.luau`, `src/server/CrossCutting/Analytics.luau`, `tests/shared/Rules/AnalyticsMap.spec.luau`, `tests/server/CrossCutting/Analytics.spec.luau`, `tests/server/CrossCutting/AnalyticsBatch.spec.luau`, `src/shared/Infra/AnalyticsSink.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Embudo de entrada de siete marcas con LogOnboardingFunnelStepEvent: Start y los seis pasos (D91)
  - Cada cambio de Wallet, salvo los de DevTools, emite LogEconomyEvent como fuente o sumidero con su tipo de transacción; los cobros se juntan cada 60 s
  - Eventos propios con campos: TripEnd (resultado y bioma), Breakout (bioma) y Rebirth (número)
  - En Studio no se llama al servicio de analítica: los eventos van a un registro local que las pruebas leen
  - Ningún evento lleva datos personales
- **Verificación:** `lune run tools/check` completo; registro local en Play. Panel de analítica, pendiente de un lugar publicado

### R001-T081 · Perfil versión 5: validación, guardado confirmado y ensayo

- **Hito:** S6 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T073
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/ProfileRules.luau`, `src/shared/Rules/ProfileChecks.luau`, `src/server/Services/Persistence/`, `src/shared/Types/ProfileStore.luau`, `src/shared/Config/Persistence.luau`, `tests/fakes/FakeProfileStore.luau`, `tests/fakes/StoreData.luau`, `tests/server/Services/PersistenceConfirm.spec.luau`, `tests/shared/Rules/ProfileRulesShop.spec.luau`, `specs/001-lanzamiento/trials/D92-migracion-perfil-v5.md`
- **Escenarios:** E10
- **Aceptación:**
  - Un perfil con escalón, Second Chance, paso o identificadores de compra rotos no entra
  - Persistence.saveConfirmed(session, isSaved) espera y dice si el almacén guardó ese dato, también si el jugador se va; saveNow no cambia
  - Un guardado que falla se repite, y tras tres responde false
  - Protocolo del ensayo D92 escrito, encadenado con D64, D74 y D79; el ensayo lo hace una persona
- **Verificación:** `lune run tools/check` completo; ensayo en staging pendiente

### R001-T082 · Panel de tienda

- **Hito:** S6 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T075
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/Controllers/ShopControls.luau`, `src/client/UI/Panels/ShopPanel.luau`, `src/client/UI/Panels/ShopRows.luau`, `src/client/UI/Hud/ShopButton.luau`, `src/client/UI/ThemeShop.luau`, `src/client/UI/Assets.luau`, `assets/ui/`, `tests/client/Controllers/ShopControls.spec.luau`, `tests/client/UI/Panels/ShopPanel.spec.luau`, `tests/client/UI/Hud/ShopButton.spec.luau`
- **Escenarios:** E17
- **Aceptación:**
  - El panel de tienda muestra cada producto con su efecto y su precio leído de Roblox en el cliente
  - Lo que no está a la venta dice Coming soon y no tiene acción
  - La escalera de Speed muestra el escalón actual y ofrece solo el siguiente
  - Un pase ya comprado se muestra como activo
  - Un paquete muestra las monedas exactas que da ahora
  - El jugador lee qué recibió y por qué se rechazó una compra
  - Mientras no llega el estado dice Loading…, y un error del servidor se explica con un texto
  - El botón de la tienda no toca las barras Sleep, el contador, los demás botones ni el joystick en 667 × 375, 844 × 390 con márgenes de 47 px y 1024 × 768, con prueba y capturas
  - El precio de Second Chance se pide antes de que haga falta, y los guardados se ven en el panel
- **Verificación:** `lune run tools/check` completo; capturas en teléfono pequeño, tableta y PC, solo en horizontal (D51)

### R001-T083 · Subir a Roblox los iconos y sonidos que pasan por moderación

- **Hito:** S6 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T108
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/UI/Assets.luau`, `assets/`
- **Escenarios:** ninguno
- **Aceptación:**
  - Iconos de la interfaz, de los pases y de los productos, y los sonidos del juego, subidos bajo el grupo
  - UI/Assets.luau tiene sus identificadores y ningún archivo de src/ usa un identificador suelto
  - Cada recurso está aprobado por la moderación o sustituido
  - Los archivos de origen están en assets/
- **Verificación:** Lista de recursos con su estado de moderación en la nota de la tarea

### R001-T084 · Cierre del sprint 6

- **Hito:** S6 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T077, R001-T078, R001-T079, R001-T080, R001-T081, R001-T082, R001-T108, R001-T109
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/001-lanzamiento/acceptance-evidence.md`, `docs/rendimiento.md`
- **Escenarios:** E01, E10, E17, E18
- **Aceptación:**
  - Todas las tareas del sprint terminadas y la suite en verde en la rama de la noche, noche-2026-12-22
  - Protocolo de cuatro niveles anotado: solo en Studio, hecho; varios clientes, teléfono de referencia y lugar publicado, hechos o pendientes con su motivo
  - Publicación en el universo de pruebas y ensayo de la migración, cuando el usuario los autorice; mientras tanto, anotados como pendientes
  - Medición de rendimiento en el teléfono de referencia, o pendiente con su motivo, anotada en docs/rendimiento.md y comparada con la del sprint anterior
  - Capturas PNG de las pantallas nuevas enviadas al usuario como archivo; sus correcciones entran como tareas del sprint siguiente
  - Defectos abiertos clasificados como bloqueantes o aplazados
  - Cada producto comprado una vez con la compra de prueba, un recibo repetido a propósito y un x4 que llega antes que su x2
  - Compra real, ensayo D92, panel de analítica, recursos por subir y teléfono, anotados como pendientes si siguen esperando al usuario
- **Verificación:** Entrada del sprint 6 en acceptance-evidence.md con la salida real de `lune run tools/check` completo y el recorrido de los cuatro niveles

### R001-T085 · Plan detallado del sprint 7

- **Hito:** S7 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T084
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/001-lanzamiento/plan-s7.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - plan-s7.md tiene, por cada tarea del sprint, sus archivos, sus interfaces y sus pasos con casillas
  - Cada valor numérico viene de la spec o queda anotado como valor de partida en Config
  - Los tres desarrolladores lo leyeron y el alcance del sprint queda fijado
  - Lista de defectos aplazados de los sprints 1 a 6 repartida entre arreglar antes de publicar y dejar para después
- **Verificación:** Autorrevisión de writing-plans hecha: cobertura de la spec, pasos sin ambigüedad y nombres coherentes con los sprints anteriores

### R001-T086 · Universo de producción y cuestionario de madurez

- **Hito:** S7 · **Línea:** C · **Dueño:** usuario · **Estado:** planned · **Depende de:** R001-T085
- **Recorte:** no
- **Aprobación:** user_action. La hace el usuario; el equipo no puede sustituirlo.
- **Alcance:** `docs/entorno.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - Universo de producción creado bajo el grupo, con su lugar; identificadores anotados en docs/entorno.md
  - Clave de Open Cloud de usuario con permiso sobre el universo de producción, guardada como secreto del entorno production de GitHub
  - Cuestionario de madurez de la experiencia completado
  - Servidores de 8 jugadores configurados en el lugar de producción
  - «Studio Access to API Services» desactivado en producción
- **Verificación:** docs/entorno.md con los identificadores de producción y sin ningún secreto

### R001-T087 · Contratos del sprint 7: acciones, claves de estado, tipos y módulos

- **Hito:** S7 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T084, R001-T085
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Types/`, `src/shared/Config/`, `src/shared/Infra/Net/Actions.luau`, `src/shared/Infra/StateKeys.luau`, `src/shared/Rules/ProfileRules.luau`, `src/shared/Rules/CollectionRules.luau`, `src/shared/Rules/AnalyticsMap.luau`, `src/server/Services/Collection.luau`, `src/server/Services/Settings.luau`, `src/server/Main.server.luau`, `src/client/Main.client.luau`, `src/client/Controllers/`, `src/client/UI/App.luau`, `src/client/UI/Refusal.luau`, `src/client/UI/Hud/PanelButtons.luau`, `tests/`, `src/shared/Rules/ProfileChecks.luau`, `src/shared/Infra/Net/RefusalCodes.luau`, `src/server/Services/Persistence/init.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Acciones ClaimCollectionReward y SetSettings declaradas; SellBeast y ResolveFullPen aceptan un tamaño opcional
  - Claves de estado collection y settings
  - Cada módulo y cada pantalla nuevos existen como esqueleto registrado y el juego arranca sin errores
  - Perfil versión 6 con su migración y su fixture: colección sacada del corral, ajustes y tamaño por bestia; lo que venga roto en esos campos se repara, se cuenta y no impide entrar (D97)
  - Moments avisa de captura, entrega, cobro, mejora, marca de Speed y renacimiento, y de nada al entrar
  - Una sola lista de códigos de rechazo, que leen las pruebas de textos y las de seguridad
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores en la consola

### R001-T088 · Colección: registro, recompensa por bioma y guardado

- **Hito:** S7 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T087
- **Recorte:** `coleccion`
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/CollectionRules.luau`, `src/server/Services/Collection.luau`, `tests/shared/Rules/CollectionRules.spec.luau`, `tests/server/Services/Collection.spec.luau`, `specs/001-lanzamiento/trials/D97-migracion-perfil-v6.md`, `src/server/Services/DevTools/`, `src/shared/Config/DevTools.luau`
- **Escenarios:** E14
- **Aceptación:**
  - Cada especie y mutación entregada queda anotada y se guarda, también la vendida en la puerta (D95)
  - isComplete es cierto con las doce especies; las Legendary y las mutaciones no cuentan
  - La colección y lo cobrado sobreviven a un renacimiento y a otra sesión
  - Ensayo D97 escrito; se corre con una persona
  - Con el servicio sin registrar, el resto del juego funciona igual
  - Con las cuatro especies de un bioma el premio se cobra una sola vez, aunque se pida dos veces a la vez, y solo queda cobrado si las monedas entraron
  - Lo que hay en el corral queda anotado al entrar aunque su nota se perdiera
  - Un atajo de DevTools entrega las cuatro especies de un bioma por el camino de una entrega de verdad
- **Verificación:** `lune run tools/check` completo; Meadow completado y cobrado en Play

### R001-T089 · Balance final y tablas de precios en monedas

- **Hito:** S7 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T088, R001-T111
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `tests/balance/`, `src/shared/Config/Shop.luau`, `docs/balance.md`, `docs/precios.md`, `src/shared/Config/Upgrades.luau`, `src/shared/Config/Rebirth.luau`, `src/shared/Config/BiomePrices.luau`, `src/shared/Config/Collection.luau`, `src/shared/Config/Sizes.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - La simulación, con tamaños y premios, cumple: primera mejora antes de 3 min, primer renacimiento hacia el minuto 15, segundo hacia el 40, Swamp tras el primero y Canyon tras el tercero
  - Cada renacimiento tarda más que el anterior
  - Las tablas de precios en monedas y cada cambio, en docs/balance.md
  - Con la producción simulada, ningún paquete de monedas da más de lo que cuesta el siguiente renacimiento ni lo que sobra más que el paquete pequeño (D105)
- **Verificación:** `lune run tools/check` completo; docs/balance.md con las tablas

### R001-T090 · Rendimiento medido en Studio

- **Hito:** S7 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T091, R001-T110, R001-T111, R001-T112, R001-T113, R001-T117
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `tests/perf/full-server.luau`, `docs/rendimiento.md`, `src/client/Controllers/`, `src/server/Services/World/`, `src/shared/Config/CreatureView.luau`, `src/shared/Config/PenWalk.luau`
- **Escenarios:** E11
- **Aceptación:**
  - Cinco escenas medidas en Studio con sus cifras y su máquina, en High y las dos peores en Low (D104)
  - Cada bucle propio lleva su etiqueta de MicroProfiler y ninguna pasa de 0,3 ms en el PC
  - La memoria de Luau no crece más de 2 MB del minuto 2 al 10
  - La fila del teléfono queda Pendiente, con los pasos para medirla: E11 no se da por pasado
- **Verificación:** `lune run tools/check` completo; docs/rendimiento.md con las cifras de antes y después

### R001-T091 · Sonido final

- **Hito:** S7 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T087
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/Sounds.luau`, `src/client/Controllers/Audio.luau`, `src/client/UI/Assets.luau`, `assets/audio/README.md`, `tests/client/Controllers/Audio.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Música de fondo con su volumen; música y efectos se silencian por separado
  - Solo audio de Roblox, de sus socios o ya usado, sin subir nada; lo que falta calla y queda listado (D102)
  - Suenan ronquido, tropiezo, inquietud, rabieta, captura, entrega, cobro, caminadora, mejora, renacimiento, compra, rescate, premio, Legendary, botones y el carro al salir, aparcar, ir mal y romperse
  - Al entrar no suena nada de lo que el jugador ya tenía
- **Verificación:** `lune run tools/check` completo; recorrido en Studio con sonido

### R001-T092 · Teclado y mando

- **Hito:** S7 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T087, R001-T119
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/Input.luau`, `src/shared/Infra/GameActions.luau`, `src/shared/Types/ClientContext.luau`, `src/client/Controllers/Input.luau`, `src/client/Controllers/InterfaceActions.luau`, `src/client/Controllers/PanelControls.luau`, `src/client/UI/Primitives/KeyHint.luau`, `src/client/UI/Primitives/Window.luau`, `src/client/UI/Motion/`, `src/client/UI/Hud/`, `tests/client/Controllers/Input.spec.luau`, `tests/client/Controllers/PanelNavigation.spec.luau`, `tests/client/UI/Primitives/KeyHint.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Cada botón con acción muestra la tecla o el botón del dispositivo en uso y cambia con él
  - Todos los paneles se recorren, se cierran y se abren sin ratón, con teclado y con mando, y el foco siempre se ve
  - Al cerrar un panel el foco se suelta y se puede saltar, también si lo abrió el servidor
  - Config/Input sin campos sueltos y con aviso si las acciones no llegan
- **Verificación:** `lune run tools/check` completo; el viaje y todos los paneles en Studio solo con teclado y solo con el emulador de mando

### R001-T093 · Repaso de autoridad: cada rechazo de E09 con su prueba

- **Hito:** S7 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T088, R001-T110, R001-T115, R001-T121
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `tests/security/`, `src/server/Services/NetRouter.luau`, `src/shared/Infra/Net/`
- **Escenarios:** E09
- **Aceptación:**
  - Por cada acción: tipo equivocado, fuera de rango, desde lejos, sobre algo ajeno y repetida, con su rechazo y sin cambiar el estado de nadie
  - Entregar desde lejos, capturar con los brazos llenos, entrenar en la caminadora de otro, cobrar un corral ajeno y comprar sin saldo dejan el estado igual
  - 100 peticiones por segundo no pasan de su límite
  - Cada rechazo se cuenta por su motivo y sin datos personales
  - Una acción nueva sin su prueba pone la puerta en rojo
- **Verificación:** `lune run tools/check` completo

### R001-T094 · Panel de colección

- **Hito:** S7 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T087, R001-T119
- **Recorte:** `coleccion`
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/Controllers/CollectionControls.luau`, `src/client/UI/Panels/CollectionPanel.luau`, `src/client/UI/Panels/CollectionCard.luau`, `src/client/UI/ThemeCollection.luau`, `tests/client/Controllers/CollectionControls.spec.luau`, `tests/client/UI/Panels/CollectionPanel.spec.luau`, `src/shared/Config/Copy/Collection.luau`, `tests/client/ScreenStates/Collection.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Cada especie por bioma, conseguida o en silueta, y cada mutación con su probabilidad leída de Config
  - Progreso por bioma y botón de premio: por conseguir, listo y cobrado
  - Estados cargando, vacío y bioma sin abrir
  - En el teléfono el botón de premio se ve sin desplazar
- **Verificación:** `lune run tools/check` completo; capturas en 667 × 375, 1024 × 768 y 1920 × 1080

### R001-T095 · Repaso de pantallas: los paneles del corral y sus cinco estados

- **Hito:** S7 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T092, R001-T120
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/UI/Panels/PenPanel.luau`, `src/client/UI/Panels/PenColumn.luau`, `src/client/UI/Panels/FullPenPrompt.luau`, `src/client/UI/Panels/UpgradesPanel.luau`, `src/client/UI/Panels/RebirthPanel.luau`, `src/client/UI/Panels/RebirthLists.luau`, `src/client/UI/Panels/PanelWindow.luau`, `src/client/UI/Primitives/`, `src/client/UI/Theme.luau`, `src/shared/Config/Copy/Panels.luau`, `tests/client/ScreenStates/Panels.luau`, `tests/client/UI/Panels/`
- **Escenarios:** ninguno
- **Aceptación:**
  - Corral, corral lleno, mejoras y renacimiento cumplen los doce criterios de D106 en 667 × 375, 1024 × 768 y 1920 × 1080
  - Cada panel tiene sus estados vacío, cargando, bloqueado, sin dinero y error, y su botón principal a la vista
  - Un toque doble manda una petición y una confirmación no sobrevive a cerrar el panel
  - Todos sus textos salen de Config/Copy y están en inglés de EE. UU.
- **Verificación:** `lune run tools/check` completo; capturas de cada panel y estado en los tres tamaños, miradas una a una

### R001-T096 · Página del juego, traducción automática y búsqueda del nombre

- **Hito:** S7 · **Línea:** C · **Dueño:** usuario · **Estado:** planned · **Depende de:** R001-T122, R001-T116, R001-T086
- **Recorte:** no
- **Aprobación:** user_action. La hace el usuario; el equipo no puede sustituirlo.
- **Alcance:** `docs/lanzamiento.md`, `assets/page/`
- **Escenarios:** ninguno
- **Aceptación:**
  - Icono y tres miniaturas hechos con escenas reales del juego, subidos y aprobados por la moderación
  - Descripción en inglés que nombra solo lo que el juego tiene
  - Traducción automática activada para español y portugués
  - Búsqueda de «Don't Wake the Beast» repetida dentro de Roblox y su resultado anotado; si hay un juego con ese nombre, el usuario decide antes de publicar
  - Todo queda descrito en docs/lanzamiento.md
- **Verificación:** Página del universo de producción revisada por el usuario

### R001-T097 · Evidencia de aceptación E01 a E18

- **Hito:** S7 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T089, R001-T090, R001-T093, R001-T113, R001-T116, R001-T122
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/001-lanzamiento/acceptance-evidence.md`, `docs/lanzamiento.md`
- **Escenarios:** E01, E02, E03, E04, E05, E06, E07, E08, E09, E10, E11, E12, E13, E14, E15, E16, E17, E18
- **Aceptación:**
  - E01 a E18 con PASA, PARCIAL o FALLA y su evidencia; lo que pide personas, teléfono o un lugar publicado queda PARCIAL y dice qué falta; un bloque recortado, fuera del alcance
  - Los ocho invariantes de la spec, cada uno con la prueba que lo cubre
  - Recorrido completo en Play de perfil nuevo a primer renacimiento sin atajos
  - La lista de lo que hace el usuario, en docs/lanzamiento.md
- **Verificación:** acceptance-evidence.md completo; `lune run tools/check` completo sobre la versión candidata

### R001-T098 · Publicar y vigilar el lanzamiento

- **Hito:** S7 · **Línea:** C · **Dueño:** usuario · **Estado:** planned · **Depende de:** R001-T097, R001-T096
- **Recorte:** no
- **Aprobación:** required. Se ejecuta solo cuando el usuario lo pide en el chat para esta ejecución.
- **Alcance:** `src/shared/Config/Shop.luau`, `docs/lanzamiento.md`, `docs/entorno.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - El usuario pide publicar en el chat para esta ejecución
  - Pases y productos creados en el universo de producción con los precios aprobados, y sus identificadores en Config.Shop
  - Migraciones ensayadas, plan de reversión escrito y un desarrollador disponible las dos horas siguientes
  - Versión candidata publicada en producción y experiencia abierta al público
  - Revisión a los 15 min, a la hora y a las 24 h: errores de servidor y de cliente, fallos de guardado, embudo de entrada y compras con error
  - Si los fallos de guardado pasan del 1 % de las sesiones, se revierte a la versión anterior
- **Verificación:** Entrada de lanzamiento en docs/lanzamiento.md con la hora de publicación y las tres revisiones

### R001-T099 · Interfaz: Motion se salta lo oculto, Motion y Layers partidos, limpieza de Input.bindButton

- **Hito:** S2 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T022
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/UI/Motion/`, `src/client/UI/Primitives/Layers/`, `src/client/UI/Theme.luau`, `src/client/Controllers/Input.luau`, `tests/client/UI/Motion.spec.luau`, `tests/client/Controllers/Input.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Motion no escribe Rotation ni Thickness en lo que no se ve, y vuelve a moverlo al mostrarse
  - Motion y Layers partidos en submódulos de menos de 250 líneas, con la misma API pública
  - Input.bindButton enlaza cada botón una vez y suelta el binding de un botón destruido; Input.start dos veces lanza
- **Verificación:** `lune run tools/check` completo, sin avisos de tamaño en Motion ni Layers

### R001-T100 · Arnés de pruebas del servidor y red: specs partidas, rechazos contados y acciones sin manejador

- **Hito:** S2 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T022
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `tests/server/ServerHarness.luau`, `tests/server/Services/`, `tests/shared/Infra/`, `src/server/Services/NetRouter.luau`, `src/shared/Infra/OpLog.luau`, `src/shared/Infra/RateLimiter.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - tests/server/ServerHarness.luau arranca los servicios en el orden de Main con dobles, y las pruebas de Trip, Beasts, World y DevTools lo usan
  - Trip.spec, NetRouter.spec y PlayerStateSync.spec partidas, ninguna por encima de 300 líneas, con las mismas pruebas en verde
  - NetRouter cuenta todo rechazo, también los del manejador y in_progress
  - Una operación en curso no se pierde del registro de opId aunque lleguen 64 más
  - RateLimiter rechaza una ventana de 0 s; NetRouter avisa y cuenta, tras arrancar, cada acción declarada sin manejador
- **Verificación:** `lune run tools/check` completo; ninguna spec de servidor por encima de 300 líneas

### R001-T101 · Vigía y Hazards: devolución sin bache, bucles robustos y cancelaciones tras teletransporte

- **Hito:** S3 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T035
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Movement/init.luau`, `src/server/Services/Movement/Watch.luau`, `src/server/Services/Hazards.luau`, `tests/server/Services/Movement/Watch.spec.luau`, `tests/server/Services/Hazards.spec.luau`, `tests/fakes/FakeTrip.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - El vigía dispara Movement.PutBack al devolver a un jugador, y Hazards no cuenta esa devolución como un paso que cruza un bache
  - Una sesión que lanza en el bucle de Movement o de Hazards se cuenta y se salta, y las demás siguen
  - Un teletransporte del servidor justo antes de una captura no cuenta como aviso; la cancelación vista en el sprint 2 queda reproducida y arreglada, o anotada como no reproducida tras cinco intentos, con un aviso detallado para cazarla
- **Verificación:** `lune run tools/check` completo; cinco intentos de reproducir la cancelación en Studio, anotados

### R001-T102 · Guardado endurecido: almacén falso fiel, reintentos con espera y mensajes por causa

- **Hito:** S3 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T034
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Persistence.luau`, `src/server/Services/PlayerSession.luau`, `src/shared/Config/Persistence.luau`, `src/shared/Types/ProfileStore.luau`, `tests/fakes/FakeProfileStore.luau`, `tests/fakes/FakeProfileStore.spec.luau`, `tests/server/Services/Persistence.spec.luau`, `tests/server/Services/PersistenceSessionEnd.spec.luau`, `tests/server/Services/PlayerSession.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - FakeProfileStore tiene su propia spec y se comporta como vendor/ProfileStore.luau en sesiones repetidas, cierre, failNext, robo de sesión y OnLastSave
  - Entre dos intentos de carga que fallan al momento se esperan 5 s; cada intento tiene 90 s; con el almacén cerrándose no se reintenta
  - Al terminar la sesión del perfil sin pedirlo, el jugador sale con el mensaje de su causa: cierre del servidor o perfil abierto en otro servidor
  - La limpieza del perfil se registra antes de markReady
  - Una limpieza de sesión que lanza se cuenta y se avisa, y el jugador sale igual
- **Verificación:** `lune run tools/check` completo

### R001-T103 · Infra: arranque con guardas, envío de estado que no pierde claves y casos límite del cliente

- **Hito:** S3 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T035, R001-T101
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Infra/Failure.luau`, `src/shared/Infra/Lifecycle.luau`, `src/server/Services/NetRouter.luau`, `src/shared/Infra/PlayerStateSync.luau`, `src/client/State/ClientState.luau`, `tests/shared/Infra/Failure.spec.luau`, `tests/shared/Infra/Lifecycle.spec.luau`, `tests/shared/Infra/PlayerStateSyncResend.spec.luau`, `tests/client/State/ClientState.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Lifecycle lanza si un init cede, y un start que cede no detiene a los siguientes y se cuenta
  - Si un mensaje de estado no se puede enviar, cada clave va por separado: las que pasan llegan y la que falla se cuenta con su nombre
  - En el cliente, una clave borrada que nunca tuvo valor no dispara changed, y una tabla vacía llega como tabla vacía
  - Lifecycle y NetRouter comparten Infra/Failure en vez de copiar su xpcall
- **Verificación:** `lune run tools/check` completo

### R001-T104 · Guardado agrupado y tope de Soft Grip

- **Hito:** S4 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T050, R001-T048
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Persistence.luau`, `src/shared/Config/Persistence.luau`, `src/server/Services/Pen/init.luau`, `src/server/Services/Upgrades.luau`, `src/server/Services/Trip/Delivery.luau`, `src/server/Services/Treadmill.luau`, `src/shared/Config/Validate.luau`, `tests/shared/Config/Validate.spec.luau`, `tests/server/Services/PersistenceSaveSoon.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Persistence.saveSoon guarda como mucho una vez cada 6 s por sesión y deja un solo guardado pendiente (D75)
  - Entregar, vender, resolver el corral lleno, comprar una mejora y comprar la bebida usan saveSoon; renacer sigue con saveNow
  - ResolveFullPen ya no guarda dos veces en el mismo instante
  - Validate rechaza un Soft Grip cuyo último nivel detendría la barra
- **Verificación:** `lune run tools/check` completo

### R001-T105 · Barro

- **Hito:** S5 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T063, R001-T106
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/Biomes.luau`, `src/shared/Rules/SpawnRules.luau`, `src/shared/Rules/MovementRules.luau`, `src/server/Services/Hazards.luau`, `src/server/Services/Movement/init.luau`, `src/server/Services/World/Strips.luau`, `tests/shared/Rules/SpawnRules.spec.luau`, `tests/shared/Rules/MovementRules.spec.luau`, `tests/server/Services/Mud.spec.luau`, `src/server/Services/Hazards/`
- **Escenarios:** ninguno
- **Aceptación:**
  - Swamp tiene 16 charcos de barro; Meadow ninguno
  - En el barro el ritmo es 0,6 veces el de fuera, con o sin carga
  - El barro no baja el Sleep
- **Verificación:** `lune run tools/check` completo

### R001-T106 · Bordes de la caminadora, del renacimiento y del guardado agrupado

- **Hito:** S5 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T059
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Treadmill/init.luau`, `src/server/Services/Treadmill/Training.luau`, `src/server/Services/Movement/init.luau`, `src/server/Services/Persistence/init.luau`, `src/server/Services/Persistence/SaveGap.luau`, `tests/server/Services/TreadmillEdges.spec.luau`, `tests/server/Services/RebirthEdges.spec.luau`, `tests/server/Services/PersistenceSaveSoon.spec.luau`, `specs/001-lanzamiento/decisions.md`
- **Escenarios:** ninguno
- **Aceptación:**
  - Un jugador muerto no puede montar en la caminadora
  - Una sesión cuyo ciclo de entrenamiento lanza se baja de la caminadora
  - Al reaparecer, el WalkSpeed es el de andar y no el 0 de la cinta
  - Bajarse de la caminadora con la sesión cerrada no hace nada
  - Un guardado pendiente que lanza no impide los demás, y la sesión cerrada no deja su último guardado
  - Pruebas del viaje sin ctx.Rebirth, de la publicación al renacer y del Calm de un ayudante al renacer
  - Notas de D47 y D68 escritas
- **Verificación:** `lune run tools/check` completo

### R001-T107 · Balance de los biomas y los carros

- **Hito:** S5 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T065, R001-T066, R001-T060
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `tests/balance/BalanceSim.luau`, `tests/balance/ProgressSim.luau`, `tests/balance/Biomes.spec.luau`, `tests/balance/Rebirths.spec.luau`, `src/shared/Config/Upgrades.luau`, `src/shared/Config/Rebirth.luau`, `src/shared/Config/BiomePrices.luau`, `docs/balance.md`, `tests/balance/ProgressPolicy.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - La simulación compra Swamp entre el 1.er y el 2.º renacimiento y Canyon entre el 3.º y el 4.º
  - Las ventanas de los renacimientos 1 y 2 se cumplen desde las parcelas 1, 4 y 8 con 30 s por viaje
  - Cada renacimiento tarda más que el anterior (1 a 10 con Canyon, 1 a 6 sin él)
  - Sin biomas ni carros la simulación da las cifras del sprint 4
  - docs/balance.md con el ritmo de 15, 30 y 60 s por viaje
  - Si canyon sale, mide sin Canyon y las metas de los renacimientos 1 a 6
- **Verificación:** `lune run tools/check` completo

### R001-T108 · Botón Second Chance, flecha e indicaciones del tutorial

- **Hito:** S6 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T082
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/UI/Hud/SecondChanceButton.luau`, `src/client/UI/Hud/TutorialHint.luau`, `src/client/Controllers/TutorialView.luau`, `src/client/UI/ThemeGuide.luau`, `tests/client/UI/Hud/SecondChanceButton.spec.luau`, `tests/client/UI/Hud/TutorialHint.spec.luau`, `tests/client/Controllers/TutorialView.spec.luau`
- **Escenarios:** E18, E01
- **Aceptación:**
  - El botón Second Chance aparece durante la ventana, con la cuenta atrás y su precio, y pide una sola vez
  - Cada meta del tutorial muestra una indicación corta, sin bloquear el juego ni tapar los pulgares
  - Una flecha y una guía señalan el destino de cada paso y siguen sus cambios
  - Un jugador veterano no ve nada del tutorial al entrar
  - El botón Second Chance funciona sin precio, se puede volver a pulsar tras un rechazo y no baja de la mitad de la pantalla con el carro lleno
- **Verificación:** `lune run tools/check` completo; capturas con estados sembrados en teléfono pequeño, tableta y PC, en horizontal. El recorrido en Play es de R001-T084

### R001-T109 · Compras de prueba en Studio sin productos reales

- **Hito:** S6 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T073
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Infra/MarketplaceSim.luau`, `src/server/Services/DevTools/`, `src/shared/Config/DevTools.luau`, `src/server/Main.server.luau`, `tests/shared/Infra/MarketplaceSim.spec.luau`, `tests/server/Services/DevToolsShop.spec.luau`
- **Escenarios:** E10, E17, E18
- **Aceptación:**
  - En Studio y en el universo de pruebas, lo que tiene Id a 0 se compra de mentira por el mismo camino que un recibo real (D93)
  - Lo que tiene Id va siempre al mercado de Roblox, que recibe el mismo manejador de recibos y cuyos avisos de cierre se reenvían
  - En cualquier otro universo el mercado simulado no existe
  - Un atajo elige si la siguiente compra se hace, se cancela, llega tarde, llega dos veces o llega detrás del recibo del escalón siguiente
- **Verificación:** `lune run tools/check` completo; el atajo visto en Play

### R001-T110 · Ajustes: sonido, música y Beast effects

- **Hito:** S7 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T087, R001-T114, R001-T119
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Settings.luau`, `src/shared/Rules/EffectsRules.luau`, `src/shared/Config/Effects.luau`, `src/client/Controllers/SettingsControls.luau`, `src/client/UI/Panels/SettingsPanel.luau`, `src/client/UI/Hud/SettingsButton.luau`, `src/client/UI/Primitives/Switch.luau`, `src/client/UI/ThemeSettings.luau`, `tests/`, `src/shared/Config/Copy/Settings.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Sound, Music y Beast effects (Auto, High, Low) valen al instante y se conservan en la siguiente sesión (D98)
  - Auto baja a Low tras 5 s lentos, no por un tirón ni por la carga, y no vuelve a subir en la sesión
  - Quien silenció la música no la oye al volver a entrar
  - En Low se quitan partículas, halos y animación lejana; el modelo, el sueño y el peso se siguen viendo
  - Un cambio no se pierde al salir enseguida ni lo deshace una respuesta vieja
- **Verificación:** `lune run tools/check` completo; capturas en los tres tamaños; salir y entrar en Play

### R001-T111 · Tamaños en el servidor: nacen, pesan y pagan

- **Hito:** S7 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T087, R001-T114
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/SizeRules.luau`, `src/shared/Rules/SpawnRules.luau`, `src/shared/Rules/EconomyRules.luau`, `src/server/Services/Beasts/`, `src/server/Services/Trip/`, `src/server/Services/Pen/`, `src/server/Services/World/PenShow.luau`, `src/client/Controllers/EconomyControls/`, `src/client/UI/Panels/PanelWindow.luau`, `tests/`, `src/server/CrossCutting/Tutorial.luau`
- **Escenarios:** E02
- **Aceptación:**
  - Una bestia nace pequeña, normal o grande con las probabilidades de Config.Sizes, sin mover ninguna otra tirada (D96)
  - El tamaño va en el atributo Size que lee la spec 002 (su D98) y se guarda con la bestia
  - Vender o hacer sitio nunca toca una bestia de otro tamaño
  - Una Common grande llega dormida con Speed 0
  - La grande pesa y paga más y la pequeña menos, en brazos, en el corral y al vender
  - El tutorial no señala una grande si hay otra dormida de esa rareza
- **Verificación:** `lune run tools/check` completo; una grande y una normal vistas en Studio en el mundo, en brazos y en el corral

### R001-T112 · Bestias despiertas paseando por el corral

- **Hito:** S7 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T087, R001-T114
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/PenWalkRules.luau`, `src/shared/Config/PenWalk.luau`, `src/client/Controllers/PenView/`, `tests/shared/Rules/PenWalkRules.spec.luau`, `tests/client/Controllers/`
- **Escenarios:** ninguno
- **Aceptación:**
  - Las bestias andan y descansan por todo el corral, despiertas y sin salir de la valla (D99)
  - Dos clientes ven lo mismo sin tráfico de red
  - En Low los corrales ajenos se quedan quietos
  - La pila de monedas no pisa la placa ni parpadea
  - Vender una conserva los dibujos de las demás y ninguno salta: el que cambia de hueco anda hasta su sitio nuevo
- **Verificación:** `lune run tools/check` completo; tres capturas separadas 5 s del corral con 30 bestias

### R001-T113 · Bestias cogidas con los brazos

- **Hito:** S7 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T114
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/HoldRules.luau`, `src/shared/Config/BeastLook.luau`, `src/client/Controllers/Carry/`, `tests/shared/Rules/HoldRules.spec.luau`, `tests/client/Controllers/`
- **Escenarios:** ninguno
- **Aceptación:**
  - La bestia va contra el pecho y las dos manos la tocan, con cualquier especie y tamaño y desde cualquier cliente (D100)
  - Dormida respira, inquieta se revuelve
  - Al entregar, morir o pasar al carro los brazos quedan libres y no queda nada en el personaje
  - Sin animaciones subidas; con un avatar sin brazos que mover, va pegada al pecho
- **Verificación:** `lune run tools/check` completo; capturas de frente, de lado y por detrás en Studio

### R001-T114 · Dibujo de las bestias: sin Zzz, con tamaño, con clip y con dos niveles de detalle

- **Hito:** S7 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T066, R001-T067, R001-T069
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/Controllers/BeastView/`, `src/shared/Config/BeastLook.luau`, `src/shared/Config/CreatureView.luau`, `src/shared/Types/ClientContext.luau`, `src/shared/Types/Creature.luau`, `src/client/Controllers/Effects.luau`, `src/client/Controllers/Carry/Follow.luau`, `src/client/Controllers/PenView/init.luau`, `tests/client/Controllers/`, `src/client/Controllers/PenView/CoinPile.luau`, `src/client/Controllers/WildBeastView.luau`, `src/client/UI/World/WeightIndicator.luau`, `tests/client/UI/World/`
- **Escenarios:** ninguno
- **Aceptación:**
  - Ninguna bestia lleva Zzz; las de bloques también respiran con su burbuja (D101)
  - El dibujo se escala a 0,8 y 1,25 por el atributo Size, con los pies en el suelo; un tamaño desconocido es normal
  - buildDrawing recibe un DrawingSpec y playDrawing cambia de clip
  - La baliza de una bestia suelta es un contorno que no la tiñe
  - setDetail(Low) baja a 12 criaturas animadas y 30 studs y quita el halo de las piezas que brillan (002 D29)
  - Las marcas de peso y la pila de monedas se ven igual que antes
- **Verificación:** `lune run tools/check` completo; capturas de una de malla y una de bloques en Studio

### R001-T115 · Robustez de la sesión, el guardado y los atajos

- **Hito:** S7 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T087, R001-T088
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/PlayerSession.luau`, `src/server/Services/Upgrades.luau`, `src/shared/Rules/UpgradeRules.luau`, `src/server/Services/Persistence/SaveGap.luau`, `src/server/Services/DevTools/`, `src/shared/Config/DevTools.luau`, `src/shared/Config/ValidateProgress.luau`, `tests/server/`
- **Escenarios:** ninguno
- **Aceptación:**
  - Una limpieza de sesión que lanza no corta las demás ni deja sin guardar
  - Un guardado que lanza no deja sin guardar a los demás
  - Ninguna tecla de DevTools es también del juego o de la interfaz
  - Cada defecto de la tabla de la ficha tiene su prueba
- **Verificación:** `lune run tools/check` completo

### R001-T116 · Repaso de pantallas: HUD, avisos, tutorial y mundo

- **Hito:** S7 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T092, R001-T110, R001-T120
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/UI/Hud/`, `src/client/UI/World/WeightIndicator.luau`, `src/client/UI/Primitives/Toast.luau`, `src/client/UI/CartTheme.luau`, `src/client/UI/ThemeGuide.luau`, `src/client/Controllers/TutorialView.luau`, `src/shared/Config/Copy/Hud.luau`, `src/shared/Config/Copy/Refusals.luau`, `tests/client/`, `tests/shared/Config/Copy.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Cada pieza del HUD, cada aviso y cada meta del tutorial cumple los doce criterios de D106 en los tres tamaños
  - Ninguna pieza tapa a otra, ni los pulgares, ni la bestia, en ningún estado
  - Todos los textos del HUD salen de Config/Copy y están en inglés de EE. UU.
  - Cada código de la lista de rechazos tiene su frase
- **Verificación:** `lune run tools/check` completo; capturas de cada estado en 667 × 375, 1024 × 768 y 1920 × 1080, miradas una a una

### R001-T117 · Efectos finales y luz

- **Hito:** S7 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T087, R001-T114
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/Controllers/Effects/`, `src/shared/Config/EffectLooks.luau`, `default.project.json`, `tests/client/Controllers/`
- **Escenarios:** ninguno
- **Aceptación:**
  - Captura, entrega, cobro, mejora, renacimiento y rescate tienen su efecto, solo en el cliente y reciclado
  - La cámara vuelve a su sitio al cambiar de personaje y ningún contorno sale sin su bestia
  - La iluminación queda fijada en default.project.json
  - En Low no hay confeti, destellos, partículas ni halos (002 D29)
  - Entrar o vender no celebra nada
- **Verificación:** `lune run tools/check` completo; captura de cada efecto y del mundo antes y después de la luz

### R001-T118 · Herramientas: lo que la puerta aún deja pasar

- **Hito:** S7 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T085
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `tools/`, `tests/server/Services/DevToolsWiring.spec.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Publicar se niega con LoadStringEnabled y, en producción, con un Id a 0 o sin universo anotado
  - La regla de función larga mira también las pruebas y State
  - Las plantillas y jest.config pasan por la puerta
  - Los atajos de desarrollo no llegan a un servidor publicado de otro universo
- **Verificación:** `lune run tools/check` completo; `lune run tools/publish -- staging --dry-run`, nunca sin --dry-run

### R001-T119 · Pruebas de pantalla y menú More del teléfono

- **Hito:** S7 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T087
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `tests/client/Device.luau`, `tests/client/ScreenStates/`, `tests/client/UI/`, `src/client/UI/Panels/MorePanel.luau`, `src/client/UI/Hud/PanelButtons.luau`, `src/client/UI/Hud/HudLayout.luau`, `src/client/UI/App.luau`, `src/client/UI/Theme.luau`, `src/client/UI/CartTheme.luau`, `src/client/UI/Primitives/Glyph.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - Una prueba monta cada pantalla en cuatro tamaños, bajo la barra de Roblox, y falla si un botón se sale de la pantalla o de su ventana, tapa a otro, a la palanca o al salto, mide menos de 44 px reales o un texto no cabe (D106)
  - En el teléfono quedan fuera Pen, Upgrades y Rebirth, y More guarda Biomes, Index y Settings (D103)
  - En tableta y PC no hay More y están todos los botones
  - Lo que hoy falla queda arreglado o con el nombre de la tarea que lo arregla; la puerta, en verde
- **Verificación:** `lune run tools/check` completo; capturas en 667 × 375, 1024 × 768 y 1920 × 1080, con la barra de Roblox, miradas una a una

### R001-T120 · Tamaños en la interfaz

- **Hito:** S7 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T111, R001-T119
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/UI/World/WeightIndicator.luau`, `src/client/UI/Panels/PanelWindow.luau`, `src/client/UI/Panels/PenPanel.luau`, `src/client/UI/Panels/PenColumn.luau`, `src/client/UI/Panels/FullPenPrompt.luau`, `src/shared/Config/Copy/Sizes.luau`, `tests/client/UI/`, `tests/client/ScreenStates/Panels.luau`
- **Escenarios:** ninguno
- **Aceptación:**
  - La marca de peso de una grande dice su peso de verdad
  - Una grande se llama Big y una pequeña Tiny, con su etiqueta de color, en el corral y en el corral lleno (D96)
  - Lo que paga y lo que vale cada una se lee antes de vender
- **Verificación:** `lune run tools/check` completo; capturas en 667 × 375, 1024 × 768 y 1920 × 1080, con la barra de Roblox, miradas una a una

### R001-T121 · Robustez del viaje, el corral y la caminadora

- **Hito:** S7 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T111
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/Beasts/Loose.luau`, `src/server/Services/Trip/`, `src/server/Services/Pen/init.luau`, `src/server/Services/Treadmill/`, `src/shared/Types/Economy.luau`, `tests/server/`
- **Escenarios:** ninguno
- **Aceptación:**
  - Quien pasa corriendo entre dos comprobaciones también avisa a la bestia
  - Un personaje que se va sin morir deja su carga; al reaparecer se camina
  - Un muerto no entrena
  - Cada defecto de la tabla de la ficha tiene su prueba
- **Verificación:** `lune run tools/check` completo

### R001-T122 · Repaso de pantallas: biomas, tienda, colección, ajustes y More

- **Hito:** S7 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T089, R001-T094, R001-T095, R001-T110, R001-T116
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/UI/Panels/BiomesPanel.luau`, `src/client/UI/Panels/BiomeCard.luau`, `src/client/UI/Panels/ShopPanel.luau`, `src/client/UI/Panels/ShopRows.luau`, `src/client/UI/Panels/CollectionPanel.luau`, `src/client/UI/Panels/CollectionCard.luau`, `src/client/UI/Panels/SettingsPanel.luau`, `src/client/UI/Panels/MorePanel.luau`, `src/client/UI/CartTheme.luau`, `src/client/UI/ThemeShop.luau`, `src/client/UI/ThemeCollection.luau`, `src/client/UI/ThemeSettings.luau`, `src/shared/Config/Copy/`, `tests/client/ScreenStates/`, `tests/client/UI/`
- **Escenarios:** ninguno
- **Aceptación:**
  - Los cinco paneles cumplen los doce criterios de D106 en los tres tamaños, cada uno con los estados de su fila
  - El botón de premio y el de cobrar se ven sin desplazar en el teléfono
  - Ningún estado queda saltado en Layouts.spec
  - Todos sus textos salen de Config/Copy y están en inglés de EE. UU.
- **Verificación:** `lune run tools/check` completo; capturas en 667 × 375, 1024 × 768 y 1920 × 1080, con la barra de Roblox, miradas una a una

### R001-T123 · Escalera de Speed hasta x256, en una sola fila

- **Hito:** S7 · **Línea:** C · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T122
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/Shop.luau`, `src/shared/Config/Treadmill.luau`, `src/shared/Config/ValidateProgress.luau`, `src/shared/Config/Copy/`, `src/shared/Types/Shop.luau`, `src/shared/Types/Profile.luau`, `src/shared/Rules/ShopRules.luau`, `src/shared/Rules/TreadmillRules.luau`, `src/shared/Infra/MarketplaceSim.luau`, `src/server/Services/Shop/`, `src/client/UI/Panels/ShopPanel.luau`, `src/client/UI/Panels/ShopRows.luau`, `src/client/UI/Primitives/GlyphFigures.luau`, `src/client/UI/Assets.luau`, `docs/balance.md`, `tests/`
- **Escenarios:** ninguno
- **Aceptación:**
  - Los ocho escalones se compran en orden y multiplican lo que dicen, con los precios de D139
  - La tienda enseña una sola fila de Speed: el siguiente escalón y a cuánto se entrena ya
  - Un escalón que ya se tiene nunca compensa con un paquete más caro que él
  - Un perfil guardado con 0 a 4 escalones carga igual
- **Verificación:** `lune run tools/check` completo; la tienda jugada en Studio con las compras de prueba, de x1 a x256, en los tres tamaños

### R001-T124 · Tabla de líderes de Speed

- **Hito:** S7 · **Línea:** B · **Dueño:** equipo · **Estado:** planned · **Depende de:** R001-T093
- **Recorte:** no
- **Aprobación:** not_required. Commit de la tarea autorizado (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/CrossCutting/Leaderboard.luau`, `src/server/Main.server.luau`, `src/shared/Config/Leaderboard.luau`, `src/shared/Config/Validate.luau`, `src/shared/Rules/LeaderboardRules.luau`, `src/shared/Types/`, `docs/entorno.md`, `tests/`
- **Escenarios:** ninguno
- **Aceptación:**
  - La lista de jugadores enseña el Speed de cada uno en el servidor
  - La mejor marca se guarda con el UserId en la clave, solo sube y sobrevive a renacer
  - Un fallo del almacén no cambia nada para el jugador y se cuenta
  - La lista no tapa el HUD en los tres tamaños
- **Verificación:** `lune run tools/check` completo; jugada en Studio con dos clientes, en los tres tamaños; Global y Friends, para una persona con el juego publicado
