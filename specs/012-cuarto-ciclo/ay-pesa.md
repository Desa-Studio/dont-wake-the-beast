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
| AY-C05 | Las metas y las flechas mandan a por lo que llega con esas calmas, y dejan de mandar a por lo que las necesita cuando ya no quedan bastantes |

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
| La meta de la `Legendary` y la de cada etapa (`GoalControls`) | Que no sea `Too heavy` | Se proponen cuando ya se puede, con calmas |
| La flecha a la bestia más cercana (`BeastFinder`) y las de las metas (`TutorialView/Lead`) | Que no sea `Too heavy`; las de una especie o un encargo, `Easy`, menos la `Legendary` | Lo mismo. Los encargos siguen mandando solo a por `Easy` |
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
