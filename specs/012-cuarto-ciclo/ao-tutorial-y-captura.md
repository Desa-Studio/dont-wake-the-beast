# 012 · AO El tutorial manda, y capturar corriendo

Rama `ao-detalles`, línea de J1. Sale de tres detalles que vio Q1 jugando la quinta subida.

## Qué se ve

| Momento | Antes | Ahora |
|---|---|---|
| Tutorial, se despierta un Gigante | `The Bull is stirring!`, `Too late for the Bull this time!` y su final tapaban la orden 4 s cada vez | La orden del tutorial sigue a la vista |
| Tutorial, y el jugador se pone a calmarlo | Su barra no salía | Ve la barra mientras lo calma y lo que cobra al final |
| Tutorial, cae la noche, llega Sam o aparece una rara | Su rótulo tapaba la orden desde el cuarto paso | La orden sigue a la vista los seis pasos |
| Con la bestia baja y a menos de 3,4 s de la entrega | `Stop! Press Calm!` | `Run home!`; en tu parcela, nada |
| `Capture` pulsado al llegar corriendo | A veces `Get closer to it!` | Empieza a capturar |

## Decisiones

- **AO-D01.** En el tutorial, del Gigante no se lee nada, en ninguno de los seis pasos. La excepción es quien lo calma, que ha ido por su cuenta: ve cómo va y su premio.
- **AO-D02.** No se pide parar si se llega a la zona de entrega antes de que una calma empezara (`AnswerSeconds`, 3,4 s) y la bestia aguanta dormida hasta allí. En la cuenta entran los hoyos que quedan y los 0,75 s que puede tardar el servidor en ver al jugador llegar.
- **AO-D03.** Cuenta lo que el jugador se acerca de verdad en cada mirada, no lo que podría correr. Quien se para o da un rodeo vuelve a leer `Stop! Press Calm!`, que aún lo salva.
- **AO-D04.** Una vez dicho que siga, solo se cambia si deja de llegar a tiempo: así la orden no va y viene. Se olvida al quedarse sin carga y con cada bestia que duerme bien: no pasa de un viaje al siguiente.
- **AO-D08.** `Stop!` dura al menos un segundo (`OrderSeconds`). Salió al jugarlo: rozando una pared, la orden iba y venía cada cuarto de segundo.
- **AO-D09.** En el tutorial la orden manda sobre todo lo que se lee arriba al centro. Una sola regla en `Hud/Speech`: solo hablan la orden, el peligro (`Danger`), lo que le pasa al viaje del jugador (`Trip`) y lo que una voz diga que es suyo (`want(true, true)`), como el Gigante a quien lo calma. Callan la noche, Sam, las mutadas y estrellas, el Gigante, el nombre de la zona, la invitación y las metas, y también lo que se añada después. Sustituye a T6-D01, a D-D03 y a la excepción propia que tenía `GiantBar`.
- **AO-D10.** Lo callado no sale tarde: envejece mientras calla, como ya hacía tapado por otra voz.
- **AO-D11.** `Watch the holes!` sigue saliendo en el tutorial: es de `Trip`, sale una vez en la vida y dice qué despierta a la bestia.
- **AO-D12.** El peligro manda también sobre los avisos cortos (`Toast`), que antes lo callaban 2,6 s. Mientras hay orden, o alguien calma tu bestia y te pide quedarte quieto, ningún aviso sale. El que estaba se corta. Rama `ao-peligro`.
- **AO-D13.** Al acabar el peligro sale lo que esperaba. Se pierden dos cosas: el aviso cortado que ya llevaba 1,2 s a la vista, y por qué falló un botón hace más de 1,2 s, porque ya no responde a nada. `Your cart broke!` no se pierde nunca. Con una ventana abierta los avisos salen como siempre.
- **AO-D14.** A quien no le quedan calmas la orden le dice las dos cosas: `Out of Calm! Run home!`. Con una bestia en peligro es el único rechazo de `Calm` que se explica, así que no hace falta un segundo rótulo. Con la jaula rompiéndose sigue `Cage breaking! Run home!`.
- **AO-D15.** Sobra el arreglo de Sam (`Danger.isNear`) y se quita: su aviso se aparta como los demás. Cambia una cosa: si te paras junto a él mientras calmas tú mismo, sí te habla; ahí no tapa ninguna orden.
- **AO-D05.** `LagSeconds` (0,75 s) pasa de `Config/Help` a `Config/Trip`: es el mismo retraso para `Help` y para `Capture`. El de `Config/Danger` (0,2 s) es otra cosa, lo que tarda una orden en ir y volver, y se queda.
- **AO-D06.** El servidor acepta `Capture` desde los 8 studs de siempre más lo que ese jugador corre en 0,75 s. Tiene ese tiempo para llegar; al llegar vuelven a mandar los 8, y salir un momento corta la captura como antes. Terminarla exige estar a 8. El margen se mide también en altura: bajo el mapa no vale (lo cazó `security/Nowhere`).
- **AO-D07.** Quien va de camino todavía no «sujeta» a la bestia: una estrella puede caerle, como antes.

## Jugado en Studio (2026-12-25, 15:08 a 15:35)

Pantalla de iPhone 7 simulada. Caminé con la acción del juego, no con un dedo; `Capture` a 17 y 44 studs por segundo, con la red «4G» del simulador (120 ms de ping).

| Qué | Resultado |
|---|---|
| Gigante en el tutorial | Se agita y la orden no se mueve. Al calmarlo sale su barra, luego `+150 coins`, y a los 4 s vuelve la orden. En la versión anterior, `The Turtle is stirring!` la tapaba |
| `Capture` al llegar, a 44 | Versión anterior: 8 de 8 con `Get closer to it!`. Ahora, 0 de 9; la novena, mantenida, se lleva la bestia |
| `Capture` al llegar, a paso de nuevo | 0 de 8. La versión anterior no la medí a este paso |
| A casa con la barra al 11 %, paso de nuevo | `Run home!`, silencio en la parcela y entregada con un 7 % |
| Lo mismo contra la pared de la parcela | `Run home!` y, al dejar de avanzar, `Stop! Press Calm!` fijo |

Lámina: `D:\desa-studio-trabajo\autonomo\galeria\ao-detalles.jpg`.

Sin mirar: un teléfono de verdad, un dedo de verdad, la carreta y una red peor que 4G.

## Lo que queda abierto

- Un tramposo puede empezar los 2 s hasta 0,75 s antes de estar al lado. No gana la bestia desde lejos. Contar desde que llega haría fallar a quien juega con retraso, así que se queda.
- El premio por venir invitado (`Toast`) tapa la orden mientras dura. Es del propio jugador y sale una vez.
