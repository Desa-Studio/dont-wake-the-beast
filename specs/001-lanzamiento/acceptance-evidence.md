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
| Suite en verde en la rama principal | Hecho: el usuario pidió integrar la pila el 2026-12-13; `main` avanzó de `45502c7` a `4cdba8b` sin merge (avance directo) y su corrida de integración continua `49072604085` salió `success` |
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

- R001-T021 · la pila del sprint no estaba en `main`: integrada el 2026-12-13 (CI `49072604085`). Queda activar `core.hooksPath` en cada máquina.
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

## Sprint 2 · El viaje a pie

Cierre redactado el 2026-12-13 sobre `main` en `668afa9`, en una sesión que el usuario dejó en
marcha sin él («te autorizo a seguir todas tus recomendaciones»). **El sprint no está cerrado**:
lo que pide personas o un teléfono sigue pendiente, y también el control del viaje.

### Estado frente a la definición de terminado

| Requisito | Estado |
| --- | --- |
| Todas sus tareas terminadas | Hechas, revisadas con contexto limpio e integradas: T022–T032, T099 y T100. T033 es este cierre |
| Suite en verde en la rama principal | Hecho: `main` en `668afa9`, corrida `49096441537` `success` (606 pasan y 2 se saltan: las dos pruebas del motor de `HumanoidEvents.spec`, que solo corren en Studio) |
| Protocolo de cuatro niveles | Nivel 1 hecho; nivel 4 publicado sin recorrido; niveles 2 y 3 pendientes (abajo) |
| Versión publicada en el universo de pruebas | Versión 23 del lugar `139512560352785`, construida de `668afa9` |
| Migraciones ensayadas si cambió el perfil | No aplica: el perfil no cambia de versión (las cargas de `Calm` no se guardan, D55) |
| Medición de rendimiento anotada | Pendiente en el teléfono; fila de la versión 23 abierta en `docs/rendimiento.md` |
| Control del viaje | Pendiente: los tres juegan cinco viajes cada uno en un teléfono |
| Defectos clasificados | Abajo |
| Issues de Linear | `001·S2`: DESA-260–270, DESA-342 y DESA-343 en Done; DESA-271 (este cierre) en In Progress |

### Puerta de calidad

`lune run tools/check` en `668afa9`, el 2026-12-13; cabecera y resultado de cada paso:

```text
== 1. format ==
== 2. lint ==
0 errors
0 warnings
0 parse errors
== 3. types ==
== 4. architecture ==
arch: 210 files, 0 errors, 0 warnings
== 5. tests ==
56 passed, 0 failed
▶ tests  76 passed (608 tests)
 Test Files  76 passed (76)
      Tests  608 passed (608)
== 6. build ==
check: 6 steps passed in 37 s
```

La integración continua estuvo en rojo de `3b6c869` a `b5cc8a7` (corridas `49091282752` a
`49095230152`): corre Jest en Open Cloud, sin física, y las pruebas del salto (T029) y de la muerte
(T028) esperaban eventos del `Humanoid` que allí no llegan. Se arregló con una costura
(`deps.humanoidEvents`) en `fd8d7fd`; la corrida `49096441537` volvió a verde.

### Protocolo de cuatro niveles

1. **Solo en Studio — hecho**, con builds de cada tarea y de `main`, en escritorio y en un Galaxy
   A06 simulado en horizontal:
   - **E02:** con una Common en brazos, la bestia pasa a `Restless` a los ~39 s de la captura y
     escapa a los ~55,6 s (100 / 1,8): queda `Loose` donde está el jugador, con `LostBy` y
     `Awake`, corre a ~10 studs/s y desaparece a los 10 s.
   - **E03:** movido desde el servidor a ~18 studs/s a través del pasillo de baches, la barra baja
     de 100 % a 47 % en ~8 s (≈15 de desgaste y cuatro o cinco baches de 8).
   - **E04 y Calm:** Q con carga gasta una carga (x2 → x1) y la barra sube hasta el tope.
   - **Velocidad (T030):** `WalkSpeed` 14,72 con la Common; con LeftShift, 20,6 (×1,4).
   - **Vigía (T030):** tres empujones de 60 studs desde el servidor: los dos primeros se deshacen y
     el tercero cancela el viaje.
   - **Población (T028):** Meadow arranca con 11 bestias (5, 3, 2 y 1; las raras más lejos) y la
     capturada se repone a los ~45 s con un id nuevo en otro punto.
   - **Configuración rota (T026):** sin el peso de una especie el servidor no arranca y nombra el
     campo.
   - **Acciones (D61):** `GameActions` lo crea el servidor, una vez; con E o LeftShift mantenidas no
     sale «Unknown action nil» y Capture se suelta tras capturar.
   - **Mayús (D58):** `MouseLockSwitchAction` del PlayerModule usa LeftShift, así que
     `EnableMouseLockOption` queda apagado.

   No se pudo en Studio con las herramientas del agente: con Server Authority, la entrada simulada
   (W, Space) mueve y hace saltar al personaje solo en el cliente, así que **el salto con carga
   como tropiezo** y andar de verdad quedan para el nivel 2 o 3. E13 lo cubren las pruebas de
   `MovementRules` y el indicador se vio en pantalla («Easy»).
2. **Tres clientes en Studio — pendiente.** E05, E06 y E07 (atrapar la bestia de otro, la carrera
   por una suelta, salir con carga) y la ayuda con `Calm` piden varios clientes: Probar → Clientes
   y servidores → 3 jugadores.
3. **Teléfono de referencia — pendiente**: sin teléfono elegido (R001-T001). Falta un viaje de cada
   especie con toques reales, incluido el botón Capture mantenido hasta capturar y vuelto a tocar.
4. **Lugar de pruebas publicado — publicado, sin recorrido.** Versión 23 en staging; falta un viaje,
   salir y volver con una persona.

### Capturas

Enviadas al usuario como archivo (en `.superpowers/guia-ci/galeria/`, fuera de git):
`viaje-1.png` (marca de peso «Easy» y baches), `viaje-2.png` (barra Sleep con la bestia en
brazos), `viaje-calm.png` (Calm gastado y barra recuperada). Falta la bestia suelta con su baliza:
solo la ve quien no la perdió, así que pide dos clientes.

### Defectos

Clases como en el sprint 1. Cada línea: clase · tarea de origen · defecto → título propuesto.

#### Bloqueantes

- **bloqueante** · R001-T029 · el salto con carga como tropiezo no se ha visto con un personaje real bajo Server Authority (la prueba usa un doble) → «Probar el salto con carga en Studio con teclado real o en el teléfono»
- **bloqueante** · R001-T027, R001-T028 · E05, E06, E07 y la ayuda con `Calm` nunca se jugaron con varios clientes → «Protocolo de varios clientes del sprint 2»
- **bloqueante** · R001-T099 (D61) · el botón táctil Capture mantenido hasta capturar y vuelto a tocar no se ha probado; si el engine no ve levantarse el dedo, el toque siguiente no empieza nada → «Recorrido táctil de Capture en el teléfono»
- **bloqueante** · R001-T033 · control del viaje (cinco viajes por persona en un teléfono) sin hacer → «Control del viaje del sprint 2»
- Siguen los bloqueantes del sprint 1: teléfono de referencia, firmas de D40, kit FOLK (R001-T009).

#### Aplazados (para el plan del sprint 3)

- **aplazado** · R001-T030 · visto una vez y no reproducido: el vigía canceló un viaje justo tras capturar, después de un teletransporte desde el servidor nada más arrancar → «Investigar cancelaciones del vigía tras teletransportes del servidor»
- **aplazado** · R001-T030 · una devolución del vigía de 19,6–25 studs puede contar como paso en Hazards y cruzar un bache; sin `pcall` por sesión en el bucle → «Vigía y Hazards: devolución y robustez del bucle»
- **aplazado** · R001-T028 · el aviso por Sprint se muestrea cada 0,2 s; `respawnPoint` que lanza deja el punto vacío; sin respaldo si reaparece sin `Died`; `Calm.start` no rechaza a un muerto → «Bordes de bestias sueltas y muerte»
- **aplazado** · R001-T028 · faltan pruebas: registro `Gone` borrado, punto no rellenado dos veces, Sprint a 13 studs, fotograma tras la captura al expirar → «Pruebas pendientes de Population y Loose»
- **aplazado** · R001-T027 · dos causas que paran la misma barra: cancelar una resta también el tiempo de la otra (D59); `pen` solo se publica al entregar (E08 lo necesitará) → «Barras con varias causas y publicación de pen»
- **aplazado** · R001-T029 · ninguna prueba del corte de la escucha de `humanoidEvents` (reaparición, cierre) → «Pruebas de la costura del Humanoid»
- **aplazado** · R001-T031 · la validación del estado del viaje en el cliente no rechaza NaN; Sprint puede quedar activo si `ActionEnded` no llega; marcas repintadas sin cambios → «Robustez del HUD del viaje»
- **aplazado** · R001-T032 · `Highlight` sin `Adornee` hasta 0,25 s; desplazamiento de cámara que se queda con dos `Humanoid`; `buildDrawing` crea un Zzz sin uso → «Pulido de efectos del viaje»
- **aplazado** · R001-T099 (D61) · `Config/Input` aún tiene `Capture`, `Sprint` y `Calm` sueltos fuera de `Actions`; sin aviso si el contexto no llega → «Limpieza de Config/Input y de la llegada de GameActions»
- **aplazado** · R001-T024 · `lowest` salta un NaN (no alcanzable) → con el anterior
- **aplazado** · motor · con E mantenida sobre una acción que el servidor no conocía salía «Unknown action nil» cada fotograma: arreglado en D61; queda vigilar el registro del servidor en el teléfono

## Sprint 3 · Corral y monedas

Cierre redactado el 2026-12-13 sobre `main` en `0bff1ac`, en la misma sesión sin el usuario
(«te autorizo a seguir todas tus recomendaciones»). **El sprint no está cerrado**: lo que pide
personas, pantalla o un teléfono sigue pendiente.

### Estado frente a la definición de terminado

| Requisito | Estado |
| --- | --- |
| Todas sus tareas terminadas | Hechas, revisadas con contexto limpio e integradas: T035–T043 y T101–T103. T034 (el plan) sigue esperando a que los tres lo lean; T044 es este cierre |
| Suite en verde en la rama principal | Hecho: `main` en `0bff1ac`, corrida `49115029858` `success`; las corridas de cada integración del sprint (`dce63a4` a `0bff1ac`) también |
| Protocolo de cuatro niveles | Nivel 1 hecho en parte (abajo); nivel 4 publicado sin recorrido; niveles 2 y 3 pendientes |
| Versión publicada en el universo de pruebas | Versión 24 del lugar `139512560352785`, construida de `0bff1ac` |
| Migraciones ensayadas si cambió el perfil | **Pendiente**: el perfil pasa a la versión 2 (D64). El ensayo de [D64](trials/D64-migracion-perfil-v2.md) no pudo leer el almacén (abajo) |
| Medición de rendimiento anotada | Pendiente: Studio no pinta con la pantalla bloqueada, así que el MicroProfiler no se pudo usar; fila de la versión 24 abierta en `docs/rendimiento.md` |
| Capturas de las pantallas nuevas | Pendientes, por lo mismo |
| Defectos clasificados | Abajo |
| Issues de Linear | `001·S3`: DESA-273–275, DESA-281–286 y DESA-344–346 en Done; DESA-272 (T034) y DESA-287 (este cierre) en In Progress |

### Puerta de calidad

`lune run tools/check` en `0bff1ac`, el 2026-12-13; cabecera y resultado de cada paso:

```text
== 1. format ==
== 2. lint ==
0 errors
0 warnings
0 parse errors
== 3. types ==
== 4. architecture ==
arch: 278 files, 0 errors, 0 warnings
== 5. tests ==
56 passed, 0 failed
▶ tests  106 passed (823 tests)
 Test Files  106 passed (106)
      Tests  823 passed (823)
== 6. build ==
check: 6 steps passed in 40 s
```

La simulación de balance (T043, `tests/balance/`) corre dentro de esa suite: con los precios de
partida de D65, la primera mejora (`Feeder` 1) llega a los 85,12 s, bajo la meta de 180 s. Los
números y el ritmo de después están en `docs/balance.md`.

### Protocolo de cuatro niveles

Durante todo el cierre la pantalla del equipo estuvo bloqueada: Studio no pintaba el viewport, no
avanzaban los fotogramas del cliente (`RunService.PreRender`, `TweenService`) y la entrada simulada
no llegaba. Las acciones se mandaron por la red (`Action:InvokeServer` desde el cliente) y lo
visible se comprobó leyendo instancias y el estado que recibe el cliente.

1. **Solo en Studio — hecho en parte**, con builds de cada tarea y de `main`:
   - **Entregar (T037):** una Common entregada pone `pen = [meadow_common]` y ritmo 1/s; con las
     11 bestias de Meadow entregadas una a una en `main`, el corral llega a 10 (capacidad de
     partida) con ritmo 42/s.
   - **Cobrar (T037, T041):** pisar la placa (−145, 25) cobra lo acumulado: 22 monedas tras ~22 s
     con una Common; en `Plot1`, `CoinsValue` baja a 0,60 y `CoinsAt` se pone al día. El cliente
     recibe `coins` (468 tras cobrar una Epic en la build de T042).
   - **Vender (T037):** `SellBeast` devuelve `{ok, 60}`; el mismo `opId` devuelve lo mismo sin
     vender dos veces; una tercera venta da `no_such_beast`.
   - **Comprar (T038):** `Feeder` cuesta 100 (223 → 123) y sube el ritmo de la Epic de 20 a 22;
     el mismo `opId` no cobra dos veces; `Cage` responde `needs_cart`. `Pen`, `Calm Kit` y
     `Soft Grip` quedan cubiertos por `Upgrades.spec` y `Holds.spec`, sin compra en Play.
   - **Corral lleno (T037):** con 10 bestias, la undécima (Rare Golden) queda esperando:
     `fullPen = {meadow_rare, Golden}`. `ResolveFullPen` fuera de la zona de entrega responde
     `too_far`. La resolución dentro de la zona no se pudo jugar: el cliente sin fotogramas deja de
     simular a su personaje y devuelve al sitio, en 0,3 s, cada movimiento que hace el servidor.
     Mientras tanto la bestia que esperaba se escapó. El servidor respondió `nothing_waiting`,
     pero la ventana «Your pen is full!» siguió con `Visible = true`, porque se oculta al terminar
     su animación de cierre, y sin fotogramas esa animación no termina. **Hay que mirarlo en Play
     con pantalla** (defecto abajo).
   - **Corral en el mundo (T041):** `Plot1` lleva `OwnerUserId`, `CoinsRate`, `PenBeasts` con la
     especie y la mutación, cartel con el nombre y «20.0/s», y la placa en `Neon`. Lo que dibuja
     el cliente (pila de monedas, rótulo, destello) no se vio: su bucle va por fotogramas.
   - **Mutaciones (T040):** colores leídos en el cliente: Golden 255,200,40 en hocico y banda;
     Crystal 120,230,255; Shadow 90,40,140; sin mutación, solo el hocico.
   - **HUD (T042):** contador con el icono subido y botones Pen y Upgrades. El texto del contador
     sigue en 0 aunque el estado dice 468: la cuenta animada va por fotogramas.
   - **Arranque:** «server started with 14 modules» y «client started with 12 modules», sin avisos
     (ya no quedan acciones sin manejador).
   - **E16 con «Add 10,000 coins»:** no se pudo. El atajo es un `ProximityPrompt` y
     `InputHoldBegin` no lo dispara sin pantalla.
   - **Vigía (T101):** cinco intentos de reproducir la cancelación del sprint 2; ninguno la
     reprodujo.
2. **Dos clientes en Studio — pendiente** (una persona): E09, el corral que se vacía al salir el
   dueño, `ResolveFullPen` desde otra parcela y la prueba de Server Authority con varios jugadores
   que pedía D40.
3. **Teléfono de referencia — pendiente**: sigue sin teléfono elegido (R001-T001).
4. **Lugar de pruebas publicado — publicado, sin recorrido.** Versión 24 en staging (perfil
   versión 2). Falta E08 (3 bestias, salir 10 min, volver, pisar la placa) y el corral conservado
   en otro servidor. Antes de entrar con la cuenta de D41 hay que hacer el paso 1 del ensayo D64
   (abajo).

Paso 4 de la ficha (publicar con el lugar abierto por otro desarrollador) pendiente: pide a otra
persona con el lugar abierto en Studio.

### Ensayo de la migración (D64)

- Paso 2.1 hecho: versión 24 publicada desde `0bff1ac`, sin reiniciar servidores (no había nadie
  jugando de madrugada; si alguien ve «We couldn't load your data», cae en un servidor de la 23).
- Paso 1 bloqueado: la herramienta de Open Cloud del MCP de Studio no tiene concedidos
  `universe-datastores.objects:read` ni `universe-datastores.versions:list` («Scope … has not been
  granted»). Se conceden en Studio, en los ajustes del Assistant, «MCP Permissions».
- **Hasta leer el perfil versión 1, la cuenta de D41 no debe entrar en staging**: al cargar en la
  versión 24 el perfil migra y el paso 1 ya no puede hacerse.

### Capturas

Ninguna: Studio no pinta con la pantalla bloqueada. Faltan, en horizontal en el Galaxy A06
simulado: HUD con contador y botones, panel Pen con «Sure? Sell for N», Upgrades tras comprar
Feeder, «Your pen is full!», aviso «Welcome back!», pila de monedas con 10.000 y las tres
mutaciones. La galería de iconos de la economía (siete, subidos) sí se revisó.

### Defectos

Clases como en los sprints anteriores. Cada línea: clase · tarea de origen · defecto → título
propuesto.

#### Bloqueantes

- **bloqueante** · R001-T039 · el ensayo de la migración del perfil a la versión 2 no se ha hecho y staging ya sirve la versión 2 → «Ensayo D64 en staging» (conceder los permisos de lectura y hacer el paso 1 antes de que la cuenta de D41 entre)
- **bloqueante** · R001-T041, R001-T042 · las pantallas y el corral del cliente no se han visto en Play con pantalla (pila de monedas, paneles, venta confirmada, aviso de regreso, animación del contador) → «Recorrido con pantalla y capturas del sprint 3»
- **bloqueante** · R001-T037, R001-T042 · resolver el corral lleno dentro de la zona no se jugó, y queda por confirmar que «Your pen is full!» se cierra cuando la bestia que esperaba se va → con el anterior
- **bloqueante** · R001-T044 · niveles 2 a 4 del protocolo, el MicroProfiler con los corrales llenos y la publicación con el lugar abierto por otro → «Protocolo de varios clientes y staging del sprint 3»
- Siguen los bloqueantes de los sprints 1 y 2 (teléfono de referencia, firmas de D40, kit FOLK, control del viaje, varios clientes).

#### Aplazados (para el plan del sprint 4)

- **aplazado** · R001-T037 · cada venta guarda al momento y `ResolveFullPen` guarda dos veces: puede gastar presupuesto de DataStore → «Guardado agrupado (saveSoon) en Persistence», con su Dnn
- **aplazado** · R001-T037 · índice > 30 no vendible; `entriesOf` clona para contar; tablero de DevTools sin refresco al vender; `coins` entero al cargar → «Pulido de Pen y Wallet»
- **aplazado** · R001-T038 · `Pen.settle` tras el cobro; `Validate` no comprueba `SoftGrip.Step × MaxLevel < 1`; faltan pruebas de Calm Kit y del ayudante que sale a mitad del Calm → «Bordes de las mejoras»
- **aplazado** · R001-T041 · una pila de ~2 M monedas pisa la placa; z-fighting entre monedas; vender la N recrea las siguientes; liberar la parcela sin protección si `PenShow.write` lanza → «Pulido del corral en el mundo»
- **aplazado** · R001-T042 · doble pulsación manda dos peticiones; `nothing_waiting` sin texto; estados inválidos sin prueba; `CoinsCounter` conectado al fotograma sin contar → «Robustez de los paneles de la economía»
- **aplazado** · R001-T043 · el ritmo tras la primera mejora es rápido (todas las mejoras sin carro a los 948 s; corral lleno a los 1.292 s) → «Revisar precios tras la primera mejora» (D65, pregunta 1 del plan)
- **aplazado** · R001-T043 · sin prueba de C17 (dos tiradas distintas con un solo `Random`) → con el anterior
- **aplazado** · R001-T101 · `PivotTo` directo en `World.assign` salta D57; Hazards cuenta un empujón ≤ 25 studs antes de la devolución → «Vigía: bordes restantes»
- **aplazado** · R001-T035, R001-T036, R001-T039, R001-T040, R001-T102, R001-T103 · pruebas y comentarios que faltan, anotados en el registro del plan (`Final: minor (deferred)`) → repartidos cuando se toquen esos archivos
- **aplazado** · motor · la cancelación del vigía del sprint 2 no se reprodujo en cinco intentos; el aviso detallado de T101 la explicará si vuelve → vigilar el registro del servidor

## Sprint 4 · Caminadora y renacimientos

Cierre redactado el 2026-12-13 sobre `main` en `6ed63cb`, en la misma sesión sin el usuario
(«te autorizo a seguir todas tus recomendaciones»). **El sprint no está cerrado**: lo que pide
personas, pantalla, un teléfono o el ensayo de la migración sigue pendiente.

### Estado frente a la definición de terminado

| Requisito | Estado |
| --- | --- |
| Todas sus tareas terminadas | Hechas, revisadas con contexto limpio e integradas: T046–T056 y T104. T045 (el plan) sigue esperando a que los tres lo lean; T053 está construida, pero su ensayo en staging falta; T057 es este cierre |
| Suite en verde en la rama principal | Hecho: `main` en `6ed63cb`, corrida `49132190540` `success`; las corridas de cada integración del sprint también |
| Protocolo de cuatro niveles | Nivel 1 hecho en parte (abajo); niveles 2 a 4 pendientes |
| Versión publicada en el universo de pruebas | **No publicada**: staging sigue en la versión 24 (perfil versión 2). Publicar una build con el perfil versión 3 antes del paso 1 de D64 dejaría el ensayo sin hacer |
| Migraciones ensayadas si cambió el perfil | **Pendiente**: el perfil pasa a la versión 3 (D74). El protocolo, encadenado con D64, está en [D74](trials/D74-migracion-perfil-v3.md) |
| Medición de rendimiento anotada | Pendiente: Studio no pinta con la pantalla bloqueada; fila del sprint 4 abierta en `docs/rendimiento.md` |
| Capturas de las pantallas nuevas | Pendientes, por lo mismo |
| Defectos clasificados | Abajo |
| Issues de Linear | `001·S4`: DESA-289–295, DESA-297–299 y DESA-347 en Done; DESA-288 (T045), DESA-296 (T053) y DESA-300 (este cierre) en In Progress |

### Puerta de calidad

`lune run tools/check` en `6ed63cb`, el 2026-12-13; cabecera y resultado de cada paso:

```text
== 1. format ==
== 2. lint ==
0 errors
0 warnings
0 parse errors
== 3. types ==
== 4. architecture ==
arch: 321 files, 0 errors, 0 warnings
== 5. tests ==
56 passed, 0 failed
▶ tests  127 passed (984 tests)
 Test Files  127 passed (127)
      Tests  984 passed (984)
== 6. build ==
check: 6 steps passed in 42 s
```

La simulación de balance (T056, `tests/balance/Rebirths.spec.luau`) corre dentro de esa suite con
las reglas reales. Con 30 s de caminadora por viaje: primera mejora a los 124,4 s, primer
renacimiento a los 918,3 s y segundo a los 2.399,9 s (ventanas 720–1.080 s y 2.100–2.700 s; el
modelo del plan daba 918 y 2.433). Detalle en `docs/balance.md`.

### Protocolo de cuatro niveles

La pantalla del equipo siguió bloqueada, como en el cierre del sprint 3: sin fotogramas en el
cliente ni entrada simulada. Las acciones se mandaron por la red (`Action:InvokeServer`) y lo
visible se comprobó leyendo instancias y el estado que recibe el cliente.

1. **Solo en Studio — hecho en parte**, con la build de cada tarea:
   - **Caminadora (T048):** `TreadmillMount` pone `training` en el cliente y el Speed sube unos
     5/s (19,8 tras 4 s); al bajar se borra `training` y el Speed queda fijo (46,36). La bebida sin
     monedas responde `no_coins`.
   - **Velocidad real (T052):** `WalkSpeed` pasa de 16 a 0 al subir y a 16,71 al bajar, con el
     Speed ganado. La primera mejora de la simulación sigue a los 85,12 s con el jugador de Speed 0.
   - **Pantallas (T055):** el HUD tiene `SpeedCounter`, el aviso de la caminadora, el botón de la
     bebida con «2,000», el botón Rebirth y su panel, con los iconos subidos. Su animación no se vio.
   - **Renacimiento (T050):** sin requisitos responde `needs_speed`; entrenando, `training`. El
     renacimiento completo (2.000 de Speed y 20.000 monedas) no se jugó: los atajos de DevTools son
     `ProximityPrompt` y no se disparan sin pantalla. Lo cubren `Rebirth.spec` y `RebirthKeeps.spec`.
   - **Perfil versión 3 (T053):** un perfil nuevo carga y el jugador queda en el juego.
   - **Guardado agrupado (T104):** capturar, entregar una Common y venderla (60 monedas) sin
     errores.
   - **Caminadora en el mundo (T054):** `Plot1.Treadmill` es un `Model` de nivel 0 (5 piezas, 1 de
     neón), `Plot2` tiene la suya y el cartel dice «Rebirths: 0». La carrera en el sitio y la cinta
     van por fotogramas del cliente: no se vieron.
   - **Arranque:** «server started with 16 modules» y «client started with 14 modules», sin avisos
     de acciones sin manejador.
   - **E13 y E14 en Play:** no se jugaron (piden Speed y monedas que solo dan los atajos).
2. **Dos clientes en Studio — pendiente** (una persona): E09 en la caminadora ajena, cada uno ve
   correr al otro, el cartel tras el renacimiento del otro, y lo pendiente de los sprints 2 y 3.
3. **Teléfono de referencia — pendiente**: sigue sin teléfono elegido (R001-T001).
4. **Lugar de pruebas publicado — pendiente**: no se publicó (ver arriba). E14 en otro servidor y
   E08 del sprint 3 esperan al ensayo.

Paso 4 de la ficha (publicar con el lugar abierto por otro desarrollador) pendiente, como en el
sprint 3.

### Ensayo de las migraciones (D64 y D74)

- Ninguno hecho. Los dos se encadenan en [D74](trials/D74-migracion-perfil-v3.md): camino A
  (v2 → 3, si D64 se termina antes) o camino B (v1 → 3 en una carga).
- Sigue bloqueado el paso 1: la herramienta de Open Cloud del MCP de Studio no tiene concedidos
  `universe-datastores.objects:read` ni `universe-datastores.versions:list` (Studio, ajustes del
  Assistant, «MCP Permissions»).
- **Hasta leer el perfil de la cuenta de D41, esa cuenta no entra en staging** y no se publica una
  versión con el perfil 3.

### Vigía (T101)

En las sesiones de Studio de este sprint (T048, T050, T052–T055, T104) el registro del servidor
solo mostró las líneas de arranque: ni la cancelación del vigía del sprint 2 ni el aviso detallado
de T101.

### Capturas

Ninguna: Studio no pinta con la pantalla bloqueada. Faltan, en horizontal: caminadoras de nivel 0, 3
y 6 con el jugador corriendo, HUD con el contador de Speed y el botón de la bebida, panel Rebirth
con su confirmación, y las del sprint 3. La galería de los cuatro iconos de progreso (subidos) sí se
revisó.

### Defectos

Clases como en los sprints anteriores. Cada línea: clase · tarea de origen · defecto → título
propuesto.

#### Bloqueantes

- **bloqueante** · R001-T053 · el ensayo de las migraciones v2 y v3 no se ha hecho; staging sigue en la versión 24 → «Ensayo D64 y D74 en staging» (conceder los permisos de lectura, leer el perfil de la cuenta de D41, publicar y seguir el protocolo)
- **bloqueante** · R001-T048, R001-T054, R001-T055 · la caminadora, la bebida, el panel Rebirth y la carrera en el sitio no se han visto en Play con pantalla; E13 y E14 sin jugar → «Recorrido con pantalla y capturas de los sprints 3 y 4»
- **bloqueante** · R001-T057 · niveles 2 a 4 del protocolo, el MicroProfiler con ocho jugadores entrenando y la publicación con el lugar abierto por otro → «Protocolo de varios clientes y staging de los sprints 3 y 4»
- Siguen los bloqueantes de los sprints 1 a 3 (teléfono de referencia, firmas de D40, kit FOLK, control del viaje, varios clientes, «Your pen is full!» por confirmar).

#### Aplazados (para el plan del sprint 5)

- **aplazado** · R001-T056 · con 15 s de caminadora por viaje el primer renacimiento cae a 0,3 s del límite y desde las parcelas 1 y 8 sale de las ventanas; el segundo lo frena el Speed, no las monedas → «Margen del ritmo de renacimiento» (pregunta 1 del plan del sprint 4)
- **aplazado** · R001-T050 · `Upgrades.restore` solo conoce seis nombres; faltan pruebas de `Trip` sin `ctx.Rebirth`, de la publicación a sesiones listas y del Calm de un ayudante al renacer → «Bordes del renacimiento»
- **aplazado** · R001-T048, R001-T052 · montar con el Humanoid muerto abona hasta reaparecer; un ciclo que lanza deja montado; `WalkSpeed` 0 heredado al reaparecer; `stand()` sin guarda de cierre → «Bordes de la caminadora»
- **aplazado** · R001-T104 · `savePending` sin `pcall` por guardado; `lastSaves` con una entrada de más si otra limpieza lanza; D68 y D47 sin la nota de la caminadora; `Validate` no exige `SaveGapSeconds > 0` → «Pulido del guardado agrupado»
- **aplazado** · R001-T055 · el bloqueo de doble pulsación sin prueba tras un rechazo; `setPulse` copiado en tres pantallas; confirmación que sobrevive a cerrar y abrir → «Robustez de las pantallas de progreso»
- **aplazado** · R001-T054 · la cinta queda quieta ~0,25 s tras reconstruir; piezas colocadas una a una en un modelo ya en el mundo; el corral se reescribe dos veces al renacer → «Pulido de la caminadora en el mundo»
- **aplazado** · R001-T053 · decidir si la guarda de `Treadmill.ready` ante una bebida no finita se conserva → con «Bordes de la caminadora»
- **aplazado** · R001-T046, R001-T047, R001-T049, R001-T051, R001-T053, R001-T056 · pruebas y comentarios que faltan, anotados en el registro del plan (`Final: minor (deferred)`) → repartidos cuando se toquen esos archivos

## Sprint 5 · Carro y biomas

Cierre redactado la noche del 2026-12-22 sobre la rama `n-t070` (cortada de `noche-2026-12-22` en
`6234954`), sin el usuario y sin `main`. **El sprint no está cerrado**: faltan staging, el teléfono y
lo que pide personas.

### Estado frente a la definición de terminado

| Requisito | Estado |
| --- | --- |
| Todas sus tareas terminadas | T058–T069 y T105–T107 construidas, revisadas e integradas en la rama de la noche; T070 es este cierre. Sin integrar en `main` |
| Suite en verde en la rama principal | Verde en `n-t070`; en `main`, pendiente de que el usuario pida la integración |
| Protocolo de cuatro niveles | Nivel 1 hecho; nivel 2 hecho en parte, con dos clientes locales; niveles 3 y 4 pendientes |
| Versión publicada en el universo de pruebas | **No publicada**: staging estaba prohibido esa noche y espera al paso 1 de D64, D74 y D79 |
| Migraciones ensayadas si cambió el perfil | **Pendiente** (abajo) |
| Medición de rendimiento anotada | Solo referencia en este PC, en `docs/rendimiento.md`; la del teléfono, pendiente |
| Capturas de las pantallas nuevas | Hechas (abajo) |
| Defectos clasificados | Abajo |

### Puerta de calidad

`puerta.sh`, los seis pasos de `lune run tools/check`, sobre `6234954` con los seis arreglos de este
cierre:

```text
== format-lint: exit 0 ==
== types: exit 0 ==
== architecture: exit 0 ==
== tool-tests: exit 0 ==
67 passed, 0 failed
== build: exit 0 ==
== tests ==
 Test Files  194 passed (194)
      Tests  1554 passed (1554)
gate: 6 steps passed in 545 s, queue included
```

### Protocolo de cuatro niveles

Se jugó una copia local. Un guion de prueba, fuera del repositorio, pulsa las teclas, los clics y los
toques de un jugador y apunta la cámara; no cambia estado ni teletransporta. Los atajos de DevTools
se usaron para monedas, `Speed`, renacimientos, abrir biomas, llenar el corral y la `Legendary` de
`Canyon`.

1. **Solo en Studio — hecho** (PC, 1438x823):
   - **Jugador nuevo, sin atajos:** captura, vuelta, entrega, cobro, caminadora, primera mejora y
     venta (esta, con el arreglo). La Common llega con 6 a 33 % cruzando los baches en línea recta y
     con 67 a 78 % esquivándolos.
   - **Primer renacimiento** pedido desde su panel, con sus dos pulsaciones: `Speed`, monedas y
     mejoras a 0; las bestias siguen.
   - **`Swamp`** comprada desde el aviso de la barrera; Mudnapper a pie hasta casa con 56 %.
   - **E15 cumplido:** en el segundo renacimiento aparece el carro de dos huecos. Con dos bestias, la
     jaula baja de 100 a 0 a 10 por segundo y se rompe si no se hace nada. Con el carro 4, una bestia
     despierta, `Calm` la deja en 33 %, la jaula se para en 236 de 250 y se llena en casa.
   - **Rotura y arreglo:** pagado en los carros 1 y 4 (7.500 y 450.000) y gratis a los 20 s en los
     carros 2, 3 y 5.
   - **`Legendary`:** la de `Meadow` llegó sola y fue a casa en el carro 2; la de `Canyon`, anunciada
     con su cartel, volvió desde el fondo del mapa con el carro 1 y un `Calm`.
   - Dos embestidas de una bestia salvaje a pie; aparcar el carro; «Your pen is full!».
   - **Carros llenos desde `Canyon`** (sin `Suspension`, dos `Calm`):

     | Carro | Huecos | Qué pasó |
     |---|---|---|
     | 1 | 2 | Entrega las dos, con 5 y 11 % |
     | 2 | 3 | Se rompe en `Meadow` |
     | 3 | 4 | Llega; entrega una; las otras tres, despiertas, se quedan en el carro y la jaula se rompe al salir |
     | 4 | 5 | Se rompe en `Canyon` mientras se llena. Lleno solo cruzó `Meadow`: entrega las cinco |
     | 5 | 6 | Se rompe en `Meadow`, a unos 240 studs de casa |

2. **Dos clientes en Studio — hecho en parte** (`StudioTestService`, servidor local y dos jugadores):
   - En el muro de `Swamp`, uno no pasa y ve entrar al otro en cuanto compra.
   - A por la misma bestia: se la lleva el primero; el otro se queda sin nada y sin mensaje.
   - Cada uno ve el carro, las bestias y los brazos del otro. A quien va sin carga le sale «Help x2».
   - **Ayudar con `Calm` no se pudo probar:** el servidor local da identificadores negativos
     (`Player1` es -1) y `CalmStart` solo acepta desde 1. Con jugadores reales no ocurre.
   - Pendientes: E09 en la caminadora ajena, ocho clientes.
3. **Teléfono de referencia — pendiente**: sin elegir (R001-T001). En el simulador, un viaje entero
   con toques en el teléfono 667x375 y otro en la tableta 1024x768, y sus paneles.
4. **Lugar de pruebas publicado — pendiente**: no se publicó.

| Criterio | Estado |
|---|---|
| E11 | **Pendiente**: ocho jugadores y un Android de gama baja |
| E12 | A medias: comprar y entrar, visto; salir, entrar en otro servidor y conservarla pide staging |
| E15 | Cumplido en Studio |

### Ensayo de la migración (D79)

**Pendiente**: solo está escrito, en [D79](trials/D79-migracion-perfil-v4.md). Su paso 1 no se hizo:
los permisos de lectura siguen sin concederse y la noche del 2026-12-22 staging estaba prohibido.
D64 y D74 tampoco se han hecho. Ninguna build con R001-T059 se publica en staging antes de ese paso 1.

### Capturas

Interfaz del carro, barreras y panel de biomas (R001-T064), en Play sobre una copia local, con el
resto del HUD en pantalla y en tres tamaños del simulador: teléfono 667x375, tableta 1024x768 y PC
1920x1080. El estado del carro y de la carga se fijó con un guion de prueba; aparcar y sacar el carro
se comprobó además con clics reales contra el servidor, en PC.

- Carro fuera con dos bestias, una despierta: barra de la jaula, fila «Awake!» y Calm en rojo.
- Carro roto con «Back in 15s» y, en la parcela, «Repair (7,500)».
- Aviso de la barrera de Swamp a 18 studs y panel de biomas, con y sin monedas para Swamp.
- Teléfono: seis bestias, caminadora, y Capture a la vez que el cartel de la Legendary.

Las quince imágenes están fuera de git, en `.superpowers/sdd/noche/capturas/t064/` del worktree
`noche`. Falta verlo en un teléfono real y con mando.

Compra de `Swamp` (R001-T065), en Play sobre una copia local, en PC y en el teléfono 667x375: panel
sin monedas y con 20.000 de 40.000, rechazo de `Canyon` antes de `Swamp`, compra con su brillo y su
sonido, muro que se deshace, captura en `Swamp` y entrega en la parcela (la vuelta hasta la parcela,
con teletransporte), captura rechazada en `Canyon` cerrado, Legendary que se esfuma y cartel dorado.
Las diecisiete imágenes están fuera de git, en `.superpowers/sdd/noche/capturas/t065/` del worktree
`noche`.

Recorrido de este cierre (R001-T070): 79 imágenes, miradas una a una, en
`.superpowers/sdd/noche/capturas/t070/` del worktree `noche`. Las que acaban en `ANTES` y `DESPUES`
enseñan los arreglos.

### Defectos

Clases como en los sprints anteriores.

#### Arreglados en este cierre

Cada uno con su prueba, vista fallar antes, y su commit `fix(001): … (R001-T070)`:

- **bloqueante** · R001-T042 · en «My Pen» no se veía el espacio del corral ni el botón de vender: no
  se podía vender. En «Rebirth» no se veía qué se pierde y qué se conserva. Venía del sprint 3: las
  pruebas leían los textos, no dónde estaban.
- **bloqueante** · R001-T061 · una bestia dormida sujetaba el carro como un ancla: 50 s parado y cinco
  bestias perdidas, una `Legendary` entre ellas.
- **bloqueante** · R001-T042 · con el corral lleno, un solo toque vendía cualquier bestia, también una
  `Legendary`. Ahora pide confirmar, como el corral.
- **bloqueante** · R001-T061 · el carro se quedaba clavado en un escalón de 0,05 studs al salir entre
  dos parcelas.
- **aplazado** · R001-T055 · en el teléfono, la lista de lo que se conserva al renacer salía cortada.
- **aplazado** · R001-T041 · la moneda de arriba tapaba el número de monedas sin cobrar.

#### Bloqueantes

- **bloqueante** · R001-T064 · «Park cart» está donde se apoya el pulgar izquierdo: en teléfono y
  tableta, quien empieza a andar ahí en su parcela no se mueve (0 studs; al lado, 38) → «Botón del
  carro fuera de la zona del pulgar» (`UI/Hud/CartHud.luau`; R001-T119)
- **bloqueante** · R001-T065, R001-T073 · ensayos D64, D74 y D79 sin hacer → «Ensayo de las
  migraciones en staging» (una persona que conceda los permisos de lectura)
- **bloqueante** · R001-T070 · E11, E12 en otro servidor, teléfono real, ocho clientes y publicación →
  «Niveles 2 a 4 del sprint 5» (personas)
- Siguen los bloqueantes de los sprints 1 a 4 que piden personas, un teléfono o staging.

#### Aplazados

- **aplazado** · R001-T068 · un carro lleno desde `Canyon` casi nunca llega entero: `Calm` duerme una
  bestia y las demás siguen bajando → «Carro lleno desde Canyon» (R001-T089)
- **aplazado** · R001-T062 · al llegar a casa, las bestias despiertas se quedan en el carro (D77) y
  nada dice que hace falta `Calm`; al salir, la jaula se rompe → «Aviso de bestia despierta en casa»
  (R001-T116)
- **aplazado** · R001-T061 · en el carro, una bestia despierta se dibuja dormida: `BeastView` solo
  dibuja despierta la que está `Loose` → R001-T113 o R001-T121
- **aplazado** · R001-T032 · capturar, entregar y perder una bestia no enseñan nada; tampoco perder la
  carrera por una bestia dormida → R001-T116 y R001-T117
- **aplazado** · R001-T032 · «It noticed you! Wait a moment.» no dice que fue por correr → R001-T116
- **aplazado** · R001-T064 · con la carga llena, `E` sobre otra bestia no hace nada ni dice nada →
  R001-T116
- **aplazado** · R001-T066 · la embestida solo se nota en la barra → R001-T117
- **aplazado** · R001-T105 · morir en el barro deja lento hasta 0,2 s tras reaparecer; saltar un charco
  frena igual → R001-T097 (no cabía en R001-T121)
- **aplazado** · R001-T067, R001-T065 · «Someone else caught it!» si la `Legendary` se esfuma en plena
  captura; sin prueba de una `Legendary` suelta al llegar la siguiente; el rechazo nombra el bioma de
  la bestia más cercana → el rechazo, R001-T116; lo demás, R001-T097
- **aplazado** · R001-T066 · una bestia suelta encajonada gira 10 s; con las seis caídas tapadas cruza
  rocas; falta la prueba del `return from` del escape → R001-T097
- **aplazado** · R001-T064 · si el servidor no contesta a una acción del carro, sus tres botones se
  quedan bloqueados → R001-T116
- **aplazado** · R001-T107 · `BalanceSim.nextTrip` ignora `count`: los renacimientos tardíos salen
  optimistas → R001-T089
- **aplazado** · R001-T069 · los árboles de un bioma se destapan hasta 0,5 s al cargarlo; la prueba
  del borde no cubre los dos extremos; triángulos sin medir en teléfono → R001-T090 y R001-T122
- **aplazado** · R001-T069 · sin sonidos del carro → R001-T091. Parcelas grises, entrega y corral sin
  rótulo → R001-T122

## Sprint 6 · Tienda y tutorial

Cierre redactado la noche del 2026-12-22 sobre la rama `n-t084` (cortada de `noche-2026-12-22` en
`e1ed52e`), sin el usuario y sin `main`. **El sprint no está cerrado**: ninguna compra ha sido real, y
faltan staging, el teléfono y lo que pide personas.

### Estado frente a la definición de terminado

| Requisito | Estado |
| --- | --- |
| Todas sus tareas terminadas | T073 a T082, T108 y T109 construidas e integradas en la rama de la noche; T084 es este cierre. Después de esta rama entran un ajuste de la tienda (`Confirming…` y `Loading…`, T082) y la guarda de la X de la oferta (T108): **no se jugaron aquí**. Sin integrar en `main` |
| Suite en verde en la rama principal | Verde en `n-t084`; en `main`, pendiente de que el usuario pida la integración |
| Protocolo de cuatro niveles | Nivel 1 hecho; niveles 2, 3 y 4 pendientes |
| Versión publicada en el universo de pruebas | **No publicada**: staging estaba prohibido esa noche y espera al paso 1 de D64, D74, D79 y D92 |
| Migraciones ensayadas si cambió el perfil | **Pendiente** (abajo) |
| Medición de rendimiento anotada | Solo referencia en este PC, en `docs/rendimiento.md`; la del teléfono, pendiente |
| Capturas de las pantallas nuevas | Hechas (abajo) |
| Defectos clasificados | Abajo |

### Puerta de calidad

`puerta.sh`, los seis pasos de `lune run tools/check`, sobre `12e1caf`, con los arreglos de este cierre:

```text
== format-lint: exit 0 ==
== types: exit 0 ==
== architecture: exit 0 ==
== tool-tests: exit 0 ==
71 passed, 0 failed
== build: exit 0 ==
== tests ==
 Test Files  241 passed (241)
      Tests  1981 passed (1981)
gate: 6 steps passed in 826 s, queue included
```

`it("never lets the first Common wake up")` está en `TutorialTrip.spec` y corre con el `Trip` real
(`ServerHarness`, sin doble): 100 s con la primera Common en brazos y sigue en 15.

### Protocolo de cuatro niveles

Se jugó una copia local con el **mercado simulado** de R001-T109: ninguna compra ha pasado por Roblox.
Un guion de prueba, fuera del repositorio, pulsa las teclas, los clics y los toques de un jugador y
apunta la cámara; no cambia estado ni teletransporta. Los atajos de DevTools se usaron para monedas,
`Speed`, renacimientos previos, llenar el corral, la `Legendary` y el modo de las compras; nunca en los
recorridos del tutorial que se cronometran.

1. **Solo en Studio — hecho:**
   - **Tutorial desde cero (E01)**, siguiendo solo la frase, la flecha y el camino. Segundos desde que
     entra el cliente:

     | | Teléfono 667x375, con toques | PC 1920x1080, con teclado |
     |---|---|---|
     | Captura la primera | 19 | 19 |
     | La entrega | **34** (segunda partida, 32) | **34** |
     | Cobra | 37 | 36 |
     | Termina de entrenar | 81 | 80 |
     | Captura la `Snorehorn` | 117 | 160 (unos 35 perdidos contra el letrero) |
     | La entrega | 153, con dos `Calm` | 191, sin `Calm`: aguanta en 15 |
     | Compra la mejora y acaba | 169 | 209 |

     En la tableta 1024x768 también se completó con toques, sin cronometrar. El embudo entero, `Start` a
     `Upgrade`, sale en el registro local. Con pausas de lectura, un niño tardará más.
   - **Las trece claves de la tienda, con toques.** Doce desde su panel: la escalera, los tres pases, los
     tres paquetes (+2.000, +8.000 y +20.000), `Calm Refill` e `Instant Repair`. La otra, `Second Chance`,
     desde su oferta. Con el `Calm` lleno, `Calm Refill` responde «Your Calm is already full.».
   - **E17 cumplido:** el panel enseña x4 bloqueado, «Get x2 first»; `BuyProduct` de `SpeedX4` responde
     `needs_previous`. En modo `Ahead`, el jugador lee «x4 Speed is waiting! Get the step before it.» y a
     los 5 s tiene x2 y x4. En la caminadora de nivel 2, de 12 por segundo, entrena a 48.
   - **E10 cumplido:** `Instant Repair` en modo `Twice`, lejos de casa: dos recibos con el mismo id, una
     reparación y ninguna moneda de compensación.
   - **E18 cumplido con un solo jugador**, en brazos y en el carro (allí con el recibo repetido): vuelve a 50,
     no baja de 15 y se entrega. Si no se compra, se suelta a los 5 s. Con la X, igual. Si el recibo llega
     tarde, la bestia se va y el siguiente escape se salva solo. Que otro no pueda llevársela pide dos clientes.
   - **Con el sprint 6 encima, siguen los del 5:** una Common perdida; el carro roto, arreglado pagando
     (7.500) y gratis a los 20 s; el corral lleno, con su confirmación; el tercer renacimiento desde su
     panel; la barrera de `Swamp` y el cartel de la `Legendary`. `Swamp` y `Canyon` no se recorrieron.
   - **Etiqueta `[VIP]`** en el chat abierto, en el teléfono simulado.
   - **Registros de servidor y cliente:** ningún error del juego. Dos avisos, `no handler for the declared
     action` de `SetSettings` y `ClaimCollectionReward`: sus tareas son del sprint 7. Studio avisa además de que
     no encuentra la textura `112772574349214`; los botones la enseñan igual. Un fallo de otro recurso
     (`203785492`) no es del juego.
2. **Dos clientes en Studio — pendiente** en este sprint.
3. **Teléfono de referencia — pendiente**: sin elegir (R001-T001). Todo lo de «teléfono» es el simulador.
4. **Lugar de pruebas publicado — pendiente**: no se publicó.

| Criterio | Estado |
|---|---|
| E01 | Cumplido en Studio: 34 s hasta la primera entrega |
| E10 | Cumplido con recibos simulados; falta una compra real |
| E17 | Cumplido con recibos simulados; falta una compra real |
| E18 | Cumplido con recibos simulados y un jugador; faltan una compra real y un segundo jugador |

**No comprobado, y no se da por bueno:** una compra real, con su ventana y su recibo; staging; el ensayo
D92; el panel de analítica (los embudos solo se han visto en el registro local); dos clientes; un teléfono
de verdad; mando; los recursos subidos y su moderación; `Welcome back` (la copia local no guarda perfiles); el
chat abierto en tableta y PC; y el arreglo del carro con los carros 2 a 5, que solo cubre la prueba de choques: lo
jugado, los 14 caminos, fue con el carro 1.

### Capturas

73 imágenes, miradas una a una, fuera de git, en `.superpowers/sdd/noche/capturas/t084/` del worktree
`noche`, con el nombre de la pantalla y el tamaño. Las que acaban en `ANTES` enseñan los dos defectos
arreglados; dos de la tienda son reducciones de 450x253. En los tres tamaños: tutorial, corral, corral lleno,
mejoras, renacimiento y su confirmación, biomas, tienda, oferta con el carro, barrera, cartel de la
`Legendary` y carro. Solo en el teléfono: la oferta en brazos, `Waiting…`, la bestia salvada y el chat. La
tienda se fotografió antes de sus filas `Confirming…` y `Loading…`.

### Defectos

#### Arreglados en este cierre

Cada uno con su prueba, vista fallar antes, y su commit `fix(001): … (R001-T084)`:

- **bloqueante** · R001-T061 · el carro se enganchaba en la caminadora y en el letrero de la propia parcela y
  sujetaba a su dueño: con el carro aparcado se cruza la parcela por 6 caminos de 6; con él fuera, por 2 de
  6. En un viaje costó 30 s, la bestia y el carro. Ahora el carro los atraviesa y el letrero no frena a
  nadie (el camino del tutorial pasa por él): 14 de 14, con teclas y con toques.
- **bloqueante** · R001-T108 · con la oferta de `Second Chance` abierta, `Calm` se ponía rojo y latía, y el
  servidor lo rechaza: quien hacía lo que acaba de enseñarle el tutorial gastaba sus 5 s. Ahora se apaga.

Además, `TopToasts.spec` comparaba una altura sin margen y fallaba por 0,000002: el mismo cambio que ya
tenía la rama de la noche.

#### Bloqueantes

- **bloqueante** · R001-T064 · `Park cart` bajo el pulgar izquierdo, visto otra vez en la tableta: 90 s
  sin poder salir de la parcela → R001-T119, ya anotado
- **bloqueante** · R001-T073 · ensayos D64, D74, D79 y D92 sin hacer → «Ensayo de las migraciones en
  staging» (una persona que conceda los permisos de lectura)
- **bloqueante** · R001-T084 · una compra real de cada clave, dos clientes, teléfono y publicación → «Niveles
  2 a 4 del sprint 6» (personas)
- Siguen los bloqueantes de los sprints 1 a 5 que piden personas, un teléfono o staging.

#### Aplazados

Los que no están ya en la última tabla de `plan-s7.md`:

- **aplazado** · R001-T108 · en el paso de la caminadora, la frase no dice cuánto falta (30 s), y al
  acabar manda a por una `Snorehorn` sin decir que hay que pulsar `Stop`: es donde más fácil se pierde un
  niño de 10 años → «Tutorial en la caminadora» (R001-T116)
- **aplazado** · R001-T108 · en PC, «Hold Capture» no dice que la tecla es `E` → R001-T092
- **aplazado** · R001-T076 · quien compra `Instant Repair` sin tener carro lee «Your cart is fine.» →
  R001-T122
- **aplazado** · R001-T082 · comprar un pase solo cambia su fila a activo, sin aviso; «Instant Repair is
  yours!» suena raro en algo que ya se gastó → R001-T122
- **aplazado** · R001-T042 · en el teléfono, lo que da cada mejora se lee a unos 9 px → R001-T095
- **aplazado** · R001-T027 · la marca de peso («Easy») se dibuja debajo de `Gallery`, de los contadores
  y de la oferta → R001-T116
- **aplazado** · R001-T069 · la textura `112772574349214` avisa de que no se encuentra al arrancar →
  R001-T122

### Ensayo de la migración (D92)

**Pendiente**: solo está escrito, en [D92](trials/D92-migracion-perfil-v5.md). Su paso 1 no se hizo:
los permisos de lectura siguen sin concederse y la noche del 2026-12-22 staging estaba prohibido.
D64, D74 y D79 tampoco se han hecho. Ninguna build con R001-T073 se publica en staging antes de ese
paso 1, y ninguna sin R001-T081: sin ella, un campo de tienda fuera de rango entra sin queja.

## Sprint 7 · Acabado y lanzamiento

Evidencia de E01 a E18 (R001-T097), del 2026-12-23, sobre la rama `n-t097` (cortada de `noche-2026-12-22`), sin el usuario y sin `main`. **El
sprint no está cerrado**: faltan las tareas del usuario (T074, T083, T086, T096, T098), staging, un teléfono y personas. Su lista está en
[docs/lanzamiento.md](../../docs/lanzamiento.md). Todo es con el **mapa de esta rama**: si sale el de `r003-union`, hay que repetir los
recorridos.

### Cómo se jugó

Copias locales en Studio, en este PC. Un guion de prueba, fuera del repositorio, pulsa las teclas, los clics y los toques y apunta la cámara; en
las listas largas mueve la barra de desplazamiento por código. No teletransporta. Cuando una escena pedía un punto de partida (renacimientos,
monedas, un corral lleno), se cargó un perfil preparado, y se dice. **No es una persona:** no lee, no duda y conoce el camino.

- **Dos sesiones (E08, E12):** una copia local no guarda. Se leyó el perfil al acabar la primera partida y se cargó en otra, recortado a tres Common
  y sin renacimientos para poder contar las monedas. Prueba el juego con un
  perfil que vuelve, **no** que Roblox lo guarde.
- **Varios jugadores (E05, E06, E07, E09):** un servidor local y dos o tres clientes (`StudioTestService`) en el mismo PC, sin personas.
- **3G:** 150 y 180 ms de retraso, 70 y 90 de variación y 0,5 % de pérdida por sentido. **Servidor mudo:** recibe y no hace nada, o hace y no
  contesta, o contesta a los 9,5 s.
- **Teléfono:** el simulador de Studio, 667 × 375, con toques.
- Las compras son las de prueba (R001-T109). Ninguna ha pasado por Roblox.
- **Versiones:** E16 se repitió en la ronda de revisión, sobre `8931526` y sus arreglos. E05 a E09, E12, el teléfono y el servidor mudo se jugaron con `30e9b24`; el resto, antes de ese arreglo (mirar las zonas cada 0,1 s), y no se
  repitió. Las capturas de E18 y algunas de E13, E14 y E17 son de la primera mitad de la tarea.

### Escenarios

9 PASA y 9 PARCIAL. PASA: con prueba automática y jugado. PARCIAL: lo que falta pide personas, un teléfono o un lugar publicado.

| | Estado | Prueba automática | Jugado, y lo que falta |
|---|---|---|---|
| E01 | **PARCIAL** | `Tutorial.spec`: «brings the first beast home in under two minutes» | Perfil nuevo, PC: captura a los 15,9 s, **entrega a los 30,1 s**, fin del tutorial a los 132,8 s (`e01-tutorial-terminado`). Falta un niño, en un teléfono |
| E02 | **PASA** | `Meters.spec`: «a new player walking home without bumps arrives with a Common asleep (E02)» | `Speed` 0, esquivando baches: llega con 74 % (`e02-common-en-casa-75`) |
| E03 | **PASA** | `Meters.spec`: «sprinting through four potholes on the way home leaves a Common restless (E03)» | Con `Sprint` por los baches baja de 78 a 9 % y la pierde en su puerta (`e03-despierta-en-la-puerta`) |
| E04 | **PASA** | `Calm.spec`: «Calm on a bar at 20 raises it to 55 after 2 s still, and spends one charge (E04)»; `CalmCancel.spec`: «moving before 2 s cancels Calm and keeps the charge (E04)» | Con la barra en 20, moverse al segundo la corta y siguen dos cargas; quieto, sube de unos 14 a 49 y queda una (`e04-calm-gastado`) |
| E05 | **PARCIAL** | `Loose.spec`: «…another player catches it with a 1.5 s hold at Sleep 50 and delivers it (E05)» | Dos clientes: `Player1` la pierde e intenta cogerla, sin éxito; `Player2` la coge a 50 y la entrega; deja de existir en el mundo. Falta con dos personas |
| E06 | **PARCIAL** | `Loose.spec`: «two players finishing the same loose beast at once: one gets it, the other a refusal, and it exists once (E06)» | Dos clientes a la vez sobre la misma suelta: uno la lleva, el otro lee «Someone else caught it!» y hay una sola. Falta con dos personas |
| E07 | **PARCIAL** | `Escape.spec`: «a player who leaves with cargo leaves it loose and asleep, and the pen stays (E07)»; `PersistenceProfile.spec`: «a player who leaves and joins again keeps coins, upgrades and pen» | Un cliente sale con una Common y los otros dos la ven suelta. Falta volver a entrar en un servidor publicado y ver el corral |
| E08 | **PARCIAL** | `Coins.spec`: «finds the coins of 10 minutes away with 3 Commons and collects them on the plate (E08)» | Perfil con tres Common guardado 641 s antes: «Welcome back! Your pen made 1,923 coins!» (3 por segundo) y las cobra al pisar la placa (`e08-e12-sesion-2-welcome-back`). Falta con guardado de verdad |
| E09 | **PASA** | `tests/security/` entera; `Authority.spec`: «refuses {ataque} and changes nothing» | Dos clientes: en la caminadora del otro no sale `Train`, la tecla no hace nada y el `Speed` sigue en 0 |
| E10 | **PARCIAL** | `Receipts.spec`: «repairs once for a receipt that arrives twice», «grants once when both copies arrive together», «grants once across two sessions» | Jugado en el sprint 6 con el recibo repetido; aquí no se repitió. Falta una compra real |
| E11 | **PARCIAL** | — | En este PC, con ocho corrales llenos fingidos, 104 FPS en `High` y 110 en `Low` ([rendimiento.md](../../docs/rendimiento.md)). **No dice nada de un teléfono**: falta un Android de gama baja con ocho jugadores |
| E12 | **PARCIAL** | `BuyBiome.spec`: «keeps Swamp open after leaving and joining another server (E12)» | Compra `Swamp`, captura y entrega; con ese perfil en otra partida, sigue abierto y se captura dentro (`e12-sesion-1-swamp-comprada`). Falta en dos servidores publicados |
| E13 | **PASA** | `MovementRules.spec`: «turns a heavy beast into a lighter mark with more Speed (E13)»; `WeightIndicator.spec`: «recomputes a mark when the Speed changes (E13)» | La misma `Snorehorn` grande: `Too heavy` con `Speed` 0 y `Risky` con 228, tras 45 s de caminadora (`e13-snorehorn-grande-demasiado-pesada`, `e13-la-misma-tras-entrenar-risky`) |
| E14 | **PASA** | `Rebirth.spec`: «rebirths in one block: the profile ends as RebirthRules.apply says (E14)»; `RebirthRules.spec`: «resets Speed, coins, coins on the pen and every upgrade but Pen (E14)» | De perfil nuevo al primer renacimiento **sin atajos, en 17 min 55 s** (1.075 s): `Speed` 0, monedas 0, y se ven los dos ceros (`e14-primer-renacimiento-sin-atajos`). La captura no enseña las mejoras: que solo queda `Pen` lo prueba la de `RebirthRules.spec` de al lado. Que siguen bestias, colección y biomas lo cubre `RebirthKeeps.spec` |
| E15 | **PASA** | `Carts.spec`: «loses cage health while a beast is awake and drains the others 50 % faster (E15)», «a Calm on the awake beast leaves it asleep at 35 and stops the cage (E15)» | Segundo renacimiento desde su panel (perfil preparado): carro de dos huecos y su aviso. Con dos bestias, una despierta: la jaula baja de 99 a 63 en 3 s; `Calm`, y se para en 24 (`e15-una-despierta-jaula-66`, `e15-tras-calm-jaula-parada-24`) |
| E16 | **PASA** | `Coins.spec`: «collects exactly 10,000 on the plate (E16)»; `PenView.spec`: «draws 20 coins at most and the label 10,000 for 10,000 coins (E16)» | Con la placa, el montón y el saldo a la vista en la misma partida: 20 monedas dibujadas, contadas, rótulo «10,000» y saldo 0; al pisar, saldo 10.000 justos y ninguna moneda (`e16-10000-en-el-corral`, `e16-saldo-10000`). Perfil preparado: sin bestias y con 10.000 sin cobrar |
| E17 | **PASA** | `Receipts.spec`: «keeps an x4 receipt pending without x2»; `Bonus.spec`: «trains four times as fast with x4» | Pulsar x4 sin x2 no hace nada, «Get x2 first»; con los dos, la caminadora pasa de 12,06 a 47,94 por segundo (`e17-x4-pide-x2`, `e17-x4-tras-x2`). Compras de prueba |
| E18 | **PARCIAL** | `Window.spec`: «offers Second Chance and keeps the beast (E18)», «puts the beast back to sleep at 50 (E18)»; `WindowReceipts.spec`: «takes no bump, Calm, delivery or capture» | Sale la oferta al perder una `Snorehorn` y, tras la compra de prueba, vuelve a los brazos (`e18-oferta`, `e18-salvada`, con 48 % un poco después). Falta una compra real |

Ninguno **FALLA**. Los mayores huecos son E11 y todo lo que guarda en Roblox.

### Los ocho invariantes

| | Qué lo cubre |
|---|---|
| 1. El servidor decide | `security/Authority.spec` («has an attack for every action», «refuses {ataque} and changes nothing») y `security/Places.spec` («stays in the arms: a position no walk explains delivers nothing») |
| 2. Una bestia, un sitio | `Loose.spec` (la de E06 y «a capture finishing in the instant the loose beast expires leaves it in one state») y `Delivery.spec` («a delivered beast is Penned and is no longer in the cargo») |
| 3. Monedas en un solo punto | La regla `wallet` de `tools/arch`, con sus pruebas (`WalletCases`) y, en su cabecera, lo que no ve, y `Wallet.spec` («refuses a change that would go below 0 and changes nothing») |
| 4. Nadie estropea lo de otro | `security/Neighbours.spec` («{acción} leaves the trip of a neighbour as it was» y «…the training…»), con las 22 acciones que hacen algo («is tried with every action») |
| 5. Con perfil o fuera | `Persistence.spec` («kicks the player after three failed loads and writes nothing») y `security/Authority.spec` («refuses every action of a player whose profile is not loaded») |
| 6. Una compra, una entrega | `Receipts.spec`, las tres de E10 |
| 7. Sin azar en lo comprable | `security/NoLuck.spec`: el mismo resultado con doce semillas, en cada mejora, bebida, arreglo, bioma, producto y pase |
| 8. Misma semilla, mismo resultado | `SpawnRules.spec` («gives the same points for the same seed»), `LooseRules.spec` y `balance/Rebirths.spec`; `tools/arch` prohíbe reloj y azar propios en `Rules/` |

Los de 3, 4 y 7 se escribieron en esta tarea.

### Otras partidas

- **Ventas seguidas con el corral lleno (30, con gemelas):** se fue siempre la bestia pulsada. En `Pen`: 16 seguidas con red normal, 6 con 3G y 6 con
  la respuesta perdida o tardía; pulsar otra venta mientras se espera la respuesta no vende nada. En `Your pen is full!`: tres del corral con red normal y
  la que llega, una vez, con 3G. **Sin comprobar:** el aviso con la respuesta perdida, que solo tiene prueba. Entre dos gemelas iguales no se distingue
  cuál se va.
- **`Swamp`, `Canyon`, `Legendary` y colección:** perfil preparado con el carro 5. Una bestia de `Swamp`, otra de `Canyon` y la Dawnmane de `Meadow`
  (llamada con el atajo), las tres a casa; la colección de `Meadow` (completada con el atajo) paga sus 5.000 una vez (`canyon-dos-en-el-carro-5`,
  `legendary-dawnmane-capturada`, `index-premio-cobrado`).
- **Servidor mudo:** captura, `Calm` y el carro vuelven a servir a los 8 s, los dos primeros también con el dedo.
- **Consola** de servidor y cliente: sin errores del juego en ninguna partida de un jugador (uno salió de una consulta de prueba mía). Studio avisa de un recurso ajeno, `203785492`. De las
  partidas con varios clientes solo se leyó la del servidor.
- **Marcas de peso:** la captura de `Canyon` enseñaba dos `Easy` bajo la barra de la jaula y pegadas. Repetido con dos bestias juntas en
  `Meadow` y la cámara puesta por un guion, antes y después del arreglo. Al coger una bestia, la marca seguía 176 ms (21 fotogramas) bajo la barra; ahora, uno. Con la
  cámara inclinada se tocaban o se montaban (`marcas-antes-pegadas`, `marcas-antes-camara-inclinada`, `marcas-antes-telefono`); ahora hay hueco
  o solo sale la de la más cercana (`marcas-despues-camara-inclinada`, `marcas-despues-no-cabe`, `marcas-despues-telefono`). Con la cámara casi vertical,
  la marca tapa parte de su bestia.
- **Capturas:** 43, miradas una a una, fuera de git, en `.superpowers/sdd/noche/capturas/t097/` del worktree `noche`. `e02-vuelta-con-rare` y
  `e04-calm` no prueban su escenario y no se citan.

### Puerta de calidad

`puerta.sh`, los seis pasos de `lune run tools/check`, sobre `0355940`, tras la revisión; después solo cambia este apartado:

```text
== format-lint: exit 0 ==
== types: exit 0 ==
== architecture: exit 0 ==
arch: 791 files, 0 errors, 68 warnings
== tool-tests: exit 0 ==
77 passed, 0 failed
== build: exit 0 ==
== tests ==
 Test Files  335 passed (335)
      Tests  2987 passed (2987)
gate: 6 steps passed in 293 s, queue included
```

### Defectos

Arreglados en esta tarea, cada uno con su prueba, vista fallar antes:

- **mayor** · a `Speed` alto se cruzaban corriendo la entrega y la placa entre dos miradas del servidor: ni entregaba ni cobraba (visto jugando: 60.000
  monedas sin cobrar). Ahora mira cada 0,1 s (`ZoneCrossing.spec`)
- **menor** · con la ventana sin foco al arrancar, `Auto` medía eso y podía dejar los efectos en `Low` (`SettingsControlsFocus.spec`). El arreglo no se vio
  en Studio, solo en su prueba
- **menor** · dos marcas de peso se tocaban, y una quedaba hasta 0,25 s bajo la barra de la jaula (`WeightIndicator.spec`, `WeightUnderHud.spec`)
- **menor** · los aplazados del plan sobre respuestas perdidas: la bestia que ya llevas, la venta gemela y el ajuste que se rendía

Aplazados:

- **menor** · `BeastView` pasa de 0,3 ms con ocho corrales llenos en `High` → ya anotado en `docs/rendimiento.md`
- **menor** · un fotograma de 143 ms abriendo paneles, una vez en cinco minutos, sin causa conocida → mirarlo al medir en el teléfono
- **bloqueante para publicar** · los ensayos D64, D74, D79, D92 y D97 y una compra real → `docs/lanzamiento.md`, bloques 2 y 4
