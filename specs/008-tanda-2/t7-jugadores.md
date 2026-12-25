# 008 · T7 Cinco jugadores falsos

Cinco personajes que juegan solos contra el servidor entero de las pruebas, con semilla fija, para encontrar lo que una prueba escrita a mano no
imagina.

## Qué se quería

1. De cada uno: fallos del servidor, estados de los que no se sale, lo que sobra al irse y si llega a cada cosa cuando dice la spec 001.
2. Los cinco a la vez, en un servidor.
3. Que se queden en `tests/`, baratos de correr.

## Qué se hizo

Viven en `tests/playtest/`. Andan a la velocidad que les pone el servidor, rodean lo sólido con las reglas de camino del juego y piden por la red
como un cliente.

| Personaje | Cómo juega |
|---|---|
| `runner` | Un jugador activo: cambia de bestia y de bioma, mejora, entrena y renace |
| `shopper` | Compra, equipa, vende y cancela; paga, cierra el aviso o no contesta |
| `masher` | Hasta cuatro acciones cualesquiera por paso, mientras corre y salta |
| `idler` | Se va, muere o se para a mitad de una captura, de la vuelta, de un `Calm`, de la ventana de escape o de entrenar |
| `waker` | Coge las mejores y las despierta a saltos; con carro, todas a la vez |

Cada dos segundos de juego se mira el servidor entero (`WholeServer`, sacado de `Mayhem`), lo que los servicios cuentan como fallo, cualquier error de la
consola y si el servidor devuelve a su sitio a quien anda bien. Al pararlos a mitad de lo que hagan, cada uno tiene que poder soltarlo todo, traer una
bestia, cobrar, entrenar, abrir un aviso de compra, tener lo que pagó, morir y traer otra (`Proof`). Cuando se van todos no queda una sesión, una carreta ni una bestia suelta, y ningún servicio guarda a quien ya no está (`Leftovers`).

## Decisiones

- **T7-D01 · Los plazos de la spec se piden solo al `runner`,** solo y con una semilla. Los demás juegan mal aposta. Deshacerla: quitar esa prueba.
- **T7-D02 · No hay motor:** ni choques ni física, así que rodean lo sólido pero nadie los empuja, y no esquivan a las bestias salvajes. Lo que dicen de
  perder una bestia lejos es pesimista.

## Qué se encontró

- **Ningún fallo del servidor y nadie atascado** en 56 partidas de otras ocho semillas: cada uno solo (45 min), los cinco nuevos juntos y los cinco veteranos juntos, con
  los cinco biomas y carro.
- **Un arreglo, en un doble de pruebas:** el del guardado se quedaba con los perfiles cerrados. El de verdad no.
- **Con el servidor lleno, el primer renacimiento llegaba tarde.** Arreglado con T7-D03, abajo.
- **Corrección:** la primera medida decía que con ocho también tardaba la primera bestia (hasta 244 s). Era culpa del `runner`: si otro se le adelantaba, volvía a
  entrenar en vez de ir a por la siguiente. Corregido, los 64 la entregan antes de 70 s, con el cambio y sin él.

## Ocho nuevos a la vez en `Meadow`

- **T7-D03 (sustituida por N-D01 de la spec 009: solo cuentan quienes cazan ahí) · En el primer bioma, los 45 s que tarda en volver una bestia se reparten entre los jugadores del servidor** (precisa D56). Con uno son 45; con ocho, 5,6.
  Cada jugador tiene las mismas bestias nuevas que si jugara solo. Se cuenta a quien está cuando la bestia se captura. De noche siguen sin volver. Los demás biomas
  no cambian. También cuenta quien está quieto o en otro bioma: con siete parados, uno solo tiene en `Meadow` hasta ocho veces más bestias nuevas, y con ellas más tiradas de
  mutación y más avisos. Se acepta porque es el primer bioma. Deshacerla: `waitOf` en `Beasts/Population`.
- **Coste:** no duermen más bestias que antes. En `Meadow`, 12 como mucho a la vez, con el cambio y sin él.

Jugadores activos, 45 minutos, en segundos. Ocho semillas con ocho jugadores (64) y cinco semillas solo:

| | Plazo | Solo, antes y después | Ocho, antes | Ocho, después |
|---|---|---|---|---|
| Primera bestia, la más tardía | 120 | 54 | 68 | 68 |
| Primera mejora, mediana (fuera de plazo) | 180 | 170 (2 de 5) | 132 (20 de 64) | 131 (16 de 64) |
| Primer renacimiento, mediana | 720–1.080 | 958 | **1.109** | **1.025** |
| Primer renacimiento, en plazo | | 5 de 5 | 27 de 64 | 46 de 64 |
| Segundo renacimiento, mediana | 2.100–2.700 | 2.582 | más de 2.700 | 2.657 |
| Segundo renacimiento, en plazo | | 5 de 5 | 25 de 64 | 46 de 64 |

Nadie se adelanta: el más rápido de los ocho renace a los 832 s. Lo que se probó y no se eligió:

| Variante | Primer renacimiento con ocho | En plazo | Dormidas en `Meadow`, como mucho |
|---|---|---|---|
| La mitad de reparto (10 s con ocho) | 1.050 | 36 de 64 | 12 |
| Hasta 11 bestias más, según los jugadores | 1.070 | 23 de 40 | 23 |
| Vuelven al instante | 1.008 | 31 de 40 | 12 |

Ni volviendo al instante entran todos: el resto es lo que cada uno tarda en elegir y entrenar. Con ocho veteranos, la `Speed` a los 45 minutos es la misma (551.512), pero
entrenaron casi todo el rato, así que dice poco. Lo que los protege es que sus biomas no cambian.

## Evidencia

- **Nube (2026-12-25):** `playtest`, `security`, guardado, viaje, tienda, códigos e invitaciones, 719 pruebas en verde.
- **T7-D03 (2026-12-25):** `PopulationCrowd`, dos pruebas en rojo antes y las cuatro en verde después. `Trip`, `security`, noche, `Legendary` y estrella, en verde con el cambio.
- **Cazan fallos puestos a propósito,** uno cada vez: la tienda ocupada para siempre, seguir muerto con el personaje nuevo, un servicio que guarda a quien se fue,
  una carreta que se queda, un error en un bucle, otro al irse un jugador y un retroceso sin motivo.
- **Lo que cuestan:** un día de cinco jugadores, unos dos segundos.

## Qué falta

- Ver en Studio cómo queda `Meadow` con las bestias volviendo cada pocos segundos.
- Lo mismo con el motor de verdad: en Studio, con varios clientes.
