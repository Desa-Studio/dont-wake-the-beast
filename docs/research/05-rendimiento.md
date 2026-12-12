# 05 · Rendimiento y optimización (Luau + motor Roblox, móvil primero)

Fecha de la investigación: 2026-12-11. Las fuentes citadas se abrieron ese día. Lo que no pude abrir va marcado "sin verificar en fuente". Los números de presupuesto son criterio propio salvo que se cite página.

## Resumen

- En un juego de 8-12 jugadores el coste lo dominan el **cliente móvil** (memoria, draw calls, físicas locales, partículas) y el **número de Instances**, no la CPU de Luau. Hay que dar presupuesto a lo visual y a lo físico antes que micro-optimizar código.
- Regla central de scripts: **un bucle de sistema por tipo de cosa**, con datos en tablas planas, no un script ni un `Heartbeat` por criatura, por zona o por jugador.
- La renta (monedas/segundo) se calcula con **marca de tiempo** y se aplica en un tick de 1 Hz en el servidor; la UI interpola en cliente. No hace falta bucle por criatura.
- Carro y criaturas: sin `Humanoid` para criaturas, movimiento cinemático propio (CFrame, servidor autoritativo con cliente interpolando); el carro como **un solo ensamble** arrastrado por una constraint, con colisiones por grupo mínimas.
- `StreamingEnabled` activado desde el día 1, biomas como modelos atómicos, base de cada jugador `PersistentPerPlayer`/persistente; el cliente nunca asume que una Instance existe.
- Paralelo (Actors) y `--!native`: **no** en el MVP. `@native` solo tras perfilar, en funciones numéricas puras.
- Medición: un dispositivo Android de gama baja fijo, MicroProfiler en el móvil, y una rutina de 30 minutos por sprint (sección de presupuestos).

## Reglas desde el primer día

Cada regla es comprobable en revisión. [F] = confirmada en fuente oficial; [J] = criterio propio.

1. **Un bucle por sistema, no por instancia.** [F: la guía oficial recomienda código por eventos y limitar el trabajo por frame, ver Fuentes 1 y 4] Un módulo `CreatureSystem` recorre un array de criaturas en un único `RunService` evento; prohibido `while true do task.wait() end` por criatura o `Heartbeat:Connect` dentro de un constructor de criatura.
   ```lua
   -- one connection, many creatures
   RunService.PostSimulation:Connect(function(dt: number)
       debug.profilebegin("CreatureSystem")
       for i = 1, #active do stepCreature(active[i], dt) end
       debug.profileend()
   end)
   ```
2. **Renta por marca de tiempo, no por tick de criatura.** [J] Cada base guarda `incomePerSecond` y `lastSettledAt`; se liquida al cambiar la producción, al recoger y cada 1 s con un único bucle para todos los jugadores (8-12 iteraciones). Nunca un `task.spawn` ni un timer por criatura.
3. **Eventos antes que sondeo.** [F, fuente 1] Si algo cambia raramente (meter de sueño cruza un umbral, criatura despierta), reaccionar a la señal; no comprobar cada frame.
4. **Elegir el evento correcto de `RunService`.** [F parcial, fuentes 5 y 4; usos recomendados son criterio propio]
   - `PreSimulation`: antes de la física; mover el carro, aplicar fuerzas, mover criaturas cinemáticas.
   - `PostSimulation` / `Heartbeat`: después de la física; leer resultados, lógica de juego, ticks de servidor.
   - `PreRender` (cliente): solo cámara y efectos visuales que dependen del frame. `RenderStepped` directo: la doc lo marca "no recomendado"; usar `BindToRenderStep` con prioridad.
   - Servidor: `Heartbeat`/`PostSimulation` para todo. `Stepped` y `RenderStepped` no los uso.
5. **Trabajo pesado por rebanadas.** [F, fuente 1: 100 ms en un frame = 10 FPS; mejor ~5 ms/frame] Generación de mundo, colocación de criaturas y limpieza se hacen con presupuesto por frame (p. ej. 2-3 ms en servidor, 1-2 ms en móvil), cediendo con `task.wait()` entre lotes.
   ```lua
   local BUDGET = 0.002 -- seconds per frame
   local t0 = os.clock()
   for _, job in jobs do
       job()
       if os.clock() - t0 > BUDGET then task.wait(); t0 = os.clock() end
   end
   ```
6. **Sin allocations en bucles calientes.** [F: Luau recomienda evitar tablas/userdata temporales en bucles, fuente 2] Reutiliza tablas de resultados, `RaycastParams` y `OverlapParams` (se crean una vez en el módulo), y pasa estado a funciones definidas fuera del bucle.
   ```lua
   local rayParams = RaycastParams.new() -- module level, reused
   rayParams.FilterType = Enum.RaycastFilterType.Include
   ```
7. **Tablas con forma fija y `table.create` cuando se conoce el tamaño.** [F, fuente 2] Literales con todos los campos de golpe (activa "table templates"). `table.insert` si el tamaño es desconocido.
8. **No crear closures en el bucle caliente.** [F: las closures con upvalues mutables cuestan más; las inmutables se capturan por valor, fuente 2] Define callbacks una vez; evita `table.sort(arr, function ... end)` por frame (hoist el comparador).
9. **Estado de criatura en arrays/struct-of-tables, no en atributos de Instance.** [J] Los atributos se replican; úsalos solo para lo que el cliente necesita ver y a frecuencia baja (regla 21).
10. **`--!strict` y anotaciones en funciones calientes.** [F: native codegen usa anotaciones para elegir rutas, fuente 3; el resto es criterio] Ayuda a futuro (`@native`) y a la lectura; no cuesta rendimiento.
11. **`CanCollide`, `CanTouch`, `CanQuery` a false en todo lo que no los necesita.** [F, fuente 4] Decoración, efectos y piezas del mundo sin interacción. Y fidelidad de colisión `Box` o `Hull`; la colisión desactivada sigue ocupando memoria (fuente 6).
12. **Todo lo estático, `Anchored = true`.** [F, fuente 4] Terreno generado, rocas, baches, barro. Solo el carro y lo que de verdad necesita simulación va sin anclar.
13. **Mallas y texturas reutilizadas por ID, nunca duplicadas.** [F, fuentes 1, 4, 6] Variar con escala, rotación y color (`SurfaceAppearance.Color`); una malla importada dos veces con IDs distintos ocupa memoria dos veces.
14. **Texturas pequeñas.** [F, fuente 6] Memoria por píxeles: 1024x1024 son 4x una 512x512; la mayoría de imágenes necesita como mucho 512x512 y las menores 256x256. Materiales integrados antes que texturas propias.
15. **Transparencia solo 0 o 1.** [F, fuente 1] La parcial provoca overdraw (importa en niebla de bioma, humo, sombras falsas).
16. **`CastShadow = false` en piezas pequeñas o lejanas; `Light.Shadows = false`; pocas luces.** [F, fuente 4] El motor desactiva sombras por debajo de calidad gráfica 4, así que en móvil de gama baja ya no hay sombras en tiempo real: no las uses para legibilidad de gameplay.
17. **Contar Instances al generar el mundo.** [J] El generador debe tener presupuesto por bioma (tabla de presupuestos) y fallar en test si lo excede; preferir 1 `MeshPart` grande con malla modular frente a 30 `Part`.
18. **`StreamingEnabled` activo y el cliente tolerante.** [F, fuente 7] Nunca `workspace.Foo.Bar` en el cliente: `WaitForChild` en el modelo (para modelos atómicos, en el modelo, no en sus descendientes), con timeout, y `Instance.AncestryChanged`/`ChildRemoved` donde corresponda.
19. **Física de criaturas y carro bajo control del servidor sin `Humanoid`** (ver sección de carro). [F parcial, fuente 4: desactivar estados o usar `AnimationController`; resto criterio]
20. **Reutilizar `RaycastParams`/`OverlapParams` y ajustar `CollisionGroup`** en detección de baches y peligros. [J]
21. **Replicación mínima.** [F, fuente 4: replicar solo lo que cambia, enviar solo lo necesario, efectos visuales en cliente] Atributos solo de baja frecuencia (<= 1-2 Hz, y solo si cambió), remotos sin payload redundante, efectos cosméticos 100 % en cliente.
22. **Toda conexión y toda Instance con dueño y limpieza** (ver Memoria). [F, fuente 4]
   ```lua
   local Maid = {} -- or a Janitor/Trove from the chosen dependencies
   -- rule: every :Connect has a matching :Disconnect path (player leaves, creature destroyed)
   ```
23. **Nada de `getfenv`/`setfenv`/`loadstring`.** [F, fuentes 2 y 3] Desactivan la resolución de imports y la optimización nativa.
24. **Cada sistema abre un `debug.profilebegin("Nombre")`.** [F, fuente 8] Coste cero cuando no se perfila, y deja el MicroProfiler legible.
25. **ReplicatedStorage solo con lo que el cliente necesita.** [F, fuente 1] El cliente carga todo su contenido; lo solo-servidor va a `ServerStorage`.

## Optimizar solo después de medir

| Qué | Cuándo | Cómo |
| --- | --- | --- |
| `--!native` / `@native` | Solo si el Script Profiler muestra una función numérica (pathing propio, ruido de generación) caliente | Marcar esa función; comprobar `<native>` en el profiler y comparar con/sin. Coste: memoria, arranque y tope total de código nativo (fuente 3) |
| `buffer` | Solo para datos masivos (mapa de celdas serializado, estado de muchas criaturas enviado en lote) | Medir `LuaHeap` antes |
| Tipo `vector` nativo | Código de movimiento propio con muchas operaciones por frame; mide si `Vector3` aparece en el perfil | Fuente 2: tipo nativo de 3 floats con soporte en la VM |
| `-O2`/inlining manual | Nunca a mano; el compilador de Roblox ya aplica el nivel por defecto | Fuente 2 |
| Pool de objetos | Solo para efectos y criaturas salvajes que se crean y destruyen con frecuencia y que el perfil muestra como pico | Ver pool más abajo |
| Parallel Luau | No en MVP; solo si una carga independiente supera ~3-4 ms/frame sostenidos en servidor | Ver pool y respuesta |
| `StreamingTargetRadius` menor / `StreamOutBehavior = Opportunistic` | Cuando la memoria móvil supere presupuesto | Fuentes 7, 6 |
| Time-slicing adicional | Cuando una operación supere el presupuesto de frame | Regla 5 |
| Cambiar de `Future` a `ShadowMap`/`Voxel` | Si el rendimiento de GPU en gama baja lo pide | Lighting; ver Dudas |
| Unreliable remotes para cosmético | Cuando el perfil de red muestre volumen de remotos alto | Ver Dudas (sin verificar en fuente) |

**Parallel Luau y Actors: decisión.** *No* para este proyecto en el lanzamiento. Razones: la doc exige que el código paralelo viva bajo `Actor`, que los scripts del mismo actor se serialicen, que no haya `require` ni escrituras al DataModel en fase paralela, y que la mayoría de API sea "Unsafe" salvo que se indique lo contrario (fuente 9). Con 8-12 jugadores y pocas docenas de criaturas por base, la carga es pequeña y el coste de sincronizar (`task.synchronize`) borra la ganancia. Revisitar solo si aparece un cuello medido (generación procedural masiva, raycasts por lotes de cientos de criaturas), y entonces con `BindToMessageParallel` y `SharedTable`, aislado en un módulo con interfaz pequeña.

**Pool de objetos: decisión.** [J + F parcial, fuente 4: "pool frequently respawned NPCs"] Hacerlo **desde el principio solo para dos cosas**: (a) criaturas salvajes que reaparecen (se reutiliza el modelo al reciclar), (b) efectos visuales repetitivos (polvo del carro, estrellas de "Zzz", números flotantes) en el cliente. Para el resto (obstáculos del mapa), generar una vez por bioma y no destruir. Un pool simple: pila de modelos, `Parent = nil` al devolver (no `Destroy`), reinicio explícito de estado en `acquire`. Un pool incorrecto (estado sucio) es peor que no tenerlo: test unitario de `acquire` limpio.

## Mitos que ignorar

- **"Localiza `math` y `Vector3.new` en locales por velocidad."** Luau resuelve imports de `math.max` al cargar y aplica fastcalls (fuente 2). El beneficio real es marginal; solo aplica en bucles medidos y en módulos que no usan `getfenv`.
- **"`table.insert(t, v)` es lento, usa `t[#t+1]`."** Fuente 2: `table.insert` es la forma más rápida de añadir cuando no se conoce el tamaño. Elegir por legibilidad.
- **"`ipairs`/`pairs` son lentos; usa índices numéricos siempre."** El `for ... in tbl` generalizado está optimizado en Luau; confirmar con medición, y [J] no cambia el orden de magnitud frente a coste de Instance. Sin verificar en fuente reciente.
- **"Evita las closures a toda costa."** Solo importa crearlas por frame en caminos calientes (regla 8).
- **"`string.format` vs `..`"** Irrelevante salvo en bucles por frame; evitar construir strings por frame en general es suficiente. [J]
- **"Pon todo en `--!native`."** Aumenta memoria y tiempo de arranque, tiene tope global y no acelera código que llama a muchas APIs de Roblox (fuente 3).
- **"Inlinar funciones a mano."** El nivel 2 lo hace el compilador, y reduce depurabilidad (fuente 2).
- **"Un bucle `while task.wait()` por criatura es lo mismo que Heartbeat."** No: cada hilo es una reanudación programada; un bucle único recorriendo un array es más barato y más fácil de limitar.
- **"Pasar a unions/CSG para ahorrar piezas."** Las uniones pueden aumentar memoria y complejidad de colisión; preferir MeshParts con `CollisionFidelity` baja. [J, sin verificar en fuente en esta sesión]
- **"Un Humanoid por criatura va bien porque es lo que hace todo el mundo."** Es de los componentes más caros del perfil (corre en el hilo principal, fuente 8); evitar en criaturas.
- **"El emulador de dispositivos de Studio mide memoria."** No: Studio corre cliente y servidor juntos (fuente 1). Medir en el dispositivo.

## Presupuestos y rutina de medición

Roblox **no publica** presupuestos oficiales de instancias, partes ni memoria para móvil de gama baja (fuentes 1 y 6 solo dan ejemplos: <1000 draw calls y <1 000 000 triángulos en un dispositivo de prueba, presentados como ejemplo, no como límite). Los números de abajo son objetivos de equipo, a corregir con la primera medición en el dispositivo baseline.

| Métrica | Objetivo (gama baja) | Origen |
| --- | --- | --- |
| Frame time cliente | <= 33 ms (30 FPS estable) en el peor momento; objetivo 16.7 ms en gama media | 16.67 ms = 60 FPS (fuente 1); el 30 FPS es criterio propio |
| Picos (jank) | Sin frames > 100 ms durante gameplay | Fuente 8: un único frame de 410 ms se nota |
| Draw calls en escena | <= 500 (hard 1000) | Ejemplo oficial 1000 (fuente 1); 500 es opinión de comunidad (fuente 10, sin verificar) |
| Triángulos en pantalla | <= 500 000 | Opinión de comunidad (fuente 10) |
| Memoria cliente en dispositivo | < 1.0-1.2 GB en gama baja, objetivo propio | Sin cifra oficial; riesgo de OOM documentado (fuente 6) |
| Instances en cliente (`InstanceCount`) | < 25 000 con streaming; sin crecimiento sostenido | Criterio propio; seguir tendencia (fuente 6) |
| LuaHeap | Estable tras 10 min de partida (sin crecimiento) | Fuente 6 |
| Heartbeat servidor | < 8 ms medio; < 16 ms pico a 8-12 jugadores | Criterio propio |
| Tiempo de scripts por frame cliente | < 3 ms | Criterio propio; la doc marca >4 ms en ciertas etiquetas como señal (fuente 4) |
| Ping/tráfico por jugador | Sin remotos a más de 10-20 Hz; atributos <= 2 Hz | Criterio propio |
| Partículas activas | < 150 simultáneas, <= 10 emisores visibles | Criterio propio; sin cifra oficial |
| Texturas | <= 512x512 mayoría; UI en sprite sheets | Fuente 6 |
| Carga inicial | < 15 s en 4G en gama baja | Criterio propio |

### Rutina de sprint (30-45 min, viernes)

1. Dispositivo fijo: un Android de gama baja (el equipo elige uno y no cambia durante el proyecto). Sin él, las cifras de memoria no valen.
2. Partida de 10 min con 8 jugadores (o bots) que cubra: base, carga del carro en bioma 1, ruta de vuelta con criatura despertada, y un bioma lejano.
3. MicroProfiler en el móvil (ajustes, abrir IP:puerto desde un PC en la misma red, `/90` para más frames; fuente 8). Anotar frame time medio y peor, y colores de barra: naranja = trabajo de scripts/físicas; azul/rojo = render.
4. Developer Console (F9) cliente y servidor: `LuaHeap`, `InstanceCount`, `PlaceMemory`, `PlaceScriptMemory` (fuente 6). Anotar a los 2 y a los 10 min.
5. Luau heap snapshot al inicio y al final de la partida; comparar (fuente 6) si `LuaHeap` creció.
6. Recorrer las etiquetas `debug.profilebegin` propias: cualquier sistema > 1.5 ms en móvil entra al backlog.
7. Tabla en el repo con una fila por sprint (fecha, build, números). Si una métrica empeora más de 15 % frente al sprint anterior, se investiga antes de nuevas funciones.
8. Revisar el panel de rendimiento del creador (dashboard de la experiencia, métricas de frame rate, memoria y crashes por dispositivo) una vez en producción; **sin verificar en fuente** los nombres exactos del panel actual.

## Recomendaciones para el carro y las criaturas

### Carro tirado a pie

Objetivo: estabilidad y bajo coste, aceptando una física simplificada. Recomendación [J, apoyada en fuentes 4, 11, 12]:

- **Un único ensamble pequeño.** Chasis + dos ruedas visuales como piezas soldadas (`WeldConstraint` o ensamble sin joints internos móviles); las ruedas **no** son física real (giran por `Motor6D.Transform` o por CFrame visual en cliente). Pocas constraints, sin autocolisión (fuente 4).
- **Piezas `Massless = true`** salvo el chasis, para que la masa efectiva sea predecible; `CanCollide = false` en todo lo decorativo del carro; `CanQuery = false` en lo que no se vaya a apuntar.
- **Enganche con una sola constraint.** Opción preferida para estabilidad: `AlignPosition` + `AlignOrientation` limitados (con `MaxForce` y `Responsiveness` ajustados) desde un attachment tras el personaje hacia el del carro, o una `RopeConstraint` si se quiere sensación de cuerda. `SpringConstraint` da "tirón" (fuente 11), pero introduce oscilación; `RodConstraint` es rígido y se atasca en obstáculos. [Los parámetros recomendados son criterio propio; la doc de constraints no da guías de coste, fuente 11.]
- **Propietario de red:** `SetNetworkOwner(jugador)` para el carro mientras lo tira, así el cliente lo ve fluido y el servidor no lo simula (fuente 12). El servidor **valida** posición y velocidad por muestreo (fuente 12: el cliente puede enviar datos falsos, y los `Touched` no son de fiar). Al soltar, `SetNetworkOwner(nil)` o anclar. Las piezas sueltas del carro deben ser del mismo ensamble.
- **Grupos de colisión:** `Player`, `Cart`, `Creature`, `Obstacle`, `Decor`. El carro no colisiona con jugador ni con criaturas cargadas; sí con obstáculos (rocas) y suelo. Los baches/barro/charcos se detectan con **volúmenes/raycasts**, no con colisión física (regla de abajo).
- **Daño del carro y carga:** lógica pura (valores en tabla); el "temblor" cuando una criatura despierta es **solo visual** en cliente (Tween/offset en `PreRender`), no una fuerza física.
- **Plan B si la física falla en dispositivos bajos:** carro cinemático: el servidor mueve el carro con un seguimiento propio (`CFrame` suavizado hacia el punto tras el jugador), anclado, sin simulación. Menos "físico", pero 100 % predecible y barato. Probar primero este camino si el tiempo es corto; en 3 semanas es el más seguro.
- **Detección de obstáculos:** un `workspace:Raycast`/`GetPartBoundsInBox` por frame del carro (no por criatura), con `OverlapParams` reutilizado y filtro por grupo `Obstacle`. Para baches/charcos, una rejilla o lista de zonas por bioma comparada con la posición del carro (distancia al cuadrado), sin queries. [J]

### Criaturas salvajes y que escapan

- **Sin `Humanoid` ni `ControllerManager`** como decisión por defecto. Razones: el Humanoid corre en el hilo principal y es de lo más caro en el perfil (fuente 8, hilo "RBX Main" = humanoids, animación), y la doc sugiere `AnimationController` para NPCs estáticos (fuente 4). `ControllerManager` existe como alternativa (propiedades `BaseMoveSpeed`, `FacingDirection`, etc., fuente 13), pero no encontré en las páginas abiertas notas de coste, así que no lo uso sin medirlo.
- **Movimiento cinemático propio:** el servidor integra posición (velocidad * dt) por criatura en el `CreatureSystem`, ajusta altura por un raycast descendente **espaciado** (no cada frame: cada 0.2-0.3 s o por celda de terreno conocida), y asigna `PivotTo`/`CFrame` a un `PrimaryPart` **anclado**. El cliente interpola entre pasos recibidos (o lee el `CFrame` replicado, suavizado).
- **Criaturas dormidas = ancladas y quietas, sin lógica por frame.** Solo se "activan" (entran al array de `active`) al despertar o fugarse. Es la mayor ganancia: la mayoría del tiempo hay cientos de criaturas dormidas y cero coste.
- **Escape:** estado de máquina simple (`Sleeping -> Waking -> Fleeing -> Despawned`); dirección precalculada hacia un borde del bioma; sin pathfinding; esquiva de obstáculos con 2-3 rayos cortos espaciados en tiempo. `PathfindingService` solo para casos puntuales y con caché; con mundo generado por código es mejor una rejilla propia (barata y determinista). [J]
- **Cargadas en el carro:** la criatura sigue una posición relativa al carro (Weld o CFrame relativo); sin física propia.
- **Visibilidad:** animaciones cosméticas (respiración, "Zzz") solo en cliente, y solo para criaturas a menos de N studs de la cámara. Criaturas lejanas: sin animación; `AnimationController` y animaciones simples (fuente 4: actualizar `Motor6D.Transform` para animación procedural).
- **Aparición cerca de jugadores:** generar/activar salvajes solo cuando hay un jugador cerca (fuente 4).

## Dudas abiertas

1. **Tecnología de iluminación para móvil** (`Voxel`/`ShadowMap`/`Future`): no encontré una página fuente con recomendación actual; la doc de rendimiento solo dice que las sombras se desactivan por debajo de calidad 4 (fuente 4). Proponer `ShadowMap`/`Voxel` como base y evaluar en el dispositivo. Sin verificar en fuente.
2. **Remotos `UnreliableRemoteEvent`** para cosmético: no abrí su página; asumir que existe y que no garantiza orden ni entrega (sin verificar en fuente en esta sesión). Úsalo solo para efectos descartables.
3. **Límites exactos de partículas/beams, UI (CanvasGroup, `ClipsDescendants`, recalculo de layouts)**: no encontré cifras oficiales; reglas propias (pocos emisores, no cambiar propiedades de `ParticleEmitter` en bucle, evitar `UIListLayout` anidado grande, no redimensionar cada frame).
4. **Fidelidad de render y colisión (valores exactos del enum `RenderFidelity`/`CollisionFidelity`)**: la página de `MeshPart` no los lista; solo vimos `Automatic`/`Performance` (fuente 6) y `Box`/`Hull`/`Default`/`Precise` (fuentes 4, 6).
5. **Soporte de `--!native` en cliente iOS**: la doc dice solo servidor y Android en cliente (fuente 3); no dice nada de iOS, así que no contar con ello.
6. **Panel de analíticas de rendimiento del creador**: no abierto en esta sesión; el nombre de las métricas puede haber cambiado.
7. **Valores exactos de presupuesto** (memoria, instancias, FPS en gama baja): son hipótesis; hay que fijarlos con el dispositivo real la primera semana.
8. **`StreamingTargetRadius` por defecto 1024** (fuente 7): para este juego, biomas separados pueden pedir un radio menor en móvil (p. ej. 256-512); probar con el bioma lejano. Criterio propio.

## Fuentes

Abiertas con WebFetch el 2026-12-11 (la fecha de última edición de cada página no figura en la copia).

1. Design for performance. https://create.roblox.com/docs/performance-optimization/design
2. Luau performance. https://luau.org/performance
3. Native code generation. https://create.roblox.com/docs/luau/native-code-gen
4. Improve performance (recomendaciones). https://create.roblox.com/docs/performance-optimization/improve
5. RunService (referencia de motor). https://create.roblox.com/docs/reference/engine/classes/RunService
6. Memory consumption. https://create.roblox.com/docs/projects/performance-optimization/memory
7. Instance streaming. https://create.roblox.com/docs/workspace/streaming
8. MicroProfiler. https://create.roblox.com/docs/performance-optimization/microprofiler
9. Parallel Luau / multithreading. https://create.roblox.com/docs/scripting/multithreading
10. Real world building and scripting optimization for Roblox (DevForum, opinión de comunidad; solo leído en el resultado de búsqueda, sin verificar en fuente). https://devforum.roblox.com/t/real-world-building-and-scripting-optimization-for-roblox/3127146
11. Mechanical constraints. https://create.roblox.com/docs/physics/mechanical-constraints
12. Network ownership. https://create.roblox.com/docs/physics/network-ownership
13. ControllerManager (referencia de motor). https://create.roblox.com/docs/reference/engine/classes/ControllerManager
14. Memory usage (consola del desarrollador, Luau heap). https://create.roblox.com/docs/studio/optimization/memory-usage
