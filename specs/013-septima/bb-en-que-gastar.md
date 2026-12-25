# 013 · BB En qué gastar las monedas

Diseño, sin construir nada. Rama `bb-en-que-gastar`, línea de X1. Sale de [AW](../012-cuarto-ciclo/aw-ausencia.md): las monedas sobran jugando, porque el freno es el `Speed`.

**Elegida: estatuas de tus bestias.** De piedra, de bronce, de plata y de oro, a la puerta del corral. Es la única de las cuatro que da algo que querer durante todo el juego, tanto a quien va rápido como a quien va despacio. Casi todo lo que hay que dibujar ya existe.

![Maqueta de las estatuas en Studio](bb-en-que-gastar.jpg)

## Qué falta hoy

Al renacer se pierden todas las monedas. Quien va a por especies nuevas (el que busca) tira así 27 millones en el cuarto renacimiento y 1.900 en el décimo. Quien repite viajes sin mirar sus monedas (el que repite) tira 8 y 1.200. Ese es el dinero que hay que convertir en algo que se quede y se vea.

**Qué hacen los otros juegos** (`docs/referencias-juegos-2026-12-24` y `-25`):

- **Steal An Egg:** «la base entera es el escaparate: se ve desde cualquier punto quién tiene algo grande». Un mercader vende un corral de selva por monedas del juego.
- **Steal and Defend Pets:** paredes de oro y ladrillo rosa. «La defensa también es decoración y presumir.»
- **Chop a Tree:** cada precio está mil veces más lejos que el anterior, y el índice tiene una pestaña de aspectos de la base.

En ninguno se vieron estatuas. Que a un niño le gusten es una apuesta, no un dato.

## Las cuatro ideas

Sesenta partidas simuladas por idea y manera de gastar, treinta de cada jugador, de 13 h 20 min de juego. Dos maneras de gastar: **quien ahorra** gasta solo lo que le sobra, y **quien se encapricha** compra lo más caro que puede, antes que renacer o abrir un bioma.

La primera columna es la parte del tiempo en que el que busca, ahorrando, tiene todo pagado y nada que querer. Va del camino al quinto renacimiento al camino al décimo, tramo a tramo. La segunda, cuánto se retrasa el décimo renacimiento de quien se encapricha.

| Idea | Tiempo sin nada que querer | Retraso: el que busca · el que repite | Trabajo |
|---|---|---|---|
| Hoy | 85–98 % | — | — |
| **A. Estatuas** | **0 %** | 9 % · 12 % | mediano |
| B. Adornos del corral | 41–88 % | 3 % · 4 % | grande |
| C. Gorros de dormir para tus bestias | 85–98 %; 18 % en el quinto | 2 % · 1 % | mediano |
| D. Fuegos en la plaza | 80–98 % | 1 % · 2 % | pequeño |

Ninguna da `Speed`, monedas ni ventaja. Ninguna tiene azar.

### A. Estatuas de tus bestias

**Qué se ve.** De cada especie que has traído puedes encargar su estatua. Empieza en piedra y se mejora a bronce, plata y oro. Enseñas tres a la vez: la grande junto a la puerta, que se ve desde la plaza, y dos detrás de la valla. El pedestal lleva tu nombre y el de la bestia. Renacer no las toca.

**Cuánto cuesta.** Horas de lo que da esa bestia: 1 la piedra, 5 el bronce, 25 la plata y 100 el oro. El precio sale solo, también para una especie nueva. Se abren con el segundo renacimiento.

| Bestia | Piedra | Bronce | Plata | Oro |
|---|---|---|---|---|
| `Meadow Snoozer` | 3.600 | 18.000 | 90.000 | 360.000 |
| `Thundernap` | 72.000 | 360.000 | 1,8 M | 7,2 M |
| `Dustdozer` | 1,1 M | 5,4 M | 27 M | 108 M |
| `Rumblerest` | 4 M | 19,8 M | 99 M | 396 M |
| `Blizzard Dozer` | 13 M | 64,8 M | 324 M | 1.296 M |
| `Obsidian Dreamer` | 25,9 M | 129,6 M | 648 M | 2.592 M |
| `Eruption King` (`Legendary`) | 144 M | 720 M | 3.600 M | 14.400 M |

**Cuánto dura.** Lo que compra el que busca, si ahorra, en cada etapa:

| Renacimientos hechos | Corral, por segundo | Precio normal de lo que compra | Compras | Minutos entre compras |
|---|---|---|---|---|
| 2 | 2.100 | 72.000 | 5 | de golpe |
| 3 | 18.000 | 612.000 | 13 | 3 |
| 4 | 60.000 | 4 M | 23 | 7 |
| 5 | 145.000 | 40 M | 11 | 7 |
| 6 | 222.000 | 108 M | 6 | 10 |
| 7 | 246.000 | 166 M | 5 | 14 |
| 8 | 292.000 | 324 M | 4 | 14 |
| 9 | 376.000 | 396 M | 5 | 20 |
| 10 | 532.000 | 936 M | 6 en 4 h | 44 |

- **El que busca** acaba las 80 de las veinte especies normales a las 15 h 30 min de juego, 6 h 24 min después del décimo renacimiento. Las cinco `Legendary` son otras 16 horas de corral, y no están en la simulación.
- **El que repite** compra entre 5 y 10 por renacimiento, casi todas de golpe justo antes de renacer. Tampoco se queda sin nada que querer.

**Archivos.**

- Nuevos: `Config/Statues`, `Rules/StatueRules`, `Services/Statues`, `Controllers/StatueControls` y `StatueView`, `Copy/Statues`.
- Cambian: el perfil, con versión nueva; `World/PenShow`, que publica las tres que se enseñan; el panel del índice, donde se encargan; el de renacer; `GoalRules`; `Config/Switches`; las traducciones y el simulador de `tests/balance`.
- `Services/Peddler` y su ventana son el modelo a seguir para comprar.

**Trabajo:** mediano, una línea entera, como el pijama. Sin mallas que subir.

### B. Adornos del corral

**Qué se ve.** Faroles, una fuente, setas que brillan, banderines, un camino de piedras: sitios fijos, y en cada uno eliges qué va.

**Cuánto cuesta.** Tres piezas nuevas por renacimiento: 0,25, 0,75 y 2 veces lo que pide el siguiente. De 37.500 a 300.000 tras el primero; de 80 M a 640 M tras el noveno.

**Cuánto dura.** Son 27 piezas, y se acaban con el décimo renacimiento. Al que repite le duran todo el camino; al que busca le sobran monedas entre el 41 y el 88 % del tiempo. Con precios fijos no hay cifra que sirva a los dos: en una misma etapa el que busca gana de 1,5 a 12 veces más.

**Archivos y trabajo.** Los de las estatuas, más el arte de 27 piezas y sitio en una parcela que ya va llena. Grande.

### C. Gorros de dormir para tus bestias

**Qué se ve.** Las bestias de una especie llevan gorro en tu corral, y tu mascota al seguirte. Es la más tierna y pega con el pijama.

**Cuánto cuesta.** Cuatro horas de lo que da la bestia, una vez por especie: de 14.400 a 104 M.

**Cuánto dura.** Son veinte compras. El que busca acaba en su quinto renacimiento y vuelve a estar como hoy.

**Archivos y trabajo.** `BeastView`, `PenView`, `CompanionView`, perfil, servicio y ventana. Hay que ajustar el gorro a mano a 25 cabezas y sumar una pieza por bestia: con ocho corrales de 30, hasta 240 más. Mediano.

### D. Fuegos en la plaza

**Qué se ve.** Pagas y el cielo de la plaza se enciende para todos: `Maya lit up the sky!`

**Cuánto cuesta.** Tres minutos de tu corral, 2.000 monedas como mínimo, una vez cada diez minutos.

**Cuánto dura.** No se acaba nunca, pero tampoco se ahorra para ella: se paga con lo que sobra y no queda nada. Quien busca gasta así 3.900 M; las estatuas se llevan 11.300 M.

**Archivos y trabajo.** Un servicio, un botón y un efecto con las partículas que ya hay. Pequeño.

### Descartadas antes de simular

- **Un segundo hueco en la cama:** se compra una vez, y una bestia `BIG` da 1,5 veces más monedas. Agrava lo que se quiere arreglar.
- **Mejoras con más niveles:** suben un número y no se ven.
- **Pintura para la carreta:** se ve sobre todo de viaje, cuando se mira a la bestia. Podría ir después.

## Por qué las estatuas

1. **El precio va con lo que cada uno ha conseguido.** Quien abre `Volcano` pronto quiere piezas de `Volcano`; quien va despacio, de `Swamp`. Por eso sirve a los dos.
2. **Se presume de verdad.** Un `Obsidian Dreamer` de oro en la puerta dice que lo encontraste y lo que has jugado.
3. **Arregla el momento de renacer.** La ventana puede decir `You'll lose 104M coins. Make a statue first?`
4. **Da otra razón para completar el índice.**
5. **Ya sabemos dibujarlas.** Son las mallas de cada bestia pintadas de un color, lo mismo que hace `CreatureVariants` con las mutaciones sin malla propia.

**Lo peor que tienen:** quien se lo gasta todo en estatuas tarda un 9 o un 12 % más en llegar al décimo renacimiento. Nunca se queda atascado. Probé a reservarle las monedas de renacer cuando ya tiene casi todo el `Speed`, y no cambia nada: el dinero se le va antes. Vale más avisar.

## Reglas para construirlas

- **BB-D01.** Solo de especies que ya entregaste. No hace falta conservar la bestia.
- **BB-D02.** El botón dice lo que cuesta y, si te deja por debajo del renacimiento, pide un segundo toque: `Rebirth needs 500K. Buy anyway?`
- **BB-D03.** La ventana nunca enseña ni abre la tienda, ni dice cuántas monedas te faltan junto a un paquete.
- **BB-D04.** Se llaman `Stone`, `Bronze`, `Silver` y `Gold statue`. Nunca `Golden`, que es una mutación.
- **BB-D05.** La grande usa las piezas de cerca y las otras dos, la malla de lejos. Con los efectos en `Low`, las tres de lejos.
- **BB-D06.** Con interruptor en vivo, apagado al subir.
- **BB-D07.** Los puntos de partida son 1, 5, 25 y 100 horas. El simulador de `tests/balance` debe aprender a comprarlas antes de tocar esas cifras.

## Lo que hay que decidir antes

- **La spec 001 dice que no.** Los cosméticos comprables, «decoración del corral» incluida, están entre sus [no objetivos](../001-lanzamiento/spec.md). Hacer cualquiera de las cuatro cambia ese límite: necesita su decisión anotada.
- **Los paquetes de monedas.** Las estatuas no piden Robux, pero los paquetes venden monedas, y las monedas compran estatuas. Hasta el décimo renacimiento los frena su tope. Después no lo tienen: propongo que el del último renacimiento siga valiendo.

## Qué se comprobó

- **Maqueta en Studio, en PC.** Con las piezas de cerca se leen como estatuas y se reconoce a la bestia. La malla de lejos sola pierde detalle a la altura de la puerta. La piedra y la plata se parecen demasiado: la piedra tiene que ser más oscura.
- **Sitio.** Cabe una en el hueco de hierba entre dos puertas y dos detrás de la valla, del lado contrario a la cama. El hueco está entre dos corrales, y por eso el pedestal lleva el nombre y el color del dueño.
- **Peso.** Doce estatuas a la vista desde la plaza suman 19 llamadas de dibujo (de 57 a 76) y 13.000 triángulos (de 99.000 a 112.000). Con ocho corrales serían 24, no medidas.
- **Sin comprobar:** un teléfono, la carreta al pasar junto a la grande, los seis aspectos del corral de cerca, y si a un niño le importan.
- Es una simulación: no cuenta las `Legendary`, los paquetes ni las ausencias.
