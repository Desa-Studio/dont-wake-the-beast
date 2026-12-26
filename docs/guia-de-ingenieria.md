# Guía de ingeniería de Don't Wake the Beast!

Reglas de código, arquitectura y proceso del proyecto. Vale para personas y para agentes.
Fecha: 2026-12-11. Sale de seis informes de investigación y tres pasadas de verificación.

Esta guía manda sobre los informes de `docs/research/`. Abre un informe cuando necesites el
porqué de una regla, un ejemplo de código o las fuentes; el apartado
[Informes de origen](#informes-de-origen) dice cuál.

Cada elección lleva su estado:

- **Verificado:** comprobado en una fuente primaria el 2026-12-11, o en este repo con una prueba
  del sprint 1, cuya decisión se cita (`Dnn`).
- **Por probar:** elegido, pero falta comprobarlo en este repo. La prueba está en
  [Pruebas del primer sprint](#pruebas-del-primer-sprint).
- **Criterio propio:** decisión del proyecto sin fuente externa; se ajusta al cerrar el sprint 1.

## Principios

1. El servidor decide todo lo que da o quita valor: monedas, criaturas, compras, estado del viaje.
2. Las reglas del juego son funciones puras; el motor de Roblox solo las rodea.
3. El contenido y el balance son datos tipados, validados al arrancar.
4. Cada dato tiene un único servicio dueño y cada concepto, un único módulo.
5. Una dependencia externa entra solo donde reescribirla es más arriesgado que adoptarla.
6. Una tarea está terminada cuando pasa la puerta de calidad y deja evidencia real.

## Herramientas y librerías elegidas

| Necesidad | Elegido | Estado | Reserva |
| --- | --- | --- | --- |
| Versiones de herramientas | Rokit, todo fijado en `rokit.toml` | Verificado | — |
| Sincronización con Studio | Rojo 7.7.1 | Verificado (D36): archivos `.luau` probados el 2026-12-12 ([ensayo D36](../specs/001-lanzamiento/trials/D36-rojo-y-wally.md)) | — |
| Análisis de tipos | luau-lsp 1.70.1, modo estricto, analizador de tipos nuevo, que se activa en `.luau-analyze.json` | Verificado (D37): probado el 2026-12-12 ([ensayo D37](../specs/001-lanzamiento/trials/D37-analizador-de-tipos.md)) | Analizador antiguo, disponible durante 2026; no acepta los campos `read` |
| Linter | Selene 0.33.0 | Verificado | Solo los lints de Luau |
| Formato | StyLua 2.6.0 | Verificado | — |
| Scripts del repo | Lune 0.11.2 | Verificado | — |
| Paquetes | Wally 0.3.2 con `wally.lock` en git | Verificado: sin versión estable nueva desde 2023, registro activo; tipos de paquetes probados el 2026-12-12 (D36) | pesde 0.7.6, que instala del registro de Wally |
| Pruebas | Jest-Lua 3.21.0 (`roblox/jest`) con `jest-roblox` 0.4.12 (binario por Rokit), backend `studio-cli` | Verificado (D38): probado el 2026-12-12 ([ensayo D38](../specs/001-lanzamiento/trials/D38-jest-roblox.md)). `jsdotlua/jest` 3.10.0 queda descartado: devuelve el código de salida invertido | Script `runCLI` propio lanzado en Studio |
| Guardado | ProfileStore, un módulo en `vendor/` fijado al commit del 2025-07-31, con el almacén `PlayerProfiles` y la clave `Player_<UserId>` | Verificado (D41): probado el 2026-12-12 en el lugar publicado ([ensayo D41](../specs/001-lanzamiento/trials/D41-profilestore.md)) | — |
| Publicación | `lune run tools/publish -- <staging\|production>`, por la API de Assets de Open Cloud con una clave de usuario | Verificado (D39): probado el 2026-12-12 ([ensayo D39](../specs/001-lanzamiento/trials/D39-publicacion-open-cloud.md)) | Publicación manual desde Studio |
| Red | Capa propia `Infra/Net`, tipada, con todas las acciones en un archivo | Criterio propio | Blink 0.18.9 o Zap 0.6.29 |
| Estado del jugador hacia el cliente | Réplica propia tras la interfaz `PlayerStateSync` | Criterio propio | Charm 0.11.1 con charm-sync 0.4.1 |
| Estado del mundo hacia el cliente | Instancias, atributos y etiquetas de CollectionService | Verificado como mecanismo nativo | — |
| Interfaz | Piezas base propias, portadas de Stud UI Clean (licencia MIT); sin librería de interfaz | Decisión del usuario (D44); porte hecho en R001-T018 | — |
| Limpieza y señales | Trove 1.8.0 y Signal 2.0.3 | Verificado | — |
| Física del viaje | Modo Server Authority de Roblox, para todo el proyecto (D40) | Probado el 2026-12-12 ([ensayo D40](../specs/001-lanzamiento/trials/D40-server-authority.md)): caja en brazos y carro de prueba en Studio con 4G y 3G simulados, sin saltos y con las trampas del cliente rechazadas; en el teléfono, el desarrollador lo dio por bueno sin cifras. Faltan dos firmas del equipo; por probar con varios jugadores (sprint 3) y con el carro del juego | El cliente mueve el carro y el servidor lo vigila |
| Compras | `ProcessReceipt` con registro del `PurchaseId` en el perfil | Verificado | `BindReceiptHandler`, a evaluar tras el lanzamiento |

Los recursos de terceros (vault, caminadoras, modelos y mapas) y sus condiciones de uso están en
[kit-auditoria/README.md](kit-auditoria/README.md). Ábrelo antes de usar cualquier paquete de
`kit-folk/` o de planificar una tarea de modelos, mapas, caminadoras o interfaz.

Quedan fuera: Knit (archivado el 2024-07-31), TestEZ (archivado el 2024-09-14), ECS, Promise,
Parallel Luau, Moonwave e intercambio de criaturas entre jugadores.

## Estructura del repositorio

```text
src/first/                 lo que tapa la pantalla antes que nada     capa 0
src/shared/Types/          tipos compartidos                          capa 0
src/shared/Config/         contenido y balance, más su validador      capa 1
src/shared/Rules/          reglas puras del juego                     capa 2
src/shared/Infra/          Net, PlayerStateSync, registro, utilidades capa 3
src/server/Main.server.luau   único punto de entrada del servidor
src/server/Services/       servicios de dominio                       capa 4
src/server/CrossCutting/   tutorial y analítica                       capa 5
src/client/Main.client.luau   único punto de entrada del cliente
src/client/Controllers/    entrada, cámara, efectos, carro, audio     capa 4
src/client/State/          estado de solo lectura para la interfaz
src/client/UI/             Theme, Primitives, Hud, Panels             capa 4
tests/                     espejo de src/, más tests/fakes/
tools/                     scripts de Lune: check, arch
vendor/                    ProfileStore
types/                     definiciones de Roblox para el analizador
docs/                      esta guía y research/
specs/                     una carpeta por spec, con su decisions.md
```

`default.project.json` construye el juego. `test.project.json` añade `tests/`. `jest.project.json` es ese
mismo sin los dos `Main`: la suite no arranca el juego, y lo que cambie en uno se cambia en el otro.

## Arquitectura

1. Hay un `Script` en el servidor y un `LocalScript` en el cliente. Todo lo demás es `ModuleScript`. La
   excepción es `src/first/Main.client.luau`, que va en `ReplicatedFirst` y tapa la pantalla antes de que llegue
   el resto: lo de esa carpeta solo importa lo de esa carpeta, y no usa imágenes ni paquetes.
2. Cada servicio y cada controlador exporta `name`, `init(ctx)` y `start()`. `init` guarda
   dependencias y crea estado sin ceder el hilo. `start` conecta eventos y arranca bucles.
3. `Main` lista los módulos en orden explícito, llama a `init` en todos y después a `start`.
4. Un servicio recibe a los demás por `ctx`, tipado como `ServerContext`. Con `require` importa
   solo `Types`, `Config`, `Rules` e `Infra`.
5. Una capa importa solo capas de número menor. `CrossCutting` escucha al dominio; el dominio
   desconoce a `CrossCutting`.
6. `Rules` y `Config` reciben el tiempo y el azar como parámetros y trabajan con números y tablas.
7. Cada servicio publica sus hechos como señales tipadas en pasado: `BeastDelivered`, `CartBroke`.
8. Un manejador de señal que necesita esperar abre su propio hilo con `task.spawn`.
9. El código funciona con señales diferidas, que es el modo que exige Server Authority.
   Las acciones del jugador son `InputAction` de `Config/Input`; un `ProximityPrompt` en rango se
   queda con su tecla antes que ellas, así que ningún aviso usa una tecla de esa tabla.
10. Todo lo que es por jugador cuelga de un objeto `PlayerSession`, dueño de un `Trove`.
11. Cada conexión, hilo, instancia y tween se registra en un `Trove` al crearse.
12. La interfaz lee estado y envía intenciones a un controlador. Las reglas viven en `Rules`.
13. `Instance.new` se usa en `UI/Primitives` y en las fábricas de mundo y de efectos.
14. Un comportamiento distinto se elige con un campo de configuración que apunta a una función
    de un registro. Los tipos de criatura son entradas de datos.

Plantillas de servicio, de módulo de reglas y de máquina de estados: informe 03.

### Interfaz

1. Las pantallas se montan con las piezas de `UI/Primitives`, portadas de Stud UI Clean: botón,
   ventana, texto, barra de progreso, casilla, icono y aviso.
2. Una pieza se crea con una función que devuelve un asa tipada: sus funciones de actualización y
   `destroy()`. Actualizar un dato cambia propiedades de la pieza; no la reconstruye.
3. Una pantalla se suscribe al estado de solo lectura del cliente y llama a las funciones de
   actualización de sus piezas. Envía intenciones a un controlador.
4. Todo lo que gira, late o se balancea se anima desde un único bucle de `UI/Motion`.
5. Cada pieza interactiva tiene estado de reposo, de pulsación y de foco, y se recorre con mando.
6. Texturas e iconos son copias propias subidas bajo el grupo; sus identificadores viven en
   `UI/Assets.luau`.
7. Los nombres de las instancias van en inglés.
8. En el teléfono el juego va solo en horizontal (`StarterGui.ScreenOrientation = LandscapeSensor`,
   D51).

### Patrones del dominio

- **Barra de sueño como función del tiempo.** El servidor guarda valor, instante y ritmo de
  bajada, y los reescribe solo en eventos. Servidor y cliente calculan el valor actual con la
  misma función de `Rules`.
- **Ingreso por marca de tiempo.** `monedas = guardadas + ritmo × (ahora − última liquidación)`.
  Se liquida al cargar, entregar, comprar y salir.
- **Máquinas de estado puras** para criatura y carro. Una transición que la tabla no contiene
  devuelve `nil` y el servicio la rechaza.
- **Un bucle por sistema** sobre la lista de entidades activas. Una criatura dormida está
  anclada y fuera de esa lista.
- **Una criatura existe en un solo sitio:** en el perfil de un jugador o en el estado del
  servidor (viaje o suelta). El cambio de dueño es una función sin esperas intermedias.

## Lenguaje y estilo

1. Todo archivo empieza con `--!strict`. Una excepción lleva `-- Reason:` en la línea siguiente.
2. `any` y `::` aparecen en los bordes (datos externos, instancias por nombre) con `-- Reason:`.
3. Tamaño: aviso a las 300 líneas por archivo y error a las 400; función de 50 líneas, cuatro
   parámetros y tres niveles de anidación como máximo. Criterio propio.
4. Nombres según la Roblox Lua Style Guide: `PascalCase` para módulos y tipos, `camelCase` para
   locales y funciones, `LOUD_SNAKE_CASE` para constantes, `_` delante de lo privado. El nombre
   del archivo es el del objeto que exporta.
5. Orden del archivo: propósito en una línea, servicios, `require`, constantes, tipos, funciones,
   `return`.
6. Un tipo público por concepto, exportado desde su módulo dueño.
7. Los estados son uniones de cadenas literales o uniones etiquetadas.
8. Las clases usan `setmetatable` con el tipo de instancia escrito a mano. La reutilización se
   hace por composición.
9. Constantes y tablas de configuración van congeladas con `table.freeze`.
10. Un fallo esperado se devuelve como resultado; `error` queda para el uso inválido. `pcall`
    envuelve solo llamadas que pueden lanzar (DataStore, Marketplace) y registra el error.
11. Iteración generalizada (`for k, v in t do`), interpolación con comillas invertidas y
    expresiones `if`. Criterio propio frente a la guía oficial, que pide `pairs` e `ipairs`.
12. Tiempos y hilos con la biblioteca `task`.
13. Una instancia se crea, se configura y recibe `Parent` al final.
14. Los comentarios explican el porqué. Cada función exportada lleva una línea de documentación.
15. Sintaxis nueva (`const`, `class`, `if local`) entra cuando StyLua, Selene y luau-lsp la
    aceptan y la decisión queda anotada.

### Contra el código duplicado

1. Antes de crear una función se busca una existente. La nota de la tarea dice «reutilizado X» o
   «nuevo porque Y».
2. Un módulo por concepto, con el nombre del concepto: `SleepRules`, `Wallet`, `BeastRegistry`.
3. Una función compartida se muda a `Infra` cuando aparece su segundo consumidor.
4. Números de balance, textos y precios viven en `Config/<Dominio>.luau`.
5. Los lints de funciones, locales e imports sin uso son errores en la puerta de calidad.

## Red y autoridad

1. `Infra/Net` es el único sitio que crea remotos. Declara cada acción con su esquema de
   argumentos, su límite de frecuencia y si cambia estado.
2. El cliente envía intenciones con identificadores. El servidor calcula cantidades, precios y
   resultados.
3. Cada acción se valida en este orden: forma y rango, límite de frecuencia, repetición por
   `opId`, sesión cargada, propiedad, distancia, tiempo de espera. Después se ejecuta y se
   cuenta el rechazo si lo hubo.
4. Distancia y propiedad se comprueban con la posición y los datos que ve el servidor.
5. Una acción con efecto lleva un `opId` del cliente; el servidor recuerda los últimos 64 por
   jugador y responde igual a un repetido.
6. El servidor avisa al cliente con eventos. Las peticiones con respuesta van de cliente a servidor.
7. `RemoteEvent` para acciones. `UnreliableRemoteEvent` para datos efímeros de menos de 1.000
   bytes, que es el límite documentado.
8. El cliente recibe solo lo que necesita mostrar. La lógica sensible vive en `ServerScriptService`.
9. Un atributo replicado cambia en eventos, como mucho dos veces por segundo.
10. Ante un movimiento imposible el servidor corrige la posición y suma un contador; a los tres
    avisos en diez segundos cancela el viaje y lo registra.

El estado del viaje (sueño, vida del carro, fase) vive en el servidor en los dos caminos de
física. La prueba de Server Authority pasó (D40); si la de varios jugadores muestra saltos, aplican
las reglas R-MOV del informe 04.

## Datos y compras

1. El perfil lleva `version` y migraciones lineales, cada una con su prueba y su fixture.
2. Si la carga falla tras tres intentos, el jugador sale con un mensaje y su perfil queda intacto.
3. `profile.OnSessionEnd` expulsa al jugador cuando otro servidor toma la sesión.
4. `BindToClose` cierra todas las sesiones en paralelo, dentro de los 30 segundos documentados.
5. Las monedas cambian solo en `Wallet.change(perfil, delta, motivo)`, que impide saldos
   negativos y emite el evento de economía.
6. Una entrega de varios pasos muta el perfil en un bloque sin esperas.
7. `ProcessReceipt` concede y anota el `PurchaseId` en el mismo bloque, guarda, y responde
   `PurchaseGranted` cuando el guardado termina. Con el perfil cargando, espera; con el jugador
   ausente o la carga fallida responde `NotProcessedYet` (D86, provisional).
8. La propiedad de un pase se consulta en el servidor con `GetPassOwnershipAsync` y se aplica en
   tiempo de ejecución. Un beneficio permanente exige `Owned`. En este juego ningún beneficio de
   un pase es permanente: vale `Active` (D87, provisional).
9. Un resultado aleatorio que se compra con Robux, o con moneda comprada con Robux, muestra antes
   de la compra todos los resultados con su porcentaje. El servidor consulta
   `ArePaidRandomItemsRestricted` del jugador. Los potenciadores de suerte cuentan.
10. Los datos guardados se comparten por universo. Las pruebas de guardado y las claves de Open
    Cloud apuntan al universo de pruebas.
11. La analítica usa `LogOnboardingFunnelStepEvent`, `LogFunnelStepEvent`, `LogEconomyEvent` y
    `LogCustomEvent`, con pocos nombres de evento y campos para el detalle.

Esqueleto de `ProcessReceipt`, límites de DataStore y esquema de perfil: informe 04.

## Rendimiento

1. Criaturas sin `Humanoid`: parte principal anclada y movimiento con `PivotTo` desde el bucle
   del sistema.
2. Los obstáculos se detectan por zonas o con una consulta espacial por carro y fotograma, con
   `RaycastParams` y `OverlapParams` reutilizados.
3. Todo lo estático va anclado, con `CanCollide`, `CanTouch` y `CanQuery` activos solo donde se usan.
4. El trabajo pesado se reparte en lotes de 2 a 3 ms por fotograma.
5. Los bucles de sistema reutilizan tablas y definen sus funciones fuera del bucle.
6. Cada sistema abre `debug.profilebegin("Nombre")`.
7. El cliente espera las instancias con `WaitForChild` y plazo, porque el mundo llega por streaming.
8. Mallas y texturas se reutilizan por identificador; textura de 512 px como máximo;
   transparencia 0 o 1.
9. Los efectos cosméticos se ejecutan en el cliente. Se reciclan los efectos repetidos y las
   criaturas salvajes que reaparecen.
10. `--!native`, `buffer` y Parallel Luau entran cuando una medición los pide.

Roblox no publica presupuestos fijos para móvil. El equipo elige un Android de gama baja como
dispositivo base y mide en él cada sprint. Metas iniciales y rutina de medición: informe 05.

## Pruebas

1. Cada módulo de `Rules` tiene su archivo de pruebas en `tests/`, con el mismo nombre.
2. La prueba se escribe primero y se ve fallar antes de escribir el código.
3. Una prueba cubre una conducta y se nombra por ella.
4. El azar entra como `Random.new(semilla)` y el tiempo, como parámetro o `FakeClock`.
5. Los servicios reciben sus dependencias, y las pruebas les pasan dobles hechos a mano:
   `FakeClock`, `FakeDataStore`, `FakeMarketplace`, `FakePlayers`.
6. El balance se prueba con una simulación de semilla fija que comprueba ventanas de tiempo
   («el bioma 2 se alcanza entre los minutos 20 y 40»).
7. Remotos reales, física, sensación en móvil e interfaz se prueban jugando, con el protocolo de
   cuatro niveles: solo en Studio, varios clientes en Studio, teléfono real y lugar de pruebas
   publicado.
8. La suite corre en grupos de 50 archivos, uno detrás de otro, también en local. En integración
   continua, porque una tarea de Open Cloud vive cinco minutos como máximo, devuelve 4 MB y solo se
   crean cinco por minuto; en local, porque un solo Studio se queda sin memoria antes de acabarla
   (`not enough memory` con 4.535 pruebas, el 2026-12-25). Los grupos salen de los archivos del disco (`tools/lib/CloudSuite.luau`): una prueba
   nueva entra sola, y la puerta falla si alguna de `tests/` no corre exactamente una vez. Si Roblox corta un grupo por tiempo
   (`DEADLINE_EXCEEDED`), se repite una vez, solo uno por suite, y la salida lo dice (`SECOND TRY`). Si `apis.roblox.com` no contesta (5xx, 429 o conexión cortada) y no hay
   resultado de ninguna prueba, se repite a los 30, 60 y 120 s, tres veces como mucho por suite. Un grupo con una prueba en rojo no se repite
   nunca. Un archivo es lo mínimo que cabe en un grupo: el que pase de 40 s en la nube se parte en dos.

Tabla de qué probar según el tipo de código y protocolo de juego: informe 06.

## Puerta de calidad

`lune run tools/check` es el único comando. Cubre, en orden: formato, linter, análisis de tipos
en estricto, comprobaciones de arquitectura, pruebas y construcción del lugar. Lo ejecutan el
agente antes de dar una tarea por terminada, el hook de git y la integración continua.

La API de Roblox que lee el linter está en `roblox.yml`, en el repositorio, para no depender de la red. Se pone al día con
`selene generate-roblox-std` y un commit, cuando Selene no conozca una clase o un `Enum` que sí existe, o al subir la versión de Selene.
Los tipos de Roblox que lee el analizador están en `types/`, por lo mismo, con la versión de `luau-lsp` en el nombre. Al subir
`luau-lsp` en `rokit.toml` sin traer los suyos, la puerta falla y da la orden que los trae.
Un aviso del analizador también es un fallo (`lintErrors` en `.luaurc`): por ejemplo, una función definida dos veces en la misma tabla.
La única regla apagada es `ForRange`, que protesta por los bucles que empiezan en 0 a propósito.

`tools/arch` comprueba: un `Main` por lado y el de `src/first`, sentido de las capas, ausencia de ciclos, tamaño de
archivo y de función, `--!strict` en la primera línea, texto vetado en `Rules` y `Config`, y un
archivo de pruebas por cada módulo de `Rules`. Además: todo `require` se resuelve a un archivo del
repositorio o a un paquete; un módulo de `Services`, `Controllers` o `CrossCutting` no importa a
otro de su nivel; `src/` no importa `tests/` ni `DevPackages`; todo archivo de `src/` es un
`.luau` dentro de una carpeta con capa; y `default.project.json`, el proyecto que se publica, no
monta `tests/` ni `DevPackages` ni activa `LoadStringEnabled`, que solo lleva el proyecto de
pruebas porque Jest lo necesita. Los atajos de desarrollo (`Services/DevTools`) existen en Studio y
en un solo universo: `tools/arch` falla si `Config/DevTools` nombra otro que el de pruebas de
`docs/entorno.md`, o si ese universo es también el de producción.

## Definición de terminado

Tarea:

1. La prueba se vio en rojo y ahora pasa.
2. `lune run tools/check` pasa completo.
3. Un revisor con contexto limpio aplicó la lista de revisión y no quedan hallazgos bloqueantes.
4. Si toca el motor, hay una nota de la partida de prueba: qué se probó, cómo y qué pasó.
5. La nota de la tarea incluye la salida real de los comandos.

Sprint: todas sus tareas terminadas, suite en verde en la rama principal, protocolo de cuatro
niveles hecho, versión publicada en el universo de pruebas, migraciones ensayadas si cambió el
perfil, medición de rendimiento anotada y defectos clasificados como bloqueantes o aplazados.

## Lista de revisión

1. **Alcance:** el diff hace una tarea, con menos de 400 líneas de cambio real.
2. **Pruebas:** hay una prueba nueva que falla sin el cambio y describe una conducta.
3. **Tipos:** estricto, `any` solo en bordes validados, tipos reutilizados.
4. **Autoridad:** todo valor del cliente pasa por la validación de la acción.
5. **Legibilidad y duplicación:** nombres del dominio, funciones cortas, números en `Config`,
   lógica de reglas en `Rules`.
6. **Limpieza:** todo recurso tiene dueño y se libera al salir el jugador o destruirse la entidad.
7. **Rendimiento:** un bucle por sistema, sin búsquedas repetidas ni instancias creadas en caliente.
8. **Datos y lanzamiento:** un cambio de perfil trae migración y prueba; un cambio de balance
   trae su decisión anotada.

Los revisores leen con `git diff` y `git show`, porque Rojo sirve a Studio el árbol del repo.

## Proceso

- Un sprint entrega una funcionalidad. Su alcance queda fijo al cerrar la planificación; algo
  nuevo entra si sale algo del mismo tamaño.
- Una funcionalidad se corta en este orden: regla pura, servicio con dobles, capa de motor,
  datos, y prueba jugada con evidencia.
- El trabajo que aparece a mitad de tarea se anota como issue y se clasifica al día siguiente.
- Una decisión se registra como `Dnn` en el `decisions.md` de la spec cuando cambia código,
  datos o balance.
- Idiomas: documentación en español; código y comentarios en inglés; texto del jugador en inglés
  de EE. UU.

## Pruebas del primer sprint

Cada una decide una fila de la tabla de elecciones. Su resultado se anota como decisión. Las seis
se corrieron el 2026-12-12 y pasaron: sus decisiones son D36 a D41, y cada informe está en
`specs/001-lanzamiento/trials/`. La de `jest-roblox` pasó con el criterio de 30 s.

| Prueba | Pasa si | Si falla |
| --- | --- | --- |
| Server Authority con el personaje cargando una bestia y con un carro de prueba tirado a pie, en un teléfono real | El personaje y el carro se mueven sin saltos visibles y el servidor conserva la autoridad | El cliente mueve el carro y aplican las reglas R-MOV del informe 04 |
| `jest-roblox` en un proyecto de Luau puro con Rojo | La suite corre en 30 s o menos y diez corridas seguidas dan el mismo resultado (el usuario subió el criterio de 15 s el 2026-12-12: 16 s son el arranque de Studio) | Script `runCLI` propio lanzado en Studio |
| `luau-lsp analyze` con el analizador nuevo | Cero errores en el esqueleto del repo, sin falsos positivos que bloqueen | Analizador antiguo con `--flag:LuauSolverV2=false` |
| Rojo con archivos `.luau` y Wally con tipos de paquetes | El lugar construye y los paquetes resuelven tipos | pesde con el registro de Wally |
| ProfileStore con el universo de pruebas | Carga, guarda y cierra sesión en un servidor publicado | — (bloqueante: se resuelve antes de seguir) |
| Publicar por Open Cloud en un universo del grupo, con una clave de usuario | La versión aparece publicada en el universo de pruebas del grupo | Publicación manual desde Studio hasta resolverlo |

## Correcciones a los informes

Donde un informe y esta guía difieren, vale la guía:

- **Informe 02:** las pruebas corren con `jest-roblox`, porque Jest-Lua solo corre dentro de
  Roblox. Los paquetes se instalan con Wally. Las carpetas siguen la estructura de esta guía.
- **Informe 03:** la interfaz no usa react-lua; se construye con piezas propias portadas de Stud UI
  Clean (D44). El archivo de Knit no trae una
  recomendación fechada de su autor; el hilo de abril de 2025 es de otra persona. El estado del
  jugador usa la réplica propia. El tamaño de módulo es el de esta guía.
- **Informe 04:** la capa de red es propia; el ejemplo de Zap está escrito de memoria. El límite
  de los eventos no fiables es de 1.000 bytes.
- **Informes 03, 04 y 05:** ninguno pudo leer la documentación de Server Authority. Sus
  recomendaciones sobre la propiedad de red del carro son el camino de reserva.
- **Informe 05:** las tecnologías de iluminación se sustituyeron por `LightingStyle`
  (`Soft` o `Realistic`) y `PrioritizeLightingQuality`. El ejemplo oficial de presupuesto es
  de 1.000 llamadas de dibujo y 1.000.000 de triángulos para el dispositivo base que elija el equipo.
- **Informe 06:** las decisiones van en el `decisions.md` de la spec. Los temporizadores falsos
  de Jest-Lua existen. El comando de pruebas de Lute no se pudo confirmar y queda descartado.

## Informes de origen

| Informe | Ábrelo cuando necesites |
| --- | --- |
| [01 Lenguaje y estilo](research/01-lenguaje-y-estilo.md) | Ejemplos de tipado, el patrón de clase o el detalle de una regla de estilo |
| [02 Herramientas y estructura](research/02-herramientas-y-estructura.md) | Archivos de configuración de ejemplo, el flujo de integración continua o el procedimiento de publicación |
| [03 Arquitectura y patrones](research/03-arquitectura-y-patrones.md) | Plantillas de servicio y de reglas, estructura de la interfaz o por qué se descartó una librería |
| [04 Red, seguridad y datos](research/04-red-seguridad-y-datos.md) | Esqueleto de compras, límites de DataStore, reglas de movimiento de reserva o política de objetos aleatorios |
| [05 Rendimiento](research/05-rendimiento.md) | Metas de móvil, rutina de medición, o física del carro y de las criaturas |
| [06 Pruebas y calidad](research/06-pruebas-y-calidad.md) | Qué probar según el tipo de código, protocolo de juego, o seguridad de lanzamiento |
