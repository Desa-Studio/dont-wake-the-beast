# AN · El segundo día

Línea de J4, rama `an-segundo-dia`. Jugado el 2026-12-25 en Studio, en un teléfono simulado (iPhone 7, 640×360), con `tanda-1` en `3b73a9e0`.
No se ha arreglado nada.

**En una frase:** volver es un subidón de diez segundos que deja al jugador sin nada que comprar en cuatro minutos. Desde ahí lo único que frena es
la cinta. Lo mejor es lo que pasa fuera, en el mapa: la estrella, la mamá y la `Legendary`.

## Cómo se jugó, y qué no vale igual

- **Perfil de partida, puesto a mano:** jugó ayer y se fue hace 16 horas. Un renacimiento, `Swamp` recién abierto, 420 de `Speed`, 1.850 monedas,
  `Pen` 1, `Feeder` 2, `Calm Kit` 1, `Soft Grip` 1. Siete bestias del prado; un Snorehorn en la cama, cuya siesta de ocho horas ya acabó.
- **No fueron 45 minutos seguidos:** fueron 44, en tres trozos (28:05 + 2:49 + 13:09). El PC se congeló y luego se apagó. Cada trozo empieza en la
  parcela con lo que tenía al cortarse, puesto a mano. Se perdió la bestia que llevaba en el segundo corte.
- **No fue a ciegas del todo:** para montar el perfil leí precios, metas y duración de la siesta. Las causas las busqué después de jugar.
- **Los mandos:** para andar usé un ayudante que mueve al personaje a su velocidad y rodea los hoyos. Tardo unos 10 s por orden. Dos de las tres
  bestias perdidas son culpa de eso, y la tercera del congelón: no cuentan como dificultad del juego.
- Un solo jugador, sin sonido, sin guardado real y en un PC, no en un teléfono de verdad.

## Las cuatro preguntas

| Pregunta | Respuesta |
|---|---|
| ¿Qué te esperaba al entrar? | 393.100 monedas (tenía 1.850) y un Snorehorn grande |
| ¿Lo entendiste? | Las monedas sí, aunque estaban a mi espalda. El Snorehorn no: supe qué había ganado a los 5:40, en `My Pen` (12/s frente a 8/s) |
| ¿Qué te hizo querer seguir? | La estrella que dejó un Thundernap de cristal y la mamá que salió detrás (10:20); la `Legendary` llevada a paso de tortuga (17:05); los `Go get it!` seguidos tras renacer (37:40) |
| ¿Cuándo lo dejarías? | A los 21:45, tras cien segundos de cinta sin que pase nada. Y a los 42:55, ante otros 11 minutos de cinta para un `x1.5 faster` |

## Los cinco problemas, de más a menos

### 1. Dos horas fuera pagan más que todo lo que hay que comprar

- **Qué pasó.** 393.100 monedas al entrar son 2,6 veces el segundo renacimiento (150.000). A los cuatro minutos tenía todas las mejoras al máximo
  por 44.000 y me sobraban 354.000. Los premios de las metas (2.227, 3.802) ya no se notan. Al acabar el corral hacía 2.070/s y prometía 14,9 M:
  más que los renacimientos 3, 4 y 5 y `Frost` juntos (11,5 M).
- **Causa.** `EconomyRules` paga hasta `OfflineCapSeconds` (7.200 s) de lo que hace el corral, sin mirar por dónde va el jugador. Los ingresos crecen
  mucho más deprisa que los precios: una `Common` del `Canyon` hace 300/s y la mejor del prado, 20/s.
- **Arreglo pequeño.** Que la ausencia pague como mucho lo que cuesta el siguiente renacimiento. Aquí serían 150.000: sigue siendo 80 veces lo que
  tenía. Toca `EconomyRules`, el cartel `Makes … while you're away!` y el saludo. **Sin simular:** hay que pasarlo por `tests/balance` antes.

### 2. La cinta es el único freno, y en ella no pasa nada

- **Qué pasó.** Casi 12 de los 44 minutos en la cinta; 7:50 seguidos para llegar a 9.000 de `Speed`, y eso pagando la bebida. Con el dinero ya
  ganado, no había otra cosa que hacer. Hubo cien segundos sin un solo aviso.
- **Causa.** El segundo renacimiento ya lo ponía el `Speed` y no las monedas (`docs/balance.md`); con el problema 1 encima, las monedas dejan de
  contar. La cinta enseña solo lo más cercano (`TrainRules.next`): `Next rebirth` no salió hasta los 6.000, cuando ya no quedaba ninguna especie antes.
  Mossy Mumbler tardó tres minutos él solo. Los círculos `+16` son burbujas que se tocan, y no lo supe hasta leer el código.
- **Arreglo pequeño.** Una segunda línea fija en la cinta con el renacimiento (`Rebirth 1,630 / 9,000`), y que la primera burbuja diga `Tap!`.

### 3. Al entrar, el juego te lleva a donde no está tu premio

- **Qué pasó.** Apareces mirando a la plaza, con el corral, las monedas y la cama a la espalda. La línea pide `Reach 800 Speed` y las flechas llevan
  a la cinta. `Snorehorn is BIG!` y `Your pen made 393.1K coins!` duran 3 s cada uno. `Good morning!`, el cartel de la cama, quedó tapado por la
  línea de meta.
- **Causa.** `WelcomeBack` es solo un aviso; ni `GoalRules` ni `TutorialView` saben que hay monedas esperando. `WokeBig` dice que es grande y no qué
  gana con eso.
- **Arreglo pequeño.** Mientras no se cobre lo de la ausencia, que la línea diga `Collect 393.1K!` con flechas hasta el plato. Y el aviso:
  `Snorehorn is BIG! 8/s → 12/s`.

### 4. `Ready to rebirth!` empuja a tirar medio millón

- **Qué pasó.** Con 678.800 monedas, la línea naranja y las flechas llevan a renacer, que cuesta 150.000 y se las queda todas. Me faltaban 71.000,
  dos minutos, para abrir `Canyon`. El `Sure? All your coins will be gone` me frenó, y eso está bien, pero no dice en qué gastarlas. `Canyon` lo
  encontré yo, en `Menu > Biomes`. Abrirlo cambió la partida: la primera bestia de allí me dio +675/s.
- **Causa.** En `Config/Goals`, `canyon` va detrás de `rebirth2` y `cart`, así que la línea no lo nombra nunca antes de renacer. El panel no compara
  lo que tienes con lo que cuesta.
- **Arreglo pequeño.** Si las monedas llegan al 80 % del siguiente bioma cerrado, que la confirmación diga `71K more opens Canyon!`.

### 5. `Too heavy` sobre una bestia que sí llega a casa

- **Qué pasó.** El servidor entero anuncia una `Legendary`, corro hasta su rayo y el cartel rojo dice `Too heavy`. La cogí por probar y llegó a casa
  con el 51 % y las cinco calmas gastadas. Fue el mejor momento de los 44 minutos: +375/s, de 127 a 500. Quien haga caso al cartel se lo pierde.
- **Causa.** `HaulRules.mark` se queda con `markAlone`, que calcula la vuelta sin ninguna calma.
- **Arreglo pequeño.** Cuando sola sale `heavy`, repetir la cuenta con las calmas que lleva el jugador: si así llega, `Risky`. `Too heavy` queda para
  lo que de verdad no llega.

## Más pequeños

- **La cama no dice cómo se usa.** Su cartel pone `Grow BIG beasts here!`; se toca la cama y se abre `My Pen`. Me puse delante, a los lados y encima
  y no lo adiviné. Bastaría `Tap to grow!`.
- **Cinco premios seguidos por cosas ya hechas** tras renacer (`Canyon`, `Legendary`, bestia del `Canyon`, bebida, mutante): 166.000 monedas sin
  pedir nada nuevo.
- **Sam vendía la mejor compra del día** (Dustdozer dorado, 600/s por 240.000) y su aviso duró 4 s mientras yo tiraba del carro. Fui de casualidad.
- **El carro lleno va a 14,5 studs/s y vacío a 37.** La vuelta del `Canyon` son unos dos minutos con las calmas, y en ese rato no pasa nada.
- **Abrir `Canyon` por 750.000** se celebra con un aviso de 3 s; una bestia, con escena.
- **`You got a cart!` tapa el título `REBIRTH 2!`** en el teléfono.
- **`Just for show. No reward here!`** en la pestaña `Legendary` del Index, debajo de un `+15K` por cobrar.
- **Dos Snorehorn salen los dos como `Following!`** en `My Pen`, uno grande y otro normal.
- **`Stop! Press Calm!` salió con 48 %, 42 % y 8 %:** no supe cuándo era urgente. `AO` ha tocado ese aviso después; no lo he vuelto a jugar.

## Lo que hay que conservar

- `Your beasts earn while you're away!` en la pantalla de carga.
- La estrella, su rayo, y la mamá que sale detrás.
- `Safe to carry!`: la noche salvó dos vueltas y las hizo emocionantes.
- Las flechas de las metas: llegué a la bestia del `Swamp` en 18 s, sin dudar.
- La confirmación de renacer, que frena de verdad.

## Bitácora

Minuto de juego y hora del reloj.

| Minuto | Reloj | Qué pasó |
|---|---|---|
| 0:00 | 13:51 | Entro. `Shh… Your beasts earn while you're away!` |
| 0:10 | 13:51 | `Snorehorn is BIG!` y `Your pen made 393.1K coins! (2h max)`. Las flechas van a la cinta |
| 0:50 | 13:52 | Giro la cámara, encuentro el plato y cobro: de 1.850 a 397.807 |
| 4:00 | 13:55 | Todas las mejoras al máximo por 44.000 |
| 5:00 | 13:56 | Delante de la cama, sin saber usarla. `Gifts` no trae nada por volver |
| 5:40 | 13:57 | `My Pen`: `Grow!`. Acuesto al Thundernap, 8 h |
| 6:10 | 13:57 | Cinta y bebida (15.000). `Reach 800 Speed`, 2.227 |
| 7:15 | 13:59 | `Haul a Swamp beast home`: flechas hasta un Mudnapper |
| 8:35 | 14:00 | `GOLDEN MOON!` y `Safe to carry!` |
| 9:15 | 14:00 | Se me despierta en los hoyos |
| 10:20 | 14:01 | Estrella, Thundernap de cristal, mamá detrás |
| 12:10 | 14:03 | Lo pierdo a 40 studs de casa. `Save your beast!`, 5 s, Robux |
| 14:20 | 14:05 | Mudnapper en casa: +52/s. En 25 s se anuncian Sam, una `Legendary` y una bestia perdida |
| 15:15 | 14:06 | La `Legendary`, `Too heavy`. La cojo |
| 17:05 | 14:08 | En casa, con escena. 500/s |
| 18:00 | 14:09 | Cinta hasta 9.000 |
| 21:45 | 14:13 | Cien segundos sin nada. **Aquí lo dejaría** |
| 25:35 | 14:17 | `Ready to rebirth!` |
| 26:15 | 14:17 | 678.800 monedas: me asusta la confirmación y cancelo. `Canyon`, `Need 71,174` |
| 28:05 | 14:19 | El PC se congela con una `Rare` a cuestas. Primer corte |
| 28:30 | 14:25 | Abro `Canyon` |
| 30:50 | 14:27 | Con un Canyon a cuestas, se apaga el PC. Segundo corte |
| 33:00 | 15:11 | Dustdozer grande en casa: +675/s, 1.170/s en total |
| 33:30 | 15:11 | Segundo renacimiento, con 172.000. Carro |
| 34:45 | 15:12 | Las mismas mejoras otra vez, en medio minuto |
| 36:05 | 15:14 | Estreno el carro con dos bestias del prado: +2,7/s |
| 37:40 | 15:15 | Cinta con bebida (50.000): `Go get it!` cada medio minuto. Engancha |
| 40:40 | 15:18 | Dos Dustdozer en el carro. Vuelta larga |
| 42:40 | 15:20 | En casa: +900/s. `Makes 14.9M while you're away!` |
| 42:55 | 15:20 | Renacer pide 20.000 de `Speed` y solo da `x1.5 faster`. **Aquí me iría** |
| 43:25 | 15:21 | Sam, de casualidad: Dustdozer dorado por 240.000 |
| 44:00 | 15:22 | Fin: 601.967 monedas, 3.915 de `Speed`, 15 bestias, 2.970/s |

Lámina: `D:\desa-studio-trabajo\autonomo\galeria\an-segundo-dia.png`. Notas en bruto: `D:\desa-studio-trabajo\tanda1\j4\an\bitacora.txt`
(sus minutos de la tercera parte van algo adelantados; valen los de aquí).
