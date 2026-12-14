# Plan de implementación · Generador de criaturas

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** un generador propio que, desde la ficha de una criatura, produce su modelo vóxel de
tacos, sus animaciones, las imágenes para revisarla y los archivos que el juego necesita.

**Architecture:** el núcleo es Python con numpy y sin Blender: de la ficha a una rejilla de
ladrillos, y de la rejilla a mallas por pieza y a datos de animación. Blender entra solo en dos
guiones finos, uno que exporta las mallas y otro que pinta las vistas. En el juego, un módulo de
cliente dibuja las piezas y las mueve con los datos.

**Tech Stack:** Python 3.14 del equipo (numpy 2.5, Pillow 13, `unittest`), Blender 5.2 sin interfaz
(Python 3.13 propio), Luau estricto para el dibujante, Open Cloud para subir mallas.

**Spec:** [spec.md](spec.md) y [decisions.md](decisions.md) (D01 a D65).

## Global Constraints

- Estilo: vóxel de tacos en la línea de los jefes del Stud Voxel Pack; nada infantil (D01).
- Sin código del pack: todo se escribe desde cero (D63). Nada de `kit-folk/` se importa ni se copia.
- Una criatura es un conjunto de piezas rígidas, una por hueso; sin piel y sin `Humanoid` (D65).
- Presupuesto de partida: 8 piezas y 5.000 triángulos por criatura de cerca; una textura de taco
  de 512 px compartida; color en los vértices (D54). La tarea R002-T005 lo mide y lo fija.
- Blender se ejecuta sin interfaz y con `--factory-startup`.
- Sin contorno negro, ni en el juego ni en las láminas (D36).
- Lo que entra en `src/` es Luau estricto y pasa `lune run tools/check` (D61).
- Idiomas: documentación en español; código, comentarios y nombres de archivos en inglés.
- Permisos permanentes de esta spec (D24): ejecutar Blender y el generador, commits, integrar en
  `main`, subir modelos a Roblox y subir el plan a Linear. El aspecto de cada criatura espera la
  aprobación del usuario en sus tres puertas (D42).
- Commits sin atribución a asistentes: `feat(002): … (R002-Tnnn)`.

## Review Focus

Lo que la spec implica y es más probable que falle con un uso real. Cada línea tiene su prueba en
la tarea dueña del código.

1. **Blender falta o falla a medias.** Se espera un error que nombre `BLENDER_EXE` o enseñe las
   últimas líneas de Blender, y ningún archivo de salida a medias (R002-T002).
2. **Un hueso sin ladrillos.** Se espera un error que nombre el hueso, no una pieza vacía subida a
   Roblox (R002-T003; con ficha real, R002-T011).
3. **Ficha con valores imposibles** (tamaño 0, hueso desconocido, más de 16 colores). Se espera un
   rechazo que nombre el campo (R002-T008).
4. **Ladrillos sueltos, sin tocar el cuerpo.** Se espera que se eliminen y se avise de cuántos
   (R002-T009).
5. **Criatura por encima del presupuesto.** Se espera un rechazo con las cifras antes de pintar
   ninguna imagen (R002-T014).

## Estructura de archivos

| Ruta | Responsabilidad |
|---|---|
| `creatures/gen/blender.py` | Encontrar Blender y ejecutarlo sin interfaz |
| `creatures/gen/grid.py` | La rejilla de ladrillos: ocupación, color y hueso de cada uno |
| `creatures/gen/mesh.py` | De la rejilla a mallas: caras expuestas y fundido de coplanarias |
| `creatures/gen/stud.py` | La textura de taco, dibujada por nosotros |
| `creatures/gen/probe_model.py` | El modelo de prueba de las pruebas P1 y P2 |
| `creatures/gen/bpy_probe.py`, `bpy_export.py` | Guiones que corren dentro de Blender |
| `creatures/gen/fiche.py`, `sculpt.py`, `paint.py`, `bones.py`, `clips.py`, `checks.py`, `preview.py`, `sheet.py`, `luau.py`, `cli.py` | Núcleo del generador (hito S2) |
| `creatures/fichas/<id>.toml` | Una ficha por criatura |
| `creatures/approved/<id>/` | Resultados aprobados: lámina, GIF, retrato y datos |
| `creatures/out/` | Versiones intermedias; fuera de git |
| `creatures/tests/` | Pruebas con `unittest` |
| `spikes/creatures/` | Guiones de Studio de la prueba P2 |
| `src/shared/Config/Creatures/`, `src/client/Controllers/CreatureView/` | Datos y dibujante en el juego (hito S2) |
| `.claude/skills/creature-generator/SKILL.md` | La skill (hito S2) |

Ejes de la rejilla: x a la derecha, y hacia arriba, z hacia atrás; el frente de la criatura es −z,
como `LookVector` en Roblox. Una unidad de rejilla es un ladrillo; `studs_per_brick` lo pasa a studs.

## Hitos

| Hito | Tareas | Sale cuando |
|---|---|---|
| S1 · Pruebas de base | R002-T001 a R002-T005 | Blender corre aquí; un modelo de prueba llega a Roblox, se anima desde el cliente y el presupuesto queda fijado con medidas |
| S2 · Meadow Snoozer | R002-T006 a R002-T019 | La Snoozer pasa sus tres puertas y se ve dormida dentro del juego |
| S3 · Las cuatro de Meadow | R002-T020 a R002-T027 | Las cuatro, con mutaciones y tamaños, dentro del juego; lanzamiento replanificado |
| S4 · Swamp, Canyon y Legendary | R002-T028 a R002-T033 | Las once restantes dentro del juego |

Los pasos de S1 están abajo. Los de cada hito siguiente se escriben en su primera tarea
(`plan-s2.md`, `plan-s3.md`, `plan-s4.md`), con lo que el hito anterior haya medido y decidido.

---

## S1 · Pruebas de base

### R002-T001 · Plan y registro de la spec 002

- **Depende de:** nada
- **Conducta:** deja la spec aprobada, este plan, sus tareas y su efecto en la spec 001.

**Archivos:**
- Crear: `specs/002-generador-de-criaturas/plan.md`, `tasks.json`, `tasks.md`
- Modificar: `specs/002-generador-de-criaturas/spec.md` (estado), `decisions.md`,
  `specs/001-lanzamiento/decisions.md` (D83), `.gitignore` (`creatures/out/`)

- [x] **Paso 1:** marcar la spec como aprobada y anotar D83 en la spec 001.
- [x] **Paso 2:** escribir este plan y registrar las tareas en `tasks.json` y `tasks.md`.
- [x] **Paso 3:** autorrevisión de writing-plans.
- [x] **Paso 4: commit** `docs(002): plan del generador de criaturas (R002-T001)`.
- [x] **Paso 5:** subir el plan a Linear (hitos `002·S1` a `002·S4`, una issue por tarea) y anotar
  los identificadores aquí.

### R002-T002 · Blender sin interfaz en este equipo (prueba P1)

- **Depende de:** R002-T001
- **Conducta:** un lanzador que encuentra Blender y lo ejecuta sin interfaz, y un guion mínimo que
  pinta una imagen. Es la prueba P1 de la spec.

**Archivos:**
- Crear: `creatures/gen/__init__.py`, `creatures/gen/blender.py`, `creatures/gen/bpy_probe.py`,
  `creatures/tests/__init__.py`, `creatures/tests/test_blender.py`, `creatures/README.md`
- Modificar: `.gitignore`

**Interfaces (produce):**
- `blender.find_blender(env: Mapping[str, str] = os.environ, roots: Sequence[Path] = DEFAULT_ROOTS) -> Path`
  — `BLENDER_EXE` manda si apunta a un archivo que existe; si no, el `blender.exe` de la carpeta
  de versión más alta bajo cada raíz (`C:\Program Files\Blender Foundation`). Sin ninguno, lanza
  `BlenderNotFound` con `BLENDER_EXE` en el mensaje.
- `blender.run(script: Path, args: Sequence[str], timeout: float = 600.0) -> str` — ejecuta
  `[exe, "-b", "--factory-startup", "--python", script, "--", *args]` y devuelve la salida. Lanza
  `BlenderFailed`, con las últimas 20 líneas, si el código de salida no es 0 o si la salida no
  tiene una línea `GEN_OK`.
- `bpy_probe.py <out.png>`: pinta con EEVEE, a 256 × 256, una caja de 2 × 1 × 1 de color
  (0.2, 0.6, 0.3) sobre fondo gris, guarda el PNG e imprime `GEN_OK`.

- [ ] **Paso 1: pruebas que fallan** en `creatures/tests/test_blender.py`:

```python
class FindBlender(unittest.TestCase):
    def test_prefers_the_variable(self):          # BLENDER_EXE -> ese archivo
    def test_picks_the_newest_folder(self):       # "Blender 4.2" y "Blender 5.2" -> el de 5.2
    def test_missing_names_the_variable(self):    # BlenderNotFound, "BLENDER_EXE" en str(error)

class Run(unittest.TestCase):
    def test_probe_renders_an_image(self):
        # run(bpy_probe, [png]); Image.open(png).size == (256, 256);
        # el píxel central tiene g > r y g > b
    def test_a_script_without_gen_ok_fails(self):
        # un guion que solo hace print("hi") -> BlenderFailed con "hi" en str(error)
    def test_a_failing_script_leaves_no_output(self):
        # un guion que lanza antes de guardar -> BlenderFailed y el PNG no existe
```

  Las tres de `Run` llevan `@unittest.skipUnless(blender_available(), "needs Blender")`.

- [ ] **Paso 2: correr** `py -m unittest discover -s creatures/tests -t creatures -v`.
  Expected: FAIL, `No module named 'gen.blender'`.
- [ ] **Paso 3: implementar** `blender.py` y `bpy_probe.py`.
- [ ] **Paso 4: correr** el mismo comando. Expected: `OK`, 6 pruebas, ninguna saltada.
- [ ] **Paso 5:** añadir `creatures/out/` a `.gitignore` y escribir `creatures/README.md` (qué es,
  cómo correr las pruebas, la variable `BLENDER_EXE`).
- [ ] **Paso 6: commit** `feat(002): lanzador de Blender y prueba P1 (R002-T002)`.

### R002-T003 · Modelo de prueba: de la rejilla al archivo de mallas

- **Depende de:** R002-T002
- **Conducta:** la rejilla de ladrillos, su conversión a mallas por pieza y su exportación a un
  archivo que Roblox puede importar, con un modelo de prueba hecho a mano.

**Archivos:**
- Crear: `creatures/gen/grid.py`, `creatures/gen/mesh.py`, `creatures/gen/stud.py`,
  `creatures/gen/probe_model.py`, `creatures/gen/bpy_export.py`, `creatures/gen/probe.py`,
  `creatures/assets/stud_512.png`, `creatures/tests/test_mesh.py`, `creatures/tests/test_probe.py`

**Interfaces (consume):** `blender.run` de R002-T002.

**Interfaces (produce):**
- `grid.Grid` (dataclass congelada): `occ: ndarray[bool]`, `color: ndarray[uint8]` (índice de
  paleta), `bone: ndarray[uint8]` (índice de hueso), los tres de forma `(nx, ny, nz)`;
  `palette: tuple[tuple[int, int, int], ...]`; `bones: tuple[str, ...]`; `studs_per_brick: float`;
  `origin: tuple[float, float, float]` (el punto de la rejilla que es el centro del modelo).
- `mesh.Mesh` (dataclass): `positions (n, 3) float32` en studs respecto a `origin`,
  `normals (n, 3) float32`, `colors (n, 3) uint8`, `uvs (n, 2) float32`, `triangles (m, 3) uint32`.
  Las UV son la posición en studs sobre el plano de la cara, así un taco mide un stud y la rejilla
  de tacos es continua en todo el modelo.
- `mesh.build(grid: Grid, bone: int | None = None) -> Mesh` — solo las caras expuestas; las
  coplanarias del mismo color se funden en rectángulos. Con `bone`, la malla de ese hueso cerrada
  por todos sus lados; con `None`, el modelo entero como una pieza. Lanza `EmptyPiece`, con el
  nombre del hueso, si el hueso no tiene ladrillos.
- `mesh.triangle_count(m: Mesh) -> int`.
- `stud.make_tile(size: int = 512) -> PIL.Image.Image` — un taco cuadrado en grises (128 = neutro)
  para multiplicar por el color.
- `probe_model.make() -> Grid` — cuerpo de 6 × 4 × 8 ladrillos, cabeza de 4 × 4 × 4 delante,
  cuatro patas de 2 × 3 × 2; huesos `Body`, `Head`, `LegFL`, `LegFR`, `LegBL`, `LegBR`; tres
  colores; `studs_per_brick = 0.5`.
- `bpy_export.py <in.npz> <out.glb>` — crea un objeto por malla del `.npz`, con su nombre, un
  atributo de color `Color`, sus UV y un material que multiplica la textura de taco por el color;
  exporta GLB con Y hacia arriba e imprime `PIECES <n>` y `GEN_OK`.
- `py -m gen.probe <outdir>` (desde `creatures/`) — escribe `probe.npz` (las seis piezas más
  `Whole`), corre la exportación e imprime nombre y triángulos de cada pieza.

- [ ] **Paso 1: pruebas que fallan** en `creatures/tests/test_mesh.py`:

```python
def test_one_brick_is_a_closed_box(self):            # 12 triángulos, 24 vértices
def test_two_bricks_of_one_color_merge(self):        # 2 × 1 × 1 del mismo color -> 12 triángulos
def test_two_colors_do_not_merge(self):              # 2 × 1 × 1 de dos colores -> 20 triángulos
def test_a_bone_mesh_is_closed(self):                # cabeza de 1 ladrillo sobre cuerpo de 1:
                                                     # build(grid, bone=Head) -> 12 triángulos
def test_positions_are_in_studs(self):               # 2 ladrillos a 0.5 -> 1.0 stud de ancho
def test_uvs_follow_the_stud_grid(self):             # cara de 2 × 2 studs -> UV de 0 a 2
def test_a_bone_without_bricks_is_named(self):       # EmptyPiece con "LegFL" en str(error)
```

  y en `creatures/tests/test_probe.py`:

```python
def test_the_probe_has_six_pieces_inside_the_budget(self):
    # 6 huesos; triangle_count(build(grid)) <= 5000
def test_the_tile_is_512_and_neutral_at_the_edge(self):
    # make_tile().size == (512, 512); el píxel (0, 0) vale 128
@unittest.skipUnless(blender_available(), "needs Blender")
def test_the_export_writes_seven_meshes(self):
    # py -m gen.probe -> probe.glb existe, pesa más de 1 KB y la salida tiene "PIECES 7"
```

- [ ] **Paso 2: correr** `py -m unittest discover -s creatures/tests -t creatures -v`.
  Expected: FAIL, `No module named 'gen.mesh'`.
- [ ] **Paso 3: implementar.** El fundido de caras: por cada dirección y cada capa, una máscara 2D
  por color y rectángulos máximos por filas (fundido voraz). Guardar `stud_512.png` con
  `stud.make_tile()`.
- [ ] **Paso 4: correr** el mismo comando. Expected: `OK`, 16 pruebas.
- [ ] **Paso 5: commit** `feat(002): rejilla, mallas por pieza y exportación del modelo de prueba (R002-T003)`.

### R002-T004 · El modelo de prueba llega a Roblox

- **Depende de:** R002-T003
- **Conducta:** sube `probe.glb` a Roblox y lo trae a Studio como siete `MeshPart` con nombre,
  tamaño, color y tacos correctos. Es la primera mitad de la prueba P2.

**Archivos:**
- Crear: `specs/002-generador-de-criaturas/trials/P2-camino-a-roblox.md`

- [ ] **Paso 1:** con Studio abierto sobre una copia del juego, cargar la skill `rbx-import-asset`
  del MCP de Studio (`get_roblox_skill`) y seguirla para subir `creatures/out/probe/probe.glb` a
  la cuenta donde están los iconos (D62).
- [ ] **Paso 2:** si la subida pide un permiso que la clave no tiene, anotarlo en el ensayo con el
  nombre del permiso y pedírselo al usuario; no se busca otro camino.
- [ ] **Paso 3:** comprobar en Studio y anotar en el ensayo, una línea cada una:
  - ¿llegan las siete piezas con su nombre?
  - ¿el tamaño en studs es el de la rejilla (cuerpo de 3 × 2 × 4)?
  - ¿se ve el color de los vértices?
  - ¿se ve la textura de taco multiplicada por el color?
  - ¿el frente del modelo queda en `LookVector`?
  - identificadores de los recursos y cuánto tardó la moderación.
- [ ] **Paso 4:** captura del modelo en Studio junto a una figura de tamaño de personaje, enviada
  al usuario como archivo.
- [ ] **Paso 5: commit** `docs(002): el modelo de prueba en Roblox (R002-T004)`.

### R002-T005 · Animación desde el cliente y presupuesto medido (prueba P2)

- **Depende de:** R002-T004
- **Conducta:** mide el peor caso y deja fijados el presupuesto (D54), los dos niveles de dibujo
  (D53), cómo se hacen las mutaciones (D58) y si las piezas rígidas bastan (D65).

**Archivos:**
- Crear: `spikes/creatures/Crowd.client.luau`, `spikes/creatures/README.md`
- Modificar: `specs/002-generador-de-criaturas/trials/P2-camino-a-roblox.md`, `decisions.md`

**Interfaces (produce):** en el ensayo, una tabla con los valores que el plan de S2 usa: piezas y
triángulos máximos por criatura, distancia de cambio de nivel, y la forma de teñir una mutación.

- [ ] **Paso 1:** escribir `Crowd.client.luau`: coloca 120 copias del modelo de prueba en cuatro
  grupos de 30, entre 20 y 100 studs de la cámara, y mueve las piezas de cada copia con una
  función seno por hueso (giro de ±20° en patas y cabeza), cada fotograma, con `PivotTo` sobre
  piezas ancladas. Atributos para cambiar de variante sin editar: `Mode` (`pieces`, `levels`,
  `whole`) y `SwitchStuds` (60 de partida).
- [ ] **Paso 2:** cargar las skills `rbx-device-simulator-lua` y `rbx-perf-profiling` del MCP y
  medir, con el Galaxy A06 simulado, 30 s de cada variante: fotogramas por segundo, llamadas de
  dibujo y triángulos.
  - `pieces`: todas las copias con sus piezas y animadas.
  - `levels`: piezas y animación por debajo de `SwitchStuds`; una pieza quieta por encima.
  - `whole`: todas como una pieza quieta (el modo Low de D29).
- [ ] **Paso 3:** probar en una copia: cambiar `MeshPart.Color` de una pieza (¿tiñe sobre el color
  de los vértices?), añadir una pieza extra de mutación en `Neon`, y doblar una pata 60° (¿se ve
  cortada la articulación?). Captura de cada una.
- [ ] **Paso 4:** escribir los resultados en el ensayo y decidir:
  - Pasa si `levels` da 30 fotogramas por segundo o más (D35). Si no pasa, bajar piezas o
    triángulos hasta que pase y anotar el presupuesto resultante.
  - D58: tinte en el cliente si funciona; si no, un juego de mallas por mutación.
  - D65: piezas rígidas si la articulación doblada es aceptable en la captura; si no, se propone
    la malla con piel y se le enseña al usuario.
- [ ] **Paso 5:** anotar cada decisión en `decisions.md` (D66 en adelante), diciendo qué decisión
  de partida confirma o cambia. El simulador no mide la GPU del teléfono: anotarlo como límite y
  dejar pendiente la repetición en un teléfono real.
- [ ] **Paso 6:** enviar al usuario las capturas y la tabla de resultados.
- [ ] **Paso 7: commit** `docs(002): prueba P2, presupuesto y decisiones medidas (R002-T005)`.

---

## S2 · Meadow Snoozer

Fichas de tarea. Sus archivos, interfaces y pasos están en [plan-s2.md](plan-s2.md), escrito en R002-T006 con lo que midió S1.

| Tarea | Qué entrega | Depende de |
|---|---|---|
| R002-T006 · Plan detallado de S2 | `plan-s2.md` con archivos, interfaces y pasos de cada tarea del hito | R002-T005 |
| R002-T007 · Bestiario de las 15 especies | Una línea por criatura (qué es, rasgos, qué brilla, cómo duerme, tamaño), aprobada por el usuario: primera puerta de todas (D23, D27) | R002-T006 |
| R002-T008 · Ficha: formato, carga y validación | `fiche.py` y la ficha de la Snoozer; rechaza valores imposibles nombrando el campo (D55) | R002-T006 |
| R002-T009 · Esculpido: de volúmenes a ladrillos | `sculpt.py`: volúmenes redondeados que se funden, cuatro formas de cuerpo (D26), ladrillos sueltos eliminados | R002-T008 |
| R002-T010 · Color y tacos | `paint.py`: paleta corta con un papel por tono, brillo, ojos (D14, D37, D38) | R002-T009 |
| R002-T011 · Huesos y piezas | `bones.py`: cada ladrillo a su hueso; piezas dentro del presupuesto medido | R002-T009 |
| R002-T012 · Animaciones | `clips.py`: las seis animaciones como funciones del tiempo y sus datos; cuatro posturas de dormir (D30, D39, D57) | R002-T011 |
| R002-T013 · Vista previa | `preview.py` y `sheet.py`: lámina, GIF por animación, vuelta completa, figura de escala y retrato (D20, D40, D50) | R002-T010, R002-T012, R002-T014 |
| R002-T014 · Comprobaciones y regresión | `checks.py`: reglas medibles, presupuesto y «idéntica» (D56, D60) | R002-T011, R002-T012 |
| R002-T015 · Exportación y subida | `luau.py` y `cli.py`: un comando de la ficha a los archivos del juego, y la subida a Roblox (D62) | R002-T013, R002-T014 |
| R002-T016 · Dibujante de criaturas del cliente | `CreatureView`: piezas, animación con fundido de 0,2 s y dos niveles de dibujo; sustituye a `BeastBlocks` para las especies con datos (D53, D61) | R002-T015 |
| R002-T017 · Skill `creature-generator` | La skill, el registro de rondas por criatura y el puntero en `AGENTS.md` (D10, D44, D45) | R002-T015 |
| R002-T018 · Meadow Snoozer | Silueta en gris y versión final aprobadas por el usuario, subida y dentro del juego (D34, D42) | R002-T007, R002-T016, R002-T017 |
| R002-T019 · Cierre de S2 | Puerta completa en `main`, evidencia y lo que quede pendiente | R002-T018 |

## S3 · Las cuatro de Meadow

Sus archivos, interfaces y pasos están en [plan-s3.md](plan-s3.md).

| Tarea | Qué entrega | Depende de |
|---|---|---|
| R002-T020 · Plan detallado de S3 | `plan-s3.md` | R002-T019 |
| R002-T021 · Mutaciones | Golden, Crystal y Shadow desde la misma ficha: paleta y rasgo de forma (D17, D33, D58) | R002-T020 |
| R002-T022 · Tamaños | Pequeña, normal y grande estirando el modelo y su cuerpo (D16, D32, D59) | R002-T020 |
| R002-T023 · Dandy Dozer | Sus tres puertas, subida y en el juego | R002-T021, R002-T022 |
| R002-T024 · Snorehorn | Sus tres puertas, subida y en el juego | R002-T021, R002-T022 |
| R002-T025 · Thundernap | Sus tres puertas, subida y en el juego | R002-T021, R002-T022 |
| R002-T026 · Meadow entero en el juego | Las cuatro con mutaciones y tamaños; medición del peor caso con criaturas reales | R002-T023, R002-T024, R002-T025 |
| R002-T027 · Cierre de S3 | Evidencia, y el lanzamiento se vuelve a planificar en la spec 001 (D25) | R002-T026 |

## S4 · Swamp, Canyon y Legendary

| Tarea | Qué entrega | Depende de |
|---|---|---|
| R002-T028 · Plan detallado de S4 | `plan-s4.md` | R002-T027 |
| R002-T029 · Formas de cuerpo nuevas | Alas, tentáculos y varias cabezas, para las Legendary (D26) | R002-T028 |
| R002-T030 · Las cuatro de Swamp | Mudnapper, Bogsnore, Mossy Mumbler y Gloomgator | R002-T028 |
| R002-T031 · Las cuatro de Canyon | Sus cuatro especies | R002-T028 |
| R002-T032 · Las tres Legendary | Una por bioma | R002-T029 |
| R002-T033 · Cierre de S4 | Las quince dentro del juego, evidencia y registro de rondas por criatura | R002-T030, R002-T031, R002-T032 |

## Linear

Subido el 2026-12-13 al proyecto «Don't Wake the Beast», equipo `DESA`.

- **Hitos:** `002·S1 Pruebas de base`, `002·S2 Meadow Snoozer`, `002·S3 Las cuatro de Meadow` y
  `002·S4 Swamp, Canyon y Legendary`, sin fecha (D25).
- **Issues:** las 33, en Backlog y sin asignar, con sus bloqueos. La tarea R002-T*nnn* es la issue
  DESA-*(350 + nnn)*: de R002-T001 = DESA-351 a R002-T033 = DESA-383.
- Leídas de vuelta con sus relaciones: DESA-356, DESA-368 y DESA-383.

## Autorrevisión de writing-plans

- **Cobertura de la spec.** Cada apartado de «Cómo funciona» tiene tarea: petición y primera
  puerta (T007, T017), ficha (T008), esculpido (T009), color (T010), piezas (T011), animaciones
  (T012), vista previa (T013), comprobaciones (T014), exportación y subida (T015), dibujante
  (T016), skill (T017). P1 es T002; P2 es T004 y T005. Mutaciones y tamaños, T021 y T022. Las
  reglas del juego que nacen aquí (tamaño, paseo por el corral, «Beast effects», quitar el «Zzz»)
  quedan anotadas en D83 de la spec 001 y no tienen tarea en este plan.
- **Pasos.** Los de S1 dicen archivo, firma, nombre de prueba y resultado esperado. T004 y T005
  son pruebas en Studio: sus pasos dicen qué mirar y qué anotar, y dónde se decide.
- **Nombres.** `Grid`, `Mesh`, `build`, `triangle_count`, `make_tile`, `find_blender`, `run`,
  `BlenderNotFound`, `BlenderFailed` y `EmptyPiece` se usan igual en todas las tareas.
- **Review Focus.** Las líneas 1 y 2 tienen su prueba en T002 y T003. Las líneas 3 a 5 son de
  tareas de S2 y su prueba se escribe en `plan-s2.md`.
- **Proporción.** S1 va con pasos; S2 a S4, con fichas, porque dependen de lo que mida S1.
