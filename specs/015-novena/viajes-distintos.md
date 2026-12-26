# Viajes distintos antes del primer renacimiento (estudio, J1, 2026-12-26)

Q1, en la punta `29d9055d`: desde la quinta `Epic` hasta renacer hay ocho viajes iguales: cinta, Thundernap cerca, a casa. Esto es una propuesta. No hay código ni se ha abierto
Studio: los números salen del simulador de fuera del repo (`primeros-minutos.md` explica cómo) y de leer el juego en `29d9055d`.

## Lo que se hizo (2026-12-26, rama `viajes-novena`)

El orquestador eligió las bestias distintas y la mamá, sin `Shadow`, sin `Legendary` y sin bebida. Siguen siendo ocho viajes:

| # | Meta | Bestia | Qué tiene de distinto |
|---|---|---|---|
| 1 | `Get the BIG one!` | Thundernap grande | La más grande hasta ahora |
| 2 | `Catch the Swamp beast!` | Mudnapper | De otro bioma |
| 3 | `Get the Crystal one!` | Snorehorn `Crystal` | Su primera `Crystal` |
| 4 | `Get one more Epic!` | Thundernap con mamá | El primer susto. No se avisa: es la sorpresa |
| 5 | `Get the tiny one!` | Thundernap pequeña | Un respiro tras el susto, y se lleva deprisa |
| 6 | `One more from Swamp!` | Bogsnore | Pesa más, y ahora puede con ella |
| 7 | `Get the BIG golden one!` | Snorehorn grande y dorada | Grande y dorada a la vez |
| 8 | `Take it from its mom!` | Thundernap con mamá | El final: se sabe que viene, llega más cerca y muerde |

- **R015-D01.** El 5, el 6 y el 7 son esos porque, al quitar la `Shadow`, quedaban Thundernap normales repetidas. Pequeña y grande y dorada dan 16 y 24 monedas por segundo, como una normal: no
  adelantan nada.
- **R015-D02.** Una meta que pide una bestia concreta solo cuenta una igual. Otra se queda en el corral, y la suya sigue dormida.
- **R015-D03.** Nadie más oye hablar de una bestia puesta.
- **R015-D04.** Una de `Swamp` que llega antes de abrirlo deja una marca, y `Haul a Swamp beast home` espera a otra. Quien ya tenía una de antes de este cambio la conserva hecha.
- **R015-D05.** La mamá del viaje 4 no quita nada aunque muerda, haya conocido a otra o no. La del 8 muerde como cualquiera: nunca despierta a la bestia. Si la bestia se pierde, vuelve, y su mamá también.
- **R015-D06.** Las dos esperan de pie hasta 3 s a quien no ha dado un paso. Al jugarlo, la del final mordía a quien tardaba 2 s en leer. También espera la primera mamá salvaje de cada jugador.
- **R015-D07.** *(Distancias y tramos, cambiados en `specs/017-undecima/metas-lejos.md`.)* Las dos duermen al 30 % del prado: más cerca no les da tiempo a correr. Tramos de cinta: 1.200, 1.400, 1.600, 1.750 y 2.000. El de 1.750 guarda su nombre viejo, `stretch1800`,
  para no pagarlo dos veces.
- **R015-D08.** `ProgressSim` trae ahora la bestia de cada meta, y no la que iba a cazar: por eso cambian un poco sus cifras.
- **R015-D09.** La noche no calla a la mamá del viaje 8, porque la meta la promete. La del 4 sí duerme de noche: nadie la espera, y quien no la vio la conoce en el 8, donde entonces es la suave. De
  noche la bestia no se despierta, muerda o no.
- **R015-D10.** De las dos mamás se escapa limpio quien llega a la puerta sin mordisco, por poco que ella haya corrido. Con 1.750 de `Speed` se tarda menos de los 3 s que se piden con las demás, y
  quien mejor huía no cobraba.
- **R015-D11.** `tests/balance/Trips.spec.luau` juega los ocho viajes con quien hace justo lo que dice la línea: primer renacimiento 984 s, segundo 2.323, mayor espera 68. Lo que avisa de una bestia
  demasiado generosa es el corral con el que renace (557 a 584 por segundo; el tope es 600), no los tiempos: llega con monedas de sobra y le frena la `Speed`.
- **R015-D12.** Lo que avisa de unas metas que pagan de más son las monedas con las que renace: 309.720 a 333.069 hoy, con tope de 400.000. Con el doble de premio pasa de 411.000 y con el triple, de
  512.000, y ni los tiempos ni el corral cambian.

| | Límite | Normal | Lento |
|---|---|---|---|
| Mayor espera sin traer una (mediana / peor de 48) | 75 s el normal | 64 / 70 s | 85 / 93 s |
| Partidas del lento por encima de 90 s | 12 | — | 12 |
| Primer renacimiento, media | 1.000 s | 966 s | 1.287 s |

Segundo renacimiento con `ProgressSim`, 20 partidas: 2.356 s de media, ninguna fuera de 2.100 a 2.700.

**Jugado** en teléfono simulado (666 × 374), del viaje 1 al 8, con un guion que tarda 2,5 s en cada orden y 2 en echar a correr. En el 4 la mamá llegó a 12 studs; en el 8, con la espera, a 14.
Ese guion no amplía el corral: con la ventana de vender en cada viaje, las esperas pasaron de 80 s (84 la mayor).

## Lo que propuse

Lo que sigue es el estudio, tal como se decidió sobre él.

**Siete viajes, los siete distintos, y una bebida para la cinta.** El octavo sobra.

Cinco viajes solos no caben: la cinta es la que manda, y con menos viajes hay más cinta seguida (tabla de abajo). La Energy Drink dobla la cinta durante cinco minutos, cuesta 2.000 monedas y
hoy nadie la pide antes de renacer, aunque el niño lleva miles sin usar.

El minuto es el de una partida del jugador normal; el lento va entre 2 y 5 minutos por detrás.

| # | Minuto | Bestia y texto | Qué la hace distinta | Qué aprende o siente | Da por segundo | Paga la meta | Paga el `Index` |
|---|---|---|---|---|---|---|---|
| 1 | 7:20 | Thundernap `Large`. `Get the BIG one!` | Se ve un 25 % más grande y pesa más | «¡Es enorme!» Las grandes dan más | 30 | 2.283 | — |
| 2 | 8:11 | Mudnapper perdido en `Meadow`. `Catch the Swamp beast!` | Es de otro bioma | Curiosidad: detrás de esa puerta hay más | 35 | 2.706 | 2.100 |
| 3 | 9:08 | Snorehorn `Crystal`. `Get the Crystal one!` | Brilla, y es su primera `Crystal` | «Esto es raro y es mío» | 32 | 3.022 | 1.920 |
| 4 | 10:11 | Thundernap **con mamá**, al 30 % del prado. `Get one more Epic!` | `Mom woke up!`: corre detrás unos 7 s | Primer susto, sin castigo: el primer mordisco no quita nada | 20 | 3.181 | — |
| — | 10:23 | `Try an Energy Drink` | La cinta va al doble | Las monedas sirven para algo ya | — | la mitad de lo que cuesta | — |
| 5 | 11:03 | Bogsnore perdido. `Catch a bigger Swamp one!` | La segunda de `Swamp`, y pesa el triple que la Snorehorn | «Ahora puedo con esto» | 60 | 3.867 | 3.600 |
| 6 | 11:56 | Dandy Dozer `Shadow`. `Get the Shadow one!` | Oscura; da ocho veces lo de una normal | Un poco de misterio antes del final | 24 | 3.973 | 1.440 |
| 7 | 12:59 | **Slumberstag, con mamá**, al 20 %. `Take the Slumberstag!` | La `Legendary` dormida mide el doble; pesa 400 y se anda despacio con ella | Miedo de verdad: si anda, la mamá puede morder | 250 | 7.009 | 15.000 |

Tramos de cinta: 700, 850, 1.000, (bebida) 1.200, 1.500, 1.800 y 2.000 de `Speed`. Los textos en inglés son un borrador. El 4 no avisa a propósito: la sorpresa es la mamá.

**Por qué la mamá solo ahora.** Hoy `Guards.luau` no despierta a la de una bestia puesta. Quien obedece las metas no la ha visto nunca antes de renacer: es la pieza con más miedo que tiene el
juego, y está sin usar.

## Lo que ya no sorprende y sobra

- Las `Epic` 6.ª a 12.ª de hoy: misma bestia, mismo sitio, mismo premio. Solo queda una Thundernap normal, la de la mamá.
- El octavo viaje. Con la bebida, siete bastan.
- La primera sorpresa, la `Epic` dorada (minuto 6), se queda donde está.

## Los números

48 partidas de cada uno. «Espera» es la mayor sin traer una bestia, tras la dorada y hasta renacer (mediana / peor).

| | Espera, normal | Renace, normal | Espera, lento | Renace, lento | Lento: partidas de más de 90 s |
|---|---|---|---|---|---|
| Hoy, ocho iguales | 63 / 69 s | 940 s | 84 / 90 s | 1.256 s | 6 |
| **Propuesta: siete y bebida** | **63 / 71** | **857** | **85 / 96** | **1.162** | **12** |
| La propuesta con otro final: Snorehorn `Shadow` y su mamá | 63 / 69 | 849 | 84 / 91 | 1.153 | 12 |
| **Pasos 1 y 2 solos**: los ocho tramos de hoy, cinco bestias distintas y la mamá | 65 / 72 | 960 | 86 / 95 | 1.280 | 12 |
| Ocho distintos, sin mamás ni bebida, con Slumberstag | 67 / 76 | 964 | 89 / 99 | 1.285 | 24 |
| Siete, sin bebida (o quien la ignora) | 85 / 91 | 946 | 108 / 116 | 1.251 | 48 |
| Seis y bebida | 68 / 77 | **827** | 91 / 102 | 1.114 | 48 |
| Cinco y bebida | 70 / 79 | **787** | 98 / 105 | 1.054 | 48 |
| Cinco, sin bebida | 107 / 117 | 875 | 133 / 145 | 1.142 | 48 |

- La propuesta entra en 840 a 1.000 s, pero por abajo: 857. El lento renace minuto y medio antes que hoy.
- Las filas de siete sin bebida y de cinco y seis tienen tramos algo distintos entre sí; sirven para comparar tamaños, no décimas.
- Ninguna de las 48 partidas pierde una bestia. La barra más baja al llegar, con baches: Slumberstag 15 % el normal y 4 % el lento. **Es muy justo para el lento**, y en el simulador nadie se
  distrae: con niños de verdad se perderá alguna.

### El segundo renacimiento

El corral no se pierde al renacer, así que lo que se regala aquí adelanta el segundo. La ventana de `docs/balance.md` es de 2.100 a 2.700 s. Veinte partidas de `ProgressSim`, con las bestias dadas
por arriba (gratis y además de las que caza él solo):

| Lo que se regala | Segundo, media | Fuera de ventana |
|---|---|---|
| Nada (como mide hoy el repo) | 2.410 s | 0 de 20 |
| Los ocho Thundernap de hoy | 2.233 | 0 |
| Los seis primeros de la propuesta, sin final | 2.181 | 2 |
| Los siete, con Slumberstag | 2.099 | **11**, por 62 s como mucho |
| **Pasos 1 y 2 solos** | 2.187 | 2 |
| Los siete, con Snorehorn `Shadow` de final (64/s) | 2.167 | 2 |
| Los siete, con Gloomgator de final (170/s) | 2.119 | 6 |
| Los siete, con Thundernap `Shadow` de final (160/s) | 2.125 | 4 |
| Los siete, con Slumberstag y el segundo renacimiento a 250.000 monedas (hoy 150.000) | 2.154 | 2 |
| Los siete, con Slumberstag y a 300.000 | 2.184 | 0 |

Con la Slumberstag, el precio del segundo renacimiento tiene que subir. Es una decisión, no un detalle: afecta a quien ya está entre los dos. Con la Snorehorn `Shadow` se queda como los pasos 1
y 2: dos partidas de veinte fuera, por 26 s. Esas dos salen ya de los seis primeros viajes, y habría que mirarlas con la prueba del repo.

`Crystal` y `Shadow` van en bestias pequeñas a propósito: una Thundernap `Shadow` daría 160 por segundo; una Dandy Dozer `Shadow`, 24. Se ve igual de rara y no rompe nada.

## Riesgo de cada pieza

| Pieza | Que la pierda | Que no se entienda | Speed | Qué hay que tocar |
|---|---|---|---|---|
| `Large` | Medio: en el peor caso llega con un 7 % y un `Calm` gastado | «Grande» puede no notarse: es un 25 %. Lo tiene que decir el texto | Con 600 basta | `Lay` y `layFor` no saben de tamaños |
| Bestia de `Swamp` | Bajo (32 % en el peor) | Puede creer que ya abrió `Swamp` | Con 700 y 1.000 basta | Sin la marca de perdida, el bioma cerrado no deja cogerla. Y con una en el `Index`, la meta `Haul a Swamp beast home` de después **sale ya cumplida**: hay que cambiar cómo cuenta |
| `Crystal`, `Shadow` | Muy bajo | Bajo: ya hay textos y colores | Ninguna | `Wonders` anunciaría a todo el servidor una bestia que los demás no ven. Hay que callarlo |
| Mamá | Medio | Bajo: el primer aviso dice `Sprint to get away!` | Con 1.000 sale siempre; de noche no sale | Permitirla en dos metas concretas. Al 10 o 20 % del prado casi no corre: la primera necesita el 30 % |
| Bebida | — | Medio: es una compra, y quien la ignora vuelve a esperas de 108 s | Ninguna | Una meta entre dos viajes, que ceda si no la hace, como la siesta. Que no parezca que pide Robux |
| Slumberstag | **Alto** para el lento | Bajo | Pesa 400: con menos de 1.800, muy lenta | Mismo silencio que arriba al nacer. Al cogerla, el juego sí se lo cuenta a todos: me gusta, pero será una cada pocos minutos por servidor |

Más cosas que cambian:

- **`Crystal`, `Shadow` y `Legendary` dejan de ser suerte la primera vez.** El vendedor no las trae por eso mismo (K-D10). A favor: una sola vez en la vida, y enseña qué buscar. En contra: la
  siguiente salvaje sorprende menos. Las insignias `FirstCrystal`, `FirstShadow` y `FirstLegendary` las tendría todo el mundo.
- **El corral.** Con 17 bestias ya no caben en 15. La ventana de corral lleno saldría justo con la Slumberstag en brazos, el peor momento. Hay que pedir sitio antes (1.200 monedas, que las tiene).

## Fuera, y por qué

| Pieza | Por qué no |
|---|---|
| Carreta | La primera llega con el segundo renacimiento |
| Noche | Cae cada cinco minutos por el reloj de todos: no se puede poner en un viaje. Ya saldrá una o dos veces sola |
| Gigante | Cada seis noches, media hora |
| Vendedor | Una de cada tres noches |
| Ayudar a otro | Depende de que haya otro y de que lo necesite. Como regalo, sí; como paso obligado, deja a alguien atascado |
| Ir lejos por una salvaje | Al 35 % del prado, el lento ya pasa de 100 s sin entregar |

## Mi orden

1. **Las bestias distintas (viajes 1, 2, 3, 5 y 6), con los ocho tramos de hoy.** Es lo que más quita la repetición y lo que menos riesgo tiene. Lleva dentro los tamaños, la marca de perdida, el
   silencio de `Wonders` y la meta de `Swamp`. Quedan tres Thundernap normales, repartidas.
2. **La mamá del viaje 4.** Poco trabajo para el primer susto de la partida. Con 1 y 2 el normal renace a los 960 s y las esperas quedan casi como hoy.
3. **La bebida**, y con ella siete viajes en vez de ocho. No antes de ver a un niño entenderla: si la ignora, siete viajes son peores que ocho.
4. **El final.** Primero la Snorehorn `Shadow` con su mamá al 30 % del prado: da miedo por la persecución, llega con más de media barra y no toca precios. El viaje 6 tendría que cambiar, para no
   repetir `Shadow`. La Slumberstag es más espectacular, pero es la pieza más cara: la dejaría para cuando se decida el precio del segundo renacimiento.

**Para la novena haría la 1 y la 2.** La 3 y la 4, después de ver jugar a alguien.

## Sin comprobar

- Cómo se ven en el juego la `Large`, la `Shadow` y la Slumberstag puestas, y si dan miedo o risa.
- La persecución está medida en línea recta, sin rocas y con quien la lleva andando o corriendo sin parar.
- Los textos: ni probados en pantalla ni traducidos.
- La meta grande `Bring home a Legendary` saldría cumplida con la Slumberstag. No he seguido cómo se enseña ese premio.
