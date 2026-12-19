# Plan de implementación · Generador de criaturas · Cambio de estilo a low poly

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que el generador saque las criaturas en low poly desde su ficha, que el juego las
dibuje sin textura, y que la Snorehorn, la Meadow Snoozer y la Dandy Dozer estén dentro del juego
en ese estilo.

**Architecture:** el esculpido sobre la rejilla no cambia; cambia lo que se hace con ella. De la
rejilla sale, por hueso, una malla cerrada con los vértices de fuera llevados a la superficie
lisa de los volúmenes (`smooth.py`). Blender reduce cada una a su parte del techo de triángulos
de la ficha y devuelve las mallas (`reduce.py`). Lo que se pinta, se aprueba, se exporta y se
describe en Luau son esas mallas reducidas, guardadas en un archivo junto a la lámina.

**Tech Stack:** el de [plan-s2.md](plan-s2.md): Python 3.13 con numpy y Pillow, Blender 5.2 sin
interfaz, Luau estricto, Jest para Roblox.

**Spec:** [spec.md](spec.md) versión 3 (apartado «Versión 3: el cambio de estilo a low poly»),
[decisions.md](decisions.md) D105 a D115, [creatures/rules.md](../../creatures/rules.md) y la
exploración que el usuario eligió, en [trials/P4-low-poly/](trials/P4-low-poly/).

## Global Constraints

Valen las de `plan.md`, `plan-s2.md` y `plan-s3.md`, salvo lo que este plan cambia. Además:

- Estilo (D105): low poly, «un punto medio» entre algo de juego y realista. Caras planas a la
  vista, un color liso por material, sin textura.
- Techo de triángulos de cerca por rareza (D109): Common 2.000, Uncommon 2.500, Rare 3.000, Epic
  4.000, Legendary hasta 6.000. Tope general: 8.000 de cerca y 1.000 en cada malla lejana.
- Hasta 9 huesos y 2 piezas que brillan (D101). Piezas rígidas movidas por el cliente (D65).
- Lo aprobado y lo subido son las mismas mallas (D112).
- La Snoozer y la Dandy Dozer siguen en el juego en vóxel hasta que su versión low poly pase la
  tercera puerta: sus módulos de `src/shared/Config/Creatures/` y sus carpetas de
  `creatures/approved/` no se tocan antes (D113).
- Blender, siempre con `--factory-startup` y sin interfaz. Las pruebas que lo usan se saltan si
  no está instalado.
- Las pruebas del generador: `py -m unittest discover -s tests -t .` desde `creatures/`. La
  puerta del juego: `lune run tools/check`.
- Cada tarea deja la suite entera en verde. Si cambia una firma que usa `cli.py` u otro módulo,
  adapta esa llamada lo justo; el comportamiento nuevo de las órdenes es de R002-T041.
- Mensajes de commit sin atribución a asistentes. Código y comentarios en inglés; documentos en
  español.
- Cada criatura se hace con la skill `creature-generator` y sus tres puertas. Nada se sube a
  Roblox antes de su tercera puerta, salvo la prueba P4 (D115).

## Review Focus

1. **Una ficha del estilo anterior** (`studs_per_brick`, sin `triangles`). Se espera un error que
   nombre el campo y diga que es del estilo de vóxel, no un fallo de clave (R002-T036).
2. **Una pieza diminuta** (los ojos: dos cajas). Se espera que reciba un mínimo de triángulos, que
   no desaparezca y que la suma de todas no pase del techo (R002-T038).
3. **Blender no está instalado** y se corre `check`. Se espera una línea que lo diga y salida 1,
   sin traza (R002-T041).
4. **`export` o `luau` sin mallas aprobadas**, o con mallas de otra versión de la ficha. Se espera
   que se nieguen en una línea (R002-T041).
5. **Una criatura sin textura junto a una con textura** en la misma partida. Se espera que cada
   una se dibuje a su manera y que la de vóxel conserve sus tacos (R002-T042).

## Decisiones de este plan

Las de la spec, D105 a D115. Las que fija este plan para el constructor:

| Valor | Cuánto | Dónde |
|---|---|---|
| Celdas de la rejilla en el lado más largo de `size` | 128 | `fiche.CELLS_LONG` |
| `triangles` de una ficha | entero de 500 a 8.000 | `fiche.MIN_TRIS`, `checks.MAX_TRIS_NEAR` |
| Tope de cada malla lejana | 1.000 | `checks.MAX_TRIS_FAR` |
| Techo de cada malla lejana | `min(1000, max(200, triangles // 5))` | `reduce.far_budget` |
| Mínimo de triángulos de una pieza | 24 | `reduce.MIN_PIECE_TRIS` |
| Vértices que se llevan a la superficie | los que están a 1,75 celdas o menos de ella | `smooth.NEAR` |
| Pasadas y paso máximo al llevarlos | 4 pasadas, 0,8 celdas cada una | `smooth.PASSES`, `smooth.STEP` |
| Alisado antes de reducir | modificador Smooth, factor 0,5, 4 repeticiones | `bpy_reduce.py` |
| Marca del estilo en `identity.json` | `"style": "lowpoly"`; sin ella, es del estilo anterior | `checks.STYLE` |

## Estructura de archivos

| Archivo | Qué hace tras el cambio |
|---|---|
| `creatures/gen/fiche.py` | Lee `triangles` y `tip`; calcula la celda; un material es un solo color |
| `creatures/gen/sculpt.py` | Distancia de la cápsula que se afila; `field()` da la distancia en cualquier punto |
| `creatures/gen/paint.py` | El índice del material de cada celda, sin tonos |
| `creatures/gen/smooth.py` | **Nuevo.** De la rejilla y una máscara, una malla cerrada con lo de fuera alisado |
| `creatures/gen/bones.py` | Una pieza lisa por hueso, con el mismo reparto de celdas de hoy |
| `creatures/gen/reduce.py` | **Nuevo.** Reparte el techo, lanza Blender, guarda y lee las mallas reducidas |
| `creatures/gen/bpy_reduce.py` | **Nuevo.** Dentro de Blender: alisa, reduce y devuelve cada malla con caras planas |
| `creatures/gen/pipeline.py` | `Build` lleva las piezas lisas sin reducir |
| `creatures/gen/checks.py` | Topes nuevos, sin `detail`; identidad sin triángulos; las aprobadas del estilo anterior |
| `creatures/gen/preview.py`, `bpy_preview.py`, `sheet.py` | Pintan las mallas reducidas, sin tacos |
| `creatures/gen/bpy_export.py`, `luau.py`, `cli.py` | Trabajan con las mallas guardadas |
| `creatures/gen/mesh.py` | Se queda con `Mesh`, `EmptyPiece` y `triangle_count`; `build` y sus ayudantes se borran |
| `creatures/gen/stud.py`, `creatures/assets/` | Se borran: ya no hay textura de taco |
| `src/client/Controllers/BeastView/CreatureTemplates.luau` | No pone textura a una criatura que no la trae |

---

### R002-T034 · Plan del cambio a low poly

- [x] Este documento, `spec.md` versión 3, las decisiones D105 a D115, `creatures/rules.md`, la
  línea de la Snorehorn en el bestiario, y `tasks.json` y `tasks.md` en su versión 5.
- [x] Linear: hito `002·S3`, una issue por tarea nueva (ver «Linear»).

### R002-T035 · Prueba P4: uniones, caras planas y color sin textura

- **Depende de:** R002-T034 · **Aprobación:** no hace falta; la subida de prueba la autoriza D115.
- **Archivos:** crear `specs/002-generador-de-criaturas/trials/P4-low-poly/P4-low-poly.md` y
  `trials/P4-low-poly/pieces.py`; nada de `creatures/gen/`.

Es una prueba de usar y tirar: sin pruebas automáticas ni revisión de código. Contesta a tres
preguntas antes de construir el resto.

- [ ] **Paso 1:** `pieces.py`, sobre `styles_build.py` y `lowpoly_proposals.py` de la misma
  carpeta: del diseño C con el cuerno `h2`, saca cuatro mallas cerradas (`Body`, `Head`, `LegFL`,
  `Horn`) con el reparto de celdas de `gen/bones.py` (las de su hueso más las ocultas a `joint`
  studs del pivote), con solo los vértices de fuera llevados a la superficie, reducidas en
  Blender a 1.400, 500, 250 y 150 triángulos, con caras planas y vértices propios por cara, y
  las exporta a un `.glb` con el color en los vértices y sin textura.
- [ ] **Paso 2:** con la skill `rbx-import-asset`, subir el `.glb` al laboratorio «DWTB Creature
  Lab» (`creator.groupId` 592844336) e insertarlo.
- [ ] **Paso 3:** en Studio, sin textura y con `SmoothPlastic`: capturas en reposo, con la pata
  girada 38° hacia delante y hacia atrás, y con la cabeza girada 48° hacia abajo y 14° a un lado,
  a 12 y a 40 studs de la cámara.
- [ ] **Paso 4:** escribir `P4-low-poly.md` con las tres respuestas y sus capturas:
  1. ¿Se ve limpia la unión entre piezas en reposo y al girar? (sin huecos ni cortes planos)
  2. ¿Roblox respeta las caras planas y el color de los vértices sin textura?
  3. ¿Cuánto tarda la reducción de las cuatro piezas?
- [ ] **Paso 5: commit.** Si alguna respuesta es «no», parar aquí y contárselo al usuario con las
  capturas (D115). R002-T036 no empieza hasta que las tres sean «sí».

### R002-T036 · La ficha: techo de triángulos, cápsula que se afila y celda calculada

- **Depende de:** R002-T035
- **Archivos:** modificar `creatures/gen/fiche.py`, `sculpt.py`, `paint.py`, `clips.py`
  (`lowest`), `creatures/tests/helpers.py`, `test_fiche.py`, `test_sculpt.py`, `test_paint.py`,
  `test_clips.py`.

**Interfaces (produce):**

```python
# fiche.py
CELLS_LONG = 128                      # las pruebas lo bajan a 16 en helpers.py
MIN_TRIS = 500
Fiche.triangles: int                  # clave `triangles`, obligatoria, de MIN_TRIS a 8000
Fiche.studs_per_brick: float          # se conserva el nombre: max(size) / CELLS_LONG, ya no se lee
Volume.tip: float | None              # clave `tip`: el radio en `b` de una cápsula; None si no se afila
Material(name, main, glow)            # sin `light` ni `shade`; MAX_COLORS cuenta materiales
# sculpt.py
def field(fiche: Fiche, points: np.ndarray, pose: dict[str, np.ndarray] | None = None) -> np.ndarray
# paint.py
def paint(fiche: Fiche, made: Sculpt) -> tuple[np.ndarray, tuple[RGB, ...]]   # un color por material
```

- [ ] **Paso 1: pruebas que fallan.**

```
creatures/tests/test_fiche.py
  test_a_fiche_says_its_triangles                    # VALID con triangles = 1500 -> fiche.triangles == 1500
  test_triangles_out_of_range_are_refused            # 499 y 8001 -> FicheError con field "triangles"
  test_the_cell_comes_from_the_longest_side          # size [2, 2, 3], CELLS_LONG 16 -> 3 / 16
  test_a_fiche_of_the_voxel_style_is_named           # con studs_per_brick -> FicheError, field
                                                     # "studs_per_brick", mensaje con "voxel style"
  test_a_capsule_may_taper                           # tip = 0.05 -> volume.tip == 0.05
  test_a_tip_needs_a_capsule_and_a_size              # tip en un elipsoide, tip = 0 y tip = -1 -> FicheError
  test_a_material_is_one_colour                      # light o shade en la ficha -> FicheError "is not a key"
creatures/tests/test_sculpt.py
  test_a_tapered_capsule_is_thinner_at_its_tip       # cápsula de (0,0,0) a (0,2,0), radio 0.5, tip 0.1:
                                                     # field < 0 en (0.4, 0, 0) y > 0 en (0.4, 2, 0)
  test_the_field_is_under_zero_inside_and_over_outside
  test_the_field_follows_a_posed_bone                # con la cabeza girada 90°, un punto que era de
                                                     # la cabeza deja de estar dentro
creatures/tests/test_paint.py
  test_every_brick_wears_the_colour_of_its_material  # sin tonos: la paleta tiene un color por material en uso
creatures/tests/test_clips.py
  test_the_lowest_point_counts_the_tip_of_a_tapered_capsule
```

- [ ] **Paso 2:** correrlas y verlas fallar.
- [ ] **Paso 3: implementar.** La distancia de la cápsula que se afila es la del cono redondeado;
  está en `_distance` de `trials/P4-low-poly/lowpoly_proposals.py`. `sculpt()` pasa a usar
  `field()`. `helpers.VALID` cambia `studs_per_brick = 0.25` por `triangles = 800` y
  `helpers.py` pone `fiche.CELLS_LONG = 16`.
- [ ] **Paso 4:** la suite entera en verde. Las pruebas de `test_mesh.py`, `test_checks.py`,
  `test_preview.py` y `test_cli.py` que dependan de tonos o de `studs_per_brick` se adaptan aquí
  solo en lo que este cambio rompe.
- [ ] **Paso 5: commit.**

### R002-T037 · Piezas lisas

- **Depende de:** R002-T036
- **Archivos:** crear `creatures/gen/smooth.py` y `creatures/tests/test_smooth.py`; modificar
  `bones.py`, `pipeline.py`, `mesh.py`, `test_bones.py`, `test_mesh.py`.

**Interfaces (produce):**

```python
# smooth.py
NEAR, PASSES, STEP = 1.75, 4, 0.8                    # en celdas
@dataclass(frozen=True)
class Shell:
    positions: np.ndarray    # (n, 3) float32, studs desde el origen de la ficha; vértices compartidos
    triangles: np.ndarray    # (m, 3) uint32, hacia fuera
    colors: np.ndarray       # (m, 3) uint8, el color de cada cara
    outer: np.ndarray        # (m,) bool: la cara es de la piel de la criatura, no de un corte interior
def shell(fiche: Fiche, grid: Grid, mask: np.ndarray, pose: dict[str, np.ndarray] | None = None) -> Shell
def area(made: Shell) -> float                       # la superficie de sus caras de fuera, en studs²
# bones.py
Piece.shell: Shell           # sustituye a Piece.mesh; sus posiciones, desde el pivote del hueso
# pipeline.py
Build.far_sleep: Shell; Build.far_stand: Shell       # la criatura entera, en su pose
FAR_COARSE = 2               # se conserva: la rejilla lejana, con celdas del doble
```

- [ ] **Paso 1: pruebas que fallan.**

```
creatures/tests/test_smooth.py
  test_a_shell_is_closed                             # cada arista la comparten exactamente dos caras
  test_its_faces_look_outwards                       # el volumen firmado de la malla es positivo
  test_the_outside_lies_on_the_smooth_surface        # una esfera de radio 1: cada vértice de fuera
                                                     # a menos de 0.25 celdas de distancia 1 del centro
  test_an_inner_cut_stays_where_the_grid_put_it      # media esfera por máscara: los vértices del corte
                                                     # siguen en el plano de la rejilla
  test_every_face_wears_the_colour_of_its_cell
  test_the_shell_of_no_cells_is_an_empty_piece       # mesh.EmptyPiece
creatures/tests/test_bones.py
  test_a_piece_carries_the_ball_of_its_joint         # la existente, sobre Piece.shell
creatures/tests/test_checks.py
  test_a_build_has_the_grid_the_pieces_the_far_meshes_and_the_clips   # ahora con Shell
```

- [ ] **Paso 2:** verlas fallar.
- [ ] **Paso 3: implementar.** Una cara por cada cara de celda de la máscara que da a una celda
  fuera de ella; es de fuera (`outer`) si esa celda vecina está vacía en la rejilla entera.
  Los vértices que se mueven son los que tocan una cara de fuera y están a `NEAR` celdas o menos
  de la superficie: en cada pasada, `p -= f·∇f / |∇f|²`, con el paso recortado a `STEP` celdas.
  El gradiente, por diferencias centrales de media celda. El código de partida es `brick_faces` y
  `rounded` de `trials/P4-low-poly/styles_build.py`. Se borran `mesh.build`, `_faces` y
  `_rectangles` con sus pruebas.
- [ ] **Paso 4:** suite en verde. **Paso 5: commit.**

### R002-T038 · Reducción con Blender

- **Depende de:** R002-T037
- **Archivos:** crear `creatures/gen/reduce.py`, `bpy_reduce.py` y
  `creatures/tests/test_reduce.py`.

**Interfaces (produce):**

```python
# reduce.py
MIN_PIECE_TRIS = 24
FILE = "reduced.npz"
@dataclass(frozen=True)
class Reduced:
    pieces: dict[str, mesh.Mesh]     # por nombre de hueso; posiciones desde su pivote; tres vértices
                                     # por triángulo, con la normal de su cara y el color de su cara
    far_sleep: mesh.Mesh             # posiciones desde el origen de la ficha
    far_stand: mesh.Mesh
def budgets(build: Build) -> dict[str, int]      # por pieza, a partes de smooth.area; suma <= fiche.triangles
def far_budget(fiche: Fiche) -> int              # min(1000, max(200, fiche.triangles // 5))
def reduce(build: Build) -> Reduced              # una sola corrida de Blender; BlenderFailed si falla
def save(made: Reduced, path: Path) -> None
def load(path: Path) -> Reduced
```

`mesh.Mesh.uvs` va a ceros en estas mallas.

- [ ] **Paso 1: pruebas que fallan.**

```
creatures/tests/test_reduce.py
  test_the_budgets_add_up_to_no_more_than_the_ceiling
  test_a_tiny_piece_gets_the_minimum                 # una pieza de área casi nula -> MIN_PIECE_TRIS
  test_a_bigger_piece_gets_a_bigger_share
  test_the_far_budget_is_a_fifth_between_200_and_1000   # 800 -> 200, 3000 -> 600, 8000 -> 1000
  test_saved_meshes_load_the_same
  # las que siguen se saltan sin Blender
  test_every_piece_comes_back_at_or_under_its_budget
  test_the_whole_creature_is_at_or_under_its_ceiling
  test_every_triangle_has_its_own_vertices_and_one_normal   # len(positions) == 3 * len(triangles)
  test_every_triangle_is_of_one_colour_of_the_palette
  test_a_piece_keeps_its_box                         # la caja de la malla reducida, a menos de dos
                                                     # celdas de la de su Shell
```

- [ ] **Paso 2:** verlas fallar.
- [ ] **Paso 3: implementar.** `bpy_reduce.py` recibe un `.npz` con las `Shell` y un `.json` con
  el techo de cada una y escribe otro `.npz`. Por malla: color por esquina, modificador Smooth
  (factor 0,5, 4 repeticiones), Decimate en modo COLLAPSE con `ratio = techo / triángulos`,
  triangular, y si aún pasa del techo, otra pasada con la razón justa. Cada triángulo sale con
  sus tres vértices, la normal de su cara y un solo color: el de la paleta más cercano al de su
  primera esquina. Sigue el patrón de `blender.run` y acaba en `GEN_OK`.
- [ ] **Paso 4:** suite en verde. **Paso 5: commit.**

### R002-T039 · Comprobaciones e identidad

- **Depende de:** R002-T038
- **Archivos:** modificar `creatures/gen/checks.py`, `creatures/tests/test_checks.py`,
  `helpers.py`.

**Interfaces (produce):**

```python
# checks.py
MAX_TRIS_NEAR, MAX_TRIS_FAR = 8000, 1000
STYLE = "lowpoly"
def check(build: Build, reduced: Reduced) -> list[Problem]
def identity(build: Build) -> str                    # de la ficha esculpida; no mira `reduced`
def regressions(approved: Path, fichas: Path) -> tuple[list[str], list[str]]   # (cambiadas, pendientes de rehacer)
```

- [ ] **Paso 1: pruebas que fallan.**

```
creatures/tests/test_checks.py
  test_a_creature_over_its_own_ceiling_is_a_problem  # regla "triangles_near", con su cifra y su techo
  test_a_creature_over_the_cap_is_a_problem          # MAX_TRIS_NEAR
  test_a_heavy_far_mesh_is_a_problem                 # regla "triangles_far", contra far_budget
  test_there_is_no_floor_of_bricks                   # ninguna regla "detail"
  test_identity_does_not_change_with_the_reduced_meshes
  test_identity_changes_with_the_ceiling_of_triangles
  test_identity_changes_with_a_tip
  test_an_approved_creature_of_the_voxel_style_is_pending   # identity.json sin "style": va a la
                                                     # segunda lista y no a la primera, aunque su
                                                     # ficha no cargue
  test_a_changed_approved_creature_is_named          # la existente, con "style": "lowpoly"
```

- [ ] **Paso 2:** verlas fallar.
- [ ] **Paso 3: implementar.** Las reglas de proporción, tamaño y suelo se miden sobre la rejilla
  y sobre `build.far_sleep`, como hoy. La identidad alimenta ficha, rejilla, huesos, `triangles`
  y animaciones; deja fuera los recuentos de triángulos. Se quita `helpers.checks.MIN_BRICKS_LONG`.
- [ ] **Paso 4:** suite en verde. **Paso 5: commit.**

### R002-T040 · Lámina y GIF sin tacos

- **Depende de:** R002-T039
- **Archivos:** modificar `creatures/gen/preview.py`, `bpy_preview.py`; borrar `stud.py`,
  `creatures/assets/` y lo que los prueba; `creatures/tests/test_preview.py`.

**Interfaces (produce):**

```python
# preview.py
def job(build: Build, reduced: Reduced, frames: Path, grey: bool, size: int) -> dict   # sin "tile"
def render(build: Build, reduced: Reduced, outdir: Path, grey: bool = False, size: int = 768,
           title: str | None = None) -> Preview
```

- [ ] **Paso 1: pruebas que fallan.**

```
creatures/tests/test_preview.py
  test_a_job_names_no_stud_tile
  test_the_pieces_painted_are_the_reduced_ones       # el .npz del trabajo lleva las posiciones de `reduced`
  test_the_sheet_says_the_triangles_and_the_ceiling  # "2.940 de 3.000 triángulos de cerca"
  test_a_silhouette_is_a_sheet_and_a_turn            # la existente (con Blender)
```

- [ ] **Paso 2:** verlas fallar.
- [ ] **Paso 3: implementar.** En `bpy_preview.py` un solo material: el color del vértice, sin
  imagen; el de las piezas que brillan emite ese color. Caras planas. La segunda línea de la
  lámina pasa a `<n> de <techo> triángulos de cerca · <n> de lejos · <n> piezas · <n> colores`;
  la primera deja de nombrar el ladrillo.
- [ ] **Paso 4:** suite en verde. **Paso 5: commit.**

### R002-T041 · Órdenes, exportación y módulos de datos

- **Depende de:** R002-T040
- **Archivos:** modificar `creatures/gen/cli.py`, `bpy_export.py`, `luau.py`,
  `creatures/tests/test_cli.py`, `test_luau.py`.

**Interfaces (produce):**

```python
# luau.py
def data_module(build: Build, reduced: Reduced, assets: dict) -> str   # assets["texture"] es opcional
```

Qué hace cada orden:

| Orden | Mallas que usa | Se niega si |
|---|---|---|
| `check` | reduce ahora | falta Blender |
| `silhouette`, `preview` | reduce ahora y las guarda como `reduced.npz` en la carpeta de la versión; `identity.json` lleva `"style": "lowpoly"` | hay problemas o falta Blender |
| `approve` | copia la carpeta, con `reduced.npz` | como hoy |
| `export` | `approved/<id>/reduced.npz` | no existe, o la identidad de `approved/<id>/identity.json` no es la de la ficha |
| `luau` | `approved/<id>/reduced.npz` | lo mismo, o la criatura está aprobada en el estilo anterior |

- [ ] **Paso 1: pruebas que fallan.**

```
creatures/tests/test_cli.py
  test_check_without_blender_says_so_in_a_line       # find_blender lanza BlenderNotFound -> salida 1,
                                                     # una línea con "Blender", sin traza
  test_a_painted_version_keeps_its_reduced_meshes    # vNN/reduced.npz existe; identity.json con el estilo
  test_approve_keeps_the_reduced_meshes
  test_export_uses_the_approved_meshes               # no llama a reduce.reduce
  test_export_refuses_without_approved_meshes        # una línea que nombra reduced.npz
  test_export_refuses_meshes_of_another_fiche
  test_luau_refuses_a_creature_of_the_voxel_style    # una línea con "voxel style"
  test_check_all_names_the_pending_ones_and_passes   # salida 0, "pending its low poly version"
creatures/tests/test_luau.py
  test_a_creature_without_a_texture_has_an_empty_texture_id   # assets sin "texture" -> TextureId = ""
  test_the_boxes_are_of_the_reduced_meshes
```

- [ ] **Paso 2:** verlas fallar.
- [ ] **Paso 3: implementar.** `bpy_export.py` pierde el tercer argumento y la imagen: un
  material con el color del vértice. El resto de lo que dice su cabecera (media vuelta, colores
  sin gamma) no cambia. `luau` sigue escribiendo el índice con toda carpeta de `approved/` que
  tenga `assets.json`.
- [ ] **Paso 4:** suite en verde, y `py -m gen check meadow_rare` corre de principio a fin.
- [ ] **Paso 5: commit.**

### R002-T042 · El juego dibuja una criatura sin textura

- **Depende de:** R002-T035 (no espera al generador)
- **Archivos:** modificar `src/client/Controllers/BeastView/CreatureTemplates.luau` y
  `tests/client/Controllers/BeastView/CreatureTemplates.spec.luau`.

- [ ] **Paso 1: pruebas que fallan.**

```
tests/client/Controllers/BeastView/CreatureTemplates.spec.luau
  "leaves a creature without a texture untextured"   -- TextureId = "" -> la pieza queda con TextureID ""
  "keeps the stud texture of a creature that has one" -- la de hoy, junto a la anterior en la misma prueba
```

- [ ] **Paso 2:** `jest-roblox --testPathPattern CreatureTemplates` y verlas fallar.
- [ ] **Paso 3: implementar.** Solo se asigna `TextureID` cuando `creature.TextureId ~= ""`. El
  comentario de `templateOf` deja de dar por hecho la textura.
- [ ] **Paso 4:** `lune run tools/check` completo. **Paso 5: commit.**

### R002-T043 · README y skill al día

- **Depende de:** R002-T041
- **Archivos:** modificar `creatures/README.md` y `.claude/skills/creature-generator/SKILL.md`.

- [ ] **Paso 1:** README: qué hace falta, las órdenes (con la tabla de R002-T041), la ficha
  (`triangles`, `tip`, sin `studs_per_brick`, materiales de un color), la subida (sin textura:
  `assets.json` lleva solo `meshes`) y las carpetas.
- [ ] **Paso 2:** la skill, con `superpowers:writing-skills`: lo que dice de ladrillos y láminas,
  y una fila en «Errores frecuentes»: enseñar una criatura cuyo cuerno, púas o colmillos acaban
  romos.
- [ ] **Paso 3:** `node C:\Users\xkodi\agent-kit\scripts\check-agent-refs.mjs` si existe, sin
  enlaces rotos. **Paso 4: commit.**

### R002-T024 · Snorehorn (cambia)

- **Depende de:** R002-T041 y R002-T042 · **Aprobación:** del usuario, segunda y tercera puerta.
- **Archivos:** `creatures/fichas/meadow_rare.toml`, `creatures/approved/meadow_rare/`,
  `src/shared/Config/Creatures/`, `creatures/rounds.md`.

Con la skill `creature-generator`. Su línea del bestiario ya está al día.

- [ ] **Paso 1:** la ficha, sobre la que hay: `triangles = 3000`; los volúmenes de `design_c`
  (`trials/P4-low-poly/lowpoly_proposals.py`) y el cuerno `h2` (`horn_options.py`), con `tip` en
  cuerno, púas, colmillos, orejas y barba; dentro de 2,9 × 4,5 × 6,5 studs.
- [ ] **Paso 2:** la postura de dormir de bruces (D107): `[sleep_pose]` con la cabeza hacia abajo
  y la grupa algo levantada, hasta que la punta del cuerno sea el punto más bajo y el hocico no
  entre en el pecho. Si no queda bien, proponerle al usuario otra postura antes de enseñar nada.
- [ ] **Paso 3: segunda puerta.** Silueta y vuelta dormida, junto a la fila C de
  `lowpoly_proposals.png` y la fila 2 de `horn_options.png`.
- [ ] **Paso 4: tercera puerta.** Color y animaciones, y una captura dentro del juego antes de
  darla por buena.
- [ ] **Paso 5:** `approve`, `export`, subida, `luau`, `lune run tools/check`, verla en Studio.
  Sus mutaciones y tamaños tendrán puerta propia con R002-T021 y R002-T022, como la Dandy Dozer
  (D102).

### R002-T044 · Meadow Snoozer en low poly · R002-T045 · Dandy Dozer en low poly

- **Dependen de:** R002-T024 · **Aprobación:** del usuario, segunda y tercera puerta de cada una.
- **Archivos:** `creatures/fichas/meadow_common.toml`, `meadow_uncommon.toml`,
  `creatures/approved/<id>/`, `src/shared/Config/Creatures/`, `creatures/rounds.md`.

Pueden ir a la vez (D46). Cada una, con la skill `creature-generator`:

- [ ] **Paso 1:** la ficha al formato nuevo: `triangles = 2000` (Snoozer) y `2500` (Dandy Dozer),
  sin `studs_per_brick`, materiales de un color, y `tip` donde algo acababa romo (las cerdas y
  las garras de la Snoozer; la cornamenta, los penachos y las orejas de la Dandy Dozer).
  Anatomía, huesos y postura no cambian.
- [ ] **Paso 2: segunda puerta**, junto a su silueta aprobada en vóxel.
- [ ] **Paso 3: tercera puerta**, con una captura dentro del juego.
- [ ] **Paso 4:** `approve`, `export`, subida, `luau`, `lune run tools/check`. Su recurso de vóxel
  deja de usarse; se anota en `decisions.md` el recurso nuevo.

## Lo que cambia en las tareas que ya existían

- **R002-T021 (mutaciones) y R002-T022 (tamaños):** pasan a depender también de R002-T041. Su
  diseño no cambia; donde `plan-s3.md` dice «mallas propias», son mallas reducidas propias.
- **R002-T025 (Thundernap):** depende de R002-T041. `triangles = 4000`.
- **R002-T026 y R002-T027:** dependen además de R002-T044 y R002-T045.
- **D95** (el ladrillo crece con la bestia) queda sin efecto.

## Orden y paralelismo

`T035` primero y sola. Después, `T036 → T037 → T038 → T039 → T040 → T041` en fila: cada una usa
lo que produce la anterior. `T042` puede ir a la vez que cualquiera de ellas: toca solo Luau.
`T043` tras `T041`. `T024` cuando estén `T041` y `T042`; después `T044 ‖ T045`, y a la vez que
ellas `T021`, `T022` y `T025`.

## Linear

Hito `002·S3 Las cuatro de Meadow`, subido y leído de vuelta el 2026-12-19. Issues en Backlog y
sin asignar, con sus dependencias como bloqueos:

| Tarea | Issue | | Tarea | Issue |
|---|---|---|---|---|
| R002-T034 | DESA-384 (Done) | | R002-T040 | DESA-390 |
| R002-T035 | DESA-385 (In Progress) | | R002-T041 | DESA-391 |
| R002-T036 | DESA-386 | | R002-T042 | DESA-392 |
| R002-T037 | DESA-387 | | R002-T043 | DESA-393 |
| R002-T038 | DESA-388 | | R002-T044 | DESA-394 |
| R002-T039 | DESA-389 | | R002-T045 | DESA-395 |

Actualizadas: DESA-374 (R002-T024, In Progress, descripción y bloqueos nuevos) y los bloqueos de
DESA-371, DESA-372, DESA-375 y DESA-376. La descripción sigue el formato de DESA-373.

## Autorrevisión de writing-plans

- **Cobertura.** Estilo y color (D105, D108): T037, T038, T040. Para todas (D106): T044, T045.
  Snorehorn (D107): T024. Techos (D109): T036, T038, T039. Enfoque y Blender (D110): T037, T038,
  T041. Ficha (D111): T036. Identidad y mallas guardadas (D112): T039, T041. Transición (D113):
  T039, T041, T042. Regla «Mucho detalle» (D114): hecha con este plan, y T039 quita `detail`.
  Prueba P4 (D115): T035. El juego sin textura: T042. Documentos: T034, T043.
- **Fuera de este plan.** Mutaciones, tamaños, Thundernap y Meadow entero en el juego: siguen en
  `plan-s3.md`. Medir en un teléfono: sigue pendiente desde D67.
- **Review Focus.** Línea 1 en T036; 2 en T038; 3 y 4 en T041; 5 en T042.
- **Tipos.** `Shell` (T037) entra en `reduce` (T038); `Reduced` (T038) entra en `check` (T039),
  `render` (T040) y `data_module` (T041). `regressions` devuelve dos listas desde T039 y `cli` las
  usa en T041.
