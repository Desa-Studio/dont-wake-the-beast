# Las once caminadoras

Cada una es una bestia dormida entera: cabeza alta al fondo, el cuerpo detrás, los brazos o lo que haga de baranda a los lados y
la cinta que entra bajo su pecho. Los ojos están modelados con el párpado algo caído, de recién despertada; encima llevan los párpados (`Lids`),
que el juego esconde mientras alguien entrena.

| Nivel | Nombre | Qué es | Silueta que la distingue | Barandas | Cinta | Lo que se mueve | Lo que brilla | Efecto que le va |
|---|---|---|---|---|---|---|---|---|
| 0 | `Pup` | Cachorro color miel con un parche en un ojo | Dos orejas caídas | Las patas estiradas | Tablas de madera | Cabeza, orejas, cola | Nada | Motas de polvo, pocas |
| 1 | `Tortoise` | Tortuga con el jardín en el caparazón | Cúpula con una flor encima | Piedras con musgo y setas | Hierba | Cabeza y flor | Nada | Alguna hoja |
| 2 | `Gator` | Caimán que bosteza: se corre sobre su lengua | Boca abierta, ojos saltones arriba | La mandíbula con sus dientes | La lengua | Mandíbula y cola | Nada | Burbujas verdes |
| 3 | `Ram` | Carnero de lana clara y cara negra, sentado | Dos cuernos en espiral | Patas negras con pezuña dorada | Alfombra roja con flecos | Cabeza y cencerro | Nada | Destellos dorados al sonar |
| 4 | `Owl` | Búho nocturno | Penachos altos y ojos enormes | Las alas abiertas, pluma a pluma | Cielo con estrellas | Cabeza y alas | Puntos de luz en alas y frente | Plumas y estrellas |
| 5 | `Mammoth` | Mamut con hielo en el lomo | Trompa larga echada sobre un colmillo y corona de cristales | Los colmillos, sobre nieve | Hielo | Cabeza, trompa, cola | Cristales de hielo | Nieve y vaho |
| 6 | `Scorpion` | Escorpión rojo del cañón | Cola de eslabones en gancho, con un aguijón fino | Las pinzas | Negra con flechas verdes | Cola, cabeza, pinzas | Aguijón y marcas | Gotas de veneno |
| 7 | `Stag` | Ciervo espectral, acurrucado | Cornamenta ancha con puntas de luz | Una pata estirada con pulsera de luz; la otra, recogida | Rombos de luz | Cabeza, cola, dos llamas | Puntas, frente y llamas | Estelas azules |
| 8 | `Horned` | Tricornio que asoma de un cráter | Volante abierto y tres cuernos | El borde del cráter, con sus garras encima | Ríos de lava | Cabeza, volante, cola | Grietas, ojos y púas | Brasas y humo |
| 9 | `Pack` | Lobo de tres cabezas, cada una con su sueño | Tres cabezas de hocico largo y ojos amarillos | Patas con garras de luz | Negra con flechas violeta | Las tres cabezas y dos colas | Lomo, colas, ojos, garras y la gema de cada collar | Llamas violeta |
| 10 | `Dragon` | Dragón blanco y dorado, enroscado en la cinta | Alas de luz en puntas, curvadas hacia atrás, y cuernos morados con la punta dorada | Su cuerpo a un lado; al otro, una garra con una gema | Arcoíris sobre morado | Cabeza, alas, cola, gema | Alas, púas, gemas y la llama de la cola | Todo lo anterior: estelas de cuatro colores |

## Reglas

- **Medidas.** 9 × 14 studs como mucho y 15 de alto. La cara de arriba de la cinta, a 0,9. El corredor, de cinco studs, cabe entre las
  barandas sin tocar la cabeza: la suya llega a 5,9 studs del suelo y lo más bajo que pasa por encima, a unos 6,5 (en z = +0,5, con
  cada pieza en los extremos de su balanceo). `build.py` solo avisa con `LOW` de lo que baja de 6 con el modelo quieto. Al moverse, orejas, alas y pinzas se salen del
  hueco hasta 0,55 studs por lado.
- **Triángulos.** 8.000 hasta el nivel 4 y 14.000 desde el 5. `luau.py` se niega a escribir un nivel que se pase o no quepa.
- **Bloques.** Un bloque son 0,3 studs y un píxel de color, 0,15. El dibujo va en una textura de 512 por nivel, así que los
  triángulos dependen solo de la forma.
- **Sin** letras, cifras, cruces, medias lunas ni aros sobre la cabeza.
- **Animación.** El tipo no tiene movimiento de un solo lado: la mandíbula del caimán está modelada a medio abrir y oscila.

## Cómo se hace una

El kit FOLK no está en el repositorio: es de pago y no se puede redistribuir. `build.py` busca una copia de sus `scripts/` en la
carpeta que diga la variable `KIT`. Varias funciones de `shape.py`, `build.py` y `designs.py` derivan de las suyas, y en los diseños,
la cinta de la tortuga, las escamas del búho y parte de la composición del dragón. Antes de publicar esta carpeta, el usuario
decide si se puede. Hasta entonces esos tres archivos no cambian aquí: la versión que construyó los once modelos de `approved/` es
posterior y está fuera del repositorio.

1. Dibujarla en `designs.py`, con las formas de `shape.py`, y añadirla a `LEVELS`.
2. `blender -b --factory-startup --python-exit-code 1 --python treadgen/build.py -- <carpeta> <niveles…>` y
   `py treadgen/sheet.py <carpeta> <niveles…>`; con `all`, la escalera entera. Mirar la lámina de frente, de lado y de espalda.
3. Subir `<carpeta>/<nivel>.glb` al grupo, como en [creatures/README.md](../creatures/README.md#subir-una-criatura-a-roblox).
4. Insertar el modelo en el laboratorio, guardar en un archivo lo que Studio lee de cada malla (`luau.py` dice el formato) y ejecutar
   `py treadgen/luau.py <carpeta> <archivo> <niveles…>`: se niega si el tamaño o el sitio de una malla no son los construidos.
   Después, `stylua src/shared/Config/TreadmillModels`. Sus pruebas: `py -m unittest discover -s treadgen/tests`.
