# Las bestias de las metas, cada vez más al fondo (R017-LE, J1, 2026-12-26)

Antes, las ocho últimas bestias de las metas dormían casi en la misma línea del prado, al 10 o 15 %, y las dos de las mamás al 30 %. Se volvía siempre igual.
La idea sale de jugar a «Steal a Dragon and Ride It!»: allí, llegar más lejos es el premio.

| Viaje | Meta | Antes | Ahora |
|---|---|---|---|
| 1 | `Get the BIG one!` | 15 % | 15 % |
| 2 | `Catch the Swamp beast!` | 15 % | 17 % |
| 3 | `Get the Crystal one!` | 15 % | 20 % |
| 4 | `Get one more Epic!`, con mamá | 30 % | 30 % |
| 5 | `Get the tiny one!`, el respiro | 10 % | 10 % |
| 6 | `One more from Swamp!` | 10 % | 15 % |
| 7 | `Get the BIG golden one!` | 15 % | 30 % |
| 8 | `Take it from its mom!` | 30 % | **45 %** |

- **LE-D01. Se llega al 45 % y no al 60.** Quien obedece las metas renacía a los 984 s de media y el tope son 1.000. Con el último al 50 % son 1.001.
- **LE-D02. La `Speed` del primer renacimiento sigue en 2.000.** Es la única cinta que se puede quitar de verdad: los tramos suman siempre 2.000. Con 1.800 se llega al 60 %, pero entonces a quien
  no sigue las metas le sale una de veinte partidas a los 682 s, por debajo de su ventana (720); con 1.900, a los 702.
- **LE-D03. Los tramos de cinta cambian de sitio:** 1.200, 1.375, 1.550, 1.700 y 2.000 (eran 1.200, 1.400, 1.600, 1.750 y 2.000). Cada viaje largo lleva delante un tramo más corto. Guardan sus
  nombres viejos (`stretch1400`, `stretch1600`, `stretch1800`) para que nadie cobre dos veces.
- **LE-D04. El último tramo puede durar 60 s.** Después no hay otra bestia, sino renacer: `GoalsOrder.spec` lo mira aparte.
- **LE-D05. Los siete viajes anteriores no se tocan.** Con 300 a 600 de `Speed` la bestia ya llega con un 4 a un 16 % de barra en la peor partida.

## Los números

48 partidas de cada uno con el simulador de fuera del repo (`specs/013-septima/primeros-minutos.md`), y diez de `Trips.spec`:

| | Límite | Antes | Ahora | Al 60 %, con 1.800 para renacer | Al 60 %, sin tocar la cinta |
|---|---|---|---|---|---|
| Mayor espera del normal, mediana / peor | 75 s | 64 / 71 | 69 / 69 | 63 / 68 | 78 / 84 |
| Mayor espera del lento, mediana / peor | — | 86 / 93 | 88 / 92 | 84 / 91 | 102 / 110 |
| Mayor espera en `Trips.spec` | 75 s | 68 | 66 | 68 | 79 |
| Primer renacimiento en `Trips.spec`, media | 1.000 s | 984 | 998 | 973 | 1.026 |
| Segundo, de la primera a la última partida | 2.100 a 2.700 s | 2.286 a 2.476 | 2.300 a 2.494 | 2.277 a 2.462 | 2.330 a 2.461 |
| Barra más baja al llegar, viajes 2 a 8, normal / lento | — | 37 / 32 % | 18 / 13 % | 9 / 10 % | 7 / 5 % |

- Ninguna de las partidas pierde una bestia.
- **La peor espera baja 2 s, y Q1 midió 81 con 71 aquí.** Su mayor espera era la del viaje 6 con el corral lleno. En ese hueco el simulador pasa de 71 a 68.
- **La mamá del final** corre ahora unos 5 s si se huye corriendo (eran 3,4) y no llega a morder. Quien solo anda se lleva ahora un mordisco; antes se
  escapaba por poco. La bestia llega dormida igual, con un 46 % de barra en la peor.
- **El primer renacimiento queda a 2 s de su tope.** Lo próximo que alargue un viaje de las metas tendrá que acortar otro.

## Sin comprobar

- No se ha jugado entero en Studio con estas distancias.
- Al 30 y al 45 % duermen cerca bestias salvajes: alguien puede coger otra por el camino. La flecha lleva a la suya.
