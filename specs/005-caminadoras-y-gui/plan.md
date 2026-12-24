# Caminadoras, carretas, animaciones y pantalla despejada · Plan

> **Para agentes:** cada línea la ejecuta una sesión con `superpowers:executing-plans`, tarea a tarea y con
> `superpowers:test-driven-development`. Las fichas fijan archivos, interfaces y aceptación; los pasos de cada tarea son
> siempre los del «Flujo de una tarea» de `AGENTS.md`: prueba en rojo, código mínimo, puerta, revisión con contexto limpio
> y commit.

**Objetivo:** once caminadoras y cinco carretas con forma propia, un personaje que las usa de verdad y una pantalla
despejada, en `noche-2026-12-24`.

**Arquitectura:** el servidor sigue mandando cuerpos sólidos y atributos; el cliente dibuja los modelos desde
`Config/TreadmillModels` y `Config/CartModels`, mueve al personaje desde `Controllers/Poses` y abre las ventanas desde
puestos del mundo (`Controllers/Stands`).

**Spec:** [spec.md](spec.md) · **Decisiones:** [decisions.md](decisions.md) · **Referencias:** [referencias/notas.md](referencias/notas.md)

## Reglas para todas las tareas

- `docs/guia-de-ingenieria.md` manda. Luau estricto, archivos de 400 líneas como mucho, funciones de 50.
- Texto del jugador en inglés corto; documentación en español; código y comentarios en inglés.
- El balance no cambia: `docs/balance.md` y sus pruebas quedan iguales.
- Los límites medibles de la spec valen para cada tarea.

## Quién toca qué

Dos sesiones nunca escriben el mismo archivo. Lo que no está en la tabla se pide al orquestador.

| Línea | Archivos suyos |
|---|---|
| C1 · Caminadoras 3D | `treadgen/` (nuevo), `src/shared/Config/TreadmillModels/` (nuevo) |
| C2 · Caminadoras en el juego | `Controllers/TreadmillView*`, `Services/World/TreadmillShow.luau`, `Config/TreadmillLooks.luau`, `Rules/WorldLayout.luau` (hasta entregar T003; después, C6) |
| C3 · Animaciones | `Controllers/Poses/` (nuevo), `Config/Poses.luau` (nuevo), `Rules/PoseRules.luau` (nuevo), `Controllers/Carry/`, `Config/BeastLook.luau`, `Rules/HoldRules.luau` |
| C4 · Carretas 3D | `cartgen/` (nuevo), `Config/CartModels/` (nuevo), `Config/CartLooks.luau`, `Controllers/CartView/`, `Types/CartModel.luau` y `Services/Carts/` (solo los atributos que dibujan el daño de la jaula) |
| C5 · Ventanas | `UI/Panels/{Upgrade*,Rebirth*,Pen*,Biome*,FullPenPrompt,PanelStates}`, `UI/ThemeBiomes.luau`, `UI/CartTheme.luau` |
| C6 · Arreglos | `Controllers/TutorialView/`, `CrossCutting/Tutorial.luau`, `Config/Tutorial.luau`, `Services/Trip/`, `Controllers/PenView/`, `Config/PenWalk.luau`, `Rules/PathRules.luau` (nuevo), `mapgen/scenes/` y `Config/Landmarks/` de Swamp |
| C7 · GUI | `UI/Hud/`, `UI/App.luau`, `UI/Theme.luau`, `UI/ThemeMore.luau`, `UI/ThemeShop.luau`, `UI/ThemeCollection.luau`, `UI/ThemeGuide.luau`, `UI/Primitives/`, `UI/Motion/`, `UI/World/`, `UI/Panels/{PanelWindow,MorePanel,SettingsPanel,Shop*,SpeedRow,Collection*}`, `Controllers/Stands/` (nuevo), `Config/Stands.luau` (nuevo), `Rules/StandRules.luau` (nuevo) |

**De todos, con cambio mínimo:** `Main.client.luau`, `Types/ClientContext.luau`, `Config/Copy/`, `Config/Validate*.luau`,
`default.project.json`, `test.project.json`, `jest.project.json`. Se añade la línea propia y no se reordena nada; el orquestador
resuelve los choques al unir.

## Contratos entre líneas

- **C1 → C2:** `Config/TreadmillModels` devuelve `{ [number]: TreadmillModel }`, con la clave `level` de 0 a 10. Un nivel que
  falta se dibuja como hoy, con bloques. El tipo está en `Types/TreadmillModel.luau` y ya está en la rama.
- **C4 → sí misma:** `Config/CartModels` devuelve `{ [number]: CartModel }`, con el índice de `Config/Carts`. Tipo en
  `Types/CartModel.luau`.
- **C2 ↔ C3:** el servidor escribe `TrainingUserId` en el modelo `Treadmill` de cada parcela, como hoy. C2 borra de
  `TreadmillView` lo que mueve al corredor (`startRun`, `stopRun`, `followRunner`) en su primer commit; desde entonces quien
  corre lo mueve C3, que lee ese atributo. C2 no toca avatares.
- **C3 ↔ C4:** el asa va fija a la raíz del personaje y acaba en ±1,25 · -0,4 · 0,6 desde ella (D11).
- **C7 → C5 y C6:** `StandRules.spot(plot: number, panel: PanelName): WorldLayout.Zone?` dice dónde está cada puesto.
  C5 usa las medidas de `Theme` y `PanelWindow` que deja C7 en T008; hasta entonces trabaja el contenido.
- **C6 → C7:** el paso del tutorial que hoy dice «Open Upgrades» apunta al puesto de `Upgrades`. C6 cambia a dónde apunta;
  C7, la frase y su sitio en pantalla.

## Lo que puede morder

1. El avatar cambia o se reinicia mientras entrena, carga o tira: la postura se suelta y se vuelve a tomar.
2. Alguien entra a mitad de todo (streaming): ve al otro ya en su postura y con su modelo.
3. Una malla que no carga o que sigue en moderación: se ve la de bloques, sin error en consola.
4. Un avatar R6, muy ancho o muy alto: las manos no atraviesan la bestia ni el asa.
5. El jugador pasa corriendo junto a un puesto con una bestia en brazos: la ventana no se abre.

## Hitos

- **S1 · Primera versión en el juego:** T001 a T008.
- **S2 · Todo completo:** T009 a T015.
- **S3 · Repaso jugando y cierre:** T016 a T023.

## Fichas

### R005-T001 · Plan, rama y contratos

- **Hito:** S1 · **Línea:** Orquestador · **Estado:** done · **Depende de:** nada
- **Alcance:** `specs/005-caminadoras-y-gui/`, `src/shared/Types/`
- **Aceptación:**
  - La rama lleva los detalles de D141 y D142 y los recorridos
  - Cada archivo tiene una sola línea que lo escribe
  - El plan está en Linear
- **Verificación:** `lune run tools/arch` sin errores. Escenarios: ninguno

### R005-T002 · Caminadoras de los niveles 0 a 3, hasta Roblox

- **Hito:** S1 · **Línea:** C1 · Caminadoras 3D · **Estado:** planned · **Depende de:** R005-T001
- **Alcance:** `treadgen/`, `src/shared/Config/TreadmillModels/`
- **Aceptación:**
  - Los once diseños escritos en `treadgen/disenos.md`: bestia dormida, silueta, cinta, pieza que se mueve y efecto de cada nivel
  - Niveles 0 a 3 modelados, con lámina de frente, espalda y perfil mirada de cerca, y dentro de su techo de triángulos
  - Subidos al grupo, con sus identificadores en `treadgen/approved/<nivel>/assets.json` y el módulo generado
- **Verificación:** Lámina, triángulos por malla y el módulo cargado en Studio. Escenarios: C01

### R005-T003 · Hueco de 9 × 14 y dibujante de modelos

- **Hito:** S1 · **Línea:** C2 · Caminadoras en el juego · **Estado:** planned · **Depende de:** R005-T001
- **Alcance:** `src/client/Controllers/TreadmillView/`, `src/server/Services/World/TreadmillShow.luau`, `src/shared/Rules/WorldLayout.luau`, `tests/`
- **Aceptación:**
  - El hueco mide 9 × 14, no toca la entrega ni la carreta aparcada y se sube y se baja sin engancharse
  - Un nivel con modelo se dibuja desde `Config/TreadmillModels`, con la cinta corriendo y las piezas en movimiento; sin modelo o sin malla, con bloques
  - Lo que mueve al corredor ya no está en `TreadmillView`
- **Verificación:** Puerta en verde; jugado en los niveles 0 y 10. Escenarios: C01, C02

### R005-T004 · Correr en la caminadora y tirar de la carreta

- **Hito:** S1 · **Línea:** C3 · Animaciones · **Estado:** planned · **Depende de:** R005-T001
- **Alcance:** `src/client/Controllers/Poses/`, `src/shared/Config/Poses.luau`, `src/shared/Rules/PoseRules.luau`, `tests/`
- **Aceptación:**
  - Quien entrena corre en el sitio, más rápido e inclinado cuanta más `Speed`, y se cansa al rato
  - Quien tira va inclinado, con las dos manos en el asa, y mueve las piernas a su paso; parado, descansa
  - Se ve igual en los demás clientes, en R15 y R6
- **Verificación:** Puerta en verde; capturas de frente y perfil en R15 y R6. Escenarios: C03

### R005-T005 · Carretas 1 y 2, hasta Roblox y en el juego

- **Hito:** S1 · **Línea:** C4 · Carretas 3D · **Estado:** planned · **Depende de:** R005-T001
- **Alcance:** `cartgen/`, `src/shared/Config/CartModels/`, `src/client/Controllers/CartView/`, `src/shared/Config/CartLooks.luau`, `tests/`
- **Aceptación:**
  - Las cinco carretas diseñadas en `cartgen/disenos.md`
  - `Rickety Wagon` y `Farm Cart` modeladas, subidas y dibujadas sobre el cuerpo del servidor, con ruedas que giran y asa según D11
  - Las bestias siguen en sus asientos y se ve al jugador por encima
- **Verificación:** Puerta en verde; viaje a `Meadow` y vuelta con cada una. Escenarios: C04

### R005-T006 · Ventanas de renacimiento y mejoras

- **Hito:** S1 · **Línea:** C5 · Ventanas · **Estado:** planned · **Depende de:** R005-T001
- **Alcance:** `src/client/UI/Panels/Rebirth*`, `src/client/UI/Panels/Upgrade*`, `tests/`
- **Aceptación:**
  - Renacer enseña la caminadora de ahora y la siguiente, lo que se gana y lo que se pierde, en una mirada
  - Mejoras en tarjetas grandes: icono, efecto de ahora y del siguiente nivel, precio; tres a la vista en teléfono
  - Sin monedas, el botón dice cuánto falta
- **Verificación:** Puerta en verde; capturas en iPhone 7, iPhone 17 Pro, tableta y PC. Escenarios: C05

### R005-T007 · La línea del tutorial rodea los obstáculos y el poste de Swamp

- **Hito:** S1 · **Línea:** C6 · Arreglos · **Estado:** planned · **Depende de:** R005-T001
- **Alcance:** `src/shared/Rules/PathRules.luau`, `src/client/Controllers/TutorialView/`, `src/shared/Config/Landmarks/`, `mapgen/scenes/`, `tests/`
- **Aceptación:**
  - `PathRules` da un camino por puntos que no cruza ningún sólido de `LandmarkRules.solids`, las caminadoras ni las carretas aparcadas
  - La línea son flechas en el suelo que siguen ese camino, desde los pies hasta el objetivo
  - Desde las ocho parcelas, ida y vuelta, quien la sigue al pie de la letra llega
  - El hueco de (3, -685) se cierra o se puede pasar, sin subir piezas
- **Verificación:** Prueba con 20 semillas y ocho parcelas; jugado desde las parcelas 1, 2, 7 y 8. Escenarios: C06

### R005-T008 · Pantalla principal despejada y puestos del mundo

- **Hito:** S1 · **Línea:** C7 · GUI · **Estado:** planned · **Depende de:** R005-T001
- **Alcance:** `src/client/UI/Hud/`, `src/client/UI/Theme.luau`, `src/client/Controllers/Stands/`, `src/shared/Config/Stands.luau`, `src/shared/Rules/StandRules.luau`, `tests/`
- **Aceptación:**
  - Fijos: `Shop`, `Index` y un menú pequeño con el resto; monedas y `Speed` pequeñas y sin panel
  - Puestos de `Upgrades`, `Rebirth`, `Pen` y `Biomes` con cartel, círculo en el suelo y la información a la vista; abren al entrar y cierran al salir
  - No abren con una bestia en brazos, tirando de la carreta ni entrenando; mando y teclado también llegan
  - Límites de teléfono de la spec
- **Verificación:** Puerta en verde; capturas de antes y después en los cuatro tamaños. Escenarios: C05, C07

### R005-T009 · Caminadoras de los niveles 4 a 10

- **Hito:** S2 · **Línea:** C1 · Caminadoras 3D · **Estado:** planned · **Depende de:** R005-T002
- **Alcance:** `treadgen/`, `src/shared/Config/TreadmillModels/`
- **Aceptación:**
  - Siete niveles más, modelados, mirados, subidos y en el módulo
  - Las once juntas en una lámina: se distinguen en miniatura y suben de categoría
- **Verificación:** Lámina de las once y triángulos. Escenarios: C01

### R005-T010 · Efectos por nivel y momento al subir

- **Hito:** S2 · **Línea:** C2 · Caminadoras en el juego · **Estado:** planned · **Depende de:** R005-T003
- **Alcance:** `src/client/Controllers/TreadmillView/`, `src/shared/Config/TreadmillLooks.luau`, `tests/`
- **Aceptación:**
  - Efectos solo cerca y solo con alguien entrenando, más ricos de nivel en nivel, y apagados con `Beast effects` en `Low`
  - Los números de `Speed` ganada saltan junto a la cabeza, agrupados para no llenar la pantalla
  - Al renacer, la caminadora nueva se monta con un momento de menos de 2 s
- **Verificación:** Puerta en verde; los once niveles jugados. Escenarios: C01

### R005-T011 · Cargar según el peso, capturar, entregar y calmar

- **Hito:** S2 · **Línea:** C3 · Animaciones · **Estado:** planned · **Depende de:** R005-T004
- **Alcance:** `src/client/Controllers/Poses/`, `src/client/Controllers/Carry/`, `src/shared/Rules/HoldRules.luau`, `tests/`
- **Aceptación:**
  - Una bestia ligera va en brazos; una pesada hace arquear la espalda y acortar el paso
  - Agacharse al capturar, dejarla en el suelo al entregar, mecerla al calmar y dar un respingo cuando despierta
  - Ninguna postura retrasa la acción ni cambia la velocidad
- **Verificación:** Puerta en verde; capturas con las cuatro de Meadow y dos provisionales. Escenarios: C03

### R005-T012 · Carretas 3 a 5 y daño visible

- **Hito:** S2 · **Línea:** C4 · Carretas 3D · **Estado:** planned · **Depende de:** R005-T005
- **Alcance:** `cartgen/`, `src/shared/Config/CartModels/`, `src/client/Controllers/CartView/`, `tests/`
- **Aceptación:**
  - `Iron Hauler`, `Neon Cruiser` y `Beast Barge` modeladas, subidas y en el juego
  - La jaula enseña su daño en tres pasos y se ve rota al romperse
  - La carreta aparcada y la exhibición de la plaza usan los mismos modelos si no obliga a subir piezas del mapa
- **Verificación:** Puerta en verde; viaje a `Volcano` con la quinta. Escenarios: C04

### R005-T013 · Ventanas del corral y de biomas

- **Hito:** S2 · **Línea:** C5 · Ventanas · **Estado:** planned · **Depende de:** R005-T006, R005-T008
- **Alcance:** `src/client/UI/Panels/Pen*`, `src/client/UI/Panels/Biome*`, `src/client/UI/CartTheme.luau`, `tests/`
- **Aceptación:**
  - El corral enseña cada bestia grande, lo que produce y vender en un toque con confirmación
  - Biomas: el que toca ahora, grande; los demás, pequeños
  - Todas las ventanas de C5 con las medidas de C7
- **Verificación:** Puerta en verde; capturas en los cuatro tamaños. Escenarios: C05

### R005-T014 · `Calm` al frenar y el corral con 30 bestias

- **Hito:** S2 · **Línea:** C6 · Arreglos · **Estado:** planned · **Depende de:** R005-T007, R005-T003
- **Alcance:** `src/server/Services/Trip/`, `src/client/Controllers/PenView/`, `src/shared/Config/PenWalk.luau`, `src/shared/Rules/WorldLayout.luau`, `tests/`
- **Aceptación:**
  - `Calm` pedido al soltar el mando empieza cuando el personaje para, sin cancelarse por el resbalón
  - Con 30 bestias, ninguna atraviesa a otra: turnos para pasear y sitios para dormir, y el corral más grande solo si cabe sin tocar la entrega
- **Verificación:** Puerta en verde; captura con 10, 20 y 30. Escenarios: C08

### R005-T015 · Un aviso a la vez, ventanas con aire y pantalla según el momento

- **Hito:** S2 · **Línea:** C7 · GUI · **Estado:** planned · **Depende de:** R005-T008
- **Alcance:** `src/client/UI/Hud/`, `src/client/UI/Primitives/`, `src/client/UI/Panels/Shop*`, `src/client/UI/Panels/Collection*`, `src/client/UI/World/`, `tests/`
- **Aceptación:**
  - Los avisos hacen cola y duran lo justo; el del tutorial es una frase de seis palabras como mucho, sin caja
  - En casa, en viaje y entrenando sale solo lo de ese momento; `Stop` no tapa al personaje
  - La tienda y el índice enseñan al menos dos filas enteras en teléfono
  - Al entrar en una etapa, su nombre y una señal de dificultad, y se va
- **Verificación:** Puerta en verde; capturas en los cuatro tamaños. Escenarios: C05

### R005-T016 · Repaso de las caminadoras vistas en el juego

- **Hito:** S3 · **Línea:** C1 · Caminadoras 3D · **Estado:** planned · **Depende de:** R005-T009, R005-T010
- **Alcance:** `treadgen/`, `src/shared/Config/TreadmillModels/`
- **Aceptación:**
  - Las tres más flojas en la captura del juego, rehechas
  - Comparación antes y después
- **Verificación:** Capturas del juego. Escenarios: C01

### R005-T017 · Coste de ocho caminadoras

- **Hito:** S3 · **Línea:** C2 · Caminadoras en el juego · **Estado:** planned · **Depende de:** R005-T010, R005-T009
- **Alcance:** `src/client/Controllers/TreadmillView/`, `docs/rendimiento.md`, `tests/`
- **Aceptación:**
  - Ocho caminadoras de nivel 10 con sus efectos, por debajo de 0,3 ms por fotograma
  - De lejos se dibuja menos
- **Verificación:** Medida en Studio, tres pasadas. Escenarios: C01

### R005-T018 · Las posturas en los casos raros

- **Hito:** S3 · **Línea:** C3 · Animaciones · **Estado:** planned · **Depende de:** R005-T011
- **Alcance:** `src/client/Controllers/Poses/`, `tests/`
- **Aceptación:**
  - Los cinco casos de «Lo que puede morder»
  - Coste con ocho jugadores en postura, medido
- **Verificación:** Puerta en verde y medida. Escenarios: C03

### R005-T019 · Repaso de las carretas jugando

- **Hito:** S3 · **Línea:** C4 · Carretas 3D · **Estado:** planned · **Depende de:** R005-T012
- **Alcance:** `cartgen/`, `src/client/Controllers/CartView/`
- **Aceptación:**
  - Giros cerrados, cuestas de portón y aparcar sin que nada atraviese al jugador
  - Las dos más flojas, rehechas
- **Verificación:** Capturas del juego. Escenarios: C04

### R005-T020 · Estados y foco de las ventanas

- **Hito:** S3 · **Línea:** C5 · Ventanas · **Estado:** planned · **Depende de:** R005-T013
- **Alcance:** `src/client/UI/Panels/`, `tests/`
- **Aceptación:**
  - Vacío, sin monedas, al máximo, cargando y rechazado, en cada ventana de C5
  - Mando y teclado recorren todo; animaciones de entrada, compra y error
- **Verificación:** Puerta en verde; capturas de estados. Escenarios: C05

### R005-T021 · Recorridos repetidos en la rama final

- **Hito:** S3 · **Línea:** C6 · Arreglos · **Estado:** planned · **Depende de:** R005-T014, R005-T015, R005-T011, R005-T012
- **Alcance:** `specs/005-caminadoras-y-gui/acceptance-evidence.md`
- **Aceptación:**
  - Primera partida, viaje a pie y los cinco carros, jugados otra vez
  - Cada fallo, a su línea
- **Verificación:** Evidencia con tiempos y capturas. Escenarios: C02, C04, C06

### R005-T022 · Anuncio de la bestia Legendary y pasada final de pantalla

- **Hito:** S3 · **Línea:** C7 · GUI · **Estado:** planned · **Depende de:** R005-T015
- **Alcance:** `src/client/UI/Hud/`, `src/client/UI/Primitives/`, `tests/`
- **Aceptación:**
  - Una escena de menos de 4 s esconde la pantalla y enseña dónde salió; no interrumpe a quien carga una bestia
  - La pantalla entera, en los cuatro tamaños, contra los límites
- **Verificación:** Puerta en verde; capturas. Escenarios: C05

### R005-T023 · Puerta final, CI e informe

- **Hito:** S3 · **Línea:** Orquestador · **Estado:** planned · **Depende de:** R005-T016, R005-T017, R005-T018, R005-T019, R005-T020, R005-T021, R005-T022
- **Alcance:** `specs/005-caminadoras-y-gui/`
- **Aceptación:**
  - Puerta completa y CI en verde
  - C01 a C08 con su evidencia o con lo que falta
  - Informe para el usuario con capturas del juego
- **Verificación:** Salida de la puerta y ejecución de la CI. Escenarios: C08

## Linear

Subida **parcial** del 2026-12-23 al proyecto «Don't Wake the Beast»: hitos `005·S1 Primera versión en el juego`,
`005·S2 Todo completo` y `005·S3 Repaso jugando y cierre`, y las issues de T001 a T009 (sin asignar; T001 en Done, el
resto en Backlog, con sus dependencias como bloqueos). Linear rechazó T010 a T023 por el límite de issues del plan
gratuito del workspace: quedan por subir, y `005·S3` está vacío.

| Tarea | Issue | Tarea | Issue | Tarea | Issue |
|---|---|---|---|---|---|
| R005-T001 | DESA-467 | R005-T009 | DESA-475 | R005-T017 | pendiente |
| R005-T002 | DESA-468 | R005-T010 | pendiente | R005-T018 | pendiente |
| R005-T003 | DESA-469 | R005-T011 | pendiente | R005-T019 | pendiente |
| R005-T004 | DESA-470 | R005-T012 | pendiente | R005-T020 | pendiente |
| R005-T005 | DESA-471 | R005-T013 | pendiente | R005-T021 | pendiente |
| R005-T006 | DESA-472 | R005-T014 | pendiente | R005-T022 | pendiente |
| R005-T007 | DESA-473 | R005-T015 | pendiente | R005-T023 | pendiente |
| R005-T008 | DESA-474 | R005-T016 | pendiente | | |
