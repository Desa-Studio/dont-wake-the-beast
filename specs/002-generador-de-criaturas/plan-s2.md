# Plan de implementación · Generador de criaturas · Hito S2 · Meadow Snoozer

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que la Meadow Snoozer salga entera de su ficha con un comando, pase sus tres puertas con
el usuario y se vea dormida dentro del juego.

**Architecture:** la ficha describe la criatura con volúmenes redondeados. El núcleo de Python los
convierte en ladrillos, les da color, los reparte entre huesos y saca piezas rígidas y animaciones
como datos. Blender solo exporta las mallas y pinta las vistas. En el juego, el servidor crea una
plantilla por pieza y el cliente la clona y la mueve con los datos.

**Tech Stack:** Python 3.14 (numpy, Pillow, `tomllib`, `unittest`), Blender 5.2 sin interfaz,
Luau estricto, MCP de Studio para subir las mallas.

**Spec:** [spec.md](spec.md), [decisions.md](decisions.md) (D01 a D82) y el
[ensayo P2](trials/P2-camino-a-roblox.md). El plan general está en [plan.md](plan.md).

## Global Constraints

Valen las de `plan.md`. Además, de lo medido y decidido en S1:

- Topes de partida, sin medir (D67, D73, D91): hasta 8 huesos y 2 piezas que brillan por criatura;
  16.000 triángulos de cerca y 2.500 en cada malla lejana (eran 5.000 y 2.000 hasta D91); al menos
  50 ladrillos en el lado más largo; 16 colores; 40 criaturas animadas a la vez.
- Una unidad del archivo de mallas es un stud. El color de los vértices se guarda sin gamma y el
  modelo se exporta girado media vuelta (D72). Eso ya lo hace `gen/bpy_export.py`.
- Un taco por ladrillo (D74). La textura de taco es blanca y solo oscurece.
- Las mallas se suben al grupo `592844336` desde el laboratorio «DWTB Creature Lab», con
  `creator.groupId` (D71).
- Nada de una criatura se sube a Roblox antes de su tercera puerta (D24).
- Pruebas de Python: `py -m unittest discover -s creatures/tests -t creatures -v`, lanzado desde la
  raíz del repositorio. Las que usan Blender llevan `@unittest.skipUnless(blender_available(), …)`.
- Lo que entra en `src/` y `tests/` pasa `lune run tools/check` completo.

## Review Focus

1. **Ficha con valores imposibles** (tamaño 0, hueso desconocido, forma de cuerpo sin sus huesos,
   más de 16 colores). Se espera un `FicheError` que nombre el campo (R002-T008).
2. **Ladrillos sueltos.** Se espera que se eliminen y que el resultado diga cuántos (R002-T009).
3. **Criatura por encima de un tope.** Se espera un rechazo con la cifra y el tope antes de pintar
   ninguna imagen (R002-T014).
4. **Un cambio del generador altera una criatura aprobada.** Se espera que `check` falle
   nombrando la criatura (R002-T014).
5. **Una malla de la criatura no carga en el juego** (moderación, permisos, sin red). Se espera
   que esa especie se dibuje con sus bloques de siempre y que el servidor lo registre, sin errores
   en el cliente (R002-T016).

## Estructura de archivos

| Ruta | Responsabilidad |
|---|---|
| `creatures/gen/fiche.py` | Cargar y validar una ficha |
| `creatures/gen/sculpt.py` | De volúmenes a ladrillos |
| `creatures/gen/paint.py` | Color de cada ladrillo |
| `creatures/gen/bones.py` | Hueso de cada ladrillo y piezas |
| `creatures/gen/clips.py` | Posturas y animaciones como datos |
| `creatures/gen/checks.py` | Reglas medibles, topes e identidad |
| `creatures/gen/pipeline.py` | De la ficha al resultado completo |
| `creatures/gen/bpy_preview.py`, `preview.py`, `sheet.py` | Vistas, lámina y GIF |
| `creatures/gen/luau.py`, `cli.py`, `__main__.py` | Módulos del juego y línea de órdenes |
| `creatures/fichas/meadow_common.toml` | Ficha de la Meadow Snoozer |
| `creatures/approved/<id>/` | Lo aprobado: lámina, GIF, retrato, `identity.json`, `assets.json` |
| `creatures/rules.md`, `creatures/rounds.md` | Reglas de aspecto vigentes y registro de rondas |
| `src/shared/Types/Creature.luau` | Tipos de los datos de una criatura |
| `src/shared/Config/Creatures/` | Un módulo de datos por criatura y su índice, generados |
| `src/shared/Rules/CreaturePose.luau` | Pose de un instante, pura |
| `src/server/Services/CreatureTemplates.luau` | Crea las plantillas de las piezas |
| `src/client/Controllers/CreatureView/` | Dibuja, anima y cambia de nivel |
| `.claude/skills/creature-generator/SKILL.md` | La skill |

Ejes y unidades, como en `plan.md`: x a la derecha, y hacia arriba, z hacia atrás; el frente es
−z. El lado izquierdo de la criatura es −x. Las medidas de la ficha van en studs, con el origen en
el suelo, bajo el centro del cuerpo.

## Decisiones de este plan

Son del constructor y están en `decisions.md`:

| Decisión | Resumen |
|---|---|
| D73 | El tope de 8 es de huesos. Lo que brilla va en piezas aparte, hasta 2 (ojos y rasgo) |
| D74 | Un taco por ladrillo |
| D75 | Ficha en TOML: volúmenes (`ellipsoid`, `capsule`, `box`) que se funden, con espejo y con volúmenes que solo pintan |
| D76 | El nivel lejano se esculpe de nuevo, con ladrillos del doble, en dos poses fijas: dormida y de pie |
| D77 | Las animaciones se exportan con una clave cada 1/15 s y el cliente interpola; los GIF van a 15 por segundo |
| D78 | En S2 solo se anima el cuadrúpedo; las otras tres formas se validan y se animan con su primera criatura |
| D79 | El servidor crea las plantillas de las piezas y el cliente las clona; si una falla, la especie se dibuja con bloques |
| D80 | La subida la hace el agente con el MCP de Studio; los identificadores vuelven a `assets.json` |
| D81 | La burbuja del ronquido es una sola pieza del cliente que cambia de tamaño; los ojos son una pieza que se oculta dormida |
| D82 | En S2 se animan las bestias sueltas en el mundo; en brazos y en el corral se ven en pose fija |

---

### R002-T006 · Plan detallado de S2

- [x] Este documento, las decisiones D73 a D82, `tasks.json` y `tasks.md` en su versión 2, y Linear.

### R002-T007 · Bestiario de las 15 especies

- **Depende de:** R002-T006 · **Aprobación:** del usuario (primera puerta de las quince).
- **Archivos:** crear `specs/002-generador-de-criaturas/bestiario.md`.

- [ ] **Paso 1:** escribir una línea por especie: qué es, forma de cuerpo, rasgos, qué brilla, cómo
  duerme y tamaño frente a un personaje (5 studs). Los nombres que ya existen no cambian (D22);
  los de Canyon y los de las tres Legendary se proponen.
- [ ] **Paso 2:** comprobar contra la spec: un solo rasgo que brilla (D14), nada tierno (D01),
  tema del bioma (D27), tamaño creciente con la rareza (D15), una de las cuatro posturas (D30).
- [ ] **Paso 3:** enseñarlo al usuario y esperar. Cada corrección se aplica y se anota en
  `creatures/rounds.md` cuando exista (R002-T017); hasta entonces, al pie del bestiario.
- [ ] **Paso 4: commit** `docs(002): bestiario de las 15 especies (R002-T007)`.

### R002-T008 · Ficha: formato, carga y validación

- **Depende de:** R002-T006
- **Archivos:** crear `creatures/gen/fiche.py`, `creatures/fichas/meadow_common.toml`,
  `creatures/tests/test_fiche.py`.

**Interfaces (produce):**

```python
PLANS: dict[str, tuple[str, ...]]   # huesos obligatorios de cada forma de cuerpo
# "quadruped": ("Body", "Head", "LegFL", "LegFR", "LegBL", "LegBR")
# "biped": ("Body", "Head", "ArmL", "ArmR", "LegL", "LegR")
# "crawler": ("Body", "Head", "Tail")        "mass": ("Body",)
POSTURES = ("curl", "belly_up", "head_on_paws", "standing")
SHAPES = ("ellipsoid", "capsule", "box")
MAX_BONES, MAX_GLOW, MAX_COLORS = 8, 2, 16

class FicheError(ValueError):       # .field: la ruta del campo, p. ej. "volume[3].bone"
@dataclass(frozen=True) class Material: name: str; light: RGB; main: RGB; shade: RGB; glow: bool
@dataclass(frozen=True) class Bone: name: str; parent: str | None; pivot: Vec3; glow: bool
@dataclass(frozen=True) class Volume:
    name: str; bone: str; shape: str; a: Vec3; b: Vec3 | None; radii: Vec3
    material: str; blend: float; cut: bool; paint: bool
@dataclass(frozen=True) class Fiche:
    id: str; name: str; plan: str; studs_per_brick: float; size: Vec3; body: Vec3; sleep: str
    materials: tuple[Material, ...]; bones: tuple[Bone, ...]; volumes: tuple[Volume, ...]
    points: dict[str, tuple[str, Vec3]]   # "snout" -> (hueso, punto)
    joint_overlap: int                    # 0 o 1 capas repetidas en cada articulación (D66)
def load(path: Path) -> Fiche
```

Reglas de carga:
- Un hueso o un volumen con `mirror = true` se desdobla en dos: el nombre acabado en `L` con su x
  tal cual y el acabado en `R` con la x cambiada de signo. Un volumen espejado va al hueso del
  mismo lado si existe, y si no, al hueso tal cual.
- En un material, `light` y `shade` son opcionales: sin ellos se calculan de `main` (un 12 % más
  claro y un 25 % más oscuro). Un material con `glow = true` tiene un solo color.
- `capsule` usa `a`, `b` y `radii[0]`; las otras, `a` como centro y `radii` como semiejes. En
  `box`, `blend` redondea las esquinas.

- [ ] **Paso 1: pruebas que fallan**, en `test_fiche.py` (cada ficha de prueba se escribe en un
  directorio temporal con un ayudante `write(tmp, text)`):

```python
def test_the_snoozer_fiche_loads(self):
    f = fiche.load(FICHAS / "meadow_common.toml")
    self.assertEqual((f.id, f.name, f.plan), ("meadow_common", "Meadow Snoozer", "quadruped"))
    self.assertIn(f.sleep, fiche.POSTURES)
def test_a_mirrored_bone_becomes_left_and_right(self):      # LegF -> LegFL (x < 0) y LegFR (x > 0)
def test_a_material_without_tones_derives_them(self):       # light más claro y shade más oscuro que main
def test_a_size_of_zero_names_its_field(self):              # FicheError, .field == "size"
def test_an_unknown_bone_names_the_volume(self):            # .field == "volume[0].bone"
def test_a_plan_without_its_bones_names_the_bone(self):     # quadruped sin LegBR: .field == "bones", "LegBR" en el mensaje
def test_too_many_colours_name_the_materials(self):         # 17 colores: .field == "materials"
def test_a_ninth_bone_is_refused(self):                     # .field == "bones"
def test_a_third_glow_piece_is_refused(self):               # .field == "bones"
def test_an_unknown_key_is_refused(self):                   # una clave mal escrita no se ignora
```

- [ ] **Paso 2:** correrlas. Esperado: `ModuleNotFoundError: No module named 'gen.fiche'`.
- [ ] **Paso 3:** implementar `fiche.py` y escribir la ficha de la Snoozer con la línea aprobada
  en R002-T007. Si T007 sigue esperando al usuario, la ficha parte de la línea propuesta y se
  marca `# provisional` en su primera línea.
- [ ] **Paso 4:** correr la suite entera. Esperado: `OK`.
- [ ] **Paso 5: commit** `feat(002): ficha de criatura, carga y validación (R002-T008)`.

### R002-T009 · Esculpido: de volúmenes a ladrillos

- **Depende de:** R002-T008
- **Archivos:** crear `creatures/gen/sculpt.py`, `creatures/tests/test_sculpt.py`.

**Interfaces (produce):**

```python
@dataclass(frozen=True) class Sculpt:
    occ: np.ndarray          # bool (nx, ny, nz)
    nearest: np.ndarray      # int16: índice en fiche.volumes del volumen sólido más cercano
    origin: Vec3             # punto de la rejilla, en ladrillos, que es el origen de la ficha
    studs_per_brick: float
    removed: int             # ladrillos sueltos eliminados
def sculpt(fiche: Fiche, pose: dict[str, np.ndarray] | None = None, coarse: int = 1) -> Sculpt
```

Cómo se esculpe (lo que la firma no decide):
- Cada volumen es una distancia con signo en studs. Los sólidos se unen con una unión suave de
  radio `blend` (`smin` polinómico: `h = clip(0.5 + 0.5·(b − a)/k, 0, 1)`;
  `smin = b + (a − b)·h − k·h·(1 − h)`), en el orden de la ficha. Los de `cut` se restan después
  con `max(d, −d_cut)`. Los de `paint` no cuentan.
- Hay ladrillo donde la distancia en el centro del ladrillo es menor que 0. La rejilla es
  simétrica respecto a x = 0 y deja un ladrillo libre por cada lado.
- Se conserva solo el grupo más grande de ladrillos unidos por caras; el resto se cuenta en
  `removed`.
- Con `pose` (una matriz 4 × 4 por hueso, en studs), cada volumen se evalúa en el sistema de su
  hueso ya movido. `coarse = 2` usa ladrillos del doble de lado: es el nivel lejano (D76).

- [ ] **Paso 1: pruebas que fallan**, en `test_sculpt.py`, con fichas mínimas hechas en la prueba:

```python
def test_a_sphere_fills_about_its_volume(self):          # radio 1 stud a 0,125 por ladrillo: volumen dentro del 6 % de 4/3·π
def test_a_sculpt_is_symmetric_when_its_fiche_is(self):  # occ == occ[::-1, :, :]
def test_two_volumes_blend_into_one_body(self):          # con blend hay más ladrillos que con blend 0, y un solo grupo
def test_a_cut_removes_bricks(self):
def test_loose_bricks_are_removed_and_counted(self):     # una esfera lejos del cuerpo: removed > 0 y un solo grupo
def test_nearest_names_the_volume_of_each_brick(self):   # los ladrillos de la punta de una pata son del volumen de esa pata
def test_a_pose_moves_the_volumes_of_its_bone(self):     # girar Head 90° cambia dónde están sus ladrillos y no los de Body
def test_coarse_halves_the_resolution(self):             # studs_per_brick se duplica y hay unas 8 veces menos ladrillos
```

- [ ] **Paso 2:** correrlas y verlas fallar por `No module named 'gen.sculpt'`.
- [ ] **Paso 3:** implementar. **Paso 4:** suite entera en verde.
- [ ] **Paso 5: commit** `feat(002): esculpido de volúmenes a ladrillos (R002-T009)`.

### R002-T010 · Color y tacos

- **Depende de:** R002-T009
- **Archivos:** crear `creatures/gen/paint.py`, `creatures/tests/test_paint.py`; modificar
  `creatures/gen/mesh.py`, `creatures/tests/test_mesh.py`.

**Interfaces (produce):**

```python
def paint(fiche: Fiche, sculpt: Sculpt) -> tuple[np.ndarray, tuple[RGB, ...]]
# índice de color de cada ladrillo (uint8) y la paleta, sin colores repetidos
```

Reglas:
- El material de un ladrillo es el de su volumen más cercano, salvo que su centro caiga dentro de
  un volumen de `paint`: manda el último de la ficha que lo contenga.
- El tono sale de cómo está expuesto: sin ladrillo encima, `light`; con ladrillo encima y sin
  ladrillo debajo, `shade`; el resto, `main`. Un material que brilla usa siempre su color.
- `mesh.build` pasa a dar las UV en ladrillos y no en studs: un taco por ladrillo (D74).

- [ ] **Paso 1: pruebas que fallan:**

```python
# test_paint.py
def test_the_top_of_a_block_is_light_and_its_underside_shade(self):
def test_a_paint_volume_recolours_without_adding_bricks(self):   # mismos ladrillos, otro material dentro
def test_a_glow_material_keeps_one_colour(self):
def test_the_palette_has_no_repeats(self):
# test_mesh.py: sustituye a test_uvs_follow_the_stud_grid
def test_one_stud_tile_covers_one_brick(self):   # ladrillo de 0,5 studs: las UV de una cara van de 0 a 1
```

- [ ] **Paso 2:** verlas fallar. **Paso 3:** implementar. **Paso 4:** suite entera en verde,
  incluida `test_probe` (el modelo de prueba cambia sus UV, no su forma).
- [ ] **Paso 5: commit** `feat(002): color por material y un taco por ladrillo (R002-T010)`.

### R002-T011 · Huesos y piezas

- **Depende de:** R002-T009
- **Archivos:** crear `creatures/gen/bones.py`, `creatures/tests/test_bones.py`; modificar
  `creatures/gen/mesh.py` (parámetro `mask`).

**Interfaces (produce):**

```python
def assign(fiche: Fiche, sculpt: Sculpt) -> np.ndarray      # uint8: índice en fiche.bones
@dataclass(frozen=True) class Piece: name: str; mesh: Mesh; pivot: Vec3; glow: bool
def pieces(fiche: Fiche, grid: Grid) -> tuple[Piece, ...]   # una por hueso, en el orden de la ficha
# mesh.py
def build(grid: Grid, bone: int | None = None, mask: np.ndarray | None = None) -> Mesh
```

Reglas:
- Un ladrillo es del hueso de su volumen más cercano.
- Con `joint_overlap = 1`, la pieza de un hueso con padre lleva además los ladrillos de su padre
  que tocan por una cara a alguno suyo. En reposo coinciden con los del padre; al girar tapan la
  articulación (D66). El padre no pierde esos ladrillos.
- Las posiciones de la malla de una pieza se dan respecto al pivote de su hueso.
- Un hueso sin ladrillos lanza `mesh.EmptyPiece` con su nombre.

- [ ] **Paso 1: pruebas que fallan:**

```python
def test_every_brick_goes_to_the_bone_of_its_nearest_volume(self):
def test_a_piece_is_measured_from_its_pivot(self):            # el vértice más cercano al pivote está a menos de un ladrillo
def test_a_child_piece_repeats_one_layer_of_its_parent(self): # con overlap 1 tiene más ladrillos que con 0; el padre, los mismos
def test_overlap_zero_gives_disjoint_pieces(self):            # la suma de ladrillos de las piezas es la del modelo
def test_a_bone_without_bricks_is_named(self):                # EmptyPiece con "Tail"
def test_glow_bones_give_glow_pieces(self):
```

- [ ] **Paso 2:** verlas fallar. **Paso 3:** implementar. **Paso 4:** suite entera en verde.
- [ ] **Paso 5: commit** `feat(002): huesos y piezas rígidas (R002-T011)`.

### R002-T012 · Animaciones

- **Depende de:** R002-T011
- **Archivos:** crear `creatures/gen/clips.py`, `creatures/tests/test_clips.py`.

**Interfaces (produce):**

```python
CLIPS = ("Sleep", "Stir", "Awake", "Idle", "Walk", "Run")
FPS = 15
@dataclass(frozen=True) class Clip:
    name: str; seconds: float; loop: bool
    tracks: dict[str, np.ndarray]    # hueso -> (claves, 6): giro x, y, z en grados y desplazamiento x, y, z en studs
    hidden: tuple[str, ...]          # piezas ocultas mientras suena
    bubble: np.ndarray | None        # radio de la burbuja en studs, una por clave
def posture(fiche: Fiche) -> dict[str, np.ndarray]           # la pose de dormir de la ficha, (6,) por hueso
def make(fiche: Fiche) -> dict[str, Clip]
def pose_at(fiche: Fiche, clip: Clip, seconds: float) -> dict[str, np.ndarray]
# matriz 4 × 4 de cada hueso en el espacio del modelo: el giro se aplica alrededor del pivote y se compone con el padre
```

Reglas:
- Un clip tiene `round(seconds · FPS) + 1` claves; en uno que se repite, la última es igual a la
  primera. Un hueso que no se mueve no tiene pista.
- `Sleep` parte de la postura de la ficha: respira (el cuerpo sube y baja), la burbuja crece al
  soltar el aire y revienta, y se sacude una vez por ciclo. Oculta `Eyes`.
- `Stir` es la bestia inquieta: se revuelve sin levantarse; también oculta `Eyes`. `Awake` suena
  una vez, va de la postura de dormir a la pose de `Idle` y enseña `Eyes`. `Idle`, `Walk` y `Run`
  enseñan `Eyes`.
- En el cuadrúpedo, al andar, `LegFL` va en fase con `LegBR` y en contrafase con `LegFR`.
- Ningún giro pasa de 75° (D65: las piezas son rígidas).
- Una forma de cuerpo sin animaciones todavía lanza `FicheError` con `field == "plan"` (D78).

- [ ] **Paso 1: pruebas que fallan:**

```python
def test_there_are_six_clips_and_only_awake_plays_once(self):
def test_a_looping_clip_ends_where_it_starts(self):
def test_sleep_hides_the_eyes_and_idle_shows_them(self):
def test_sleep_has_a_bubble_that_grows_and_bursts(self):      # sube, y cae a 0 en una sola clave
def test_awake_goes_from_the_sleep_posture_to_idle(self):     # primera clave = posture, última = primera de Idle
def test_a_quadruped_walks_on_diagonals(self):
def test_no_joint_turns_more_than_75_degrees(self):
def test_each_posture_is_different(self):                     # las cuatro posturas dan poses distintas
def test_pose_at_turns_a_child_round_its_pivot_and_with_its_parent(self):
def test_a_plan_without_animations_is_named(self):            # biped: FicheError, field == "plan"
```

- [ ] **Paso 2:** verlas fallar. **Paso 3:** implementar. **Paso 4:** suite entera en verde.
- [ ] **Paso 5: commit** `feat(002): seis animaciones y cuatro posturas como datos (R002-T012)`.

### R002-T014 · Comprobaciones y regresión

- **Depende de:** R002-T011 (y R002-T012 para la identidad)
- **Archivos:** crear `creatures/gen/checks.py`, `creatures/gen/pipeline.py`,
  `creatures/tests/test_checks.py`.

**Interfaces (produce):**

```python
# pipeline.py
@dataclass(frozen=True) class Build:
    fiche: Fiche; grid: Grid; pieces: tuple[Piece, ...]
    far_sleep: Mesh; far_stand: Mesh; clips: dict[str, Clip]; removed: int
def build(fiche: Fiche) -> Build
# checks.py
MAX_TRIS_NEAR, MAX_TRIS_FAR = 5000, 2000
MAX_HEAD_SHARE, MAX_EYE_SHARE, MAX_GLOW_SHARE = 0.45, 0.04, 0.10
@dataclass(frozen=True) class Problem: rule: str; value: float; limit: float; message: str
def check(build: Build) -> list[Problem]
def identity(build: Build) -> str          # sha256 de la rejilla y de los datos de las animaciones
def regressions(approved: Path, fichas: Path) -> list[str]   # identificadores cuya identidad cambió
```

Reglas de `check`, cada una con su nombre en `Problem.rule`:

| Regla | Mide |
|---|---|
| `triangles_near` | Suma de triángulos de las piezas |
| `triangles_far` | Triángulos de cada malla lejana |
| `fits_size` | La criatura de pie cabe en `size`, con un ladrillo de margen |
| `head_share` | Ladrillos de `Head` entre los de `Body`: nada de cabezas grandes (D01) |
| `eye_share` | Ladrillos de `Eyes` entre los de `Head`: nada de ojos grandes |
| `glow_share` | Ladrillos que brillan entre todos: el color vivo es poco (D37) |
| `feet_on_ground` | De pie, el punto más bajo está entre −0,05 y 0,05 studs |
| `loose_bricks` | `removed` es 0 |

- [ ] **Paso 1: pruebas que fallan**, con una ficha mínima válida y variantes que rompen una regla:

```python
def test_a_small_creature_has_no_problems(self):
def test_too_many_triangles_give_the_count_and_the_limit(self):   # tope bajado con unittest.mock.patch
def test_a_big_head_is_a_problem(self):
def test_big_eyes_are_a_problem(self):
def test_a_creature_out_of_its_box_is_a_problem(self):
def test_identity_is_stable_and_changes_with_a_brick(self):       # dos builds iguales, misma identidad; un radio distinto, otra
def test_a_changed_approved_creature_is_named(self):              # identity.json distinto: regressions() devuelve su id
```

- [ ] **Paso 2:** verlas fallar. **Paso 3:** implementar. **Paso 4:** suite entera en verde.
- [ ] **Paso 5: commit** `feat(002): comprobaciones, topes e identidad (R002-T014)`.

### R002-T013 · Vista previa

- **Depende de:** R002-T010, R002-T012 y R002-T014
- **Archivos:** crear `creatures/gen/bpy_preview.py`, `creatures/gen/preview.py`,
  `creatures/gen/sheet.py`, `creatures/tests/test_sheet.py`, `creatures/tests/test_preview.py`.

**Interfaces (produce):**

```python
# sheet.py (solo Pillow)
VIEWS = ("front", "three_quarter", "left", "back", "right", "top")
def compose(views: dict[str, Image.Image], title: str, lines: Sequence[str]) -> Image.Image
def gif(frames: Sequence[Image.Image], path: Path, fps: int = 15) -> None
# preview.py
@dataclass(frozen=True) class Preview: sheet: Path; turn: Path; clips: dict[str, Path]; portrait: Path
def render(build: Build, outdir: Path, grey: bool = False, size: int = 384) -> Preview
```

Reglas:
- `bpy_preview.py` recibe las piezas (`.npz`), una lista de poses por fotograma y una lista de
  cámaras, y pinta un PNG por cámara y fotograma con EEVEE. Sin contorno (D36). Fondo liso.
- En todas las vistas hay al lado una figura gris del tamaño de un personaje (5 studs de alto).
- `grey = True` pinta la silueta: sin colores ni tacos, todo en un gris. Solo lámina y vuelta.
- La vuelta completa son 24 fotogramas con la criatura dormida. Cada animación, su GIF.
- El retrato es la vista de tres cuartos de la cabeza, despierta, en 512 px.
- La lámina lleva el nombre, la versión y las medidas: tamaño, triángulos, piezas y colores.

- [ ] **Paso 1: pruebas que fallan:**

```python
# test_sheet.py
def test_the_sheet_places_the_six_views_and_the_text(self):   # tamaño esperado; cada celda tiene algún píxel de su vista
def test_a_missing_view_is_named(self):                       # KeyError con "top"
def test_a_gif_has_its_frames_and_loops(self):                # n_frames y loop == 0
# test_preview.py (necesita Blender)
def test_a_grey_preview_writes_a_sheet_and_a_turn(self):      # criatura mínima, size=96: los dos archivos existen
def test_a_failed_render_leaves_no_files(self):
```

- [ ] **Paso 2:** verlas fallar. **Paso 3:** implementar. **Paso 4:** suite entera en verde.
- [ ] **Paso 5:** generar la lámina gris de una criatura de prueba y **mirarla**: se distinguen
  cabeza, patas y lomo; la figura de escala está; no hay contorno.
- [ ] **Paso 6: commit** `feat(002): lámina, vuelta, GIF y retrato (R002-T013)`.

### R002-T015 · Exportación y subida

- **Depende de:** R002-T013 y R002-T014
- **Archivos:** crear `creatures/gen/luau.py`, `creatures/gen/cli.py`, `creatures/gen/__main__.py`,
  `creatures/tests/test_luau.py`, `creatures/tests/test_cli.py`, `src/shared/Types/Creature.luau`;
  modificar `creatures/gen/bpy_export.py` (piezas con pivote), `creatures/README.md`.

**Interfaces (produce):**

```python
# luau.py
def data_module(build: Build, assets: dict) -> str     # el texto de src/shared/Config/Creatures/<Nombre>.luau
def index_module(ids: Sequence[str]) -> str            # el de src/shared/Config/Creatures/init.luau
def module_name(creature_id: str) -> str               # "meadow_common" -> "MeadowCommon"
```

```luau
-- src/shared/Types/Creature.luau
export type Piece = { read Name: string, read MeshId: string, read Glow: boolean }
export type Bone = { read Name: string, read Parent: string?, read Pivot: Vector3 }
export type Clip = {
	read Seconds: number, read Loop: boolean, read Fps: number,
	read Tracks: { [string]: { number } },   -- seis números por clave: giro x, y, z en grados y desplazamiento en studs
	read Hidden: { string }, read Bubble: { number }?,
}
export type Creature = {
	read Id: string, read Body: Vector3, read TextureId: string,
	read Bones: { Bone }, read Pieces: { Piece }, read Clips: { [string]: Clip },
	read FarSleepMeshId: string, read FarStandMeshId: string, read Snout: Vector3?,
}
```

Órdenes, lanzadas desde `creatures/` como `py -m gen <orden> <id>`:

| Orden | Hace |
|---|---|
| `check` | Construye y lista los problemas; sale con 1 si hay alguno. Con `--all`, además las regresiones |
| `silhouette` | Lámina y vuelta en gris, en `out/<id>/v<NN>/` (segunda puerta) |
| `preview` | Lámina, vuelta, GIF y retrato en color, en `out/<id>/v<NN>/` (tercera puerta) |
| `export` | `out/<id>/upload/<id>.glb` con las piezas y las dos mallas lejanas |
| `approve` | Copia la última versión a `approved/<id>/` y escribe `identity.json` |
| `luau` | Lee `approved/<id>/assets.json` y escribe los módulos de `src/shared/Config/Creatures/` |

`silhouette`, `preview` y `export` no pintan ni exportan nada si `check` da problemas: los
enseñan y salen con 1. Cada versión nueva va a la carpeta `v<NN>` siguiente, así la anterior
queda al lado (D43). `assets.json` tiene `{"texture": "rbxassetid://…", "meshes": {"Body": "rbxassetid://…", …, "FarSleep": …, "FarStand": …}}`.

- [ ] **Paso 1: pruebas que fallan:**

```python
# test_luau.py
def test_the_module_is_strict_and_frozen(self):          # empieza por "--!strict"; cada tabla, con table.freeze
def test_the_module_is_the_same_twice(self):             # salida determinista
def test_tracks_keep_one_decimal_for_degrees_and_three_for_studs(self):
def test_a_piece_without_its_mesh_id_is_named(self):     # KeyError con "Tail"
def test_the_index_requires_each_creature(self):
# test_cli.py
def test_check_exits_one_and_prints_the_problem(self):
def test_preview_writes_the_next_version_folder(self):   # con preview.render sustituido por un doble
def test_export_refuses_a_creature_with_problems(self):
```

- [ ] **Paso 2:** verlas fallar. **Paso 3:** implementar. **Paso 4:** suite entera en verde.
- [ ] **Paso 5:** `stylua` y `lune run tools/check -- --fast` sobre un módulo generado de prueba.
- [ ] **Paso 6:** escribir en `creatures/README.md` la subida (D80): con el laboratorio abierto en
  Studio, la skill `rbx-import-asset` sube el `.glb` con `creator.groupId = 592844336`; se inserta
  el modelo, se leen `MeshId` y `TextureID` de cada pieza y se guardan en `assets.json`.
- [ ] **Paso 7: commit** `feat(002): módulos del juego, órdenes y subida (R002-T015)`.

### R002-T016 · Dibujante de criaturas del cliente

- **Depende de:** R002-T015
- **Archivos:** crear `src/shared/Rules/CreaturePose.luau`,
  `src/server/Services/CreatureTemplates.luau`, `src/client/Controllers/CreatureView/init.luau`,
  `src/client/Controllers/CreatureView/Animator.luau`, `src/shared/Config/CreatureView.luau`, sus
  pruebas espejo en `tests/`; modificar `src/client/Controllers/BeastView/init.luau`,
  `src/shared/Types/ClientContext.luau`, el arranque de servidor y de cliente.

**Interfaces (produce):**

```luau
-- Rules/CreaturePose (pura)
function CreaturePose.sample(creature: Creature, clipName: string, seconds: number): { [string]: CFrame }
-- CFrame de cada hueso en el espacio del modelo; interpola entre claves y da la vuelta en los que se repiten
function CreaturePose.blend(from: { [string]: CFrame }, to: { [string]: CFrame }, alpha: number): { [string]: CFrame }
function CreaturePose.clipFor(state: Beast.State, awake: boolean): string
-- Sleeping -> "Sleep"; Loose y despierta -> "Run"; Loose y dormida -> "Sleep"; Carried -> "Sleep"; Penned -> "Idle"

-- Config/CreatureView
SwitchStuds = 60, SwitchMargin = 5, MaxAnimated = 40, BlendSeconds = 0.2

-- Services/CreatureTemplates: al arrancar deja ReplicatedStorage.CreatureTemplates/<id>/<Pieza>
-- Controllers/CreatureView
function CreatureView.has(species: string?): boolean
function CreatureView.build(name: string, species: string): Model?   -- nil si la especie no tiene plantillas
function CreatureView.play(drawing: Model, clipName: string)
function CreatureView.release(drawing: Model)
```

Reglas:
- El servidor crea cada pieza con `AssetService:CreateMeshPartAsync`, anclada, sin colisión, sin
  toque y sin consulta, con su textura. Una pieza que brilla va en `Neon`. Si una malla de una
  especie falla, se borra la carpeta de esa especie y se registra un aviso con la especie.
- El cliente dibuja de cerca las piezas y de lejos la malla lejana (dormida o de pie, según el
  clip). Cambia a `SwitchStuds` de la cámara, con `SwitchMargin` de margen para no parpadear.
- Se animan como mucho `MaxAnimated` criaturas, las más cercanas a la cámara. Todas las piezas
  del fotograma se mueven con una sola llamada a `Workspace:BulkMoveTo`.
- El cambio de animación se funde en `BlendSeconds`. `Awake` suena una vez y da paso a la que
  toque.
- `BeastView` pide el dibujo a `CreatureView` y, si recibe `nil`, usa `BeastBlocks`. Una criatura
  con datos no lleva «Zzz» (D30); su burbuja la pone `Animator`.
- `BeastView.buildDrawing`, que usan los brazos y el corral, devuelve la criatura en la primera
  clave de `Sleep`, sin animar (D82).

- [ ] **Paso 1:** comprobar en Studio, antes de escribir nada, con la skill `rbx-docs-search` y un
  guion suelto: `CreateMeshPartAsync` en el servidor con una malla del grupo (la de prueba,
  `rbxassetid://120267555520916`) **en el lugar de pruebas del juego**, y que un `LocalScript` la
  clona. Anotar el resultado en el ensayo P2. Si la malla del grupo no carga en ese lugar, parar y
  resolver D71 antes de seguir.
- [ ] **Paso 2:** en el mismo guion, aclarar D72: con textura, ¿cambia algo `MeshPart.Color`? Y
  ¿una pieza en `Neon` enseña el color de sus vértices? Anotar las dos respuestas.
- [ ] **Paso 3: pruebas que fallan**, con una criatura de datos mínima en `tests/fakes/`:

```
tests/shared/Rules/CreaturePose.spec.luau
  "a bone without a track stays at its pivot"
  "half way between two keys is half the turn"
  "a looping clip wraps past its end and a clip that plays once holds its last key"
  "a child bone turns with its parent"
  "blend at 0 is the first pose and at 1 the second"
  "a sleeping beast sleeps and a loose awake one runs"
tests/server/Services/CreatureTemplates.spec.luau
  "makes one template per piece, anchored and out of physics"
  "a glow piece is neon"
  "a species whose mesh fails has no templates and is logged"
tests/client/Controllers/CreatureView.spec.luau
  "builds a drawing with one part per piece"
  "a species without templates builds nothing"
  "a far drawing shows one mesh and a near one its pieces"
  "the switch does not flicker inside its margin"
  "only the nearest MaxAnimated drawings move"
  "a clip hides its hidden pieces"
tests/client/Controllers/BeastView.spec.luau
  "a species with templates is drawn as a creature, without a Zzz"
  "a species without templates is drawn with blocks"
```

- [ ] **Paso 4:** verlas fallar por el motivo esperado. **Paso 5:** implementar.
- [ ] **Paso 6:** `lune run tools/check` completo. Esperado: `check: 6 steps passed`.
- [ ] **Paso 7:** en Studio, con la criatura de prueba como datos: se ve, respira, cambia de nivel
  al alejar la cámara, y una especie sin datos sigue con sus bloques. Captura.
- [ ] **Paso 8: commit** `feat(002): dibujante de criaturas del cliente (R002-T016)`.

### R002-T017 · Skill `creature-generator`

- **Depende de:** R002-T015
- **Archivos:** crear `.claude/skills/creature-generator/SKILL.md`, `creatures/rules.md`,
  `creatures/rounds.md`; modificar `AGENTS.md` (tabla «Skills por situación»).

- [ ] **Paso 1:** cargar `superpowers:writing-skills` y seguirla: primero los casos de prueba de la
  skill y su fallo sin ella.
- [ ] **Paso 2:** la skill dice, en este orden: cómo atender una petición (tres ideas de una línea,
  o traducir una referencia a ficha); las tres puertas y qué se enseña en cada una; las órdenes de
  `py -m gen`; cómo revisar una lámina antes de enseñarla; cómo subir (D80); y qué hacer con una
  corrección (general: regla en `creatures/rules.md` y se le enseña al usuario; particular: en la
  ficha) (D44).
- [ ] **Paso 3:** `creatures/rules.md` arranca con las reglas de aspecto de la spec y la lista de
  lo rechazado, vacía. `creatures/rounds.md` es una tabla: criatura, puerta, ronda, fecha,
  corrección y dónde quedó (D45).
- [ ] **Paso 4:** puntero en `AGENTS.md` para los agentes que no cargan skills de `.claude/`.
- [ ] **Paso 5: commit** `docs(002): skill creature-generator y registro de rondas (R002-T017)`.

### R002-T018 · Meadow Snoozer

- **Depende de:** R002-T007, R002-T016 y R002-T017 · **Aprobación:** del usuario (segunda y
  tercera puerta).

- [ ] **Paso 1:** afinar la ficha hasta que `py -m gen check meadow_common` no dé problemas.
- [ ] **Paso 2: segunda puerta.** `py -m gen silhouette meadow_common`. Revisar la lámina contra
  `creatures/rules.md`, corregir y repetir. Enviar al usuario la mejor versión y la anterior.
  Esperar. Anotar cada ronda en `creatures/rounds.md`. Aquí el usuario juzga también las
  articulaciones (D66).
- [ ] **Paso 3: tercera puerta.** `py -m gen preview meadow_common`: lámina, vuelta, seis GIF y
  retrato. Mismo ciclo. Esperar.
- [ ] **Paso 4:** con la tercera puerta aprobada: `approve`, `export`, subida (D80), `assets.json`,
  `luau`. Anotar triángulos, piezas y colores finales junto a los topes de D67.
- [ ] **Paso 5:** `lune run tools/check` completo y, en Studio, la Snoozer dormida en el prado
  junto a las otras tres especies, que siguen con sus bloques. Captura al usuario.
- [ ] **Paso 6: commit** `feat(002): Meadow Snoozer aprobada y dentro del juego (R002-T018)`.

### R002-T019 · Cierre de S2

- **Depende de:** R002-T018
- [ ] **Paso 1:** revisión con contexto limpio de `main...` y corrección de lo importante, con
  prueba antes.
- [ ] **Paso 2:** entrada de S2 en `acceptance-evidence.md`: salida real de las dos puertas
  (`unittest` y `lune run tools/check`), rondas que necesitó la Snoozer, lo que quedó sin medir.
- [ ] **Paso 3:** integrar en `main`, Linear al día y traspaso.

## Estado de la ejecución

A 2026-12-14, en `main`:

| Tarea | Estado |
|---|---|
| R002-T006 | Hecha |
| R002-T007 | Hecha: bestiario aprobado por el usuario el 2026-12-14, sin cambios |
| R002-T008 a R002-T015 | Hechas y revisadas con contexto limpio. 144 pruebas de Python en verde |
| R002-T016 | Hecha y revisada. Puerta del juego: 6 pasos, 1.147 pruebas. Vista en Studio con el modelo de prueba |
| R002-T017 | Hecha: skill probada con agentes de control antes y después de escribirla |
| R002-T018 | Hecha: tres puertas aprobadas, subida (recurso `74036466992747`) y vista dentro del juego |
| R002-T019 | Hecha: evidencia en `acceptance-evidence.md` |

Lo que se construyó distinto de lo que dice este plan, y por qué:

- **Dueño de cada ladrillo (T009).** El último volumen de la ficha que lo contiene, no el más
  cercano (D86). El campo se llama `owner`.
- **Sin servicio en el servidor (T016).** Las plantillas las crea el cliente (D84). El dibujante
  vive en `src/client/Controllers/BeastView/` (`CreaturePose`, `CreatureTemplates`,
  `CreatureDrawings`), no en una carpeta `CreatureView` ni en `shared/Rules`.
- **Piezas que brillan, sin tacos (T016).** Con textura, el neón no brilla (D83).
- **Módulo de datos (T015).** Listas y diccionarios declarados con su tipo y congelados aparte, y
  una pista por línea: lo exigen el comprobador de tipos y el tope de 400 líneas por archivo.
- **`approve` y `luau` (T015).** Se niegan si la criatura incumple un tope o si la ficha cambió
  desde que se pintó o se aprobó (D87).
- **Mutaciones (T016).** Una bestia con mutación sigue con sus bloques hasta S3.
- **Altura del suelo (T016).** La criatura se apoya según la altura real del cuerpo que pone el
  servidor, que hoy es igual para todas las especies. Que el servidor use el cuerpo de la ficha
  (D59) queda para la spec 001.

## Orden y paralelismo

`T008 → T009 → (T010 ‖ T011) → T012 → T014 → T013 → T015 → (T016 ‖ T017) → T018 → T019`.
T010 y T011 tocan los dos `mesh.py`: si corren a la vez, T011 espera al commit de T010 para su
cambio en ese archivo. T007 espera al usuario y no bloquea de T008 a T017.

## Linear

Hito `002·S2 Meadow Snoozer`. Las issues ya existían desde R002-T001 (R002-T006 = DESA-356 …
R002-T019 = DESA-369); el 2026-12-13 se actualizaron sus descripciones con el alcance y los
criterios de este plan, y el bloqueo nuevo de R002-T013 por R002-T014.

## Autorrevisión de writing-plans

- **Cobertura.** Los ocho pasos de «Cómo funciona» de la spec: petición y primera puerta (T007,
  T017), esculpido y segunda puerta (T009, T013, T018), color y tacos (T010), piezas y huesos
  (T011), animaciones (T012), vista previa y tercera puerta (T013, T018), exportación y subida
  (T015, T018). Comprobaciones antes de enseñar (D56) y «idéntica» (D60): T014. Dibujante (D61):
  T016. Skill y registro de rondas (D44, D45): T017. Retrato (D50): T013.
- **Fuera de este hito, a propósito.** Mutaciones y tamaños (S3). Animar bípedo, reptante y masa
  (D78). Animar en brazos y en el corral (D82). El ajuste «Beast effects» y el paseo por el
  corral son de la spec 001.
- **Pasos.** Cada tarea de código da archivo, firma, nombre de prueba y qué comprueba. Las
  fórmulas que la firma no decide están escritas: unión suave, tono por exposición, capa repetida
  en la articulación, claves de animación.
- **Nombres.** `Fiche`, `Sculpt`, `Grid`, `Mesh`, `Piece`, `Clip`, `Build`, `Problem`, `Preview`
  y `FicheError` se usan igual en todas las tareas. `Grid` y `Mesh` son los de S1.
- **Review Focus.** Cada línea tiene su prueba: 1 en T008, 2 en T009, 3 y 4 en T014, 5 en T016.
- **Dudas que el plan deja abiertas y dónde se cierran.** Si una malla del grupo carga en el
  juego, si `MeshPart.Color` actúa y si `Neon` enseña el color de los vértices: pasos 1 y 2 de
  T016. Si las piezas rígidas bastan: segunda puerta de la Snoozer.
