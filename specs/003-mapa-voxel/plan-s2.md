# 003 · Plan detallado del hito S2: piezas, juego y base

> **Para agentes:** sub-skill obligatoria: `superpowers:executing-plans` o
> `superpowers:subagent-driven-development`. Este archivo detalla las fichas de S2 de [plan.md](plan.md) y
> manda sobre ellas en archivos, medidas y criterios. Las tareas viven en [tasks.json](tasks.json).

**Objetivo:** que la base del juego (corrales, plaza, laderas, tortuga y los tres portones) se parezca a las
imágenes 01 a 04 de [concepto/](concepto/), y que el usuario lo compruebe comparando.

**Arquitectura:** `mapgen/` convierte funciones de Python en mallas de cubos con tacos. Una lámina monta
esas mismas mallas con las cámaras del concepto. Aprobada la lámina, se suben, y `Config/MapPieces` dice al
juego qué cargar y dónde es sólido.

**Stack:** Python 3.13 o posterior con numpy y Pillow, `unittest`, Blender 5.2 sin interfaz, Luau estricto.

**Spec:** [spec.md](spec.md), «Base», «Portones» y «Reglas de las piezas»; [decisions.md](decisions.md) D01 a D30.

## Restricciones globales

Las de [plan.md](plan.md#global-constraints), con los techos de D26. Además:

- **El parecido se comprueba con los ojos.** Cada lámina enseña la imagen de concepto y la nueva, desde la
  misma cámara. Nada se sube a Roblox antes de que el usuario apruebe su lámina.
- El código del concepto era desechable y nuestro: se porta su forma, limpia y con pruebas.
- La puerta (`lune run tools/check`) no corre `mapgen/`: su suite es
  `py -m unittest discover -s mapgen/tests -t .` y se corre aparte, entera.

## Lo que enseñó P1 y midió este plan

| Medida, con las caras ya unidas | Un tono por cubo | Bloques de 4 | Un tono por zona |
|---|---|---|---|
| Tortuga | 50.578 | 33.674 | 29.808 |
| Portón de colmillos | 20.408 | 12.696 | 10.970 |
| Portón de espinazo | 26.212 | 18.826 | 18.192 |
| Portón de roca | 22.000 | 20.392 | 19.978 |
| Corral entero | 9.710 | 3.050 | 2.094 |
| Roble | 2.592 | 1.834 | 1.680 |

De ahí salen D25 a D30.

## Riesgos que se miran

1. **La textura llega a Roblox con la mitad de arriba y la de abajo cambiadas:** se vería en la primera
   subida, con tacos en los costados. T014 lo mira antes de subir el resto.
2. **Costuras entre losas o mallas vecinas,** o suelo que parpadea al coincidir dos caras.
3. **Una malla no carga:** T011 dibuja la zona sin ella.
4. **El carro más grande cargado** en la entrada del corral y bajo el portón (T015, T017).
5. **Teléfono:** el bosque de la ladera es lo más caro. Los árboles se cuentan, no se siembran sin tope.

## Tareas

### R003-T007 · Este plan

- [x] Medir, decidir D25 a D30, escribir este archivo y añadir R003-T036 a `tasks.json`, `tasks.md` y Linear.

### R003-T008 · Rejilla y malla con tacos

**Archivos:** `mapgen/{__init__,voxels,mesher,stud}.py`, `mapgen/tests/{test_voxels,test_mesher,test_stud}.py`.

```python
# voxels.py: celdas de `cell` studs; colores "#rrggbb"
class Grid:
    def __init__(self, low, high, cell=1.0, seed=0)          # X, Y, Z: centros de celda
    def put(self, mask, color, glow=False)
    def paint(self, mask, color)                             # solo lo ya ocupado
    def cut(self, mask)
    def box(self, center, y, size) -> mask                   # apoyada en y; una celda como mínimo
    def ball(self, center, radii, bumps=0.0, pitch=0.35) -> mask
    def limb(self, a, b, ra, rb) -> mask                     # cápsula que se afila
    def curve(self, points, r0, r1) -> mask
    def tops(self) -> mask                                   # celdas con cielo encima
    def speckle(self, share, size=1) -> mask                 # al azar, siempre igual con la misma semilla
# mesher.py
def mesh(grid, glow=False, buried=None) -> Mesh | None       # points, uvs, colors, triangles
# stud.py
def tile() -> Image                                          # 512 x 1024: tacos arriba, costados abajo
```

- [x] **Prueba roja:** un cubo da 12 triángulos; dos cubos juntos del mismo color, 12; de dos colores, 20;
  una malla cerrada tiene volumen con signo igual a sus cubos; ninguna cara cruza una línea de 8 en `v`; la
  cara de arriba cae en la mitad de tacos y las demás en la otra; lo que brilla no sale en la malla mate, y
  tapa a la que toca; `buried=y` quita las caras de abajo que están en `y`.
- [x] Código mínimo, suite en verde, commit.

### R003-T009 · Piezas, comprobaciones y lámina

**Archivos:** `mapgen/{piece,checks,sheet,cli,__main__}.py`, `bpy_render.py`, sus pruebas y `README.md`.

`Piece` como en `plan.md`, con `tint: bool` (de un solo color blanco, que tiñe el juego). `checks.problems(piece)`
devuelve frases: techo de triángulos por tipo, sólidos fuera de la caja, y en `field` la regla 2 de la spec.
`py -m mapgen check [nombre]`, `py -m mapgen sheet <conjunto>`: escribe en `mapgen/out/<conjunto>/vNN/`.

- [x] Prueba roja, código, suite en verde, commit.

### R003-T010 · Exportación y módulo Luau

`py -m mapgen export <conjunto>` escribe un `.glb` por tandas de 10 piezas; `py -m mapgen luau` escribe
`Types/MapPiece` y `Config/MapPieces` de `approved/<conjunto>/assets.json`. Media vuelta y color sin gamma, como
en P1. Se niega si la pieza construida hoy no es la aprobada (huella de sus mallas).

- [ ] Prueba roja, código, suite en verde, commit.

### R003-T014 · Piezas de la base, aprobadas en lámina

| Conjunto `base` | Piezas |
|---|---|
| Corral | `Pen` (suelo, valla, colmillos, establo, comederos, pacas), `PenTint` (tejado, felpudo, tablero) |
| Plaza | `PlazaFloor`, `StallFood`, `StallPotions`, `StallEggs`, `StallStraw`, `Barrel`, `HayBale`, `Sacks`, `Lantern`, `BerryBush`, `EggNest`, `CartStand` |
| Ladera | `HillWest`, `HillEast`, `HillBack`, `OakA`, `OakB`, `OakC`, `Pine` |
| Gigante y portones | `Tortoise`, `GateMeadow`, `GateSwamp`, `GateCanyon` |

- [x] Modelar, `check` limpio, lámina con las cuatro cámaras del concepto y las piezas de cerca.
- [ ] Compararla con el concepto, corregir y enviarla. **Aprobación del usuario.**
- [ ] Subir primero una tanda; mirar en Studio la mitad de la textura, el tamaño y el giro; subir el resto.

### R003-T011, T012, T013, T015, T016, T017

Como en [plan.md](plan.md#s2--piezas-juego-y-base), con estos cambios:

- **T013:** `MaterialVariant` con `StudsPerTile = 8` (P1), también para el suelo de las etapas.
- **T015:** los colores de cada dueño entran con `SurfaceAppearance.Color` sobre `PenTint`.
- **T016:** `PlazaFloor` va 0,02 studs por encima de la losa del servidor, sin chocar.
- **T017:** los pies de cada portón son sólidos solo donde se ven y dejan 158 studs libres o más.

### R003-T036 · Ladera y bosque de la base

**Depende de** T011 y T014. **Archivos:** `src/client/Controllers/BaseView/`, `src/shared/Config/BaseLooks.luau`.

- [ ] Las tres laderas y como mucho 70 árboles a la vista, en sitios fijos; `BiomeView` deja de dibujar en
  Meadow lo que rodea la base. Sin tapar la tortuga ni entrar en la zona de juego.

### R003-T018 · Cierre: la base aprobada en el juego

- [ ] Capturas del juego desde las cámaras 01 a 04 al lado del concepto; M01, M03, M04, M06 y M09.
