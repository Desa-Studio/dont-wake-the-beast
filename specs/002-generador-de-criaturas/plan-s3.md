# Plan de implementación · Generador de criaturas · Hito S3 · Las cuatro de Meadow

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que las cuatro bestias de Meadow estén dentro del juego como criaturas, con sus tres
mutaciones y sus tres tamaños, y que se animen también en brazos y en el corral.

**Architecture:** una mutación es otra construcción de la misma ficha, con la paleta cambiada y
un rasgo de forma añadido; sale con sus propias mallas. El tamaño lo aplica el cliente escalando
el dibujo. El dibujante deja de tratar aparte a las bestias mutadas, cargadas o encerradas.

**Tech Stack:** el de [plan-s2.md](plan-s2.md).

**Spec:** [spec.md](spec.md), [decisions.md](decisions.md) (D01 a D99), el
[bestiario](bestiario.md) aprobado y las reglas de [creatures/rules.md](../../creatures/rules.md).

## Global Constraints

Valen las de `plan.md` y `plan-s2.md`. Además:

- Reglas del usuario (2026-12-14): nada de aspecto de mob de Minecraft; mucho detalle, con al
  menos 50 ladrillos en el lado más largo.
- Topes de partida, sin medir en un teléfono (D91): 16.000 triángulos de cerca y 2.500 en cada
  malla lejana.
- Una criatura aprobada no cambia: añadirle mutaciones a su ficha no altera su identidad (D97).
- Cada criatura nueva se hace con la skill `creature-generator`. Sus líneas del bestiario ya
  están aprobadas: empiezan en la segunda puerta.
- Nada se sube a Roblox antes de la tercera puerta de esa criatura o de esa mutación.

## Review Focus

1. **Una mutación que la ficha no tiene** (el juego manda `Crystal` y la criatura solo trae
   `Golden`). Se espera la criatura base, sin error (R002-T021).
2. **Una malla de una mutación no carga.** Se espera la criatura base para esa bestia, y un
   aviso (R002-T021).
3. **Un tamaño desconocido** en el atributo de la bestia. Se espera el tamaño normal (R002-T022).
4. **Añadir una mutación cambia la criatura base aprobada.** Se espera que `check --all` siga sin
   nombrarla (R002-T021).
5. **Una criatura en brazos que se suelta o se destruye** mientras se anima. Se espera que deje
   de animarse y no quede nada apuntándola (R002-T026).

## Decisiones de este plan

| Decisión | Resumen |
|---|---|
| D95 | Pregunta abierta al usuario: el tamaño del ladrillo en las bestias grandes |
| D96 | Una mutación es una variante de la ficha: materiales cambiados y volúmenes añadidos, con mallas propias |
| D97 | La identidad de una criatura no incluye sus mutaciones; cada mutación tiene la suya |
| D98 | El tamaño lo aplica el cliente: 0,8 y 1,25 según un atributo de la bestia; su efecto en el juego es de la spec 001 |
| D99 | En brazos y en el corral la criatura se anima; pasear por el corral sigue siendo de la spec 001 |

---

### R002-T020 · Plan detallado de S3

- [x] Este documento, las decisiones D95 a D99, `tasks.json` y `tasks.md` en su versión 4, y Linear.

### R002-T021 · Mutaciones

- **Depende de:** R002-T020 · **Aprobación:** del usuario (el aspecto de las tres mutaciones de
  cada criatura).
- **Archivos:** modificar `creatures/gen/fiche.py`, `pipeline.py`, `checks.py`, `preview.py`,
  `sheet.py`, `luau.py`, `cli.py`, `src/shared/Types/Creature.luau`,
  `src/shared/Types/ClientContext.luau`, `src/shared/Config/CreatureView.luau`,
  `src/client/Controllers/BeastView/CreatureTemplates.luau`, `CreatureDrawings.luau`,
  `CreatureLevels.luau`, `CreaturePose.luau`, `CreatureSleeper.luau`, `init.luau`,
  `Controllers/Carry/Follow.luau`, `Controllers/PenView/Herd.luau`, sus pruebas y
  `creatures/README.md`; crear en `BeastView/` `CreatureVariants.luau`, `CreatureAssembly.luau` y
  `CreatureArrivals.luau`.

**Interfaces (produce):**

```python
# fiche.py
MUTATIONS = ("Golden", "Crystal", "Shadow")          # los nombres de Config/Mutations del juego
@dataclass(frozen=True) class Mutation: name: str; materials: tuple[Material, ...]; volumes: tuple[Volume, ...]
Fiche.mutations: tuple[Mutation, ...]                 # vacío si la ficha no trae ninguna
def mutated(fiche: Fiche, name: str) -> Fiche         # la ficha con esa paleta y esos volúmenes, sin mutaciones
# pipeline.py
def variants(fiche: Fiche) -> dict[str, Build]        # una construcción por mutación de la ficha
# preview.py
def mutation_sheet(base: Build, variants: dict[str, Build], outdir: Path) -> Path   # mutations.png
```

```luau
-- Types/Creature.luau: lo que cambia en una mutación; huesos y animaciones son los de la base.
export type Variant = {
	read Pieces: { Piece },
	read FarSleepMeshId: string, read FarSleepOffset: Vector3, read FarSleepSize: Vector3,
	read FarStandMeshId: string, read FarStandOffset: Vector3, read FarStandSize: Vector3,
	read Asleep: Asleep?,
}
-- Creature gana: read Variants: { [string]: Variant }?
-- CreatureVariants.of(species, mutation: string?): Source?    -- de qué se dibuja ahora y qué espera
-- CreatureDrawings.build(spec: DrawingSpec, bodyHeight: number?)    -- la mutación, en spec.mutation
-- Config/CreatureView: DressedPerFrame    -- cuántos dibujos cambian a su variante por fotograma
-- BeastView.isCreature(species: string?): boolean    -- con mutación o sin ella
-- BeastView.Dressed: Signal<Model>    -- un dibujo acaba de cambiar a su variante, y de tamaño
```

Reglas:
- En la ficha, `[mutation.Golden.materials.<nombre>]` sustituye un material de la base por otro
  con el mismo nombre, y `[[mutation.Golden.volume]]` añade volúmenes, que van a huesos que la
  base ya tiene. Una mutación no añade huesos: comparte las animaciones.
- `mutated` rechaza un nombre que la ficha no trae con `FicheError`, campo `mutation`.
- Cada variante pasa por `check` como una criatura más. Lo que brilla sigue siendo un rasgo y
  los ojos (D14).
- `identity` de la base no mira `fiche.mutations` (D97).
- `approved/<id>/assets.json` gana `variants: { "Golden": { "meshes": {…} } }`. `export` escribe
  un `.glb` por variante. `approve` y `luau` exigen la identidad de cada variante igual que la de
  la base.
- En el juego: una bestia con mutación se dibuja con su variante si existe y cargó; si no, con
  la criatura base, teñida del tono de la mutación (D135). Deja de volver a los bloques (cambia la
  regla de S2).
- `mutations.png`: una fila por mutación, dormida y despierta en tres cuartos, con la base
  arriba para comparar.

- [x] **Paso 1: pruebas que fallan** (Python):

```python
# test_fiche.py
def test_a_mutation_swaps_a_material_and_adds_volumes(self):
def test_an_unknown_mutation_names_its_field(self):          # FicheError, field == "mutation"
def test_a_mutation_cannot_add_a_bone(self):                  # su volumen nombra un hueso que la base no tiene
def test_a_mutation_name_must_be_one_of_the_game(self):
# test_checks.py
def test_adding_a_mutation_leaves_the_identity_of_the_base(self):
def test_each_variant_has_its_own_identity(self):
# test_luau.py
def test_the_module_lists_its_variants(self):
def test_a_variant_without_its_meshes_is_named(self):
# test_cli.py
def test_export_writes_one_file_per_variant(self):
def test_luau_refuses_a_variant_that_changed_since_it_was_approved(self):
```

- [x] **Paso 2: pruebas que fallan** (Luau):

```
tests/client/Controllers/BeastView/Variants.spec.luau
  "draws a mutated beast with the pieces of its variant"
  "draws the base creature painted in the accent of the mutation"
  "keeps the painted base when a mesh of a variant fails, and says so once"
tests/client/Controllers/BeastView/Arrivals.spec.luau    -- el cambio por lotes y los datos malos
tests/client/Controllers/BeastView/Mutants.spec.luau     -- corral, brazos y huida
tests/client/Controllers/Carry/Mutants.spec.luau         -- carro, y soltarla con la variante en camino
tests/client/Controllers/BeastView/Creatures.spec.luau
  "draws a beast with a mutation as its creature"      -- sustituye a «keeps the blocks of a beast with a mutation»
```

- [x] **Paso 3:** implementar. **Paso 4:** las dos suites y `lune run tools/check` en verde.
- [ ] **Paso 5:** escribir las tres mutaciones de la Snoozer en su ficha y generar
  `mutations.png`. Preparar además, en Studio, la alternativa barata de D69 (la criatura entera
  de un color con `SurfaceAppearance`) para una mutación. Enseñar las dos al usuario y esperar.
- [ ] **Paso 6:** con su sí: subir las variantes, `luau`, verla en el juego. Commit.

### R002-T022 · Tamaños

- **Depende de:** R002-T020
- **Archivos:** modificar `src/shared/Config/CreatureView.luau`, `CreatureDrawings.luau`,
  `BeastView/init.luau`, `creatures/gen/preview.py`, `cli.py`, sus pruebas.

**Interfaces (produce):**

```luau
-- Config/CreatureView: Sizes = { Small = 0.8, Large = 1.25 }, SizeAttribute = "Size"
-- CreatureDrawings.build(name, species, animated, bodyHeight, mutation, scale: number?)
```

Reglas:
- El cliente lee el atributo `Size` de la bestia (`"Small"`, `"Large"` o nada). Un valor que no
  conoce es tamaño normal. Poner ese atributo y lo que pesa o paga cada tamaño es de la spec 001.
- Escalar es multiplicar el tamaño de cada pieza y su sitio respecto al origen; las animaciones
  no cambian, sus desplazamientos se multiplican por la escala.
- `py -m gen preview` añade `sizes.png`: la criatura en sus tres tamaños junto al personaje.

- [ ] **Paso 1: pruebas que fallan:**

```
tests/client/Controllers/BeastView/CreatureDrawings.spec.luau
  "draws a large beast a quarter bigger, standing on the same ground"
  "draws a beast of an unknown size at its normal size"
creatures/tests/test_preview.py
  test_a_colour_job_has_the_three_sizes
```

- [ ] **Paso 2:** implementar. **Paso 3:** suites y puerta en verde. **Paso 4: commit.**

### R002-T023 · Dandy Dozer · R002-T024 · Snorehorn · R002-T025 · Thundernap

- **Dependen de:** R002-T021 y R002-T022 para subirse; su segunda puerta no depende de nada.
- **Aprobación:** del usuario, segunda y tercera puerta de cada una.
- **Archivos:** `creatures/fichas/meadow_uncommon.toml`, `meadow_rare.toml`, `meadow_epic.toml`,
  `creatures/approved/<id>/`, `src/shared/Config/Creatures/`, `creatures/rounds.md`.

Cada una sigue la skill `creature-generator`:

- [ ] **Paso 1:** ficha desde su línea del bestiario, con rótulas en cada hueso que gira y las
  reglas de `creatures/rules.md`.
- [ ] **Paso 2: segunda puerta.** Las tres siluetas se enseñan juntas, para que el usuario las
  compare entre sí y con la Snoozer.
- [ ] **Paso 3: tercera puerta**, con `mutations.png` y `sizes.png`.
- [ ] **Paso 4:** `approve`, `export`, subida, `luau`, puerta del juego, verla en Studio.

Lo que cada una pide al generador, si no lo tiene: la postura panza arriba con las patas al aire
(Dandy Dozer), dormir de pie cabeceando (Thundernap) y un cuerno como rasgo que brilla
(Snorehorn). Se añade con su prueba en la tarea de la criatura que lo estrena.

### R002-T026 · Meadow entero en el juego

- **Depende de:** R002-T023, R002-T024 y R002-T025
- **Archivos:** modificar `src/client/Controllers/BeastView/init.luau`,
  `src/client/Controllers/Carry/Follow.luau`, `src/client/Controllers/PenView/init.luau`,
  `src/shared/Types/ClientContext.luau`, sus pruebas; `trials/P3-meadow-en-el-juego.md`.

Reglas:
- `BeastView.buildDrawing` devuelve una criatura que se anima, y `BeastView.playDrawing(drawing,
  clip)` le dice qué animación. En brazos: `Sleep`, o `Stir` cuando la bestia está inquieta, en
  lugar del giro de cuerpo entero de hoy (D57). En el corral: `Idle`.
- Quien pide un dibujo lo destruye; al destruirlo deja de animarse.

- [ ] **Paso 1: pruebas que fallan:**

```
tests/client/Controllers/Carry.spec.luau
  "a carried creature sleeps, and stirs while it is restless"
tests/client/Controllers/PenView.spec.luau
  "a penned creature stands awake"
tests/client/Controllers/BeastView/Creatures.spec.luau
  "a drawing handed out stops moving once it is destroyed"
```

- [ ] **Paso 2:** implementar. **Paso 3:** puerta del juego en verde.
- [ ] **Paso 4: medir.** En Studio, las cuatro especies con mutaciones y tamaños: llamadas de
  dibujo, triángulos y tiempo del paso de animación con 40 animadas y 120 a la vista, como en P2.
  Anotarlo en `trials/P3-meadow-en-el-juego.md`, con lo que sigue sin medirse.
- [ ] **Paso 5: commit.**

### R002-T027 · Cierre de S3

- **Depende de:** R002-T026
- [ ] Revisión con contexto limpio y corrección de lo importante.
- [ ] Entrada de S3 en `acceptance-evidence.md`, con las rondas de cada criatura (D45).
- [ ] Anotar en la spec 001 que su lanzamiento se vuelve a planificar (D25) y qué reglas del
  juego esperan: el atributo de tamaño y su balance, el paseo por el corral, «Beast effects».
- [ ] Integrar, Linear y traspaso.

## Orden y paralelismo

`T021 ‖ T022` tocan los dos `CreatureDrawings.luau`: T022 espera al commit de T021 para ese
archivo. Las fichas y las segundas puertas de T023 a T025 pueden ir antes y a la vez que T021 y
T022. `T026` y `T027`, al final.

## Linear

Hito `002·S3 Las cuatro de Meadow`: R002-T020 = DESA-370 … R002-T027 = DESA-377. Descripciones
actualizadas el 2026-12-14 con este plan.

## Autorrevisión de writing-plans

- **Cobertura.** Mutaciones (D17, D33, D69): T021. Tamaños (D06, D16, D32): T022. Las tres
  criaturas: T023 a T025. Animar en brazos y en el corral (D39, D57, lo aplazado por D82): T026.
  Medición con criaturas reales: T026. Lanzamiento replanificado (D25): T027.
- **Fuera de este hito.** El atributo de tamaño en el servidor y su balance, el paseo por el
  corral y el ajuste «Beast effects»: spec 001. Animar bípedo, reptante y masa: S4.
- **Review Focus.** Líneas 1, 2 y 4 en T021; 3 en T022; 5 en T026.
- **Pregunta abierta.** D95, abajo: decide cuánto pesan las bestias grandes y cómo se ven.

## Pregunta abierta para el usuario (D95)

La Snoozer mide 4,5 studs de largo y va a 0,075 studs por ladrillo: 60 ladrillos y 13.700
triángulos. La Thundernap mide 9 de largo. Hay dos formas de hacerla:

| | Mismo ladrillo para todas (0,075) | Ladrillo que crece con la bestia |
|---|---|---|
| Thundernap | 120 ladrillos de largo, unos 55.000 triángulos | Unos 65 ladrillos de largo, unos 16.000 triángulos, con ladrillo de 0,14 |
| Cómo se ve | Todas las bestias hechas del mismo taco; las grandes, finísimas | El mismo nivel de detalle en todas; los tacos de las grandes son el doble de grandes |
| Riesgo | Pesa demasiado para un teléfono en cuanto haya varias | Al lado de una Snoozer, se nota que su taco es mayor |

El constructor recomienda la segunda. D11 («las pequeñas llevan menos ladrillos, no otro
estilo») se escribió antes de pedir más detalle, y apunta a la primera.
