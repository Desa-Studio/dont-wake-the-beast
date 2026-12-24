# 005 · Caminadoras, carretas, animaciones y pantalla despejada

| | |
|---|---|
| Estado | aprobada por el usuario el 2026-12-23: «Arranca las siete. Mejoras a carteles del mundo, subidas a Roblox y push nocturno; main no se toca» |
| Rama | `noche-2026-12-24`, cortada de `r003-union` (`bf59ed7`) con los detalles de `noche-2026-12-22` y los recorridos |
| Plan | [plan.md](plan.md), [tasks.json](tasks.json), decisiones en [decisions.md](decisions.md) |

## Por qué

Las caminadoras son bloques grises y las carretas, una caja con neón. El personaje no se inclina, no agarra ni pesa. La
pantalla lleva siete botones grandes a la izquierda, y en teléfono se ve sobrecargada. El usuario quiere que la caminadora
sea la recompensa que se ve al renacer y que la pantalla respire, sin perder el estilo de los botones, que le gusta.

## Qué se construye

1. **Once caminadoras propias,** una por nivel (0 a 10), hechas con la skill `folk-treadmills`. Cada una es una bestia
   dormida entera: cabeza alta delante, patas a los lados, cinta con su dibujo. De nivel en nivel gana silueta y efectos.
2. **La caminadora en el juego:** hueco de 9 × 14 studs, modelo dibujado por el cliente, cinta que corre, piezas que se
   mueven, efectos según el nivel y un momento al subir de nivel. Entrenar empieza al pisarla, como hoy.
3. **Animaciones del personaje:** correr en la caminadora según la `Speed`, tirar de la carreta con las dos manos, cargar
   una bestia según su peso, capturar, entregar y calmar. Las ven todos los jugadores.
4. **Cinco carretas,** del vagón viejo a la barcaza, con ruedas que giran, asa que se agarra y daño visible.
5. **Pantalla principal despejada.** Fijos: `Shop`, `Index` y un menú pequeño. `Pen`, `Upgrades`, `Rebirth` y `Biomes`
   pasan a puestos del mundo que abren su ventana al acercarse; el menú los abre desde lejos. Lo demás sale solo cuando
   sirve: en casa, en viaje o entrenando.
6. **Ventanas** de mejoras, renacimiento, corral y biomas con pocas cosas y grandes; la de renacimiento enseña la
   caminadora que viene.
7. **Arreglos:** la línea del tutorial rodea los obstáculos, el poste engañoso de `Swamp`, `Calm` al frenar y el corral
   con 30 bestias.

## Qué no

- `main`, publicar en cualquier lugar, productos y pases, gastar Robux, borrar ramas, worktrees o guardados.
- Cambiar el balance (`docs/balance.md`): ni `Speed` por segundo, ni precios, ni baches, ni pesos.
- Criaturas nuevas, sonidos (los hace otra persona del equipo) y copiar modelos, nombres o dibujos de otros juegos.
- Los módulos Luau del kit: son referencia; lo nuestro se escribe en estricto.

## Límites medibles

- Caminadora: 14.000 triángulos como mucho por nivel y 8.000 en los niveles 0 a 4; carreta, 6.000. Texturas de 512 o menos.
- Ocho caminadoras a la vista no suben el dibujo por fotograma más de 0,3 ms en el PC de trabajo.
- Teléfono (667 × 375): en casa, como mucho tres botones nuestros y dos contadores; ningún control de menos de 44 px, ni
  bajo los pulgares, ni sobre el personaje. Un solo aviso a la vez.
- Nada plano: textura, estados al pasar, pulsar y enfocar, movimiento y efectos.
- Mando y teclado llegan a todo lo que se movió al mundo.

## Aceptación

| Id | Qué se comprueba |
|---|---|
| C01 | Las once caminadoras se ven en el juego, montadas y en movimiento, y cada una se reconoce en miniatura |
| C02 | Se entrena en cada nivel sin engancharse al subir ni al bajar; un carro no se traba con ella |
| C03 | Quien mira a otro jugador ve su postura: entrenar, tirar, cargar, capturar y entregar, en R15 y en R6 |
| C04 | Las cinco carretas van a `Volcano` y vuelven sin que nada atraviese al jugador ni tape la cámara |
| C05 | La pantalla cumple los límites en iPhone 7, iPhone 17 Pro, tableta y PC, en casa, en viaje y entrenando |
| C06 | Un jugador nuevo termina el tutorial siguiendo la línea al pie de la letra desde las ocho parcelas |
| C07 | Los puestos abren y cierran su ventana al acercarse y alejarse, sin robar el foco en medio de un viaje |
| C08 | La puerta completa en verde en `noche-2026-12-24` y la CI de GitHub en verde |
