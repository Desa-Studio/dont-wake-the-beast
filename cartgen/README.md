# Generador de carretas

Modela por código las cinco carretas de la spec 005 con los cubos del mapa ([mapgen](../mapgen/README.md)): usa su rejilla,
su malla, su textura y su exportación, sin cambiarlas. Un cubo mide un cuarto de stud, y un taco, medio. El diseño de cada
una está en [disenos.md](disenos.md).

Hace falta lo mismo que para `mapgen`. Lo pesado se escribe en la carpeta de la variable `CARTGEN_OUT`, o en `cartgen/out/`.

| Orden | Qué hace |
|---|---|
| `py -m unittest discover -s cartgen/tests -t .` | Las pruebas |
| `py -m cartgen check [n…]` | Cuenta triángulos y dice qué incumple cada carreta |
| `py -m cartgen sheet [n…] [--damage k]` | La lámina: de frente, de espalda, de lado, con la cámara del jugador y vacía |
| `py -m cartgen lineup` | Las cinco juntas, de cerca y a 90 studs |
| `py -m cartgen approve [n…]` | Guarda las láminas en `approved/<carreta>/` |
| `py -m cartgen export [n…]` | Escribe el `.glb` con las mallas que no están en Roblox tal como son ahora |
| `py -m cartgen ids <n> <modelo>` | Lee por la entrada, de cada malla subida, `nombre id x y z`, comprueba su tamaño y la guarda en `approved/<carreta>/assets.json` |
| `py -m cartgen luau` | Escribe `src/shared/Config/CartModels/`; una carreta con alguna malla sin subir se queda fuera y el juego la dibuja con bloques |

## Cómo se hace una carreta

Va en `carts/<nombre>.py` y se modela de pie en el suelo: x a su derecha, z hacia atrás, el centro del cuerpo del servidor
en x = z = 0. Un `Shape` junta cajas de cubos, y cada una puede ir girada: así salen las tablas torcidas. `cart.py` repite
los números del juego que la forma tiene que respetar, y una prueba los compara con el Luau.
