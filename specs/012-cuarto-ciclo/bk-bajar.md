# BK · Bajar de la cinta, ampliar el corral y una sola flecha (2026-12-26, rama `bk-bajar`)

Un revisor encontró dos sitios donde quien obedece a la pantalla se queda parado. Los dos se confirmaron en el código y en Studio. Después, Q1 midió 103 s de espera porque la única flecha llevaba a Sam con `Reach 300 Speed` en la línea.

## Decisiones

### En la cinta

- **BK-D01.** Con algo que hacer fuera de la cinta, se lee esa meta, `Stop` late y callan la tarjeta de `TrainingGoal` y las burbujas `Tap!`. Lo decide un solo sitio, `UI/Hud/OffTreadmill.luau`.
- **BK-D02.** Tocar la línea baja de la cinta y, ya abajo, guía. Si la cinta tarda más de 3 s en soltar, no guía: el jugador ya está en otra cosa. El aviso rojo «Step off the treadmill first.» ya no sale desde la línea.
- **BK-D03.** Solo hasta el primer renacer. Después, entrenar mucho rato es justo lo que pide el siguiente renacer, y nadie manda bajar.
- **BK-D21.** `Go get it!` lleva a la bestia de la meta si la meta es traer una, y si no, a la que acaba de volverse fácil. Con una meta de `Speed` a medias no se ofrece: sacaría de la cinta para otra cosa.
- **BK-D04.** La meta de comprar mejoras manda bajar solo si alcanza para alguna.

### Con el corral lleno

- **BK-D05.** Con monedas para ampliar, la mejora del corral va primera, late y se compra ahí con un toque. La bestia que espera entra sola.
- **BK-D06.** Sin monedas, la mejora va al final con lo que falta. En el nivel más alto no sale.
- **BK-D07.** Las bestias van de la que menos da a la que más. La recién llegada va en su sitio, con su `NEW`. La que duerme en la cama va la última.
- **BK-D08.** Con la ventana abierta más de medio segundo, las monedas que llegan no mueven las cartas: el dedo caería en otra. Ampliar pasa delante la próxima vez que se abre.
- **BK-D09.** Con mando, el foco empieza en una bestia, que pide dos toques, y no en ampliar, que gasta con uno.
- **BK-D10.** Quien cierra con la `X` lee `Your pen is full!`, y un toque reabre la ventana.

### La flecha que sale sola

- **BK-D12.** Es la de la meta que se lee: cinta, bestia, puesto de mejoras, renacer, bioma o Gigante que toca visitar. Un solo sitio dice adónde (`GoalControls.sends`), y lo usan la flecha y la cinta.
- **BK-D13.** Lo que aún no se puede hacer no manda a nadie: mejoras, biomas o carros sin monedas, y renacer sin lo que pide.
- **BK-D14.** Sam y el Gigante tienen flecha solo cuando la meta no manda a ningún sitio y no hay nada que cobrar. Sam sigue con su cartel y su voz, y el Gigante con su barra.
- **BK-D15.** La siesta no tiene flecha: se hace en la ventana del corral, como en BH.
- **BK-D16.** Tras el primer renacer, la flecha de cada meta dura 60 s y no saca a nadie de un bioma. Mientras tanto nadie ocupa su lugar.
- **BK-D17.** Dentro de un bioma, si vale cualquier bestia, señala la chincheta de la pantalla (`BeastArrow`), como antes.
- **BK-D18.** Las monedas de quien estuvo fuera van antes que el Gigante, porque la línea las dice primero. Cambia lo decidido en AX.
- **BK-D19.** La dorada del tutorial conserva su flecha mientras valga para la meta, y la pierde ante un viaje a por otra especie.
- **BK-D20.** La flechita de la barra del Gigante se apaga cuando la del suelo lleva a otro sitio. Si no hay ninguna en el suelo, se queda: sin ella no se le encuentra.

`Golden Hour`, `Legendary` y `Help!` no sacan flecha por su cuenta. La de la Legendary sale solo cuando es la meta.

### Lo que late

- **BK-D11.** La invitación entra en el turno de lo que late, detrás de la meta y de la cinta.

Texto nuevo: `Make more room, or sell one!`, con su español y su portugués.

## Jugado en Studio (iPhone 7 simulado)

| Qué | Resultado |
|---|---|
| Cobrar `Reach 300 Speed` y seguir en la cinta | `Bring home an Epic`, `Stop` late, ni tarjeta ni burbujas |
| Tocar esa línea | Baja, y sale la flecha |
| Llegar con una Epic y 150 monedas | Primero la que menos da, 60 monedas |
| Pasar a 900 monedas con la ventana abierta | Ninguna carta se mueve |
| `X`, tocar la línea y ampliar | 400 monedas, y la Epic entra sola: 11 en el corral |
| Sam en la plaza con `Reach 300 Speed` | La flecha va a la cinta; antes, a Sam. Su cartel sale igual |

Sobre la rama ya unida a los tramos nuevos de J1, seguido y con 10 bestias: cobrar `Reach 300 Speed`, tocar la línea, y la flecha queda sobre la Epic de la meta. Traerla, ampliar por 400, y la siguiente bestia entra sin que vuelva la ventana (12 en el corral).

Las dos escenas que midió Q1, tras cobrar 300 y 500 de `Speed` sin bajar, están como pruebas en `OffTreadmill.spec`: se leen `Bring home an Epic` y `Get the golden Epic!`, y no sale tarjeta.

Lámina `bk-bajar.png` y clips `bk-cinta-baja.mp4` y `bk-corral-lleno.mp4`, en `D:\desa-studio-trabajo\autonomo\galeria\`.

## Comprobado

- Cada cambio, con su prueba vista en rojo: `OffTreadmill.spec`, `FullPenRoom.spec`, `TutorialView/Calls.spec`, `TrainingGoal.spec`, `TrainBubble.spec` y `OneCall.spec`.
- `Layouts` gana cuatro estados: `Hud.TrainsOn`, `Hud.FullPenClosed`, `FullPen.Room` y `FullPen.RoomMissing`.
- Dos revisiones con contexto limpio, sin nada que bloquee. Arreglado con prueba: las cartas que se movían bajo el dedo, el foco del mando en ampliar, la flecha a un bioma que aún no se puede pagar, la dorada por delante de un viaje y el premio sin cobrar.
- En la nube, sobre 9bd177c2 (ya con `tanda-1` dentro) y en doce grupos: 3.834 pasan, 0 en rojo y 34 saltadas, que ya se saltaban. Tipos, formato y arquitectura limpios.

## Sin comprobar

- La puerta completa, que corre en `tanda-1`.
- El último cambio (`Go get it!`, BK-D21) y la unión con `tanda-1` no pasaron por un revisor.
- Un niño, un teléfono y un mando de verdad.
- En Studio, la meta de 500 y `Go get it!` hacia la bestia de la meta: solo en la nube.
- El español y el portugués del texto nuevo, medidos en la nube y no fotografiados.
