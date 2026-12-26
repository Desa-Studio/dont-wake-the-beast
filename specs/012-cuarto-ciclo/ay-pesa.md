# AY · `Too heavy` es que no llega de ninguna manera

Línea de J2, rama `ay-pesa`. Sale del problema 5 de `an-segundo-dia.md`: el cartel decía `Too heavy` sobre una `Legendary` que llegó a casa con
cinco calmas y un 51 % de barra.

## Qué cambia

| Código | Criterio |
|---|---|
| AY-C01 | `Easy` es lo mismo que antes: llega por encima de 30 sin ninguna calma |
| AY-C02 | Una que sola no llega sin calmas dice `Risky` si llega con las que el jugador tiene ahora, o si despierta y la jaula del carro aguanta |
| AY-C03 | `Too heavy` queda para la que no llega de ninguna de esas maneras. Al gastar o llenar las calmas, el cartel se vuelve a mirar |
| AY-C04 | Con carga manda lo peor: cómo llega ella sola y cómo llegan todas |
| AY-C05 | Las metas de la `Legendary` y de cada etapa y las flechas a una bestia mandan solo a por lo que llega a casa quien hace lo que dice la pantalla y nada más (AY-D06) |
| AY-C06 | Una meta así no cambia al gastar calmas con una bestia encima. Quien va de vacío y ya no tiene bastantes pasa a la siguiente meta |

## Decisiones

- **AY-D01 · La cuenta con calmas es la que ya había para el carro cargado.** Precisa D124, que sin carga no contaba ninguna para no mover
  `Easy`, del que cuelgan el tutorial y el ritmo. `Easy` no se mueve.
- **AY-D03 · Una que ya decía `Risky` sin calmas lo sigue diciendo sin ellas.** Llega si se rodean los hoyos; andando en línea recta, a menudo no.
  Contarle los hoyos la pasaría a `Too heavy`, y el primer Snorehorn de quien empieza lo diría.
- **AY-D04 · Con cinco calmas, la `Legendary` del prado es `Risky` casi desde el principio** (unos 110 de `Speed`), y con dos, desde unos 2.100.
  Es verdad y se deja: el `Calm Kit` entero cuesta 3.150 monedas y sirve para eso.
- **AY-D02 · Quién usa la marca.**

| Quién | Qué mira | Qué le cambia |
|---|---|---|
| El cartel (`WeightIndicator`) | La marca | `Risky` donde decía `Too heavy` y se llega con calmas |
| La meta de la `Legendary` y la de cada etapa (`GoalControls/Homeward`) | `HaulRules.isWorthSending` (AY-D06) | Se proponen con calmas, algo después de que el cartel diga `Risky` |
| La flecha a la bestia más cercana (`BeastFinder`) y las de las metas (`TutorialView/Lead`) | `isWorthSending`; las de una especie, una rareza o una mutación, `Easy`, menos la `Legendary` | Lo mismo. Las que piden `Easy` no cambian |
| La meta de entrenar (`TrainRules`) | Solo `Easy` | Nada |
| La mamá (`GuardRules.hasRoom`) | Su propia cuenta, sin calmas | Nada: sigue saliendo solo tras quien va sobrado |
| Sam | No vende por peso | Nada |

## Medido (2026-12-25)

Viajes simulados con el simulador de `tests/balance`, a pie y con una sola bestia: ocho mapas, `Meadow`, `Swamp` y `Canyon`, nueve valores de
`Speed` de 0 a 20.000, con hoyos, barro y embestidas. Solo las que pasan de `Too heavy` a `Risky`:

| Calmas | Llegan | De ellas, `Legendary` |
|---|---|---|
| 5 | 570 de 615 (93 %) | 66 de 78 |
| 2 | 36 de 50 (72 %) | 8 de 12 |

La del caso (`Legendary` del prado, 2.227 de `Speed`, cinco calmas) llega en los ocho mapas. La marca cuenta los hoyos de media, y no el barro, las
embestidas ni lo que se tarda en reaccionar: por eso dice `Risky`.

Ese caminante calmaba al bajar de 30. La orden `Stop! Press Calm!` sale más abajo, y quien la espera pierde bastante más: ver AY-D06.

## Lo que el juego manda hacer

Jugado en un teléfono simulado, de día, con cinco calmas, rodeando los hoyos y obedeciendo la orden un segundo después de leerla: la `Legendary` del
prado se despierta a tres segundos de casa a 110 de `Speed`, y llega a 300 (con un 24 % de barra), a 500 (35 %) y a 999. `Risky` es verdad en todos;
mandar a por ella a 110, no.

- **AY-D06 · Se manda a por una bestia si llega contando los hoyos y un camino un 5 % más largo** (`SendWayFactor`, en `Config/Trip`), con las calmas
  que se tienen. El cartel no cambia. Quitar una calma, contando los hoyos, dejaría de mandar a 300, donde es un reto justo.
- **AY-D10 · La meta de la `Legendary` mide el sitio exacto donde duerme**, que el servidor manda con ella (`legendary.at`), y la flecha señala ese
  sitio aunque la bestia esté lejos y aún no haya llegado al cliente. Midiendo el centro de la franja, desde el corral 1 y a 300 de `Speed` la meta
  la pedía en 38 de cada 100 sitios donde la flecha no quería ir. Medir la esquina peor lo arreglaba retrasando la meta de 280 a 460 de `Speed`, y
  callaba en 61 de cada 100 sitios desde los que sí se llega.
- **AY-D11 · La flecha a una `Legendary` acaba cuando ya no duerme ahí,** aunque no haya llegado a verse: `Somebody else got it!` si alguien la
  cogió, `It's gone! Find another one!` si nació otra, se la pueda traer o no. A quien ya no puede traerla, por gastar calmas, se le va sin decir nada: la bestia sigue ahí.
- **AY-D09 · A por lo que dice `Easy` se manda siempre, también sin calmas.** Contando los hoyos, sin ninguna no pasaba nada de `Canyon`, `Frost` ni
  `Volcano`, y la flecha callaba delante de una `Easy`. Quien los rodea la trae entre el 98 y el 100 % de las veces en los cinco biomas; quien va en
  línea recta y sin calmas, en esos tres casi nunca.
- **AY-D07 · Con una bestia encima, la meta cuenta el viaje siguiente:** sin carga, con las calmas llenas y la jaula arreglada, que es como se sale de
  la zona de entrega. Por eso no parpadea.
- **AY-D08 · La meta de una `Epic` también:** lleva a la más cercana a la que se puede mandar. Sin ninguna, al sitio donde duermen.

La simulación sigue la orden de `Danger`, tarda un segundo en reaccionar, 0,4 en pararse y 0,5 en volver a andar, rodea los hoyos y anda un 10 % más;
el barro y las embestidas que le tocan se los come. Con entre un 8 y un 15 % de más repite los tres viajes. Seis viajes por caso (especie, 21 valores de
`Speed` hasta 150.000, 2, 3 o 5 calmas, `Soft Grip` a 0 o entero), a pie. De lo que se manda:

| | `Legendary` que llegan | Las demás que llegan | Casos que se pierden la mayoría de las veces |
|---|---|---|---|
| `Meadow` | 99,8 % | 100 % | 0 de 573 |
| `Swamp` | 100 % | 100 % | 0 de 373 |
| `Canyon` | 100 % | 100 % | 0 de 246 |
| `Frost` | 95 % | 99 % | 0 de 209 |
| `Volcano` | 93 % | 96 % | 0 de 140 |

Con un 15 % más de camino aparece uno: la `Legendary` del prado a 200 de `Speed`, sin `Soft Grip`. El carro no está en esta simulación.

Quien no rodea ningún hoyo lo pasa bastante peor: pierde la del prado también a 300, y a 500 una de cada tres. El juego se lo dice al perderla
(`5 holes on the way`).

## Lo que cuesta mirarlo

La cuenta con calmas recorre el camino entero, y el cartel y las flechas miran varias veces por segundo. `UI/OwnMarks` la hace una vez por bestia y la
guarda mientras no cambien el `Speed`, las calmas, el carro y su jaula, las mejoras, la parcela ni la bestia.

- **AY-D05 · Solo se guarda cómo llega ella sola.** Con carga se calcula siempre: las barras de lo que llevas bajan sin parar, y así nunca se lee una
  marca vieja. Con carga las flechas no miran, así que solo lo paga el cartel.

Milisegundos por mirar las 55 bestias de un mapa, con los módulos reales en el PC de desarrollo (Lune, no Roblox ni un teléfono):

| | Antes de la AY | Sin guardarlo | Guardándolo |
|---|---|---|---|
| Cartel, sin carga | 0,12 a 0,28 | 2,3 | 0,03 |
| Flecha, sin carga | 0,12 a 0,29 | 2,1 | 0,02 |
| Cartel, dos en el carro | 0,5 a 1,05 | 3,4 | 0,7 |

La columna del medio se midió con el PC más ocupado: con la misma carga, «antes» daba el valor alto de la suya. La primera mirada tras cada
cambio sigue costando: algo más de 1 ms el cartel y unos 2,4 la flecha, si mirasen las 55 a la vez.
