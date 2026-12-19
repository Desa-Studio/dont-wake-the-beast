# Generador de criaturas

Genera criaturas low poly para Roblox a partir de una ficha: mallas de caras planas, con un color
liso por material y sin textura. El diseño está en
[specs/002-generador-de-criaturas/spec.md](../specs/002-generador-de-criaturas/spec.md) (el paso a
low poly, en su apartado «Versión 3») y el plan, en
[plan.md](../specs/002-generador-de-criaturas/plan.md),
[plan-s2.md](../specs/002-generador-de-criaturas/plan-s2.md) y
[plan-low-poly.md](../specs/002-generador-de-criaturas/plan-low-poly.md).

De la ficha a la malla hay cuatro pasos. El generador esculpe los volúmenes de la ficha en una
rejilla fina de celdas, saca de ella una pieza cerrada por hueso, lleva su cara exterior a la
superficie lisa de los volúmenes y Blender reduce cada pieza a su parte del techo de triángulos de
la ficha.

## Qué hace falta

- Python 3.13 o posterior, con numpy y Pillow.
- Blender 4.2 o posterior. Se busca la versión más alta bajo
  `C:\Program Files\Blender Foundation`; la variable `BLENDER_EXE` apunta a otro `blender.exe`.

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
| `py -m gen silhouette <id>` | Lámina (`sheet.png`) y vuelta completa dormida (`turn.gif`) en gris: la segunda puerta | Sí | La criatura incumple algo |
| `py -m gen preview <id>` | Lámina, vuelta, un GIF por animación y retrato (`portrait.png`), en color: la tercera puerta | Sí | La criatura incumple algo |
| `py -m gen approve <id>` | Copia la última versión de `out/<id>/` a `approved/<id>/`, con sus mallas y su identidad. Borra lo que hubiera allí de una aprobación anterior, salvo `assets.json` | No | La última versión no es de color; no guarda sus mallas (`reduced.npz`); la ficha cambió desde que se pintó; las mallas guardadas no son las que se pintaron; esas mallas incumplen algo |
| `py -m gen export <id>` | Escribe `out/<id>/upload/<id>.glb` con las mallas aprobadas: cada pieza en su sitio y las dos mallas lejanas a los lados | Sí | No hay mallas aprobadas; la ficha o el generador ya no construyen lo aprobado; las mallas guardadas no son las que se aprobaron; esas mallas incumplen algo |
| `py -m gen luau <id>` | Escribe el módulo de la criatura en `src/shared/Config/Creatures/` y el índice `init.luau`, con las cajas de las mallas aprobadas y los identificadores de `approved/<id>/assets.json` | No | La criatura está aprobada en el estilo anterior; falta `assets.json`; no hay mallas aprobadas; la ficha o el generador ya no construyen lo aprobado; las mallas guardadas no son las que se aprobaron; `assets.json` no es JSON válido, no lleva `identity` o `reduced`, lleva los de otra versión o de otras mallas, lleva `texture`, o el identificador de alguna malla falta o no es un texto con algo escrito; las mallas incumplen algo |

- Toda orden se niega, además, si el identificador no es el de una ficha o si la ficha no carga
  (dice qué campo está mal). Las que usan Blender, también si Blender no está instalado o su
  ejecución falla. `approve`, `export` y `luau`, también si el archivo de mallas guardado no se
  puede leer o sus mallas no son las de las piezas de la ficha.
- Una orden que se niega lo dice en una línea, sale con 1 y no escribe nada.
- `check` sale con 1 si la criatura incumple algo o si una aprobada cambió, y con 0 si no.
- Toda orden construye antes la criatura desde su ficha, que es lo lento: `check` con la
  Snorehorn tarda unos 20 segundos.
- `silhouette` y `preview` escriben en una carpeta nueva, `out/<id>/v01`, `v02`…, y la anterior
  queda al lado. Junto a las imágenes guardan las mallas que pintaron (`reduced.npz`) y su
  identidad (`identity.json`): `identity` es la huella de la ficha esculpida y `meshes`, la de
  esas mallas. Si no pueden guardarlas, lo dicen en una línea y no dejan la carpeta.
- `approve`, `export` y `luau` comparan las mallas guardadas con ese `meshes`: un `reduced.npz`
  cambiado a mano no pasa.
- Lo que se aprueba es lo que se pintó, y lo que se sube es lo que se aprobó, triángulo por
  triángulo: `approve` copia las mallas de la versión pintada, y `export` y `luau` leen las de
  `approved/<id>/`. Ninguna de las tres las vuelve a reducir.

### Las dos criaturas del estilo anterior

La Meadow Snoozer (`meadow_common`) y la Dandy Dozer (`meadow_uncommon`) se aprobaron en vóxel de
tacos y siguen así en el juego hasta que se rehagan en low poly y pasen otra vez su segunda y su
tercera puerta. Mientras tanto:

- `check --all` las nombra como pendientes y no falla por ellas. Con cualquier criatura, como en
  `py -m gen check meadow_rare --all`, imprime estas dos líneas:

  ```
  meadow_common is pending its low poly version: it stays in the game as approved, in the voxel style
  meadow_uncommon is pending its low poly version: it stays in the game as approved, in the voxel style
  ```

- `luau` se niega con ellas y no reescribe su módulo. El índice las sigue listando cuando `luau`
  escribe el de otra criatura.
- Sus fichas llevan todavía `studs_per_brick`, así que no cargan: cualquier otra orden lo dice y
  se niega.

## La ficha

Un archivo TOML por criatura en `fichas/`, con medidas en studs. El origen está en el suelo, bajo
el centro del cuerpo; x va a la derecha de la criatura, y hacia arriba y z hacia atrás, así que el
frente es −z y su lado izquierdo es −x.

- **Triángulos** (`triangles`): los que pueden sumar, como mucho, las piezas de la criatura vista
  de cerca. Es obligatorio, un entero de 500 a 8.000. De partida, por rareza: Common 2.000,
  Uncommon 2.500, Rare 3.000, Epic 4.000 y Legendary hasta 6.000. El generador lo reparte entre
  las piezas según la superficie que enseña cada una; `check` falla si la criatura lo supera. Cada
  una de las dos mallas lejanas (dormida y de pie) lleva un quinto de ese número, entre 200 y
  1.000.
- **Tamaño** (`size`): ancho, alto y largo de la caja en la que cabe la criatura de pie. La celda
  de la rejilla sale de ahí: el lado más largo, entre 128. Una ficha ya no dice
  `studs_per_brick`; la que lo lleva es del estilo anterior y no carga.
- **Materiales:** cada uno es un solo color, `main`. Con `glow = true` el material brilla. No hay
  `light` ni `shade`: las caras son planas y el tono lo pone la luz. Como mucho 16 materiales.
- **Huesos** (`[[bone]]`): nombre, padre y pivote. Con `mirror = true` se desdobla en izquierdo
  (`…L`, tal como está escrito) y derecho (`…R`). Con `glow = true` es una pieza que brilla.
  Hasta 9 huesos y 2 piezas que brillan. `joint` es el radio, en studs, de la rótula del hueso:
  la pieza lleva además las celdas ocultas a esa distancia de su pivote, y al girar enseña
  una bola y no un corte plano. Conviene que el pivote esté en el centro del hombro o del anca.
  `glow_level`, de 0 a 1, es cuánto brilla en el juego una pieza que brilla (a 0 no brilla y se
  dibuja como las demás): las vistas previas no lo enseñan, se elige mirándolo en Studio, y
  cambiarlo no pide subir el modelo otra vez ni deshace la aprobación.
- **Volúmenes** (`[[volume]]`): `ellipsoid`, `capsule` o `box`, con su hueso y su material. Se
  funden entre sí en `blend` studs. Una celda es del último volumen de la ficha que la
  contiene. Con `cut = true` el volumen quita celdas; con `paint = true` solo cambia el color.
- **Puntas** (`tip`): una cápsula va de `a` a `b` con el radio `radii[0]`. Con `tip`, ese es su
  radio en `a` y `tip` su radio en `b`: se afila, o se ensancha, de un extremo al otro. Es como
  acaban en punta un cuerno, una púa, un colmillo o una oreja. Solo lo lleva una cápsula, es mayor
  que 0 (una punta es un radio pequeño) y su diferencia con `radii[0]` es menor que el largo de la
  cápsula.
- **Postura de dormir** (`sleep`): `curl`, `belly_up`, `head_on_paws` o `standing`.
  `[sleep_pose.<Hueso>]` con `rx`, `ry` y `rz` gira ese hueso a su manera al dormir (hasta 75°);
  el cuerpo se asienta entonces sobre el punto más bajo de la pose.

[fichas/meadow_rare.toml](fichas/meadow_rare.toml) sirve de ejemplo del formato.

## Subir una criatura a Roblox

Solo después de su tercera puerta. La hace el agente con el MCP de Studio:

1. `py -m gen approve <id>`.
2. `py -m gen export <id>` y copiar el `.glb` a la carpeta de subida aprobada,
   `creatures/out/upload/` del checkout principal.
3. Con el lugar «DWTB Creature Lab» abierto en Studio, seguir la skill `rbx-import-asset`: subir
   el `.glb` como modelo con `creator.groupId = 592844336` y esperar a la moderación.
4. Insertar el modelo y leer el `MeshId` de cada pieza. No hay textura que leer: el color va en
   los vértices y las piezas llegan con `TextureID` vacío.
5. Escribir `approved/<id>/assets.json`:
   `{"identity": "…", "reduced": "…", "meshes": {"Body": "rbxassetid://…", …, "FarSleep": "…", "FarStand": "…"}}`.
   `identity` y `reduced` dicen de qué son esos identificadores, y los dos se copian de
   `approved/<id>/identity.json`: `identity`, de su campo `identity` (la criatura), y `reduced`,
   de su campo `meshes` (sus mallas). `meshes` lleva un identificador por pieza, con el nombre de
   su hueso, y los de las dos mallas lejanas. No lleva `texture`.
6. `py -m gen luau <id>` y la puerta del juego, `lune run tools/check`.

`luau` se niega si a `assets.json` le falta `identity` o `reduced`, o si alguno no es el de
`approved/<id>/identity.json`. Al aprobar de nuevo una criatura que ya se subió, `approve`
conserva su `assets.json` anterior, con los identificadores de las mallas viejas: hay que subir
las nuevas y reescribirlo antes de `luau`. Eso vale también cuando la ficha no cambió y solo
cambiaron las mallas (otra versión de Blender, otro reparto de triángulos): `identity` es el
mismo y `reduced` ya no.

`luau` se niega también si `assets.json` lleva `texture`, y el módulo sale siempre con
`TextureId` vacío. El `assets.json` de las dos criaturas del estilo anterior la lleva: al
rehacerlas hay que quitar esa clave, o la textura de taco se dibujaría sobre la criatura low
poly.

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
