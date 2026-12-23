# Plan de implementación · Mapa vóxel

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que el juego tenga el mapa vóxel con tacos de la spec: base ancha, tres etapas estrechas y
centradas, y en cada zona su gigante, sus huesos, su portón y su luz.

**Architecture:** la forma sale de `Rules/WorldLayout`, con un ancho para la base y otro para las
etapas. Las piezas se modelan por código en `mapgen/` (Python y Blender), se suben a Roblox una vez y
quedan descritas en `Config/MapPieces`. El servidor pone el suelo y cajas invisibles para lo sólido;
cada cliente dibuja las piezas encima con `BiomeView` y `BaseView`, unas pocas por fotograma.

**Tech Stack:** Luau estricto, Jest para Roblox, Python 3.13 con numpy y Pillow, Blender 5.2 sin interfaz.

**Spec:** [spec.md](spec.md) versión 2 y [decisions.md](decisions.md) D01 a D23. Las imágenes de
[concepto/](concepto/) fijan forma, tema y cantidad.

S1 está detallado aquí. Cada hito siguiente abre con su plan detallado (`plan-s<N>.md`), escrito con
lo que midió el anterior; aquí quedan sus fichas: archivos, interfaces y aceptación.

## Global Constraints

- La [guía de ingeniería](../../docs/guia-de-ingenieria.md) manda. Una tarea termina con
  `lune run tools/check` completo en verde y la revisión de un agente con contexto limpio.
- Base de 368 de ancho; plaza de 60 de fondo; etapas de 200 × 400, centradas en x = 0.
- Campo: |x| ≤ 76. Margen: 76 a 100. Ladera: fuera del muro.
- Un taco por stud, alineado en todo el mapa; piezas giradas en cuartos de vuelta y sin escalar (D20).
- Triángulos: 1.500 por pieza pequeña, 4.000 por árbol o roca, 15.000 por gigante, cráneo o portón,
  20.000 por malla subida, 250.000 de decorado a la vista. 60 modelos distintos en todo el mapa.
- Nada de `kit-folk/` entra en git ni en `src/`: se usa como referencia y el código es propio.
- Textos del jugador en inglés de EE. UU. Código y comentarios en inglés. Documentos en español.
- Subir a Roblox: la prueba P1 y las piezas cuyo aspecto aprobó el usuario (D24). Push, merge y PR:
  solo cuando los pida.
- Commits de cada tarea autorizados, solo con sus archivos y sin atribución a asistentes.
- Los lugares abiertos en Studio por otra sesión no se tocan.

## Review Focus

1. **Una bestia suelta corre hacia el escalón entre la plaza y Meadow.** Se espera que rebote y que
   nunca salga del mapa (R003-T003).
2. **Un jugador o un carro empuja contra una esquina de los hombros.** Se espera que no haya rendija
   entre dos muros (R003-T003).
3. **Una malla no carga o tarda.** Se espera que la zona se dibuje sin esa pieza, con un aviso en el
   registro, y que se pueda jugar (R003-T011).
4. **El quinto carro, cargado, sale de un corral o pasa bajo una pieza central.** Se espera que no se
   enganche (R003-T012, R003-T015).
5. **Un mundo sin `Canyon`,** el recorte que ya admite `Config/Biomes`. Se espera que el mapa se cierre
   al final de Swamp y que no aparezca ninguna pieza de Canyon (R003-T003, R003-T012).

## Estructura de archivos

| Archivo | Responsabilidad |
|---|---|
| `src/shared/Rules/WorldLayout.luau` | Los dos anchos, el terreno que se pisa y los muros |
| `src/shared/Rules/DecorRules.luau` | Dónde va lo de fuera del muro, también en los hombros |
| `src/shared/Rules/LandmarkRules.luau` | **Nuevo.** Terreno que ocupan las piezas fijas y dónde no duerme nadie |
| `src/shared/Config/Landmarks.luau` | **Nuevo.** Qué pieza fija va en cada sitio |
| `src/shared/Config/MapPieces/` | **Nuevo, generado.** Mallas, tamaño y cajas sólidas de cada pieza |
| `src/shared/Config/BaseLooks.luau` | **Nuevo.** Colores de los ocho corrales y colocación de la plaza |
| `src/shared/Config/Ambience.luau` | **Nuevo.** La luz de cada zona |
| `src/server/Services/World/Landmarks.luau` | **Nuevo.** Las cajas sólidas del decorado |
| `src/client/Controllers/MapPieceView.luau` | **Nuevo.** Carga las mallas una vez y las entrega clonadas |
| `src/client/Controllers/BaseView/` | **Nuevo.** Viste los corrales y la plaza |
| `src/client/Controllers/AmbienceView.luau` | **Nuevo.** Cambia la luz al cruzar un portón |
| `src/client/Controllers/SceneryMotion.luau` | **Nuevo.** Respiración, farolillos y partículas |
| `mapgen/` | **Nuevo.** De una función de Python a una malla con tacos, su lámina y su módulo Luau |

---

## S1 · Prueba técnica y forma nueva

### R003-T001 · Plan y registro de la spec 003

- [x] `plan.md`, `tasks.json`, `tasks.md`, decisiones D20 a D23 y el recorrido de D10 corregido a 70.
- [x] Linear: hitos `003·S1` a `003·S6` y una issue por tarea (ver «Linear»).

### R003-T002 · Prueba P1: tacos sobre una pieza y sobre el suelo

- **Depende de:** R003-T001 · **Aprobación:** la subida está autorizada (D24).
- **Archivos:** crear `specs/003-mapa-voxel/trials/P1-tacos/pieces.py`, `P1-tacos.md` y sus capturas.

Prueba de usar y tirar, sin revisión de código. La prueba P2 de la spec 002 ya demostró que una
textura de taco se multiplica por el color de los vértices; faltan las cinco preguntas de abajo.

- [x] **Paso 1:** `pieces.py` crea un roble de unos 20 studs de alto y un tejado de un solo color, con cubos de
  1 stud. Une las caras del mismo color y plano, reparte UV por coordenadas del mundo entre 8
  (la textura propia lleva 8 × 8 tacos) y exporta un `.glb` como `creatures/gen/bpy_export.py`:
  girado media vuelta y con los colores sin gamma. Imprime los triángulos de cada pieza.
- [x] **Paso 2:** con la skill `rbx-import-asset`, subir el `.glb` al laboratorio «DWTB Creature Lab»
  (`creator.groupId` 592844336).
- [x] **Paso 3:** en el laboratorio, capturas a 12 y a 60 studs del roble girado 0° y 90° sobre un bloque
  de suelo de 40 × 40, con las dos formas de poner tacos al suelo: `Texture` en la cara de arriba con
  `StudsPerTileU = StudsPerTileV = 8`, y `MaterialVariant` con `StudsPerTile = 8`.
- [x] **Paso 4:** 120 copias del roble en cuatro grupos, entre 20 y 200 studs. Medir llamadas de
  dibujo, triángulos y tiempo de fotograma con la skill `rbx-scene-analysis`.
- [x] **Paso 5:** escribir `P1-tacos.md`, con captura y cifra en cada respuesta:
  1. ¿Los tacos se repiten bien con UV mayores que 1, sin estirarse?
  2. ¿Se alinean con los del suelo, también con la pieza girada?
  3. ¿Qué forma de suelo conserva el color del bloque y se ve igual que la pieza?
  4. ¿El tejado cambia de color con `SurfaceAppearance.Color` y conserva sus tacos?
  5. ¿El roble cabe en 4.000 triángulos y las 120 copias comparten llamadas de dibujo?
- [x] **Paso 6: commit.** Si la 1, la 2 o la 5 es «no», se para y se le cuenta al usuario con las
  capturas. Un «no» en la 3 o en la 4 solo cambia R003-T013 o R003-T015.

### R003-T003 · Base ancha y etapas estrechas

- **Depende de:** R003-T001
- **Archivos:** modificar `src/shared/Config/World.luau`, `src/shared/Rules/WorldLayout.luau`,
  `src/shared/Rules/LooseRules.luau`, `src/server/Services/World/Map.luau`; pruebas
  `WorldLayout.spec`, `WorldLayoutBiomes.spec`, `LooseRules.spec`, `World/Map.spec`,
  `Carts/CartPlace.spec`.

**Interfaces (produce):**

```luau
-- Config/World: StageWidth = 200 sustituye a StripWidth
function WorldLayout.base(): Zone                              -- la fila de corrales y la plaza
function WorldLayout.stages(biomes: BiomeTable?): Zone         -- todas las etapas juntas
function WorldLayout.outside(biomes: BiomeTable?): { Zone }    -- lo que hay a cada lado de las etapas
function WorldLayout.isInside(point: Point, biomes: BiomeTable?): boolean   -- en base o en stages, bordes incluidos
function WorldLayout.walls(thickness: number, biomes: BiomeTable?): { Zone }   -- ocho, por fuera del borde
-- WorldLayout.bounds no cambia de firma: el rectángulo que encierra base y stages
-- WorldLayout.biome(name).width pasa a StageWidth; gate() lo sigue
```

- [x] **Paso 1: pruebas que fallan.**

```luau
-- WorldLayout.spec
it("makes the base as wide as the row and every stage 200", function()
	expect(WorldLayout.base()).toEqual({ center = { x = 0, z = -5 }, size = { x = 368, z = 110 } })
	expect(WorldLayout.stages()).toEqual({ center = { x = 0, z = -660 }, size = { x = 200, z = 1200 } })
	expect(WorldLayout.biome("Meadow").width).toBe(200)
	expect(WorldLayout.gate("Swamp").size.x).toBe(200)
end)
it("leaves out the ground beside the stages", function()
	expect(WorldLayout.isInside({ x = 150, z = -59 })).toBe(true)
	expect(WorldLayout.isInside({ x = 150, z = -61 })).toBe(false)
	expect(WorldLayout.isInside({ x = 100, z = -61 })).toBe(true)
	expect(WorldLayout.isInside({ x = 0, z = -1261 })).toBe(false)
end)
it("closes the map with eight walls that leave no gap", function()
	-- Un punto cada medio stud por el contorno, 0.5 studs hacia fuera: siempre dentro de algún muro.
	-- También con un mundo sin Canyon, que acaba en z = -860.
end)
-- LooseRules.spec
it("never lets a loose beast out of the map, whichever way it runs", function()
	-- 20 semillas × 40 rumbos desde (±90, -65), (±100, -65), (±180, -55) y (0, -62), 200 pasos de 0.1 s:
	-- WorldLayout.isInside en cada paso.
end)
-- Map.spec: 8 partes "Wall"; la prueba de los bordes recorre los de WorldLayout.walls
```

- [x] **Paso 2:** `jest-roblox --testPathPattern tests/shared/Rules/WorldLayout` → fallan por `base` y
  `StageWidth` inexistentes.
- [x] **Paso 3: implementar.** `LooseRules.ground` añade `WorldLayout.outside()` a `rocks` **sin**
  ensancharlo: ensanchado, una bestia pegada al muro empezaría «dentro de una roca» y lo cruzaría.
  Por lo mismo, las zonas de `outside` empiezan 0,01 studs por fuera del borde: `inRectangle` cuenta los
  bordes como dentro.
  `Map.planWalls` construye `WorldLayout.walls(WALL_THICKNESS)`; la plaza y las franjas de la fila
  usan `WorldLayout.base().size.x`. `CartPlace.spec` pregunta a `isInside`.
- [x] **Paso 4:** `lune run tools/check` completo. Se adaptan las pruebas que citan 368 como ancho de
  etapa, sin tocar lo que comprueban.
- [x] **Paso 5: commit.** `feat(003): base ancha y etapas de 200 centradas (R003-T003)`

### R003-T004 · El decorado de hoy, en la forma nueva

- **Depende de:** R003-T003
- **Archivos:** modificar `src/shared/Rules/DecorRules.luau`,
  `src/client/Controllers/BiomeView/Plan.luau`; pruebas `DecorRules.spec`, `BiomeView.spec`.

**Interfaces (produce):**

```luau
-- El primer bioma devuelve cuatro zonas: las dos de su etapa y las dos de la base.
function DecorRules.sides(biome: string, from: number, to: number): { Zone }
-- Delante de los hombros de la plaza, solo en el primer bioma; {} en los demás.
-- |x| de StageWidth/2 + to a base/2 + to; z de -PlazaDepth - from a -PlazaDepth - to.
function DecorRules.shoulders(biome: string, from: number, to: number): { Zone }
```

- [x] **Paso 1: pruebas que fallan.**

```luau
it("puts nothing of the border on ground a player walks", function()
	-- Para cada bioma y cada zona de sides, shoulders y ending con (0, 2), (5, 40) y (0, 110):
	-- ninguna solapa con WorldLayout.base() ni con WorldLayout.stages().
end)
it("covers the shoulders of the plaza", function()
	expect(DecorRules.shoulders("Meadow", 0, 2)).toEqual({
		{ center = { x = -144, z = -61 }, size = { x = 84, z = 2 } },
		{ center = { x = 144, z = -61 }, size = { x = 84, z = 2 } },
	})
	expect(DecorRules.shoulders("Swamp", 0, 2)).toEqual({})
end)
it("closes behind the plots as wide as the base", function()
	expect(assert(DecorRules.ending("Meadow", 0, 10, 0)).size.x).toBe(368)
	expect(assert(DecorRules.ending("Canyon", 0, 10, 0)).size.x).toBe(200)
end)
-- BiomeView.spec, "marks the walls": además, los dos hombros cubiertos de punta a punta
```

- [x] **Paso 2:** verlas fallar.
- [x] **Paso 3: implementar.** En `Plan`, el suelo de fuera, los setos y cada `Border` recorren `sides`
  y `shoulders`.
- [x] **Paso 4:** `lune run tools/check` completo. **Paso 5: commit.**

### R003-T005 · Los mismos obstáculos por viaje

- **Depende de:** R003-T003
- **Archivos:** modificar `src/shared/Config/Biomes.luau`, `docs/balance.md`; crear
  `tests/balance/Crossings.spec.luau`; pruebas `SpawnRules.spec`, `SpawnRulesCanyon.spec`.

| Valor en `Config/Biomes` | Hoy | Nuevo |
|---|---|---|
| `EdgeMargin`, las tres etapas | 8 | 24 |
| `Swamp.Mud.Count` | 16 | 7 |
| `Canyon.Mud.Count` | 8 | 4 |
| `Canyon.Rocks.Count` | 24 | 10 |
| `Canyon.Wild.Count` | 4 | 2 |
| `Canyon.Wild.Length` / `Seconds` | 80 / 10 | 70 / 8,75 (16 studs por segundo, como hoy) |

- [x] **Paso 1: prueba que falla.** Las cifras de hoy, calculadas sobre la franja de 368:

```luau
-- What a straight walk home met in the strips of 368 studs (decision D10).
local BEFORE = { ["Swamp mud"] = 1.37, ["Canyon mud"] = 0.68, ["Canyon rocks"] = 0.61, ["Canyon lanes"] = 1.18 }
it("meets as many hazards on the way home as before the stages got narrow", function()
	-- Media, sobre 400 semillas y x = -60, -40 ... 60, de cuántas zonas del tipo contienen esa x.
	-- De una patrulla cuenta su recorrido, Wild.Length, no el suelo que pisa.
	expect(math.abs(mean / BEFORE[kind] - 1) < 0.2).toBe(true)
end)
it("keeps every hazard inside the stage", function() ... end)  -- 20 semillas, los tres biomas, |x| + ancho/2 <= 100
```

- [x] **Paso 2:** verla fallar por cifras de más del doble.
- [x] **Paso 3:** poner los valores de la tabla. Adaptar las pruebas que citan 24 rocas, 4 patrullas y
  el margen de 8; actualizar en `docs/balance.md` el reparto a lo ancho (±76 en lugar de ±176).
- [x] **Paso 4:** `lune run tools/check` completo, con `tests/balance` en sus ventanas de hoy (M07).
- [x] **Paso 5: commit.**

### R003-T006 · Cierre de S1: la forma, jugada

- **Depende de:** R003-T002, R003-T004, R003-T005 · **Aprobación:** el usuario ve la forma en el juego.
- **Archivos:** crear `specs/003-mapa-voxel/acceptance-evidence.md`.

- [x] En Studio, con un lugar propio: salir andando de los corrales 1, 4 y 8 y entrar en Meadow en
  línea recta (M01); empujar las cuatro esquinas de los hombros a pie y con carro (M04); ida y vuelta
  a Canyon con el quinto carro cargado (M03).
- [x] Capturas desde arriba y desde la salida del corral, enviadas al usuario.
- [x] Anotar lo jugado y la salida de `lune run tools/check`. Escribir `plan-s2.md` empieza después.

---

## S2 · Piezas, juego y base

Detalle, medidas y cambios: [plan-s2.md](plan-s2.md), que manda sobre estas fichas.

| Tarea | Qué entrega | Archivos | Depende de |
|---|---|---|---|
| R003-T007 | `plan-s2.md`, con las respuestas de P1 | `specs/003-mapa-voxel/` | T006 |
| R003-T008 | Rejilla y malla con tacos | `mapgen/voxels.py`, `mesher.py`, `stud.py`, `mapgen/tests/` | T007 |
| R003-T009 | Comprobaciones, lámina y órdenes | `mapgen/piece.py`, `checks.py`, `sheet.py`, `cli.py`, `README.md` | T008 |
| R003-T010 | Exportación y módulo Luau | `mapgen/bpy_export.py`, `luau.py`; `src/shared/Types/MapPiece.luau`; `src/shared/Config/MapPieces/` | T009 |
| R003-T011 | El cliente dibuja piezas de malla | `src/client/Controllers/MapPieceView.luau`, `BiomeView/`; `src/shared/Types/Block.luau`, `ClientContext.luau` | T010 |
| R003-T012 | Piezas fijas: cajas sólidas y sitios sin bestias | `src/shared/Config/Landmarks.luau`, `ValidateWorld.luau`; `src/shared/Rules/LandmarkRules.luau`, `SpawnRules.luau`; `src/server/Services/World/Landmarks.luau` | T010 |
| R003-T013 | Suelo con tacos | `src/server/Services/World/Parts.luau`, `Map.luau`, `Strips.luau` | T007 |
| R003-T014 | Piezas de la base, aprobadas en lámina | `mapgen/pieces/base.py`, `mapgen/approved/base/` | T010 |
| R003-T015 | Corrales | `src/client/Controllers/BaseView/`, `src/shared/Config/BaseLooks.luau`, `src/server/Services/World/Map.luau` | T011, T012, T013, T014 |
| R003-T016 | Plaza: mercado, carros y tortuga | `BaseView/`, `BaseLooks.luau` | T015 |
| R003-T017 | Los tres portones | `mapgen/pieces/gates.py`, `Config/Landmarks.luau`, `GateView.luau` | T011, T012 |
| R003-T036 | Ladera y bosque de la base | `BaseView/`, `BaseLooks.luau` | T011, T014 |
| R003-T018 | Cierre: la base aprobada en el juego | `acceptance-evidence.md` | T016, T017, T036 |

**Interfaces que fija este plan:**

```python
# mapgen/voxels.py — celdas de 1 stud, o de 0,5 en piezas pequeñas
class Grid:
    def __init__(self, low: tuple[int, int, int], high: tuple[int, int, int], cell: float = 1.0, seed: int = 0)
    def put(self, mask: np.ndarray, colors: tuple[str, ...], glow: bool = False) -> None
    def cut(self, mask: np.ndarray) -> None
    # máscaras: box, ball, limb (cápsula que se afila), curve
# mapgen/mesher.py
TILE = 8                     # studs que cubre la textura
MAX_TRIS = 20_000
def mesh(grid: Grid, glow: bool) -> Mesh          # caras del mismo color y plano, unidas; uv = mundo / TILE
def split(made: Mesh, limit: int = MAX_TRIS) -> list[Mesh]
# mapgen/piece.py
@dataclass(frozen=True)
class Piece:
    name: str                                    # PascalCase, único en todo el mapa
    kind: Literal["small", "medium", "giant"]    # techo: 1.500, 4.000, 15.000
    place: Literal["field", "margin", "slope", "base", "center"]
    build: Callable[[], Grid]
    solids: tuple[Box, ...] = ()                 # cajas que un personaje rodea
    passage: Box | None = None                   # solo "center": 20 de ancho y 12 de alto, o más
# mapgen/checks.py: techo por tipo; en "field", la regla 2 de la spec; en "center", el paso libre;
# solids dentro de la caja de la pieza; 60 modelos entre todos los conjuntos
```

```luau
-- Types/MapPiece, escrito por mapgen
export type Solid = { read Center: Vector3, read Size: Vector3 }
export type MapPiece = {
	read Name: string,
	read MeshIds: { string },      -- una o más, por el límite de 20.000 triángulos
	read GlowMeshId: string,       -- "" si nada brilla
	read Offsets: { Vector3 },     -- una por malla, desde el centro de la base; al final, la del brillo
	read Solids: { Solid },
	read Tinted: boolean,          -- de un solo color, que el juego elige
}
-- Types/Block.Block gana `Piece: string?`: se dibuja esa pieza en lugar del bloque
-- Controllers/MapPieceView, en ctx
MapPieceView.isReady(): boolean                    -- cargadas todas, o pasados 10 s
MapPieceView.make(name: string, color: Color3?): Model?    -- nil si esa pieza no cargó, con un solo aviso
-- Types/Landmark
export type Landmark = { read Piece: string, read X: number, read Along: number, read Turn: number }
-- Turn: cuartos de vuelta, de 0 a 3. Along: parte del largo de la etapa.
-- Rules/LandmarkRules
LandmarkRules.solids(biome: string): { Zone }      -- cajas ya giradas y en su sitio
LandmarkRules.keepOff(biome: string): { Zone }     -- solids con 4 studs de separación
LandmarkRules.quiet(biome: string): { Zone }       -- 30 studs por delante y por detrás de cada cráneo y pieza central
```

`SpawnRules`: las bestias evitan `keepOff` y `quiet`; las rocas, el barro y las patrullas evitan
`keepOff` contando su propio tamaño. `ValidateWorld` rechaza una pieza que no existe, un `Turn` fuera
de 0 a 3 y una caja sólida sobre una fila de baches.

**Aceptación de las que más pesan:**

- **T011:** con una malla que falla, la zona se dibuja sin ella y el registro lo dice una vez;
  `BiomeView` empieza al estar lista o a los 10 s.
- **T012 (M02):** 20 semillas y tres biomas: ninguna bestia, bache, barro, roca ni patrulla solapa una
  caja sólida. Las cajas van en `FurnitureGroup` (D21). Sin `Canyon`, ninguna pieza suya. Los cruces
  de `Crossings.spec` siguen a menos de un 20 %.
- **T014:** lista de piezas en «Corrales» y «Plaza» de la spec. El usuario aprueba la lámina antes de
  subir nada.
- **T015 (M01, M03):** hueco de entrada de 34; ocho colores; el cartel cuelga entre los colmillos con
  sus tres datos y no choca; caminadora, zona de entrega y placa conservan su sitio; `CartPlace.spec`
  en verde con los cinco carros.
- **T016:** los cinco carros salen de `Config/CartLooks`, con el rótulo de `Config/Carts`; nada sólido
  a menos de 20 del centro de la boca de Meadow.
- **T017 (M06):** un portón distinto por etapa; la barrera de Swamp y de Canyon sigue funcionando para
  quien no los compró, con sus pruebas de hoy.
- **T018 (M09):** el usuario aprueba la base vista dentro del juego.

## S3, S4 y S5 · Una etapa por hito

Las tres siguen los mismos cuatro pasos. Cada una trabaja con su columna de «Las tres etapas» de la spec.

| Paso | Meadow (S3) | Swamp (S4) | Canyon (S5) |
|---|---|---|---|
| Plan detallado, `plan-s<N>.md` | R003-T019 | R003-T023 | R003-T027 |
| Piezas, aprobadas en lámina y subidas | R003-T020 | R003-T024 | R003-T028 |
| La etapa montada en el juego | R003-T021 | R003-T025 | R003-T029 |
| Cierre: aprobada en el juego | R003-T022 | R003-T026 | R003-T030 |

**Archivos de cada una:** `mapgen/pieces/<etapa>.py`, `mapgen/approved/<etapa>/`,
`src/shared/Config/MapPieces/<Etapa>.luau`, `src/shared/Config/BiomeLooks/<Etapa>.luau` y su parte de
`src/shared/Config/Landmarks.luau`.

**Aceptación de cada una:**

- Tiene su gigante fuera de los 200 × 400, su pieza central sobre el camino y sus otros huesos, sin
  repetir animal con otra zona (D12, D18).
- Elementos: entre un cuarto y un tercio menos que en el primer concepto, con un tramo tranquilo entre
  dos piezas grandes (D19). Referencia, el segundo concepto: 766, 477 y 263 piezas colocadas.
- M02 y M05 con 20 semillas; M03 con el quinto carro.
- Desde el camino, cada 40 studs y hacia los cuatro lados, se ve una pieza grande y tres tipos de
  elemento pequeño: capturas en la nota de la tarea.
- Los obstáculos cambian de aspecto y no de regla; ningún adorno usa su color.
- El usuario aprueba la lámina antes de subir y la etapa dentro del juego (M09).

**Propio de Canyon (T029):** el dragón va en una cueva abierta de 176 de ancho y 186 de fondo, detrás
del muro del final. El muro invisible no se mueve.

## S6 · Luz, movimiento y medida

| Tarea | Qué entrega | Archivos | Depende de |
|---|---|---|---|
| R003-T031 | `plan-s6.md` | `specs/003-mapa-voxel/` | T030 |
| R003-T032 | La luz de cada zona | `src/shared/Config/Ambience.luau`, `src/client/Controllers/AmbienceView.luau` | T031 |
| R003-T033 | Movimiento y partículas | `src/client/Controllers/SceneryMotion.luau` | T031 |
| R003-T034 | Medida y recorte | `docs/rendimiento.md` y lo que se recorte | T032, T033 |
| R003-T035 | Aceptación M01 a M09 y cierre | `acceptance-evidence.md` | T034 |

- **T032:** cuatro ambientes (base, Meadow, Swamp, Canyon) que parten de los valores de D115 (spec 001).
  Cambian en 2 s al cruzar un portón, solo en ese cliente. Ir y volver en menos de 2 s no deja la luz
  a medias.
- **T033:** los gigantes respiran, los farolillos se mecen y hay mariposas, luciérnagas y polvo. Un solo
  bucle. Con el ajuste de efectos al mínimo, todo quieto y sin partículas.
- **T034 (M08):** recorrido de los corrales al fondo de Canyon y vuelta en el teléfono de referencia, a
  30 fotogramas por segundo o más. Si no llega, se recorta en el orden de la spec. **Necesita que el
  equipo elija el teléfono;** sin él se mide en Studio y la tarea queda abierta.
- **T035:** la integración espera a que `noche-2026-12-22` esté en `main` y a que el usuario la pida.

## Cobertura de la spec

| Parte de la spec | Tareas |
|---|---|
| Forma, muros y balance; M01, M04, M07 | T003, T004, T005, T006 |
| Corrales y plaza | T013 a T016, T018 |
| Portones; M06 | T017 |
| Tres etapas, variedad y carga; M02, M05 | T012, T019 a T030 |
| Reglas de las piezas | T009 (techos, ocultar, paso), T012 (separación, sólidos) |
| Luz, vida y ajuste de efectos | T032, T033 |
| Rendimiento; M08 | T002, T009, T034 |
| Aprobación por zona; M03, M09 | T018, T022, T026, T030, T035 |

## Linear

Hitos `003·S1` a `003·S6` del proyecto «Don't Wake the Beast», subidos el 2026-12-22. Issues sin asignar,
con sus dependencias como bloqueos. R003-T036 es DESA-459.
El hito `003·S7` (Frost y Volcano) se subió el 2026-12-23: R003-T037 es DESA-460, T038 DESA-461, T039 DESA-462, T040
DESA-463 y T041 DESA-464. Lo hecho está en `tasks.json`; los cierres T018, T022, T026 y T030 quedan «In Review»
hasta que el usuario vea cada zona dentro del juego.

| Tarea | Issue | Tarea | Issue | Tarea | Issue |
|---|---|---|---|---|---|
| R003-T001 | DESA-424 | R003-T013 | DESA-436 | R003-T025 | DESA-448 |
| R003-T002 | DESA-425 | R003-T014 | DESA-437 | R003-T026 | DESA-449 |
| R003-T003 | DESA-426 | R003-T015 | DESA-438 | R003-T027 | DESA-450 |
| R003-T004 | DESA-427 | R003-T016 | DESA-439 | R003-T028 | DESA-451 |
| R003-T005 | DESA-428 | R003-T017 | DESA-440 | R003-T029 | DESA-452 |
| R003-T006 | DESA-429 | R003-T018 | DESA-441 | R003-T030 | DESA-453 |
| R003-T007 | DESA-430 | R003-T019 | DESA-442 | R003-T031 | DESA-454 |
| R003-T008 | DESA-431 | R003-T020 | DESA-443 | R003-T032 | DESA-455 |
| R003-T009 | DESA-432 | R003-T021 | DESA-444 | R003-T033 | DESA-456 |
| R003-T010 | DESA-433 | R003-T022 | DESA-445 | R003-T034 | DESA-457 |
| R003-T011 | DESA-434 | R003-T023 | DESA-446 | R003-T035 | DESA-458 |
| R003-T012 | DESA-435 | R003-T024 | DESA-447 | | |
