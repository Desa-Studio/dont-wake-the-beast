# Generador de piezas del mapa

Modela por código las piezas del mapa vóxel: cubos de un stud con su taco encima. El diseño está en
[specs/003-mapa-voxel/spec.md](../specs/003-mapa-voxel/spec.md) y el plan, en
[plan.md](../specs/003-mapa-voxel/plan.md) y [plan-s2.md](../specs/003-mapa-voxel/plan-s2.md).

## Qué hace falta

Python 3.13 o posterior con numpy y Pillow. `sheet` y `export` usan además Blender, que se busca como en
[creatures/README.md](../creatures/README.md#qué-hace-falta).

## Órdenes

Desde la raíz del repositorio:

| Orden | Qué hace |
|---|---|
| `py -m unittest discover -s mapgen/tests -t .` | Las pruebas |
| `py -m mapgen check [pieza…]` | Cuenta los triángulos de cada pieza y dice qué incumple. Sale con 1 si algo falla |
| `py -m mapgen sheet base [--near]` | Monta la zona con las cámaras del concepto y la pone al lado de las imágenes aprobadas, en `out/base/vNN/`. Con `--near`, también cada pieza y los portones de cerca. Se niega si alguna pieza incumple algo |
| `py -m mapgen approve base` | Guarda en `approved/base/` la última lámina, que el usuario aprobó, y la huella de sus mallas. Se niega si las piezas cambiaron después |
| `py -m mapgen export base` | Escribe en `out/base/upload/` los `.glb` que se suben, de diez en diez piezas. Se niega si no son las aprobadas |
| `py -m mapgen ids base <modelo…>` | Lee por la entrada, de cada malla subida, `nombre id x y z`, comprueba su tamaño, la guarda en `approved/base/assets.json` y escribe el módulo |
| `py -m mapgen luau base` | Escribe `src/shared/Config/MapPieces/Base.luau`, con los identificadores de `approved/base/assets.json`, y `Config/Landmarks/Base.luau`, con los sitios de `landmarks()` de su escena |
| `py -m mapgen.eyes` | Escribe `src/shared/Config/GiantEyes.luau`: dónde abre los ojos cada Gigante, sacado de los cubos de su cabeza. Se repite si cambia su malla |
| `py -m mapgen.stops` | Escribe `src/shared/Config/CameraStops.luau`: lo que impide que la cámara se ponga detrás de la ladera de los corrales. Hay que repetirla si cambia `HillBack` |

## Cómo se hace una pieza

Una función devuelve un `Grid` (`voxels.py`) y una `Piece` (`piece.py`) dice qué es, dónde puede estar, qué
tiene de sólido y si la tiñe el juego. Van en `pieces/`, reunidas por conjunto en `SETS`.

- x es el este, y es arriba y z va hacia los corrales. El suelo está en y = 0.
- **Un color por zona, no por cubo.** `mesher.py` une las caras del mismo color: un tono al azar por cubo
  multiplica los triángulos. La variación entre cubos la pone la textura (`stud.py`, D25).
- La textura tiene dos mitades de 8 × 8 cubos: con taco para las caras de arriba y lisa para el resto.
- Lo que brilla (`glow=True`) es una malla aparte, sin textura.

## Qué mide `check`

Techo de triángulos por tipo (D26), que no quede vacía, que llegue al suelo sin nada flotando (salvo lo teñido
y lo que va en la ladera, que se apoyan en otra pieza), que los sólidos no pasen de lo que se dibuja, que el
paso de una pieza central quede libre, que lo teñido sea blanco o gris y que lo que va en el campo no esconda
a una bestia (regla 2 de la spec). Si se parece al diseño, eso lo dice la lámina.

En la lámina, el campo de Meadow, los carros, las caminadoras y los jugadores son figuras provisionales
(`scenes/`): en el juego van los de verdad.
