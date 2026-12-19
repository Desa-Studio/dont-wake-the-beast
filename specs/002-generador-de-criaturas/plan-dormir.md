# Plan de implementación · Generador de criaturas · Dormir como un animal de verdad

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que una bestia dormida se dibuje con un cuerpo propio, esculpido en la postura real de
su animal, que respira cambiando de tamaño y se cambia por las piezas al despertar; y que la
Snorehorn pase así su tercera puerta.

**Architecture:** la ficha gana un esqueleto de esculpir y una postura. El generador esculpe con
ellos a la bestia entera sobre la misma rejilla, corta lo que queda bajo el suelo y saca dos
cáscaras (lo que brilla y lo demás) y una lejana, que Blender reduce junto a las piezas. El juego
recibe ese cuerpo como un campo opcional de `Creature`: lo dibuja siempre que hoy elegiría la
animación de dormir, lo cambia de tamaño dentro del bucle que ya mueve las piezas y lo cambia por
ellas en el primer fotograma de `Awake`.

**Tech Stack:** el de [plan-low-poly.md](plan-low-poly.md): Python con numpy y Pillow, Blender 5.2
sin interfaz, Luau estricto, Jest para Roblox.

**Spec:** [spec.md](spec.md) versión 4 (apartado «Versión 4: dormir como un animal de verdad»),
[decisions.md](decisions.md) D119 a D126, la regla «Dormir como un animal de verdad» de
[creatures/rules.md](../../creatures/rules.md) y la prueba que el usuario vio, en
[trials/P5-dormir/](trials/P5-dormir/): `rig.py`, `postures.py` y `build.py` son el código de
partida del lado del generador.

## Global Constraints

Valen las de `plan-low-poly.md`. Además:

- El criterio (D119): dormida, la bestia se tiene que poder poner al lado de una foto del animal
  real en que se basa.
- Respiración (D122): `Sleep`, ciclo de 4 s, 2,5 % más alta y 1,5 % más ancha, 1,6 s inspirando y
  2,4 s espirando. `Stir`, 1,6 s y la mitad de recorrido. Nada más se mueve dormida.
- Transparencia 0 o 1: no hay fundido entre el cuerpo dormido y las piezas (D123).
- Un bucle por sistema que reutiliza sus tablas; nada creado en caliente. El juego anima como
  mucho las 40 criaturas más cercanas y cambia al nivel lejano a 60 studs.
- El techo de triángulos de la ficha (`triangles`) vale también para la bestia dormida; la malla
  lejana dormida, el techo lejano de hoy (`reduce.far_budget`).
- Lo nuevo es opcional en todas partes (D124): una ficha sin `[asleep]` se construye como hoy y
  una `Creature` sin `Asleep` se dibuja como hoy. Los módulos `MeadowCommon` y `MeadowUncommon` y
  sus carpetas de `creatures/approved/` no se tocan (D113).
- `sleep` y `sleep_pose` de la ficha no cambian de formato: pasan a ser la postura de las piezas
  al empezar a levantarse (D123).
- Las pruebas del generador: `py -m unittest discover -s tests -t .` desde `creatures/`. La
  puerta del juego: `lune run tools/check`. Cada tarea deja las dos enteras en verde; si cambia
  algo que usa otro módulo, adapta esa llamada lo justo.
- Mensajes de commit sin atribución a asistentes. Código, nombres de prueba y comentarios en
  inglés; documentos en español.
- Nada se sube a Roblox antes de la tercera puerta de una criatura, salvo la prueba P6 (D125).

## Review Focus

1. **Una ficha con piezas y sin esqueleto de dormir**, o con el esqueleto a medias (un volumen sin
   articulación). Se espera: la primera carga, se construye y se pinta como hoy, `check` lo dice
   en una línea y `approve` se niega; la segunda es un error que nombra el volumen
   (R002-T048, R002-T054).
2. **Una postura que deja una parte flotando o enterrada.** Se espera un problema con su regla y
   su cifra, no una lámina que haya que mirar para descubrirlo (R002-T052).
3. **Un cuerpo dormido cuya malla de brillo falta en la subida.** Se espera que `luau` se niegue
   nombrando `SleepGlow`, y que en el juego la especie se quede en sus bloques con un aviso, no
   con un cuerno apagado (R002-T054, R002-T055).
4. **Una criatura del estilo anterior junto a una nueva en la misma partida.** Se espera que la
   primera duerma con sus piezas y su animación `Sleep`, y la segunda con su cuerpo dormido
   (R002-T056).
5. **Una bestia que despierta estando lejos, o en brazos.** Se espera que nunca se vean a la vez
   el cuerpo dormido y las piezas, ni ninguna de las dos cosas (R002-T057).

## Decisiones de este plan

Las de la spec, D119 a D126. Las que fija este plan para el constructor:

| Valor | Cuánto | Dónde |
|---|---|---|
| Formato en la ficha | `[asleep]` (`copies`, `side`), `[[asleep.joint]]`, `[asleep.pose.<Articulación>]`, y `asleep = "<Articulación>"` en cada volumen y cada punto | `fiche.py` |
| Giros de una articulación | `rx`, `ry`, `rz` como `clips._turn`, o `turns = [["y", 60.0], ["z", -46.0]]`, hechos en ese orden. Sin tope de 75° | `fiche.Bend` |
| «Cuánto se asienta en el suelo» | el `ty` de la articulación raíz; lo que queda bajo y = 0 se corta | `asleep.py` |
| «Sobre qué lado se echa» | `side = "left"` o `"right"`; la vista «de lado» de la lámina mira al otro, donde quedan las patas | `preview.py` |
| Lo que se deja fuera dormida | los volúmenes del hueso `Eyes`, el mismo que hoy esconde `Sleep` | `asleep.rig` |
| Malla lejana dormida | se esculpe de nuevo en la misma postura con celdas del doble, como la de pie (D76) | `pipeline.FAR_COARSE` |
| Reparto del techo entre el cuerpo y su brillo | por superficie, con el mínimo de 24 de una pieza | `reduce.sleep_budgets` |
| Dónde queda tras reducir | su punto más bajo, en y = 0 | `reduce.reduce` |
| Curva de la respiración | coseno suavizado al subir y al bajar, como en P5 | `clips.swell` |
| `Stir` | 1,6 s: 0,64 inspirando y 0,96 espirando; 1,25 % y 0,75 %; sin burbuja | `clips.breaths` |
| Burbuja | una por respiración: crece de 0 a 0,12 × alto de la ficha durante el primer 75 % de la espiración y revienta | `clips.snore` |
| Animaciones de huesos `Sleep` y `Stir` | no se generan para una ficha con `[asleep]` | `clips.make` |
| Enterrado máximo | 6 % de sus celdas bajo el suelo (la postura 1 de P5: 2,3 %) | `checks.MAX_SUNK_SHARE` |
| Apoyo mínimo | las celdas que tocan el suelo, el 10 % de su huella (P5: 30 % y 21 %) | `checks.MIN_REST_SHARE` |
| Huella | ancho × largo de la caja del cuerpo dormido, en studs | `asleep.Lying.footprint` |
| Identidad | entra articulaciones, postura, articulación de cada volumen, celdas dormida y respiración; quedan fuera `copies` y `side` | `checks.identity` |
| `Awake.gif` | 8 claves del cuerpo dormido quieto y después las de `Awake` | `preview.SWAP_KEYS` |
| Nombres en la lámina, en el `.glb` y en `assets.json` | `SleepBody` y `SleepGlow` | `asleep.BODY`, `asleep.GLOW` |
| Brillo del cuerpo dormido | una sola malla con todo lo que brilla salvo `Eyes`; su nivel, el mayor de sus huesos | `luau.data_module` |
| `approve` | se niega con una ficha sin `[asleep]` (D119) | `cli.py` |
| Dibujo quieto (en brazos) | solo el cuerpo dormido: no clona piezas ni mallas lejanas | `CreatureDrawings.build` |
| En el corral, hasta R002-T026 | el cuerpo dormido quieto: `PenView` y `Carry` piden el mismo dibujo y hoy los dos lo reciben en la postura de dormir | sin cambio en `PenView` |
| Paso entre el cuerpo y las piezas | sin la mezcla de 0,2 s, en los dos sentidos | `CreatureDrawings.play` |
| Punto alrededor del que crece | el centro de la caja del cuerpo, en el suelo | `CreatureDrawings` |
| Gesto con que empieza `Awake` | el que elija P6 entre A, B y C (R002-T047); si ninguno cubre mejor, A, que es el de hoy | `clips.make` |

## Estructura de archivos

| Archivo | Qué hace tras el cambio |
|---|---|
| `creatures/gen/fiche.py` | Lee `[asleep]`: articulaciones, postura, y la articulación de cada volumen y punto |
| `creatures/gen/sculpt.py` | Puede esculpir con un suelo: la rejilla empieza en y = 0 y no se quita lo suelto |
| `creatures/gen/asleep.py` | **Nuevo.** De la ficha a la bestia echada: matrices de la postura, cáscaras y medidas |
| `creatures/gen/pipeline.py` | `Build` lleva la bestia echada y su respiración; la lejana dormida sale de ella |
| `creatures/gen/reduce.py` | Reduce, guarda y lee además el cuerpo dormido y su brillo |
| `creatures/gen/clips.py` | La respiración como dato; sin `Sleep` ni `Stir` de huesos cuando hay cuerpo dormido |
| `creatures/gen/checks.py` | Reglas dormida; la identidad incluye la postura |
| `creatures/gen/preview.py`, `sheet.py` | Fila dormida, vuelta con el cuerpo dormido, respiración y cambio de malla en los GIF |
| `creatures/gen/luau.py`, `cli.py` | `Asleep` en el módulo de datos; `SleepBody` y `SleepGlow` en el `.glb` y en `assets.json` |
| `creatures/gen/bpy_reduce.py`, `bpy_preview.py`, `bpy_export.py` | No cambian: ya reciben las mallas por nombre y las matrices por pieza |
| `src/shared/Types/Creature.luau` | Tipos `Breath` y `Asleep`; `Creature.Asleep` opcional |
| `src/client/Controllers/BeastView/CreaturePose.luau` | Cuándo se dibuja el cuerpo dormido, cuánto ha crecido y el radio de la burbuja |
| `src/client/Controllers/BeastView/CreatureTemplates.luau` | Plantillas del cuerpo dormido y de su brillo |
| `src/client/Controllers/BeastView/CreatureDrawings.luau` | Lo dibuja, lo hace respirar y lo cambia por las piezas |
| `tests/fakes/FakeSleeper.luau` | **Nuevo.** `FakeCreature` con cuerpo dormido y sin `Sleep` ni `Stir` |

---

### R002-T046 · Plan de «dormir como un animal de verdad»

- [x] Este documento, `spec.md` versión 4, las decisiones D119 a D126, la columna «Duerme» del
  bestiario, y `tasks.json` y `tasks.md` en su versión 6.
- [ ] Linear: hito `002·S3`, una issue por tarea nueva y los cambios de las que ya existían (ver
  «Linear»).

### R002-T047 · Prueba P6: respirar por tamaño y despertar con cambio de malla

- **Depende de:** R002-T046 · **Aprobación:** no hace falta; la subida de prueba la autoriza D125.
- **Archivos:** crear `specs/002-generador-de-criaturas/trials/P6-respirar-y-despertar/` con
  `P6-respirar-y-despertar.md`, `export.py`, `harness.luau` y sus capturas; nada de
  `creatures/gen/` ni de `src/`.

Es una prueba de usar y tirar: sin pruebas automáticas ni revisión de código. Contesta a las tres
preguntas de D125 antes de construir el resto.

- [ ] **Paso 1:** `export.py`, que se corre desde `creatures/`. Con `rig.py` y `postures.py` de
  P5, la postura `vientre` reducida a 3.000 triángulos como hace `reduced()` de `build.py`,
  partida en `SleepBody` y `SleepGlow` por el color que brilla (como `_pieces`) y con su punto más
  bajo en y = 0. Junto a ella, las piezas de pie de `out/meadow_rare/v08/reduced.npz`
  (`reduce.load`), cada una en su pivote. Escribe `out/upload/p6_snorehorn.glb` con
  `gen/bpy_export.py` e imprime, para el guion de Studio, la caja de cada malla, los pivotes y
  las claves de `Awake` de tres gestos, todos desde la misma postura de levantarse:
  - **A**, el de hoy: se levanta en 1,0 s sacudiendo la cabeza 14°.
  - **B**, un empujón: en los primeros 0,2 s el cuerpo sube 0,06 × alto y levanta el hocico 6°.
  - **C**, un respingo: las dos primeras claves sostienen la postura con la cabeza 20° arriba.

  La postura de levantarse no es la de la ficha, que sigue de bruces (D107): `export.py` la
  sustituye por la más parecida a la postura 1 que dan las piezas rígidas (cuerpo bajado hasta el
  vientre y rodado 4°, patas recogidas unos 70°, cabeza baja) y la afina a ojo contra el cuerpo
  dormido.
- [ ] **Paso 2:** con la skill `rbx-import-asset`, una sola subida al laboratorio «DWTB Creature
  Lab» (universo `10787202801`, lugar `78915383306116`, `creator.groupId` 592844336), e
  insertarla con el lugar en modo edición, como en [P4](trials/P4-low-poly/P4-low-poly.md).
  Piezas ancladas, `SmoothPlastic`, `Color` blanco, el cuerno en `Neon`.
- [ ] **Paso 3, respiración:** `harness.luau` cambia cada fotograma el `Size` de `SleepBody` y
  `SleepGlow` y los recoloca alrededor del centro de su caja en el suelo, con los números de
  D122. Capturas en el reposo y en lo alto de la respiración, y un vídeo, a 12 y a 40 studs.
  Anotar cuánto se desplazan la punta del cuerno y el hocico.
- [ ] **Paso 4, coste:** 40 copias en Play, 30 s por variante, con `os.clock()` alrededor del
  bucle como en [P2](trials/P2-camino-a-roblox.md): `still` (no respiran), `breathe` (las 40
  respiran) y `pieces` (las 40 mueven sus once piezas, lo de hoy). Anotar además el tiempo de
  fotograma de cada una: el `os.clock()` no cuenta lo que le cuesta al motor cambiar un tamaño.
- [ ] **Paso 5, despertar:** a 12 studs, el cuerpo respirando y, en un fotograma, cuerpo a
  transparencia 1 y piezas a 0 en la postura de levantarse, con cada gesto. Un GIF o una tira de
  fotogramas de cada uno, guardados en la carpeta.
- [ ] **Paso 6:** escribir `P6-respirar-y-despertar.md` con las tres respuestas, las capturas, el
  gesto elegido con sus números, los ángulos de la postura de levantarse (los usa R002-T024) y lo
  que no se probó. Borrar del lugar lo insertado y cerrarlo sin guardar.
  - **Pasa** si a 12 studs no se nota que crezcan la cabeza o el cuerno ni que algo resbale por
    el suelo, y `breathe` menos `still` es 0,5 ms o menos.
  - **Si no pasa:** `export.py` saca el cuerpo en dos mallas, el tronco (lo de las articulaciones
    `Chest`, `Belly`, `Paunch`, `Hips` y `Haunch`) y el resto, respira solo el tronco, y se
    repiten los pasos 3 y 4. Si así pasa, este plan se corrige antes de empezar R002-T048 (ver
    «Si P6 pasa solo con el cuerpo partido»).
  - **Si tampoco:** parar aquí y contárselo al usuario (D125).
- [ ] **Paso 7: commit.** El GIF del despertar se le enseña al usuario, salga como salga.

### R002-T048 · La ficha: esqueleto de esculpir y postura de dormir

- **Depende de:** R002-T047
- **Archivos:** modificar `creatures/gen/fiche.py`, `creatures/tests/helpers.py`,
  `creatures/tests/test_fiche.py`.

**Interfaces (produce):**

```python
# fiche.py
@dataclass(frozen=True)
class Joint:                          # una articulación del esqueleto de esculpir
    name: str
    parent: str | None                # solo la raíz no tiene
    pivot: Vec3
@dataclass(frozen=True)
class Bend:                           # cómo queda una articulación en la postura
    turns: tuple[tuple[str, float], ...] = ()   # (eje, grados), en el orden en que se hacen
    shift: Vec3 = (0.0, 0.0, 0.0)     # tx, ty, tz, en studs
    scale: Vec3 = (1.0, 1.0, 1.0)     # sx, sy, sz: una parte blanda que se aplasta
@dataclass(frozen=True)
class Asleep:
    copies: str                       # el animal y la conducta que copia; sale en la lámina
    side: str                         # "left" o "right": el lado sobre el que se echa
    joints: tuple[Joint, ...]         # los padres, antes que sus hijos
    pose: dict[str, Bend]             # solo las articulaciones que la postura mueve
Volume.asleep: str | None = None      # su articulación; None en los del hueso Eyes y sin [asleep]
Fiche.asleep: Asleep | None = None
Fiche.points_asleep: dict[str, str]   # la articulación de cada punto; por defecto, vacío
```

`rx`, `ry` y `rz` se guardan como `(("z", rz), ("y", ry), ("x", rx))`, que es `clips._turn`.
`mirror` en una articulación hace `<name>L` y `<name>R`, y un volumen con `mirror` cuelga de la
de su lado, igual que los huesos.

- [ ] **Paso 1: pruebas que fallan.**

```
creatures/tests/test_fiche.py
  test_a_fiche_without_a_sleeping_skeleton_loads_as_before   # VALID -> asleep is None, y ningún
                                                     # volumen tiene articulación
  test_a_fiche_says_its_sleeping_skeleton            # ASLEEP -> joints en orden, con ArmL y ArmR;
                                                     # HoofL cuelga de ArmL
  test_the_posture_says_what_it_copies_and_its_side  # sin copies, copies vacío, side = "up"
                                                     # -> FicheError "asleep.copies", "asleep.side"
  test_turns_keep_the_order_they_are_written_in      # turns = [["y", 60], ["z", -46]] se guarda así;
                                                     # rx = 10, rz = 4 -> (("z", 4), ("y", 0), ("x", 10))
  test_a_joint_turns_one_way_or_the_other            # rx y turns a la vez, un eje "w", sy = 0
                                                     # -> FicheError "asleep.pose.<Joint>...."
  test_a_posture_may_turn_a_joint_past_75_degrees    # rx = 110 carga
  test_a_volume_without_its_joint_is_named           # con [asleep], torso sin `asleep`
                                                     # -> FicheError "volume[0].asleep"
  test_a_joint_that_is_not_one_is_named              # asleep = "Wing"; pose.Wing; parent sin declarar
  test_the_eyes_take_no_joint                        # un volumen de Eyes con `asleep` -> FicheError
  test_a_joint_without_a_skeleton_is_named           # VALID con asleep = "Trunk" en un volumen
  test_a_point_says_its_joint                        # points.snout sin `asleep`, con [asleep]
  test_the_skeleton_has_one_root                     # dos articulaciones sin parent -> "asleep.joint"
```

- [ ] **Paso 2:** correrlas y verlas fallar.
- [ ] **Paso 3: implementar.** `helpers.ASLEEP` es `VALID` con un volumen más por mano, `hoof_f`
  (cápsula, hueso `LegF`), y con `[asleep]`: articulaciones `Trunk` (raíz), `Head`, `Arm`
  (`mirror`), `Hoof` (hija de `Arm`, `mirror`) y `Thigh` (`mirror`); `side = "left"`; postura de
  partida `Trunk` ty −0,65, `Arm` rx 80, `Hoof` rx −80 y `Thigh` rx 80. `helpers.glowing` sigue
  valiendo sobre ella: su chispa cuelga de `Head`.
- [ ] **Paso 4:** la suite entera en verde. **Paso 5: commit.**

### R002-T049 · Esculpido dormida: una malla que descansa en el suelo

- **Depende de:** R002-T048
- **Archivos:** crear `creatures/gen/asleep.py` y `creatures/tests/test_asleep.py`; modificar
  `sculpt.py`, `pipeline.py`, `test_sculpt.py`, `test_checks.py`.

**Interfaces (produce):**

```python
# sculpt.py
def sculpt(fiche: Fiche, pose: dict[str, np.ndarray] | None = None, coarse: int = 1,
           ground: str | None = None) -> Sculpt
# `ground` nombra el volumen que corta y es el suelo: no cuenta para la caja de la rejilla, que
# empieza en y = 0, y no se quita nada suelto (`removed` es 0).
# asleep.py
GROUND = "Ground"
BODY, GLOW = "SleepBody", "SleepGlow"   # sus nombres fuera del generador: entre las piezas de una
                                        # lámina, en el .glb y en assets.json
@dataclass(frozen=True)
class Lying:
    body: smooth.Shell            # lo que no brilla; studs desde el origen de la ficha, suelo en y = 0
    glow: smooth.Shell | None     # lo que brilla, aparte; None si nada brilla
    far: smooth.Shell             # entera, con celdas `coarse` veces mayores
    grid: Grid                    # sus celdas de cerca, para la identidad
    snout: Vec3 | None            # dónde queda `points.snout` en la postura
    sunk: float                   # parte de sus celdas que el suelo cortó, de 0 a 1
    adrift: int                   # celdas de los grupos que no llegan al suelo
    rests: float                  # studs² de las celdas que tocan el suelo
    footprint: tuple[float, float]   # ancho y largo de su caja, en studs
def rig(fiche: Fiche) -> Fiche    # copia: sus huesos son las articulaciones, sus volúmenes cuelgan
                                  # de ellas, sin los de Eyes y con el suelo como volumen que corta
def matrices(fiche: Fiche) -> dict[str, np.ndarray]   # 4 × 4 por articulación, de `fiche.asleep.pose`
def lie(fiche: Fiche, coarse: int) -> Lying
# pipeline.py
Build.lying: asleep.Lying | None  # None sin [asleep]; con ella, Build.far_sleep es lying.far
```

- [ ] **Paso 1: pruebas que fallan.**

```
creatures/tests/test_sculpt.py
  test_the_ground_is_left_out_of_the_box_of_the_grid # un suelo de 100 studs no agranda la rejilla,
                                                     # y ninguna celda llena queda bajo y = 0
  test_with_a_ground_nothing_loose_is_taken_away     # una bola suelta sobre el suelo sigue ahí
creatures/tests/test_asleep.py
  test_with_nothing_turned_it_is_the_standing_creature   # pose vacía: la caja de `body`, a menos
                                                     # de una celda de la de la rejilla de pie
  test_a_joint_carries_its_children                  # Arm rx 90: el pivote de HoofL acaba delante
                                                     # del hombro y a su altura
  test_turns_are_made_in_the_order_they_are_written  # y luego x no da la matriz de x luego y
  test_a_soft_part_is_scaled_about_its_pivot         # sy 0.5 en Trunk: la mitad de alto sobre el pivote
  test_what_is_under_the_ground_is_cut_flat          # ningún vértice bajo y = 0 y caras de fuera en y = 0
  test_a_hoof_cut_off_by_the_ground_still_lies_there # sus celdas siguen en la malla
  test_the_eyes_are_left_out                         # con ojos que brillan: ninguna cara de su color
  test_what_glows_is_a_mesh_apart                    # helpers.glowing: `glow` solo del color de la
                                                     # chispa y `body` sin él; sin brillo, None
  test_the_far_one_has_cells_twice_the_size          # misma caja a dos celdas lejanas; menos caras
  test_the_snout_goes_with_its_joint
  test_a_creature_let_down_too_far_is_mostly_sunk    # Trunk ty -1.5 -> sunk > 0.3
  test_a_creature_held_over_the_ground_rests_on_nothing   # Trunk ty +1 -> rests == 0, adrift > 0
creatures/tests/test_checks.py
  test_a_build_carries_the_creature_lying            # ASLEEP: build.lying y far_sleep is lying.far;
                                                     # VALID: lying is None y far_sleep como hoy
```

- [ ] **Paso 2:** verlas fallar.
- [ ] **Paso 3: implementar.** El código de partida es `rigged`, `matrices` y `shell` de
  `trials/P5-dormir/rig.py`; lo que allí son tablas (`JOINTS`, `OF_VOLUME`) aquí viene de la
  ficha. `sculpt` multiplica el radio de `_reach` por la mayor escala de la matriz. El brillo es
  la máscara de las celdas cuyo volumen cuelga, en la ficha, de un hueso que brilla. `sunk` se
  mide esculpiendo sin suelo con celdas `coarse`; `adrift`, llenando desde la capa más baja.
- [ ] **Paso 4:** suite en verde. **Paso 5: commit.**

### R002-T050 · Reducción del cuerpo dormido, de cerca y de lejos

- **Depende de:** R002-T049
- **Archivos:** modificar `creatures/gen/reduce.py`, `creatures/tests/helpers.py`
  (`fake_reduce`), `creatures/tests/test_reduce.py`.

**Interfaces (produce):**

```python
# reduce.py
SLEEP_BODY, SLEEP_GLOW = "sleep_body", "sleep_glow"
Reduced.sleep_body: mesh.Mesh | None = None    # posiciones desde el origen de la ficha
Reduced.sleep_glow: mesh.Mesh | None = None
def sleep_budgets(build: Build) -> dict[str, int]   # por SLEEP_BODY y SLEEP_GLOW; {} sin cuerpo dormido
```

`reduce`, `save`, `load`, `digest` y `match` conservan su firma.

- [ ] **Paso 1: pruebas que fallan.**

```
creatures/tests/test_reduce.py
  test_the_sleeping_body_and_its_glow_share_the_ceiling   # suman <= fiche.triangles; el brillo, >= 24
  test_a_creature_without_a_sleeping_body_has_no_sleeping_budgets
  test_the_run_is_told_the_sleeping_meshes_too       # el .json del trabajo lleva sleep_body y
                                                     # sleep_glow; far_sleep sale de lying.far
  test_the_sleeping_body_rests_at_zero               # min y de sleep_body == 0; el brillo, movido igual
  test_saved_sleeping_meshes_load_the_same
  test_a_file_without_sleeping_meshes_loads_without_them  # un .npz de hoy -> los dos en None
  test_the_digest_of_a_creature_without_a_sleeping_body_is_what_it_was   # fijado al valor de hoy
  test_the_digest_changes_with_the_sleeping_body
  test_a_sleeping_body_without_its_mesh_is_named     # match -> Mismatch con "sleep_body"
  test_a_sleeping_glow_without_its_mesh_is_named     # match -> Mismatch con "sleep_glow"
  # se saltan sin Blender
  test_the_sleeping_body_comes_back_at_or_under_its_budget
  test_the_far_sleeping_mesh_is_at_or_under_the_far_budget
```

- [ ] **Paso 2:** verlas fallar.
- [ ] **Paso 3: implementar.** Las dos cáscaras van en la misma corrida de Blender que las
  piezas. `budgets` y `sleep_budgets` comparten el reparto por superficie. `without_slivers` se
  aplica también a estas mallas, como hizo P5.
- [ ] **Paso 4:** suite en verde. **Paso 5: commit.**

### R002-T051 · La respiración como dato

- **Depende de:** R002-T050
- **Archivos:** modificar `creatures/gen/clips.py`, `pipeline.py`, `preview.py`, `luau.py`,
  `creatures/tests/test_clips.py`, `test_luau.py`.

**Interfaces (produce):**

```python
# clips.py
ASLEEP = ("Sleep", "Stir")
@dataclass(frozen=True)
class Breath:
    seconds: float     # la respiración entera
    inhale: float      # de ellos, inspirando
    taller: float      # cuánto crece su alto en lo más alto, en parte de 1
    wider: float       # cuánto crecen su ancho y su largo
    bubble: float      # el radio al que llega la burbuja al espirar, en studs; 0 es sin burbuja
def breaths(fiche: Fiche) -> dict[str, Breath]        # Sleep y Stir, en ese orden
def swell(breath: Breath, seconds: float) -> float    # de 0 a 1; da la vuelta al acabar el ciclo
def snore(breath: Breath, seconds: float) -> float    # el radio de la burbuja en ese instante
def make(fiche: Fiche) -> dict[str, Clip]             # con [asleep], sin Sleep ni Stir
# pipeline.py
Build.breaths: dict[str, clips.Breath]                # vacío sin cuerpo dormido
```

- [ ] **Paso 1: pruebas que fallan.**

```
creatures/tests/test_clips.py
  test_sleep_breathes_in_four_seconds                # Breath(4.0, 1.6, 0.025, 0.015, 0.12 * alto)
  test_stir_breathes_faster_and_half_as_far          # Breath(1.6, 0.64, 0.0125, 0.0075, 0.0)
  test_a_breath_swells_to_one_and_comes_back         # swell: 0 en 0, 1 en `inhale`, 0 en `seconds`,
                                                     # 0.5 a mitad de la inspiración, y da la vuelta
  test_the_bubble_grows_as_it_breathes_out_and_bursts   # 0 al inspirar; `bubble` al 75 % de la
                                                     # espiración; 0 después
  test_a_creature_without_a_snout_blows_no_bubble    # sin points.snout -> bubble 0
  test_a_creature_with_a_sleeping_body_has_no_bone_clips_to_sleep   # make(ASLEEP): Awake, Idle,
                                                     # Walk y Run
  test_awake_starts_from_the_posture_the_pieces_rise_from   # en su primera clave la raíz está
                                                     # donde la pone posture(fiche)
  test_a_creature_without_a_sleeping_body_keeps_its_six_clips
creatures/tests/test_luau.py
  test_the_module_names_the_clips_the_creature_has   # con cuerpo dormido, sin `Sleep = ` ni `Stir = `
```

- [ ] **Paso 2:** verlas fallar.
- [ ] **Paso 3: implementar.** `swell` es `_breath` de `trials/P5-dormir/build.py`. `Awake` de una
  ficha con `[asleep]` empieza con el gesto que eligió P6, con los números de su documento.
  `luau.data_module` recorre los clips que el `Build` tiene. En `preview.job`, lo justo para que
  no falle con un `Build` sin `Sleep`: la vuelta usa la primera clave de `Awake`; su forma
  definitiva es de R002-T053.
- [ ] **Paso 4:** suite en verde. **Paso 5: commit.**

### R002-T052 · Comprobaciones dormida e identidad con la postura

- **Depende de:** R002-T051
- **Archivos:** modificar `creatures/gen/checks.py`, `creatures/tests/test_checks.py`.

**Interfaces (produce):**

```python
# checks.py
MAX_SUNK_SHARE, MIN_REST_SHARE = 0.06, 0.10
# reglas nuevas de check(): "asleep_floats", "asleep_sunk", "asleep_rests", "triangles_asleep"
```

`check`, `identity` y `regressions` conservan su firma.

- [ ] **Paso 1: pruebas que fallan.**

```
creatures/tests/test_checks.py
  test_a_small_creature_asleep_has_no_problems       # ASLEEP con fake_reduce
  test_a_part_that_floats_asleep_is_a_problem        # una pata girada hacia arriba y suelta, o Trunk
                                                     # ty +1: regla "asleep_floats", con sus celdas
  test_a_creature_buried_asleep_is_a_problem         # Trunk ty -1.5: "asleep_sunk", cifra y 0.06
  test_a_creature_that_rests_on_a_point_is_a_problem # apoyo bajo el 10 % de la huella: "asleep_rests"
  test_a_sleeping_body_over_the_ceiling_is_a_problem # sleep_body + sleep_glow > triangles:
                                                     # "triangles_asleep"
  test_a_heavy_far_mesh_is_a_problem                 # la existente, también con cuerpo dormido
  test_a_creature_without_a_sleeping_body_is_checked_as_before   # ninguna regla "asleep_*"
  test_identity_changes_with_an_angle_of_the_posture
  test_identity_changes_with_a_joint_and_with_the_joint_of_a_volume
  test_identity_does_not_change_with_what_the_posture_copies_nor_its_side
  test_identity_of_a_creature_without_a_sleeping_body_is_what_it_was   # fijada al valor de hoy
```

- [ ] **Paso 2:** verlas fallar.
- [ ] **Paso 3: implementar.** Las cifras vienen de `build.lying`; los triángulos, de `reduced`.
  La identidad alimenta además `fiche.asleep.joints`, su `pose` ordenada, la articulación de cada
  volumen y de cada punto, las celdas y los colores de `lying.grid` y `build.breaths`.
- [ ] **Paso 4:** suite en verde. **Paso 5: commit.**

### R002-T053 · Lámina, vuelta y GIF con la bestia dormida

- **Depende de:** R002-T052
- **Archivos:** modificar `creatures/gen/preview.py`, `sheet.py`,
  `creatures/tests/test_preview.py`, `test_sheet.py`.

**Interfaces (produce):**

```python
# sheet.py
ASLEEP_VIEWS = ("asleep_three_quarter", "asleep_side", "asleep_top")
# CAPTIONS: "Dormida · tres cuartos", "Dormida · de lado", "Dormida · desde arriba"
def compose(views, title, lines) -> Image.Image       # una tercera fila cuando `views` las trae
# preview.py
SWAP_KEYS = 8
```

Entre las piezas del trabajo el cuerpo dormido y su brillo se llaman `asleep.BODY` y
`asleep.GLOW`.

`job`, `pack`, `header` y `render` conservan su firma.

- [ ] **Paso 1: pruebas que fallan.**

```
creatures/tests/test_sheet.py
  test_a_sheet_with_the_creature_asleep_has_a_third_row
  test_a_sheet_without_it_is_the_one_it_was          # mismo tamaño que hoy
creatures/tests/test_preview.py
  test_the_sleeping_body_is_painted_as_two_more_pieces   # pack: SleepBody y SleepGlow; el trabajo
                                                     # pone SleepGlow entre lo que brilla
  test_the_job_has_three_views_of_the_creature_asleep    # con side = "left", la de lado mira a 90°;
                                                     # con "right", a 270°; las piezas, escondidas
  test_the_standing_views_hide_the_sleeping_body
  test_the_turn_shows_the_sleeping_body_and_no_piece
  test_sleep_and_stir_are_the_breath                 # una toma por clave; en lo alto, la matriz de
                                                     # SleepBody tiene 1.015, 1.025, 1.015 en su
                                                     # diagonal y no mueve el suelo
  test_the_bubble_grows_at_the_sleeping_snout        # en `lying.snout`, no en el de las piezas
  test_awake_shows_the_swap                          # SWAP_KEYS tomas con el cuerpo y sin piezas, y
                                                     # después las del clip con piezas y sin cuerpo
  test_a_silhouette_has_the_sleeping_row_too         # en gris: fila dormida y vuelta, sin GIF de clips
  test_the_sheet_says_what_it_copies_and_its_footprint   # tercera línea: "Dormida: <copies> · huella
                                                     # 3.1 × 5.5 studs · 2.998 triángulos"
  test_a_creature_without_a_sleeping_body_is_painted_as_before   # mismas tomas que hoy
```

- [ ] **Paso 2:** verlas fallar.
- [ ] **Paso 3: implementar.** Las vistas dormida encuadran la caja del cuerpo dormido, con suelo.
  La matriz de la respiración es la de `final()` de `trials/P5-dormir/build.py`: crece alrededor
  del centro de su caja en el suelo, y `SleepGlow` con la misma. `render` hace un GIF por cada
  respiración y por cada clip. `bpy_preview.py` no cambia: P5 lo usó así.
- [ ] **Paso 4:** suite en verde. **Paso 5: commit.**

### R002-T054 · Exportación, `assets.json`, módulo de datos y órdenes

- **Depende de:** R002-T053
- **Archivos:** modificar `creatures/gen/luau.py`, `cli.py`, `creatures/tests/test_luau.py`,
  `test_cli.py`.

**Interfaces (produce):**

```python
# luau.py
def data_module(build: Build, reduced: Reduced, assets: dict) -> str   # con cuerpo dormido, `Asleep`
```

El campo que escribe, con el tipo de R002-T055:

```luau
Asleep = table.freeze({
	MeshId = "rbxassetid://…", Offset = Vector3.new(…), Size = Vector3.new(…),
	GlowMeshId = "rbxassetid://…", GlowOffset = Vector3.new(…), GlowSize = Vector3.new(…),
	GlowLevel = 1, Snout = Vector3.new(…), Breaths = BREATHS,
}),
```

Sin nada que brille, `GlowMeshId = ""` y lo demás del brillo a cero. En el `.glb` y en
`assets["meshes"]` las dos mallas se llaman `asleep.BODY` y `asleep.GLOW`.

- [ ] **Paso 1: pruebas que fallan.**

```
creatures/tests/test_luau.py
  test_a_creature_with_a_sleeping_body_says_it       # MeshId, y Offset y Size de la caja de sleep_body
  test_its_breaths_are_the_ones_of_the_build         # Sleep y Stir con sus cinco números
  test_the_sleeping_snout_is_where_the_posture_puts_it
  test_the_sleeping_glow_is_as_bright_as_its_brightest_bone
  test_a_sleeping_body_that_does_not_glow_has_an_empty_glow_id
  test_a_creature_without_a_sleeping_body_has_the_module_it_had   # sin la palabra "Asleep"
creatures/tests/test_cli.py
  test_check_says_a_creature_has_no_sleeping_body    # una línea con "no sleeping body", salida 0
  test_approve_refuses_a_creature_without_a_sleeping_body   # una línea, salida 1, nada copiado
  test_the_glb_carries_the_sleeping_body_and_its_glow    # con Blender: mallas SleepBody y SleepGlow
  test_luau_refuses_assets_without_the_sleeping_body # una línea que nombra SleepBody
  test_luau_refuses_assets_without_the_sleeping_glow # una línea que nombra SleepGlow
  test_luau_asks_no_sleeping_glow_of_a_creature_that_does_not_glow
```

- [ ] **Paso 2:** verlas fallar.
- [ ] **Paso 3: implementar.** En el `.glb`, las dos mallas dormidas van juntas, dos largos de la
  criatura detrás de las piezas. `_assets` las añade a lo que pide. `approve` se niega antes de
  copiar: «`<id>` has no sleeping body: write its `[asleep]` and paint it again».
- [ ] **Paso 4:** suite en verde, y `py -m gen check meadow_rare` corre de principio a fin y dice
  que la Snorehorn aún no tiene cuerpo dormido.
- [ ] **Paso 5: commit.**

### R002-T055 · El tipo `Creature`, la respiración y las plantillas del cuerpo dormido

- **Depende de:** R002-T047 (no espera al generador: el contrato es el de este plan)
- **Archivos:** modificar `src/shared/Types/Creature.luau`,
  `src/client/Controllers/BeastView/CreaturePose.luau`, `CreatureTemplates.luau`; crear
  `tests/fakes/FakeSleeper.luau`; `tests/client/Controllers/BeastView/CreaturePose.spec.luau`,
  `CreatureTemplates.spec.luau`.

**Interfaces (produce):**

```luau
-- Types/Creature.luau
export type Breath = {
	read Seconds: number, read Inhale: number, read Taller: number, read Wider: number,
	read Bubble: number, -- the radius the snore bubble grows to; 0 is no bubble
}
export type Asleep = {
	read MeshId: string, read Offset: Vector3, read Size: Vector3,
	read GlowMeshId: string, -- empty when nothing glows
	read GlowOffset: Vector3, read GlowSize: Vector3, read GlowLevel: number,
	read Snout: Vector3, -- where the bubble grows, from the creature's origin
	read Breaths: { [string]: Breath }, -- Sleep and Stir
}
-- Creature gana:  read Asleep: Asleep?
-- CreaturePose.luau
function CreaturePose.lying(creature: Creature.Creature, clipName: string): Creature.Asleep?
function CreaturePose.swell(breath: Creature.Breath, seconds: number): number
function CreaturePose.snore(breath: Creature.Breath, seconds: number): number
-- CreatureTemplates.luau
export type Templates = {
	pieces: { [string]: BasePart }, farSleep: BasePart, farStand: BasePart,
	asleep: BasePart?, asleepGlow: BasePart?, -- named SleepBody and SleepGlow
}
```

- [ ] **Paso 1: pruebas que fallan.**

```
tests/client/Controllers/BeastView/CreaturePose.spec.luau
  "draws the sleeping body for Sleep and Stir, and for no other clip"   -- lying(FakeSleeper, ...)
  "draws no sleeping body for a creature that has none"   -- lying(FakeCreature, "Sleep") == nil
  "swells to one at the end of the breath in and back to nothing"   -- como clips.swell
  "wraps a breath past its end"
  "grows the bubble while it breathes out and bursts it"  -- como clips.snore
  "names a sleeping body without the breath of Sleep or of Stir"   -- problem() ~= nil
  "names a breath that is not longer than its breath in"  -- Inhale >= Seconds, Seconds <= 0
tests/client/Controllers/BeastView/CreatureTemplates.spec.luau
  "makes the sleeping body and its glow, the glow in neon at its level"
  "makes no glow for a sleeping body that does not glow"  -- GlowMeshId = "" -> asleepGlow == nil
  "leaves a species whose sleeping glow mesh fails without templates, and says so"
  "makes no sleeping body for a creature without one"     -- FakeCreature: asleep == nil
```

- [ ] **Paso 2:** `jest-roblox --testPathPattern BeastView` y verlas fallar.
- [ ] **Paso 3: implementar.** `FakeSleeper` es `FakeCreature` sin los clips `Sleep` y `Stir` y
  con `Asleep`: cuerpo de 2 × 1 × 3 con `Offset` (0, 0,5, 0), brillo, y `Breaths` con los números
  de D122 y `Bubble = 0.3` en `Sleep`. `swell` y `snore` son las fórmulas de `clips.py`.
- [ ] **Paso 4:** `lune run tools/check` completo. **Paso 5: commit.**

### R002-T056 · El juego dibuja el cuerpo dormido: respira, en brazos, de lejos y la burbuja

- **Depende de:** R002-T055
- **Archivos:** modificar `src/client/Controllers/BeastView/CreatureDrawings.luau`,
  `tests/client/Controllers/BeastView/CreatureDrawings.spec.luau`, `Creatures.spec.luau`.

`CreatureDrawings.build`, `play`, `step` y los demás conservan su firma.

- [ ] **Paso 1: pruebas que fallan.**

```
tests/client/Controllers/BeastView/CreatureDrawings.spec.luau
  "shows the sleeping body of a near creature that sleeps, and none of its pieces"
  "breathes: at the top of the breath it is taller and wider, and still on the ground"
      -- tras Inhale segundos: Size == reposo * (1.015, 1.025, 1.015) y su cara de abajo, en el suelo
  "keeps what glows where it grows from as the body breathes"
      -- el centro de SleepGlow, escalado alrededor del mismo punto del suelo
  "does not breathe beyond the nearest it may animate"   -- maxAnimated 0: Size de reposo
  "blows the snore bubble at the sleeping snout while it breathes out"
  "shows the far sleeping mesh of a far creature, and neither its body nor its pieces"
  "builds a drawing that is not animated as its sleeping body alone, and leaves it still"
      -- sin piezas ni FarSleep entre sus hijos; mismo Size tras varios pasos
  "draws a creature without a sleeping body as before, beside one that has it"
      -- dos especies en la misma configuración: una mueve sus piezas con Sleep, la otra respira
tests/client/Controllers/BeastView/Creatures.spec.luau
  "hands the arms the sleeping body of a creature that has one"
```

- [ ] **Paso 2:** verlas fallar.
- [ ] **Paso 3: implementar.** La regla es `CreaturePose.lying(creature, clip)`: con ella de
  cerca se ve el cuerpo y no las piezas; sin ella, lo de hoy. Un dibujo animado clona además sus
  piezas, escondidas y en la primera clave de `Awake`. Dentro de `animate`, con `b = swell(...)`:

  ```
  grow   = (1 + Wider·b, 1 + Taller·b, 1 + Wider·b)
  about  = (Asleep.Offset.X, 0, Asleep.Offset.Z)
  Size   = tamaño de reposo × grow
  centro = about + (su Offset − about) × grow        -- del cuerpo y de su brillo
  ```

  El `Size` se asigna y el sitio va a `parts` y `places`, al mismo `BulkMoveTo`. Los tamaños de
  reposo se guardan en el `Drawing` al construirlo: el paso no crea tablas ni instancias. La
  burbuja sale de `snore` y de `Asleep.Snout`, movido con la misma cuenta.
- [ ] **Paso 4:** `lune run tools/check` completo. **Paso 5: commit.**

### R002-T057 · El cambio de malla al despertar y de vuelta

- **Depende de:** R002-T056
- **Archivos:** modificar `src/client/Controllers/BeastView/CreatureDrawings.luau`,
  `tests/client/Controllers/BeastView/CreatureDrawings.spec.luau`, `Creatures.spec.luau`.

- [ ] **Paso 1: pruebas que fallan.**

```
tests/client/Controllers/BeastView/CreatureDrawings.spec.luau
  "swaps the body for the pieces on the first frame of Awake, without a blend"
      -- tras play("Run") y un paso: SleepBody escondido, y cada pieza donde la pone
      -- sample(Awake, FRAME), no a medio camino de otra pose
  "never shows the body and the pieces together, nor neither of them"
      -- fotograma a fotograma, de dormida a Run y de vuelta a Sleep
  "goes back to its sleeping body at once when it sleeps again"
      -- cambio seco: piezas escondidas en el paso siguiente y el cuerpo en su tamaño de reposo
  "wakes a creature without an Awake clip straight into its pieces"
  "shows the standing far mesh of a far creature that wakes, and its pieces once it is near"
  "still melts between two clips of the pieces"      -- de Run a Idle, la mezcla de 0,2 s de hoy
tests/client/Controllers/BeastView/Creatures.spec.luau
  "draws a beast that wakes in somebody's arms with its pieces"
      -- State de Carried a Loose con Awake: tras un paso, el dibujo del mundo no enseña SleepBody
```

- [ ] **Paso 2:** verlas fallar.
- [ ] **Paso 3: implementar.** En `play`, cuando `lying` deja de valer o empieza a valer para el
  clip nuevo, `from` es `nil` y `blendLeft` 0. El cambio de lo que se ve sigue en `showLevel`,
  que corre para todo dibujo en cada paso, animado o no.
- [ ] **Paso 4:** `lune run tools/check` completo. **Paso 5: commit.**

### R002-T058 · README y skill al día

- **Depende de:** R002-T054
- **Archivos:** modificar `creatures/README.md` y `.claude/skills/creature-generator/SKILL.md`.

- [ ] **Paso 1:** README. La ficha: `[asleep]` con un ejemplo corto, qué son `copies` y `side`,
  cómo se asienta, y que `sleep` y `sleep_pose` son ya la postura de levantarse. Las órdenes: lo
  que `check` dice y por qué `approve` se niega sin cuerpo dormido; lo que enseñan la lámina, la
  vuelta, `Sleep.gif` y `Awake.gif`. La subida: `SleepBody` y `SleepGlow` en `assets.json`.
- [ ] **Paso 2:** la skill, con `superpowers:writing-skills`. La segunda puerta juzga también la
  postura dormida, junto a una foto del animal que copia; la tercera enseña la respiración y el
  cambio de malla, y su captura dentro del juego es de la bestia dormida. Dos filas en «Errores
  frecuentes»: enseñar una postura sin mirar antes la fila dormida desde arriba y de lado, y
  afinar `sleep_pose` creyendo que es como duerme.
- [ ] **Paso 3:** `node C:\Users\xkodi\agent-kit\scripts\check-agent-refs.mjs` si existe, sin
  enlaces rotos. **Paso 4: commit.**

### R002-T024 · Snorehorn (cambia)

- **Depende de:** R002-T054, R002-T057 y R002-T058 · **Aprobación:** del usuario, segunda puerta
  de la postura dormida y tercera puerta entera.
- **Archivos:** `creatures/fichas/meadow_rare.toml`, `creatures/approved/meadow_rare/`,
  `src/shared/Config/Creatures/`, `creatures/rounds.md`.

Con la skill `creature-generator`. Su silueta de pie ya está aprobada y no cambia.

- [ ] **Paso 1:** `[asleep]` en la ficha, desde la prueba P5: las articulaciones de `JOINTS`, la
  articulación de cada volumen según `OF_VOLUME` (las púas de la joroba, `Chest` por delante de
  z = −0,2 y `Belly` por detrás; la cabeza y el cuerno, las suyas), la postura `vientre` de
  `postures.py`, su `copies`, `side = "left"` y el punto `snout` en `Head`. El comentario de
  cabecera deja de decir que duerme de bruces (D120).
- [ ] **Paso 2:** `sleep` y `sleep_pose` pasan a los ángulos de levantarse que dejó P6.
- [ ] **Paso 3:** antes de enseñar nada, corregir lo que P5 anotó de la postura 1 hasta donde den
  los ángulos: las patas traseras que se leen como bultos, las pezuñas delanteras que el suelo
  corta, y la barba y el mechón cortados a ras.
- [ ] **Paso 4: segunda puerta de la postura.** `silhouette`: la fila dormida y la vuelta, junto
  a una foto de un jabalí echado.
- [ ] **Paso 5: tercera puerta.** `preview`: color, `Sleep.gif`, `Awake.gif` y retrato; y, antes
  de darla por buena, una captura dentro del juego dormida de cerca y un GIF despertando.
- [ ] **Paso 6:** `approve`, `export`, subida, `assets.json` con `SleepBody` y `SleepGlow`,
  `luau`, `lune run tools/check`, verla en Studio. Rondas anotadas en `creatures/rounds.md`.

## Si P6 pasa solo con el cuerpo partido

Antes de empezar R002-T048 se corrige este plan y se actualiza Linear. Lo que cambia:

- **Ficha (R002-T048):** una articulación lleva `breathes = true` si es del tronco.
- **Generador (R002-T049, T050, T053, T054):** el cuerpo dormido sale en dos mallas, `SleepBody`
  (lo que respira) y `SleepStill` (el resto, con lo que brilla aparte como hoy); el techo se
  reparte entre las tres por superficie, y la respiración de la lámina mueve solo la primera.
- **Juego (R002-T055, T056):** `Asleep` gana `StillMeshId`, `StillOffset` y `StillSize`; el paso
  cambia de tamaño solo `SleepBody`, alrededor del centro de su propia caja en el suelo.

## Lo que cambia en las tareas que ya existían

- **R002-T024 (Snorehorn):** la de arriba. Depende además de R002-T054, R002-T057 y R002-T058.
- **R002-T044 y R002-T045 (Snoozer y Dandy Dozer en low poly):** dependen además de R002-T054 y
  R002-T057 y nacen con su cuerpo dormido: su ficha lleva `[asleep]` (en ovillo como un tejón;
  acurrucada como el perro de la foto del usuario, D126) y su segunda puerta juzga también esa
  postura. Hasta entonces el juego las dibuja dormidas con sus piezas (D124).
- **R002-T025 (Thundernap):** depende además de R002-T054 y R002-T057. Echada sobre el vientre,
  como un bisonte.
- **R002-T021 (mutaciones):** depende además de R002-T054. Cada variante lleva su cuerpo dormido.
- **R002-T022 (tamaños):** depende además de R002-T057. La escala vale también para el cuerpo
  dormido y para el punto alrededor del que crece.
- **R002-T026 (Meadow entero en el juego):** depende además de R002-T057. En brazos, `Stir` es
  el cuerpo dormido respirando más rápido (D122); en el corral pasa a las piezas, despierta.
- **D107** queda sin efecto en lo de dormir de bruces (D120).

## Orden y paralelismo

`T047` primero y sola. Después, dos líneas a la vez, que no tocan los mismos archivos: el
generador, `T048 → T049 → T050 → T051 → T052 → T053 → T054`, cada una sobre lo que produce la
anterior; y el juego, `T055 → T056 → T057`. `T058` tras `T054`. `T024` cuando estén `T054`,
`T057` y `T058`; después `T044 ‖ T045`, y a la vez que ellas `T021`, `T022` y `T025`.

## Linear

Hito `002·S3 Las cuatro de Meadow`, subido y leído de vuelta el 2026-12-19. Issues en Backlog y
sin asignar, con sus dependencias como bloqueos:

| Tarea | Issue | | Tarea | Issue |
|---|---|---|---|---|
| R002-T046 | DESA-396 (Done) | | R002-T053 | DESA-403 |
| R002-T047 | DESA-397 (In Progress) | | R002-T054 | DESA-404 |
| R002-T048 | DESA-398 | | R002-T055 | DESA-405 |
| R002-T049 | DESA-399 | | R002-T056 | DESA-406 |
| R002-T050 | DESA-400 | | R002-T057 | DESA-407 |
| R002-T051 | DESA-401 | | R002-T058 | DESA-408 |
| R002-T052 | DESA-402 | | | |

Actualizadas: los bloqueos de DESA-371, DESA-372, DESA-374, DESA-375, DESA-376, DESA-394 y
DESA-395, y la descripción de DESA-374, DESA-394 y DESA-395. La descripción sigue el formato de
DESA-391.

## Autorrevisión de writing-plans

- **Cobertura.** Animal real y postura (D119, D120, D126): T048, T024. Cuerpo propio, corte del
  suelo, sin ojos y brillo aparte (D121): T048, T049, T050. Respiración y `Stir` (D122): T051,
  T056. Cambio de malla y postura de levantarse (D123): T051, T053, T057, T024. Convivencia
  (D124): T048, T054, T055, T056. Prueba P6 (D125): T047. Comprobaciones e identidad: T052.
  Lámina y GIF: T053. Exportación y `assets.json`: T054. Documentos: T046, T058.
- **Dónde el reparto no es el del encargo.** La reducción (T050) y la respiración (T051) van
  aparte del esculpido: cada una tiene su módulo y su ciclo de pruebas. El tipo, la cuenta de la
  respiración y las plantillas van juntos (T055) porque ninguno se prueba sin `FakeSleeper`. El
  juego no espera al generador: su contrato es el tipo `Asleep` de este plan.
- **Fuera de este plan.** Un despertar continuo, gestos dormida más allá de respirar, `Stir` en
  brazos y el corral despierto (R002-T026), mutaciones y tamaños. Medir en un teléfono sigue
  pendiente desde D67.
- **Review Focus.** Línea 1 en T048 y T054; 2 en T052; 3 en T054 y T055; 4 en T056; 5 en T057.
- **Tipos.** `Asleep`, `Joint` y `Bend` (T048) entran en `asleep.lie` (T049); `Lying` (T049), en
  `reduce` (T050), `checks` (T052) y `preview` (T053); `Breath` (T051), en `preview` (T053) y
  `luau` (T054). Dentro de `reduced.npz` el cuerpo dormido es `reduce.SLEEP_BODY`
  (`"sleep_body"`) y fuera del generador `asleep.BODY` (`"SleepBody"`), como `far_sleep` y
  `FarSleep` hoy. El `Asleep` que escribe `luau` (T054) es el tipo de
  T055, y `swell` y `snore` son la misma cuenta en `clips.py` y en `CreaturePose.luau`.
- **Proporción.** Unas 820 líneas para trece tareas nuevas, frente a 531 para once en
  `plan-low-poly.md`: lo de más son las listas de pruebas, en dos lenguajes, y la tabla de
  valores. Ningún paso lleva el cuerpo de una función; la única cuenta escrita es la de crecer.
- **Lo que este plan no puede fijar.** El gesto de `Awake` y los ángulos de levantarse de la
  Snorehorn salen de P6; el plan nombra los tres candidatos y el que vale si ninguno gana.
