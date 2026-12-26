# La luna dorada vuelve doradas a las que ya duermen (R017-LU, J1, 2026-12-26)

Antes, una `Golden Moon` solo daba más suerte a las bestias que nacían después: las que se veían dormidas seguían igual, y salía una de cada cuatro noches. La idea sale de jugar a «Steal a
Dragon and Ride It!»: la tormenta que dora los nidos, con su reloj, fue lo que más hizo salir otra vez.

## Qué ve el jugador

| Cuándo | Qué pasa |
|---|---|
| Cae la noche, una de cada dos | `GOLDEN MOON! Beasts turn golden!` |
| De los 4 a los 32 s | Cada 2 s se vuelve dorada una bestia dormida, cada vez en otro bioma, con el destello que ya existía. Tres de las once de cada bioma |
| Mientras es de noche | El reloj dice lo de siempre, `Safe to carry!`, con la luna dorada |
| Desde el amanecer | El reloj dice `Golden Moon` y cuenta lo que queda para la noche siguiente. En el teléfono se ve todo ese rato |
| Último minuto | Lo de siempre: `Night` y, si toca, la medalla de la `Legendary`. Sigue la misma cuenta y la luna dorada |
| Cae la noche siguiente | Las que dejó doradas vuelven a ser normales. Si también es `Golden Moon`, siguen, y se completan las que falten |

## Decisiones

- **LU-D01. Son tres de once, y siempre `Golden`.** Es la parte que ya nacía mutada en una de estas noches (`GoldenFactor`). Una `Crystal` y una `Shadow` siguen siendo cosa de suerte y de estrella.
- **LU-D02. Al acabar vuelven a ser normales.** Así el reloj dice la verdad y no se acumulan: si se quedaran, quien siempre coge la mejor llevaría a casa un 29,6 % de doradas en vez de un 23,5.
- **LU-D03. La que alguien tiene cerca (50 studs) o está cogiendo no se apaga,** y no vuelve a apagarse. Tampoco cambia ninguna a esa distancia al empezar: es la regla de la `Golden Hour`.
- **LU-D04. Reutiliza `HourTurns`,** en el servidor y en el cliente. La `Golden Hour` sigue apagada y, cuando está, manda ella: no se suman.
- **LU-D05. El reloj es el de la noche.** Ya contaba lo que falta para la siguiente, que es cuando se apagan; solo faltaba decirlo. A quien está en el tutorial no se le dice.
- **LU-D06. Salen a una de cada dos al azar,** como antes a una de cada cuatro: puede haber dos seguidas, o dos sin ninguna. Las `LONG NAP!` siguen siendo una de cada cinco, pero no caen en las
  mismas noches que antes.

## Los números

Veinte partidas de `ProgressSim`, con quien coge siempre la mejor a la vista (lo máximo que puede dar):

| | Ventana | Antes | Ahora |
|---|---|---|---|
| Primer renacimiento, media | — | 841 s | 823 s |
| Primer renacimiento, de la primera a la última | 720 a 1.080 s | 790 a 904 | 783 a 904 |
| Segundo renacimiento, media | — | 2.362 s | 2.352 s |
| Segundo renacimiento, de la primera a la última | 2.100 a 2.700 s | 2.290 a 2.583 | 2.267 a 2.551 |
| Doradas entre las que lleva a casa | 25 % como mucho | 13 % | 23,5 % |

- Quien coge cualquiera, sin buscar la dorada: 14 % de doradas (era el 10), y renace a los 828 y 2.344 s de media (827 y 2.356).
- `tests/balance/GoldenMoon.spec.luau` vigila las ventanas y ese 25 %.

## Visto en Studio

En un iPhone 11 simulado, adelantando el reloj a una `Golden Moon` y luego a una noche normal:

- Quedan quince doradas, contando una que ya lo era. Al caer la noche normal, las otras catorce vuelven a ser como eran.
- El reloj dice `4:34 · Golden Moon` y cabe en su esquina. De noche, la dorada brilla y se distingue a unos 50 studs.
- **De día y a 90 studs casi no se distingue una dorada.** Los brillos se ven solo de cerca. Hacer que se vean desde lejos es cosa de los efectos, que se están rehaciendo aparte.
