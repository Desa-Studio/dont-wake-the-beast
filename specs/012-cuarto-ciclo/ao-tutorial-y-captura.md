# 012 · AO El tutorial manda, y capturar corriendo

Rama `ao-detalles`, línea de J1. Sale de tres detalles que vio Q1 jugando la quinta subida.

## Qué se ve

| Momento | Antes | Ahora |
|---|---|---|
| Tutorial, se despierta un Gigante | `The Bull is stirring!`, `Too late for the Bull this time!` y su final tapaban la orden 4 s cada vez | La orden del tutorial sigue a la vista |
| Tutorial, y el jugador se pone a calmarlo | Su barra no salía | Ve la barra mientras lo calma y lo que cobra al final |
| Con la bestia baja y a menos de 3,4 s de la entrega | `Stop! Press Calm!` | `Run home!`; en tu parcela, nada |
| `Capture` pulsado al llegar corriendo | A veces `Get closer to it!` | Empieza a capturar |

## Decisiones

- **AO-D01.** En el tutorial, del Gigante no se lee nada, en ninguno de los seis pasos. La excepción es quien lo calma, que ha ido por su cuenta: ve cómo va y su premio.
- **AO-D02.** No se pide parar si se llega a la zona de entrega antes de que una calma empezara (`AnswerSeconds`, 3,4 s) y la bestia aguanta dormida hasta allí. En la cuenta entran los hoyos que quedan y los 0,75 s que puede tardar el servidor en ver al jugador llegar.
- **AO-D03.** Cuenta lo que el jugador se acerca de verdad en cada mirada, no lo que podría correr. Quien se para o da un rodeo vuelve a leer `Stop! Press Calm!`, que aún lo salva.
- **AO-D04.** Una vez dicho que siga, solo se cambia si deja de llegar a tiempo: así la orden no va y viene.
- **AO-D05.** `LagSeconds` (0,75 s) pasa de `Config/Help` a `Config/Trip`: es el mismo retraso para `Help` y para `Capture`. El de `Config/Danger` (0,2 s) es otra cosa, lo que tarda una orden en ir y volver, y se queda.
- **AO-D06.** El servidor acepta `Capture` desde los 8 studs de siempre más lo que ese jugador corre en 0,75 s. Tiene ese tiempo para llegar; al llegar vuelven a mandar los 8, y salir un momento corta la captura como antes. Terminarla exige estar a 8. El margen se mide también en altura: bajo el mapa no vale (lo cazó `security/Nowhere`).
- **AO-D07.** Quien va de camino todavía no «sujeta» a la bestia: una estrella puede caerle, como antes.

## Lo que queda abierto

- Un tramposo puede empezar los 2 s hasta 0,75 s antes de estar al lado. No gana la bestia desde lejos. Contar desde que llega haría fallar a quien juega con retraso, así que se queda.
- Q1 vio también que Sam y las noticias de la noche tapan la orden del tutorial. No es de esta línea.
