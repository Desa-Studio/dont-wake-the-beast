# Generador de criaturas

Genera criaturas low poly para Roblox a partir de una ficha: mallas de caras planas, con un color
liso por material y sin textura. El diseño está en
[specs/002-generador-de-criaturas/spec.md](../specs/002-generador-de-criaturas/spec.md) (el paso a
low poly, en su apartado «Versión 3»; cómo duermen, en «Versión 4») y el plan, en
[plan.md](../specs/002-generador-de-criaturas/plan.md),
[plan-s2.md](../specs/002-generador-de-criaturas/plan-s2.md),
[plan-low-poly.md](../specs/002-generador-de-criaturas/plan-low-poly.md) y
[plan-dormir.md](../specs/002-generador-de-criaturas/plan-dormir.md).

De la ficha a la malla hay cuatro pasos. El generador esculpe los volúmenes de la ficha en una
rejilla fina de celdas, saca de ella una pieza cerrada por hueso, lleva su cara exterior a la
superficie lisa de los volúmenes y Blender reduce cada pieza a su parte del techo de triángulos de
la ficha.

Dormida, la criatura tiene otro cuerpo: el **cuerpo dormido**, una malla esculpida entera en la
postura en que duerme el animal real que copia. Respira cambiando de tamaño y no mueve nada más.
Al despertar, el juego lo cambia en un fotograma por las piezas, que son las que se animan.

## Qué hace falta

- Python 3.13 o posterior, con numpy y Pillow.
- Blender 4.2 o posterior. Se busca la versión más alta bajo
  `C:\Program Files\Blender Foundation`; la variable `BLENDER_EXE` apunta a otro `blender.exe`.
  Si apunta a algo que no es un archivo, las órdenes y las pruebas fallan y dicen qué ruta está mal.

Blender reduce las mallas, pinta las imágenes y escribe el `.glb`: lo necesitan `check`,
`silhouette`, `preview` y `export`. `approve` y `luau` no lo ejecutan, porque trabajan con mallas
ya guardadas. Se ejecuta siempre sin interfaz y con `--factory-startup`.

## Pruebas

```powershell
py -m unittest discover -s creatures/tests -t creatures -v
```

Las pruebas que usan Blender se saltan si Blender no está instalado.

## Órdenes

Se lanzan desde `creatures/`. El identificador es el nombre de la ficha, como `meadow_rare`.

| Orden | Qué hace | Usa Blender | Se niega si |
|---|---|---|---|
| `py -m gen check <id>` | Construye la criatura, la reduce y lista lo que incumple. Con `--all`, además nombra toda criatura aprobada cuya ficha ya no construye lo aprobado, y como pendientes las aprobadas en el estilo anterior | Sí | — |
| `py -m gen silhouette <id>` | Lámina (`sheet.png`) y vuelta completa dormida (`turn.gif`), en gris: la segunda puerta | Sí | La criatura incumple algo |
| `py -m gen preview <id>` | Lámina, vuelta, seis GIF (`Sleep`, `Stir`, `Awake`, `Idle`, `Walk` y `Run`), retrato (`portrait.png`) y tamaños (`sizes.png`), en color: la tercera puerta | Sí | La criatura incumple algo |
| `py -m gen mutations <id>` | Pinta la criatura junto a sus mutaciones, de pie y dormida, en `out/<id>/mutations/vNN/mutations.png`, y guarda las mallas de cada una. Con `--all`, junta además las últimas de todas en `out/mutations.png`, con el hueco en blanco de la mutación que a una le falte. Avisa de la placa que no levanta nada. Con `--workers <n>` construye `n` a la vez, 3 si no se dice | Sí | La ficha no tiene ninguna mutación; alguna incumple algo; no hay memoria para construirlas (con `--workers 1` hace falta menos) |
| `py -m gen approve <id>` | Copia la última versión de `out/<id>/` a `approved/<id>/`, con sus mallas y su identidad. Borra lo que hubiera allí de una aprobación anterior, salvo `assets.json` y la carpeta `mutations/`, que tiene su propia aprobación | No | La ficha no tiene `[asleep]`; la última versión no es de color; no guarda sus mallas (`reduced.npz`); la ficha cambió desde que se pintó; las mallas guardadas no son las que se pintaron; esas mallas incumplen algo |
| `py -m gen export <id>` | Escribe `out/<id>/upload/<id>.glb` con las mallas aprobadas: cada pieza en su sitio, las dos mallas lejanas a los lados y, detrás, el cuerpo dormido (`SleepBody`) con lo que brilla de él (`SleepGlow`) | Sí | No hay mallas aprobadas; la ficha o el generador ya no construyen lo aprobado; las mallas guardadas no son las que se aprobaron; esas mallas incumplen algo |
| `py -m gen luau <id>` | Escribe el módulo de la criatura en `src/shared/Config/Creatures/` y el índice `init.luau`, con las cajas de las mallas aprobadas y los identificadores de `approved/<id>/assets.json` | No | La criatura está aprobada en el estilo anterior; falta `assets.json`; no hay mallas aprobadas; la ficha o el generador ya no construyen lo aprobado; las mallas guardadas no son las que se aprobaron; `assets.json` no es JSON válido, no lleva `identity` o `reduced`, lleva los de otra versión o de otras mallas, lleva `texture`, o el identificador de alguna malla falta, no es `rbxassetid://<número>` o está repetido en dos mallas distintas, también entre la criatura y sus mutaciones; las mallas incumplen algo |

- Toda orden se niega, además, si el identificador no es el de una ficha o si la ficha no carga
  (dice qué campo está mal). Las que usan Blender, también si Blender no está instalado o su
  ejecución falla. `approve`, `export` y `luau`, también si el archivo de mallas guardado no se
  puede leer o sus mallas no son las de las piezas de la ficha.
- Con `--mutations`, `approve` y `export` hacen lo suyo con las mutaciones y no con la criatura:
  `approve` copia la última versión pintada a `approved/<id>/mutations/`, y si la copia falla deja la
  aprobación que había; `export` escribe un `.glb` por mutación,
  `out/<id>/upload/<id>_<Mutación>.glb`. Las dos comprueban de cada mutación lo mismo que de una
  criatura, y se niegan si la criatura no está aprobada tal como la construye hoy su ficha o si las
  carpetas guardadas no son las de las mutaciones de la ficha.
- `luau` escribe con la criatura las mutaciones que tienen sus identificadores en `variants`, dentro de
  `assets.json`, y comprueba de cada una lo mismo que de la criatura. Sin `variants` no construye
  ninguna y el módulo es el de siempre; dice cuáles están guardadas y sin subir. El juego pinta
  entera a la criatura del color de la mutación que le falte. Con alguna en `variants`, se niega si
  cualquier mutación de la ficha cambió desde que se guardó, aunque esa no esté subida: hay que
  volver a pintarlas y guardarlas todas con `approve --mutations`.
- Una orden que se niega lo dice en una línea, sale con 1 y no escribe nada.
- `check` sale con 1 si la criatura incumple algo o si una aprobada cambió, y con 0 si no.
- Si la ficha no tiene `[asleep]`, `check` lo avisa con esta línea, que no cuenta como fallo:

  ```
  meadow_epic has no sleeping body yet: it needs its `[asleep]` before it is approved
  ```

  `silhouette` y `preview` la pintan igualmente, dormida con sus piezas. `approve` se niega: una
  criatura se aprueba viendo cómo duerme de verdad, y eso es su cuerpo dormido.
- Con `[asleep]`, `check` avisa de lo que ayuda a escribir la postura. Ninguno de estos avisos
  cuenta como fallo:
  - Cuánto saltan las piezas al ocupar el sitio del cuerpo dormido, en la primera clave de `Awake`:
    la diferencia de altura entre los puntos más altos, y la distancia entre los centros de la caja
    de la cabeza (las celdas del hueso `Head` que no quedan bajo el suelo). Entre paréntesis dice
    dónde está la cabeza de las piezas respecto a la dormida, en los ejes de la ficha: es lo que
    hay que quitarle con `tx`, `ty` y `tz`, que además giran con el cuerpo. Mide sitio y no giro:
    dos cabezas centradas igual pueden mirar a otro lado. Siempre sale.
  - La criatura brilla despierta, sin contar los ojos, y dormida no brilla nada.
  - Hay articulaciones y ninguna postura: el cuerpo dormido sería el de pie.
- Si la postura baja tanto a la bestia que no queda nada sobre el suelo, o solo lo que brilla, toda
  orden se niega y dice que hay que subir el `ty` de la articulación raíz.
- Toda orden construye antes la criatura desde su ficha, que es lo lento: `check` con la
  Snorehorn, que tiene cuerpo dormido, tarda entre uno y dos minutos.
- `silhouette` y `preview` escriben en una carpeta nueva, `out/<id>/v01`, `v02`…, y la anterior
  queda al lado. Junto a las imágenes guardan las mallas que pintaron (`reduced.npz`) y su
  identidad (`identity.json`): `identity` es la huella de la ficha esculpida y `meshes`, la de
  esas mallas. Si no pueden guardarlas, lo dicen en una línea y no dejan la carpeta.
- `approve`, `export` y `luau` comparan las mallas guardadas con ese `meshes`: un `reduced.npz`
  cambiado a mano no pasa.
- Lo que se aprueba es lo que se pintó, y lo que se sube es lo que se aprobó, triángulo por
  triángulo: `approve` copia las mallas de la versión pintada, y `export` y `luau` leen las de
  `approved/<id>/`. Ninguna de las tres las vuelve a reducir.

### La superficie está congelada

Desde el 2026-12-24 no se cambia nada que mueva la superficie de una malla (`sculpt.py`, `smooth.py`, `reduce.py`,
`bpy_reduce.py`), ni en el último decimal: Blender reduce de otra manera una malla en la que una esquina se mueve
por eso, y lo aprobado es la malla reducida (D155).

**Las cuatro de Meadow no se vuelven a pintar y aprobar con este generador.** `f9d82eac` lo aceleró y movió algún último
decimal. Sus celdas, colores y huesos son los aprobados (`check --all` no las nombra), pero la Dandy Dozer
(`meadow_uncommon`) sale con otra malla reducida (`93b56165` en vez de `dddfefa2`); las otras tres salen iguales.
`check` no lo ve, porque compara celdas. El último commit que da la malla exacta de la Dandy Dozer es `e83274bc`, el
anterior a `f9d82eac`: si algún día hay que rehacerla, se saca el generador de ahí. `export` y `luau`
no corren ese riesgo: leen las mallas guardadas en `approved/` y no las vuelven a reducir.

### Qué mide `check` de la bestia dormida

Además de lo que mide de pie, en una ficha con `[asleep]`:

| Regla | Falla si |
|---|---|
| `sleeps_on_ground` | Su punto más bajo, en la malla lejana, no está a ras de suelo: flota entera o se hunde |
| `triangles_asleep` | El cuerpo dormido y su brillo suman más triángulos que el techo de la ficha |
| `asleep_floats` | Alguna parte queda en el aire, sin unión con nada que toque el suelo |
| `asleep_sunk` | Más del 6 % de sus celdas queda bajo el suelo: está enterrada |
| `asleep_rests` | Lo que toca el suelo es menos del 10 % de su huella, el ancho por el largo de la bestia echada: se apoya en puntos |

`check` no sabe si la postura es la de un animal. Eso se mira en la lámina, junto a una foto.

### Qué enseñan las imágenes

Con `[asleep]` en la ficha:

- **`sheet.png`:** las seis vistas de pie y, debajo, una fila con la bestia dormida: tres cuartos,
  de lado y desde arriba. La vista de lado mira el costado en que quedan las patas, el contrario al
  que dice `side`. La cabecera gana una línea con lo que dice `copies`, la huella y los triángulos
  del cuerpo dormido.
- **`turn.gif`:** la vuelta completa del cuerpo dormido, quieto.
- **`Sleep.gif`:** una respiración, de 4 segundos: sube un 2,5 % y se ensancha un 1,5 %, apoyada en
  el suelo. La burbuja del ronquido crece en el hocico al espirar y revienta; sin un punto
  `[points.snout]` en la ficha no hay burbuja.
- **`Stir.gif`:** inquieta. La misma malla respira en 1,6 segundos, con la mitad de recorrido y sin
  burbuja.
- **`Awake.gif`:** el cuerpo dormido, quieto algo más de medio segundo, y el cambio por las piezas
  en un solo fotograma, como en el juego. Las piezas dan un empujón hacia arriba, que disimula el
  cambio, y se levantan.

Con `[asleep]` o sin él, `preview` pinta además **`sizes.png`**: la criatura de pie en sus tres
tamaños, sobre el mismo suelo y junto al personaje de 5 studs. De izquierda a derecha, el personaje,
la pequeña (0,8), la normal y la grande (1,25). Son los tamaños que dibuja el juego (D98).

Sin `[asleep]`, la lámina no lleva esa fila ni esa línea, y la vuelta, `Sleep.gif` y `Stir.gif`
enseñan las piezas en la postura de `sleep`.

### La criatura que sigue en el estilo anterior

La Dandy Dozer (`meadow_uncommon`) se aprobó en vóxel de tacos. Su ficha ya está rehecha en low
poly, con su cuerpo dormido, y pintada en color: espera a que el usuario la juzgue en su segunda y su
tercera puerta. Hasta entonces el juego sigue con la versión vóxel aprobada, y:

- `check`, `silhouette` y `preview` trabajan con la ficha nueva, como con cualquier otra.
- `check --all` la nombra como pendiente y no falla por ella. Con cualquier criatura, como en
  `py -m gen check meadow_rare --all`, imprime esta línea:

  ```
  meadow_uncommon is pending its low poly version: it stays in the game as approved, in the voxel style
  ```

- `luau` se niega con ella y no reescribe su módulo. El índice la sigue listando cuando `luau`
  escribe el de otra criatura.

## La ficha

Un archivo TOML por criatura en `fichas/`, con medidas en studs. El origen está en el suelo, bajo
el centro del cuerpo; x va a la derecha de la criatura, y hacia arriba y z hacia atrás, así que el
frente es −z y su lado izquierdo es −x.

- **Triángulos** (`triangles`): los que pueden sumar, como mucho, las piezas de la criatura vista
  de cerca. Es obligatorio, un entero de 500 a 8.000. De partida, por rareza: Common 2.000,
  Uncommon 2.500, Rare 3.000, Epic 4.000 y Legendary hasta 6.000. El generador lo reparte entre
  las piezas según la superficie que enseña cada una; `check` falla si la criatura lo supera. El
  cuerpo dormido y su brillo se reparten otro tanto, porque nunca se ven a la vez que las piezas.
  Cada una de las dos mallas lejanas (dormida y de pie) lleva un quinto de ese número, entre 200
  y 1.000.
- **Tamaño** (`size`): ancho, alto y largo de la caja en la que cabe la criatura de pie. La celda
  de la rejilla sale de ahí: el lado más largo, entre 128. Una ficha ya no dice
  `studs_per_brick`; la que lo lleva es del estilo anterior y no carga.
- **Materiales:** cada uno es un solo color, `main`. Con `glow = true` el material brilla. No hay
  `light` ni `shade`: las caras son planas y el tono lo pone la luz. Como mucho 16 materiales.
- **Huesos** (`[[bone]]`): nombre, padre y pivote. Con `mirror = true` se desdobla en izquierdo
  (`…L`, tal como está escrito) y derecho (`…R`). Con `glow = true` es una pieza que brilla.
  Hasta 9 huesos y 5 piezas que brillan; una Legendary (`<bioma>_legendary`), hasta 14 y 6.
  Los ojos cuelgan del hueso `Eyes`, y con varias cabezas, de `Eyes`, `EyesL` y `EyesR`. `joint` es el radio, en studs, de la rótula del hueso:
  la pieza lleva además las celdas ocultas a esa distancia de su pivote, y al girar enseña
  una bola y no un corte plano. Conviene que el pivote esté en el centro del hombro o del anca.
  `glow_level`, de 0 a 1, es cuánto brilla en el juego una pieza que brilla (a 0 no brilla y se
  dibuja como las demás): las vistas previas no lo enseñan, se elige mirándolo en Studio, y
  cambiarlo no pide subir el modelo otra vez ni deshace la aprobación. Lo que brilla del cuerpo
  dormido es una sola malla, y toma el nivel más alto de sus huesos, sin contar `Eyes`, o
  el de `glow_level` en `[asleep]` si es menor.
- **Alas, cuellos y tentáculos:** se mueven solos si sus huesos llevan estos nombres. Alas plegadas, `Wing` y,
  colgando de ella, `Pinion`, las dos con `mirror`: se abren al despertar. Cuellos, `Neck` con `Head` y, a
  los lados, los mismos con `mirror`: las cabezas se mueven a destiempo. Un `Neck` solo se mueve en un
  cuadrúpedo y en una masa. La forma `tentacled` lleva
  `Body`, `Head` y tres tentáculos por lado en dos piezas, `ArmF`, `ArmM`, `ArmB` y `TipF`, `TipM`, `TipB`.
- **Volúmenes** (`[[volume]]`): `ellipsoid`, `capsule`, `box` o `crystal` (un prisma de seis lados que
  va de `a` a `b` y acaba en punta), con su hueso y su material. Se
  funden entre sí en `blend` studs. Una celda es del último volumen de la ficha que la
  contiene. Con `cut = true` el volumen quita celdas; con `paint = true` solo cambia el color.
- **Puntas** (`tip`): una cápsula va de `a` a `b` con el radio `radii[0]`. Con `tip`, ese es su
  radio en `a` y `tip` su radio en `b`: se afila, o se ensancha, de un extremo al otro. Es como
  acaban en punta un cuerno, una púa, un colmillo o una oreja. Solo lo lleva una cápsula, es mayor
  que 0 (una punta es un radio pequeño) y su diferencia con `radii[0]` es menor que el largo de la
  cápsula.
- **Cómo duerme** (`[asleep]`): su propio apartado, aquí debajo.
- **Postura de levantarse** (`sleep` y `[sleep_pose.<Hueso>]`): cómo están las piezas al empezar a
  levantarse. También tiene apartado.

[fichas/meadow_rare.toml](fichas/meadow_rare.toml) sirve de ejemplo del formato entero, con su
`[asleep]`.

### Cómo duerme: `[asleep]`

Las piezas son rígidas: una pata de una sola pieza no se dobla por el codo. Por eso la ficha
describe aparte un **esqueleto de esculpir**, con las articulaciones que haga falta (codo, muñeca,
rodilla, lomo en tramos), y la postura en que duerme. Solo sirve para esculpir el cuerpo dormido:
el juego no lo ve. Este ejemplo es un trozo de ficha, con el tronco y las patas delanteras:

```toml
[asleep]
copies = "el descanso de un perro: echado sobre el vientre, las manos recogidas bajo el pecho"
side = "left"

[[asleep.joint]]
name = "Trunk"
pivot = [0.0, 1.2, 0.0]

[[asleep.joint]]
name = "Arm"
parent = "Trunk"
pivot = [-0.5, 0.8, -0.7]
mirror = true

[[asleep.joint]]
name = "Forearm"
parent = "Arm"
pivot = [-0.5, 0.45, -0.7]
mirror = true

[asleep.pose.Trunk]
ty = -0.6

[asleep.pose.ArmL]
rx = -70.0

[asleep.pose.ForearmL]
rx = 150.0

[asleep.pose.ArmR]
rx = -65.0

[asleep.pose.ForearmR]
turns = [["x", 145.0], ["y", 10.0]]

[[volume]]
name = "forearm"
bone = "LegF"
asleep = "Forearm"
shape = "capsule"
a = [-0.5, 0.45, -0.7]
b = [-0.5, 0.2, -0.7]
radii = [0.2, 0.2, 0.2]
material = "fur"
mirror = true
```

- **`copies`** dice qué animal y qué conducta copia la postura. Sale en la lámina, en una línea
  que no se parte: escríbela corta.
- **`glow_level`**, de 0 a 1 y opcional, es cuánto brilla dormida, en el juego, lo que le brilla. Sirve
  para que despertar se note más: el rasgo sube a su brillo de siempre al abrir los ojos. Nunca pasa del
  de su hueso que más brilla despierta y, sin la clave, es ese. No sale en las láminas, y cambiarlo no deshace una
  aprobación ni pide subir el modelo otra vez. El rasgo se tiene que seguir viendo dormida (D14).
- **`side`**, `"left"` o `"right"`, es el lado sobre el que se echa. Solo elige desde dónde se pinta
  la vista de lado: quien tumba a la bestia es la postura. Cambiar `copies` o `side` no deshace una
  aprobación; cambiar las articulaciones o la postura, sí.
- **Articulaciones** (`[[asleep.joint]]`): nombre, padre y pivote, medidos con la criatura de pie.
  Una sola, la raíz, no tiene padre, y cada padre se escribe antes que sus hijas. `mirror = true`
  la desdobla en `…L` y `…R`, como a un hueso.
- **Postura** (`[asleep.pose.<Articulación>]`): solo de las que se mueven. Lo que se le hace a una
  articulación arrastra a las que cuelgan de ella. La de una articulación con `mirror` se escribe
  por lado (`ArmL` y `ArmR`), porque un animal echado casi nunca es simétrico.
  - `rx`, `ry` y `rz` son giros en grados, sin el tope de 75° de las piezas. En positivo, `rx`
    lleva una pata hacia delante y levanta el hocico, `ry` gira el hocico hacia la izquierda de la
    criatura y `rz` la tumba sobre su lado izquierdo. Se hacen en el orden z, y, x.
  - `turns` es la lista de giros en el orden en que se hacen, para cuando ese orden no sirve. Va en
    lugar de `rx`, `ry` y `rz`, no junto a ellos.
  - `tx`, `ty` y `tz` desplazan, en studs. `sx`, `sy` y `sz` escalan: un vientre con `sy = 0.94` se
    aplasta un poco bajo su peso.
- **`asleep = "<Articulación>"`** en cada `[[volume]]` y en cada punto (`[points.snout]`) dice de
  qué articulación cuelga. Es obligatorio en todos, menos en los volúmenes del hueso `Eyes`, que no
  lo llevan: dormida tiene los ojos cerrados y el cuerpo dormido va sin ellos.

**Cómo se asienta.** El cuerpo no baja al suelo por sí mismo: lo baja el `ty` de la articulación
raíz. Lo que queda por debajo de y = 0 se corta, y así la bestia descansa sobre zonas planas y no
sobre puntos. Si baja poco, `check` da `asleep_floats` o `asleep_rests`; si baja demasiado,
`asleep_sunk`.

Hay nombres reservados: `Ground` no vale para una articulación ni, en una ficha con `[asleep]`,
para un volumen; `SleepBody` y `SleepGlow` no valen para un hueso.

### Postura de levantarse: `sleep` y `sleep_pose`

En una ficha con `[asleep]`, estas claves ya no dicen cómo duerme la bestia. Dicen cómo están sus
piezas en el primer fotograma de `Awake`, cuando ocupan el sitio del cuerpo dormido. Cuanto más se
le parezcan, menos se nota el cambio. En una ficha sin `[asleep]` siguen siendo la postura de
dormir.

- `sleep` es el punto de partida: `curl`, `belly_up`, `head_on_paws` o `standing`.
- `[sleep_pose.<Hueso>]` coloca un hueso a su manera: lo gira con `rx`, `ry` y `rz` (hasta 75°,
  salvo `Body`) y, solo si la ficha tiene `[asleep]`, lo desplaza con `tx`, `ty` y `tz`, en studs.
- **Una tabla fija los tres giros del hueso, y el que no se escribe vale 0.** Una tabla que solo
  tiene desplazamientos deja ese hueso sin ningún giro, tampoco los de `sleep`: escribe también los
  que quieras conservar.
- Con alguna tabla de `sleep_pose`, el generador sube o baja el cuerpo hasta que su punto más bajo
  toca el suelo. Si `[sleep_pose.Body]` dice `ty`, se usa tal cual y no se asienta: así las piezas
  quedan a la altura del cuerpo dormido, aunque algo de ellas empiece bajo el suelo.
- Deja `Head.rx` en 72 o menos: el empujón de `Awake` le suma hasta 6 grados, y ninguna
  comprobación mira si así pasa de 75.

## Las mutaciones

Cada mutación del juego (`Golden`, `Crystal`, `Shadow`) es la misma ficha con otra paleta y algo que
le crece. Sale con mallas propias, también dormida, dentro del mismo techo de triángulos, y se mueve
con las animaciones de su criatura. **Añadirlas a una ficha aprobada no deshace su aprobación.**

Lo común está en la receta, `gen/recipes.py`: los colores, los tonos de las caras y la forma de lo
que crece. La ficha solo dice dónde crece y qué color de la receta no le va:

| Mutación | Qué hace la receta | Qué crece y con qué clave |
|---|---|---|
| `Golden` | Oro viejo con caras de metal batido y bronce donde era oscura. No da luz: brilla lo mismo que en la base | Placas que levantan la piel, `plate` |
| `Crystal` | Mineral azul hielo, con caras de varios tonos | Racimos de cristales de seis lados, `cluster` |
| `Shadow` | Casi negra, con una sola luz fría, violeta | Lenguas de humo, `wisp` |

```toml
[mutation.Golden]                        # con esta línea sola ya tiene la paleta entera

[mutation.Golden.materials.bristle]      # un color propio en lugar del de la receta
main = "#D9541E"

[[mutation.Golden.plate]]                # la piel que queda dentro del volumen sube `lift` studs
name = "haunch"
bone = "LegBR"
asleep = "HaunchR"
shape = "ellipsoid"
a = [0.85, 1.55, 0.95]
radii = [0.4, 0.42, 0.42]
lift = 0.07

[[mutation.Crystal.cluster]]             # `wisp` se escribe igual
name = "rump"
bone = "Body"
asleep = "Hips"
at = [0.5, 1.98, 0.85]                   # un punto de la piel
toward = [0.5, 1.0, 0.45]                # hacia dónde crece
size = 0.75                              # lo que mide el cristal mayor, en studs
```

- `glow_level`, en `[mutation.<Nombre>]`, es el nivel de brillo de esa mutación, en lugar del de la criatura
  o del de la receta, y sin contar los ojos. Se cambia sin volver a subir ni a aprobar.
- `[[mutation.<Nombre>.volume]]` añade un volumen corriente, con el formato de `[[volume]]`.
- Todo va a huesos y articulaciones que la ficha ya tiene. `mirror = true` lo repite al otro lado.
- Una criatura que duerme de costado aplasta lo que le crezca en el lado sobre el que se echa: pon ahí
  poco, y lo grande en el lomo y en el otro costado.
- Un material que brilla sigue brillando y uno que no, no. `Shadow` pone lo que brilla a 0,7, también si
  la base lo lleva a 0.
- Una mutación puede salirse hasta un 15 % de la caja de `size`.
- En `mutations.png`, una pieza con `glow_level = 0` se pinta sin brillo, como en el juego. La última
  fila enseña cada una del tamaño que tiene a 20 studs.

## Subir una criatura a Roblox

Solo después de su tercera puerta. La hace el agente con el MCP de Studio:

1. `py -m gen approve <id>`.
2. `py -m gen export <id>` y copiar el `.glb` a la carpeta de subida aprobada,
   `creatures/out/upload/` del checkout principal.
3. Con el lugar «DWTB Creature Lab» abierto en Studio, seguir la skill `rbx-import-asset`: subir
   el `.glb` como modelo con `creator.groupId = 592844336` y esperar a la moderación.
4. Insertar el modelo y leer el `MeshId` de cada malla, también los de `SleepBody` y `SleepGlow`.
   No hay textura que leer: el color va en los vértices y las piezas llegan con `TextureID` vacío.
5. Escribir `approved/<id>/assets.json`:
   `{"identity": "…", "reduced": "…", "meshes": {"Body": "rbxassetid://…", …, "FarSleep": "…", "FarStand": "…", "SleepBody": "…", "SleepGlow": "…"}}`.
   `identity` y `reduced` dicen de qué son esos identificadores, y los dos se copian de
   `approved/<id>/identity.json`: `identity`, de su campo `identity` (la criatura), y `reduced`,
   de su campo `meshes` (sus mallas). `meshes` lleva un identificador por pieza, con el nombre de
   su hueso, los de las dos mallas lejanas, el del cuerpo dormido (`SleepBody`) y el de lo que
   brilla de él (`SleepGlow`). Si nada brilla dormida, sin contar los ojos, el `.glb` no trae
   `SleepGlow` y no se escribe. No lleva `texture`.
6. `py -m gen luau <id>` y la puerta del juego, `lune run tools/check`.

Las mutaciones se suben igual, después de `approve --mutations` y con los `.glb` de
`export --mutations`. Sus identificadores van en el mismo `assets.json`, en `variants`, solo los de las
que estén subidas:
`"variants": {"Golden": {"identity": "…", "reduced": "…", "meshes": {…}}}`. `identity` y `reduced` se
copian de `approved/<id>/mutations/Golden/identity.json`, y `meshes` lleva los mismos nombres que la
criatura. Los ojos de `Golden` traen el identificador de los de la criatura: son la misma malla, y
Roblox da un solo identificador a dos mallas iguales.

`luau` se niega si a `assets.json` le falta `identity` o `reduced`, o si alguno no es el de
`approved/<id>/identity.json`. Al aprobar de nuevo una criatura que ya se subió, `approve`
conserva su `assets.json` anterior, con los identificadores de las mallas viejas: hay que subir
las nuevas y reescribirlo antes de `luau`. Eso vale también cuando la ficha no cambió y solo
cambiaron las mallas (otra versión de Blender, otro reparto de triángulos): `identity` es el
mismo y `reduced` ya no.

`luau` se niega también si `assets.json` lleva `texture`, y el módulo sale siempre con
`TextureId` vacío. La llevaban las criaturas del estilo vóxel; hoy no queda ninguna.

## Carpetas

| Ruta | Qué hay |
|---|---|
| `gen/` | El generador |
| `tests/` | Sus pruebas |
| `fichas/` | Una ficha por criatura |
| `approved/` | Lo aprobado por el usuario, una carpeta por criatura: lámina, retrato, mallas reducidas (`reduced.npz`), identidad (`identity.json`) e identificadores de Roblox (`assets.json`). Los GIF se copian también, pero quedan fuera de git |
| `out/` | Versiones intermedias (`out/<id>/vNN/`) y el `.glb` de subida (`out/<id>/upload/`); fuera de git |
| [rules.md](rules.md) | Las reglas de aspecto que cumple toda criatura |
| [rounds.md](rounds.md) | El registro de las correcciones del usuario |
