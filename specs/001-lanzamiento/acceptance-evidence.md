# Evidencia de aceptación · 001-lanzamiento

Una entrada por sprint, según la definición de terminado de sprint de la guía. Cada afirmación
lleva la salida real o dice que falta.

## Sprint 1 · Cimientos y carga en brazos

Cierre redactado el 2026-12-13 sobre la rama `r001-t021-cierre`, punta de la pila de ramas del
sprint. **El sprint no está cerrado**: faltan las piezas de la tabla siguiente que marcan
«pendiente».

### Estado frente a la definición de terminado

| Requisito | Estado |
| --- | --- |
| Todas sus tareas terminadas | Hechas y revisadas T002–T008, T010–T020. Pendientes: T001 (parte del usuario: acceso de Studio a las API, teléfono de referencia, acceso de los otros dos), T009 (kit FOLK: pide Blender y teléfono), T021 (este cierre) |
| Suite en verde en la rama principal | Verde en la punta de la pila (salida abajo) y en la integración continua de cada rama. `main` sigue en `45502c7`: integrar la pila espera la orden del usuario |
| Protocolo de cuatro niveles | Nivel 1 hecho; niveles 2, 3 y 4 pendientes (abajo) |
| Versión publicada en el universo de pruebas | Versión 22 del lugar `139512560352785`, construida de `d7edc7d` |
| Migraciones ensayadas si cambió el perfil | No aplica: el perfil nace en este sprint en su versión 1 (D41) |
| Medición de rendimiento anotada | Pendiente en el teléfono; `docs/rendimiento.md` abierto con su fila |
| Defectos clasificados | Abajo |

### Puerta de calidad

`lune run tools/check` en la punta de `r001-t021-cierre` (`eb2bbc3`), el 2026-12-13; se copian la
cabecera y el resultado de cada paso:

```text
== 1. format ==
$ stylua --check src tests tools
== 2. lint ==
$ selene src tests tools
0 errors
0 warnings
0 parse errors
== 3. types ==
$ rojo sourcemap test.project.json -o sourcemap.json
$ luau-lsp analyze --definitions=@roblox=.cache/globalTypes-1.70.1.d.luau --sourcemap=sourcemap.json --settings=.luau-analyze.json src tests tools
== 4. architecture ==
$ lune run tools/arch
arch: 131 files, 0 errors, 6 warnings
== 5. tests ==
$ lune run tools/tests/arch.test
56 passed, 0 failed
$ jest-roblox --backend studio-cli
▶ tests  40 passed (354 tests)
 Test Files  40 passed (40)
      Tests  354 passed (354)
== 6. build ==
$ rojo build default.project.json -o build/game.rbxl
check: 6 steps passed in 56 s
```

Integración continua en GitHub Actions, última corrida de cada rama de interfaz y cliente:
`49065526494` (r001-t018-interfaz, `ffd0d9f`) y `49069613669` (r001-t020-cliente, `d7edc7d`), ambas
`success`.

### Protocolo de cuatro niveles

1. **Solo en Studio — hecho.** Con el build de `d7edc7d`, en escritorio y en un Galaxy A06 simulado
   en horizontal (705×338):
   - las seis bestias se ven como bloques, con «Zzz» solo cerca de la cámara;
   - junto a una bestia aparece el botón Capture; con E mantenida, la barra se llena de 0 a 0,92 en
     2,1 s y el servidor deja la bestia en `Carried`, con `Carrier` = id del jugador y el modelo en
     `Persistent`;
   - la bestia se dibuja delante del pecho del jugador y lo sigue; con los brazos llenos el botón
     se oculta;
   - al pisar la zona de entrega de su parcela (Plot1), la bestia sale del mundo y el tablero de
     desarrollo dice «1 beast»;
   - en el teléfono simulado el botón (143×52 px) queda por encima del botón de salto (y 190–242
     frente a 248–318).
   Para llegar a cada sitio se movió al personaje desde el servidor: la navegación de Studio no lo
   movía con Server Authority.
2. **Tres clientes en Studio, uno sale llevando una bestia — pendiente.** Las herramientas del
   agente solo abren un cliente. Hay que lanzarlo a mano: Probar → Clientes y servidores → 3
   jugadores.
3. **Teléfono de referencia — pendiente.** El teléfono aún no está elegido (R001-T001). El
   usuario probó en su teléfono el modo Server Authority («Estuvo bien», sin cifras); falta el
   recorrido capturar, llevar y entregar en la versión 22.
4. **Lugar de pruebas publicado, con guardar, salir y volver — hecho en parte.** El ensayo D41
   (versión 7) hizo tres recorridos con guardado en el servidor publicado y leyó la entrada
   `Player_148009906` por Open Cloud: 9 bestias, `SessionLoadCount` 3, sesión liberada al salir.
   Falta repetirlo sobre la versión 22, con la captura real en vez del atajo de desarrollo.

### Capturas

Enviadas al usuario como archivo durante el sprint (en `.superpowers/guia-ci/galeria/`, fuera de
git):

- galería de piezas en el Galaxy A06 simulado: `horizontal-1.png` a `horizontal-3.png` (antes de
  las correcciones) y `corregida-1.png` (después);
- HUD con el botón Capture: `captura-1.png` (botón encima del salto, antes de corregirlo) y
  `captura-3.png` (corregido); bestia en brazos: `captura-2.png`.

No hay captura del corral con una bestia: en este sprint la bestia entregada solo cuenta en el
perfil y en el tablero de desarrollo; dibujarla en el corral es R001-T041.

### Defectos

Clases: **bloqueante** se arregla o se comprueba antes de cerrar el sprint 1 o antes de que lo vea un jugador; **aplazado** entra como tarea en el plan del sprint 2. Cada línea: clase · tarea de origen · defecto → título propuesto. Sale de las líneas `Final: minor (deferred)` y `NO verificado` del registro de ejecución, más los seguimientos conocidos.

#### Bloqueantes

- **bloqueante** · R001-T015, R001-T019, R001-T020 · nunca se jugó con dos o más clientes a la vez: ni las parcelas de dos jugadores, ni que otro vea la bestia en brazos, ni salir llevando una → «Protocolo de varios clientes en Studio» (paso 2 de R001-T021)
- **bloqueante** · R001-T018, R001-T020 · ningún toque real en un teléfono: el clic simulado no abrió la galería y la captura con el botón táctil no se ha jugado en un teléfono → «Recorrido del primer jugable en el teléfono, con toques reales»
- **bloqueante** · R001-T001, R001-T013 · el teléfono Android de referencia de gama baja sigue sin elegir (`docs/entorno.md`); sin él no hay medición de rendimiento ni nivel de teléfono → «Elegir el teléfono de referencia y anotarlo en docs/entorno.md»
- **bloqueante** · R001-T013 · D40 tiene la firma de un desarrollador de tres → «Confirmar D40 con los otros dos desarrolladores»
- **bloqueante** · R001-T021 · las ramas del sprint están apiladas y ninguna está en `main`; la definición de terminado pide la suite en verde en la rama principal, y `core.hooksPath` se activa al integrar → «Integrar la pila del sprint 1 en main y activar el hook» (lo pide el usuario)
- **bloqueante** · R001-T009 · el kit FOLK (Blender, subidas, medidas en el teléfono) no se ha hecho y R001-T021 depende de él → «R001-T009 · kit de recursos FOLK» (pide Blender y el teléfono)

#### Aplazados: mundo, viaje y bestias

- **aplazado** · R001-T019 · el mapa no tiene bordes y la franja de `Meadow` (120 de ancho) es más estrecha que la plaza: salirse por un lado es caer al vacío → «Bordes del mapa y franja de Meadow al ancho de la plaza»
- **aplazado** · R001-T015 · no hay `SpawnLocation`: un jugador sin parcela aparece en el punto por defecto del motor → «SpawnLocation de reserva en la plaza»
- **aplazado** · R001-T019 · morir o caer no suelta la carga en brazos → «La muerte suelta la carga»
- **aplazado** · R001-T019 · no hay temporizadores de `Loose`, `Gone` ni reaparición; los registros de bestias `Penned`/`Gone` no se borran nunca → «Temporizadores de bestia suelta, perdida y reaparición»
- **aplazado** · R001-T019 · `publish` manda copias superficiales de `pen`; `lastCheck` empieza en 0; salir y volver al alcance entre dos comprobaciones de 5 Hz conserva la espera → «Ajustes del ciclo de captura de Trip»
- **aplazado** · R001-T019 · sin probar: entrega con varias bestias (`ArmSlots = 1`) y un `CaptureStart` que pisa la captura en curso de otra bestia → «Pruebas de entrega múltiple y de captura pisada»
- **aplazado** · R001-T019 · un `saveNow` que devuelve `false` al entregar no deja rastro → «Contador de guardado fallido en la entrega»
- **aplazado** · R001-T016 · falta una prueba del orden de comprobaciones de `canCapture`; `holdSeconds` devuelve 2 para estados no capturables → «Pruebas de CaptureRules: orden y estados no capturables»
- **aplazado** · R001-T016 · filas internas de `BeastFsm` sin congelar; `BeastFsm` reexporta `State` y `Event` → «Congelar las tablas de BeastFsm»
- **aplazado** · R001-T015 · sin probar: reaparición (segundo `CharacterAdded`), personaje que ya existe al asignar parcela, orden de emparentado y orientación del cartel; la conexión de fotograma de `World` sigue viva tras construir; la prueba de «do not overlap» repite la fórmula del código → «Pruebas de reaparición y limpieza de World»
- **aplazado** · R001-T014 · un `Humanoid` que llega más de 5 s después de `CharacterAdded` se queda a la velocidad por defecto sin aviso; ese camino no tiene prueba → «Aviso y prueba del Humanoid tardío en Movement»
- **aplazado** · R001-T014 · sin ver en un personaje real: `setWalkFactor(2)` al doble, y el aviso de `DevTools` con su tecla nueva en una partida → «Comprobar en Studio el factor de velocidad y la tecla del aviso»
- **aplazado** · R001-T014 · cualquier `ProximityPrompt` con `E` o `ButtonX` le quita la tecla a `Capture` y nada lo comprueba; posible choque de `LeftShift`/`ButtonL2` con los controles por defecto → «Regla de tools/arch: avisos sin teclas de Config/Input»
- **aplazado** · R001-T014 · la prueba de `Config.Movement` fija los tres valores literales → «Quitar el detector de cambios de Config.Movement»
- **aplazado** · R001-T020 · trabajo por fotograma en `Carry.follow` (`rootOf`, `GetAttribute`); un barrido de hueco al cambiar de portador → «Optimizar Carry.follow»
- **aplazado** · R001-T020 · parpadeo del botón tras capturar; `canCapture` del cliente muta estado; respaldo `os.clock` duplicado; la medida de alcance difiere entre cliente y servidor → «Unificar la medida de alcance y limpiar el botón Capture»
- **aplazado** · R001-T020 · faltan pruebas de `Penned`/`Gone` y del cierre de sesión con `Carrier`; `App.spec` arranca toda la pila del cliente → «Pruebas de BeastView y Carry por estado»

#### Aplazados: interfaz y cliente

- **aplazado** · R001-T018 · `Motion` anima cada fotograma también las instancias ocultas (escribe `Rotation`/`Thickness`); resolver antes del inventario de 30 casillas → «Motion se salta lo que no se ve»
- **aplazado** · R001-T018 · los iconos de `Assets.Icons` no están dibujados: las fichas muestran la inicial → «Dibujar y subir los iconos de la interfaz»
- **aplazado** · R001-T018 · `Motion.luau` (346) y `Layers.luau` (343) pasan del aviso de 300 líneas → «Partir Motion y Layers»
- **aplazado** · R001-T018 · los controles táctiles de Roblox (salto) se dibujan encima de la ventana abierta → «Ocultar o apartar los controles táctiles con una ventana abierta»
- **aplazado** · R001-T018 · la textura `sunburst` quedó en moderación «Reviewing» al subirla; `shine` y `focus` están subidas y sin usar → «Comprobar la moderación de sunburst y retirar texturas sin uso»
- **aplazado** · R001-T014 · `Input.bindButton` no limpia el binding de un botón destruido ni evita duplicados; `Input.start` dos veces duplicaría el contexto → «Limpieza y guarda de Input.bindButton»
- **aplazado** · R001-T012 · una clave puesta y borrada antes del primer mensaje llega como `cleared` y dispara `changed(nil)`; sin ver la serialización de tablas vacías → «Casos límite de PlayerStateSync en el cliente»
- **aplazado** · R001-T012 · un envío fallido deja al cliente atrasado en esa clave hasta que cambie (D48) → «Reenviar las claves no entregadas»

#### Aplazados: red, arranque, sesiones y guardado

- **aplazado** · R001-T011 · los rechazos de manejador e `in_progress` no se cuentan con `Log.count` (guía, Red 3) → «Contar todos los rechazos de NetRouter»
- **aplazado** · R001-T011 · el registro de `opId` es común a todas las acciones: una entrada `in_progress` puede salir tras 64 operaciones → «Registro de opId que conserva las operaciones en curso»
- **aplazado** · R001-T011 · `RateLimiter` no valida una ventana de 0; nada comprueba al arrancar que cada acción declarada tenga manejador → «Validación de acciones al arrancar»
- **aplazado** · R001-T011 · `Net.server()` no es idempotente; la prueba de `Net.client` solo comprueba tipos de función → «Endurecer Net y su prueba de cliente»
- **aplazado** · R001-T011 · `NetRouter.spec.luau` está en 399 líneas (error a 400) y `PlayerStateSync.spec.luau` en 353 → «Partir las specs de NetRouter y PlayerStateSync»
- **aplazado** · R001-T010 · `Lifecycle` no impide que `init` ceda, y un `start` que no retorna bloquea a los siguientes → «Guardas de Lifecycle contra init que cede y start bloqueante»
- **aplazado** · R001-T010 · un cleanup que lanza en el `Trove` de la sesión deja el resto sin limpiar → «Limpieza de sesión tolerante a fallos»
- **aplazado** · R001-T010 · `Context.luau` crece con cada función pública → «Partir Types/Context por dominio antes de 300 líneas»
- **aplazado** · R001-T010 · duplicación: captura de fallo con `xpcall` en `Lifecycle` y `NetRouter`; pertenencia a `StateKeys` en dos módulos; arranque y dobles de transporte copiados en cinco specs; `PROFILE` de prueba en tres → «Quitar duplicación de Infra y de los dobles de prueba»
- **aplazado** · R001-T017 · entre el fin de la sesión del perfil y la salida del jugador la sesión sigue lista y una escritura se pierde sin aviso (se iba a decidir en R001-T019 y no se decidió) → «La sesión deja de estar lista al terminar su perfil»
- **aplazado** · R001-T017 · `DevTools` escribe `profile.beasts` directamente, aparte de la entrega de `Trip` → «DevTools añade bestias por la misma función que la entrega»
- **aplazado** · R001-T017 · `FakeProfileStore` invierte la carrera de dos cargas respecto al real, difiere en `IsClosing`/`failNext`/`stealSession` y no tiene spec propia → «Spec y fidelidad de FakeProfileStore»
- **aplazado** · R001-T017 · los tres intentos de carga son instantáneos si el almacén lanza o el servidor cierra; 60 s por intento deja unos 15 s de margen sobre los 45 s del conflicto de sesión → «Reintentos de carga con espera y más margen»
- **aplazado** · R001-T017 · el mensaje de sesión terminada promete «Your progress is safe» aunque la sesión fuera robada; el mismo oyente expulsa a todos al cerrar el servidor → «Mensajes de fin de sesión según la causa»
- **aplazado** · R001-T017 · la limpieza del perfil se registra después de `markReady` → «Registrar la limpieza del perfil antes de markReady»
- **aplazado** · R001-T017 · el cast de `ProfileStore.New` en `Main` oculta derivas de API; `OnOverwrite`, `OnError` y `OnCriticalToggle` no van a `Log`; `migrate` valida solo el primer nivel; `data: any` sin `Reason` → «Conectar los avisos de ProfileStore a Log y tipar el perfil»
- **aplazado** · R001-T017 · los comentarios de `Main` y `Persistence` sobre `BindToClose` valen solo en producción → «Corregir comentarios de cierre del servidor»
- **aplazado** · R001-T017 · el cableado del `ProximityPrompt` y la puerta `deps.devTools` de `Main` no tienen prueba automática; `DevTools` no limpia su trove ni el tablero → «Pruebas del cableado de DevTools»
- **aplazado** · R001-T017 · D41: sin anotar los conteos de cada recorrido ni el texto que vio el dispositivo expulsado; el almacén cuenta 3 sesiones donde hacían falta 4, y la clave no tiene `universe-datastores.versions:list` para leer revisiones → «Repetir el ensayo de guardado con conteos y permiso de revisiones»

#### Aplazados: puerta, CI y publicación

- **aplazado** · R001-T021 · los estados de las issues de Linear nunca se pusieron al día → «Pasar a Done las issues terminadas del hito 001·S1»
- **aplazado** · R001-T018 · `default.project.json` no fija `Lighting.Technology` y Studio pide migrar la iluminación al abrir el lugar → «Fijar la iluminación en default.project.json»
- **aplazado** · R001-T007 · `tools/publish --project test.project.json` no tiene guarda, y la regla `game-project` solo mira `default.project.json`: se podría publicar el proyecto de pruebas, con `LoadStringEnabled` → «tools/publish rechaza proyectos con LoadStringEnabled» (antes de la primera publicación en production)
- **aplazado** · R001-T006 · el flujo `publish.yml` de GitHub nunca se ha ejecutado; el secreto de `staging` solo lo usa ese flujo → «Primera publicación desde GitHub Actions»
- **aplazado** · R001-T006 · sin ver qué pasa si otro desarrollador tiene el lugar abierto, o una sesión de prueba con jugadores, al publicar → «Probar la publicación con el lugar abierto por otro»
- **aplazado** · R001-T007 · el lugar de CI vive en el universo de pruebas: una prueba de Jest que guarde datos escribiría en los DataStores que el equipo usa a mano → «Aislar los DataStores de la CI»
- **aplazado** · R001-T007 · `rokit install --no-trust-check` confía en todo `rokit.toml`; no se comprobó que los SHA fijados correspondan a sus etiquetas ni si `setup-rokit` pasa `GITHUB_TOKEN` → «Auditar la cadena de suministro de la CI»
- **aplazado** · R001-T005 · la puerta usa las definiciones de tipos de seguridad completa y las descarga sin checksum → «Definiciones de tipos de script de juego con checksum»
- **aplazado** · R001-T005 · `.luaurc` fija `~/.lune/.typedefs/0.11.2`, segundo sitio que tocar al subir Lune → «Una sola versión de Lune en el repo»
- **aplazado** · R001-T008 · `.vscode/settings.json` sin `strictDatamodelTypes`; `.mcp.json` solo sirve en Windows y no se probó arrancando un cliente nuevo; `selene.toml` no fija el std de Roblox; `.superpowers/` excluida solo en este clon → «Kit de trabajo para las otras dos máquinas»
- **aplazado** · R001-T005 · `jest.config.luau` y `docs/plantillas/` quedan fuera de la puerta → «Meter jest.config y las plantillas en la puerta»
- **aplazado** · R001-T004 · `pure-folders`: falsos positivos con un parámetro o clave llamado `game`/`workspace` o una función local `tick`; no detecta un alias de `tick`, `elapsedTime()` ni `wait()` → «Precisión de la regla pure-folders»
- **aplazado** · R001-T004 · `entry-points` no avisa de un `Main` ausente ni de `*.legacy.luau`; un `require` entre servidor y cliente pasa → «Reglas de entry-points y de servidor/cliente»
- **aplazado** · R001-T004 · la regla de 50 líneas se aplica a los `describe` de las specs; `State` figura como capa 4 sin número en la guía → «Ajustar tamaño de función en specs y capa de State»
- **aplazado** · R001-T004 · `Requires.resolve` acepta el nombre de un montaje en cualquier posición de la ruta, y un `require` relativo que cruza montajes resuelve en disco aunque fallaría en el motor → «Resolución de require fiel al motor»

#### Resueltos más tarde en el registro (no pasan)

- R001-T010 · Play con un cliente real: hecho en R001-T014 y siguientes.
- R001-T011 · remotos reales y `Net.client()` en un cliente: hecho en R001-T019 y R001-T020.
- R001-T012 · `State` hasta un cliente real: visto en R001-T019 («cargo=1 pen=0»).
- R001-T015 · mapa corregido en una partida: jugado en R001-T019 y R001-T020.
- R001-T017 · pasos 6 y 7, escenario en servidor real y revisión de 347b18d: hechos (D41).
- R001-T007 · lugar de CI y corridas en rojo y en verde: hechos.
- R001-T007 · el lugar de pruebas reemplazado con la versión 4: superado por las publicaciones 7 a 22.
- R001-T019 · `opId` nuevo en cada reintento de `CaptureFinish`: hecho en R001-T020 (D48).
- R001-T002 · D36 no remitía a D38: corregido en decisions.md (R001-T021).
- R001-T020 · el botón `Capture` tapaba el de salto: corregido en d7edc7d.
