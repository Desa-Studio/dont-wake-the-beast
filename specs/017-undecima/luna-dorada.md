# La luna dorada vuelve doradas a las que ya duermen (R017-LU, J1, 2026-12-26)

Antes, una `Golden Moon` solo daba más suerte a las bestias que nacían después: las que se veían dormidas seguían igual, y salía una de cada cuatro noches. La idea sale de jugar a «Steal a
Dragon and Ride It!»: la tormenta que dora los nidos, con su reloj, fue lo que más hizo salir otra vez.

## Qué ve el jugador

| Cuándo | Qué pasa |
|---|---|
| Cae la noche, una de cada dos | `GOLDEN MOON! Beasts turn golden!` |
| De los 4 a los 18 s | Cada 2 s se vuelve dorada una bestia dormida, cada vez en otro bioma, con el destello que ya existía. Tres en `Meadow`, dos en `Swamp` y una en cada uno de los demás |
| Mientras es de noche | El reloj dice lo de siempre, `Safe to carry!`, con la luna dorada |
| Desde el amanecer | El reloj dice `Golden Moon` y cuenta lo que queda para la noche siguiente. En el teléfono no está; lo dice el letrero del amanecer: `Good morning! Golden beasts are out!` |
| Último minuto | Lo de siempre: `Night` y, si toca, la medalla de la `Legendary`. Sigue la misma cuenta y la luna dorada |
| Cae la noche siguiente | Las que dejó doradas vuelven a ser normales, una cada 0,2 s. Si también es `Golden Moon`, siguen, y se completan las que falten |

## Decisiones

- **LU-D01. Son 3, 2, 1, 1 y 1, y siempre `Golden`** (`MoonTurns`). Ese número se cumple aunque ya haya otras con mutación: así siempre cambia alguna a la vista. Primero eran tres de once en todos, pero
  a las tres horas, casi cuatro de cada diez que traía quien siempre coge la mejor eran doradas. Una `Crystal` y una `Shadow` siguen siendo cosa de suerte y de estrella.
- **LU-D02. Las que la luna volvió doradas vuelven a ser normales al acabar.** Así no se acumulan: si se quedaran, quien siempre coge la mejor llevaría a casa un 46 % de doradas en tres horas, en vez de
  un 24. Las que **nacen** doradas mientras cuenta la luna sí se quedan, como en cualquier otra noche.
- **LU-D03. La que alguien tiene cerca (50 studs) o está cogiendo no se apaga,** y no vuelve a apagarse. Tampoco cambia ninguna a esa distancia al empezar: es la regla de la `Golden Hour`.
- **LU-D04. Reutiliza `HourTurns`,** en el servidor y en el cliente. La `Golden Hour` sigue apagada y, cuando está, manda ella: no se suman.
- **LU-D05. El reloj es el de la noche.** Ya contaba lo que falta para la siguiente, que es cuando se apagan; solo faltaba decirlo. A quien está en el tutorial no se le dice.
- **LU-D06. Una de cada dos noches seguidas es `Golden Moon`, cualquiera de las dos** (`GoldenEvery`). Así nunca hay más de dos lunas seguidas, ni más de dos noches sin ninguna, y la mitad justa lo son. Al
  azar puro salían rachas de 13 lunas y de 16 noches sin ellas en 90 días. Las `LONG NAP!` siguen siendo una de cada cinco (20,2 %), pero no caen en las mismas noches que antes.
- **LU-D07. Se apagan de una en una, cada 0,2 s** (`BackSeconds`): cada cliente vuelve a dibujar la que cambia, y todas a la vez podían dar un tirón. Que lo diera no se ha medido. A cada una se le mira
  en su momento si alguien la tiene cerca.
- **LU-D08. En el teléfono el reloj sale durante la noche y en el último minuto,** como siempre. Tenerlo puesto toda la luna llenaba la pantalla la mitad de la partida, y `CleanScreen.spec` lo cazó. Seis
  segundos al amanecer tampoco servían: el letrero, mucho más grande, tapaba cuatro.
- **LU-D09. El amanecer de una luna lo dice el letrero:** `Good morning! Golden beasts are out!`. Si esa noche trae una `Legendary`, su aviso le quita el sitio, como a cualquier `Good morning!`. Quien entra
  a mitad de una luna con un teléfono no lee nada de ella hasta la siguiente; lo cubrirá que las doradas se vean de lejos.
- **LU-D10. Cuentan las que doró esa noche,** no las que siguen dormidas: si alguien coge una en el primer minuto, no se dora otra. En dos lunas seguidas, la segunda repone las que cogieron.

## Los números

Veinte partidas de tres horas de `ProgressSim`, con quien coge siempre la mejor a la vista (lo máximo que puede dar):

| | Sin esto | Tres por bioma | Ahora |
|---|---|---|---|
| Doradas hasta el segundo renacimiento | 12,7 % | 23,5 % | 21,9 % |
| Doradas de ahí a los 90 minutos | 7,9 % | 28,2 % | 24,5 % |
| Doradas de los 90 minutos a las 3 horas | 9,2 % | 38,1 % | 25,9 % |
| Doradas en las tres horas | 9,9 % | 28,5 % | 23,8 % |
| Primer renacimiento, media | 841 s | 823 s | 818 s |
| Primero, de la primera partida a la última (720 a 1.080) | 790 a 904 | 783 a 904 | 742 a 899 |
| Segundo renacimiento, media | 2.362 s | 2.352 s | 2.343 s |
| Segundo, de la primera partida a la última (2.100 a 2.700) | 2.290 a 2.583 | 2.267 a 2.551 | 2.255 a 2.520 |
| Quinto renacimiento, media | más de 10.715 s | 10.633 s | 10.671 s |

- Quien coge cualquiera, sin buscar la dorada: 14,5 % de doradas hasta el segundo renacimiento (era el 10), y renace a los 831 y 2.354 s de media (827 y 2.356).
- Quien obedece las metas renace igual que antes: 998 s.
- `tests/balance/GoldenMoon.spec.luau` juega diez partidas de tres horas y pide entre un 18 y un 27 % de doradas hasta el segundo renacimiento, y entre un 18 y un 30 después. Con diez sale un poco más alto que con veinte.

## Visto en Studio

*Antes de LU-D01 y LU-D07: entonces eran tres por bioma y se apagaban a la vez.*

En un iPhone 11 simulado, adelantando el reloj a una `Golden Moon` y luego a una noche normal:

- Quedan quince doradas, contando una que ya lo era. Al caer la noche normal, las otras catorce vuelven a ser como eran.
- El reloj dice `4:34 · Golden Moon` y cabe en su esquina. De noche, la dorada brilla y se distingue a unos 50 studs.
- **De día y a 90 studs casi no se distingue una dorada.** Los brillos se ven solo de cerca. Hacer que se vean desde lejos es cosa de los efectos, que se están rehaciendo aparte.
