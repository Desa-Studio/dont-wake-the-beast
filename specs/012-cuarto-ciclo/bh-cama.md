# 012 · BH La meta de la cama se entiende sin leer

Rama `bh-cama`, línea de J3. Sale de la bitácora 8 de Q1: a los 3:17, con la guía recién acabada, un niño abrió y cerró `My Pen` 25 veces sin saber qué se le pedía.

## La causa

Reproducido en Studio con cinco bestias y la primera meta cobrada:

- La meta decía `Tuck a beast in bed!` y el botón que acuesta, `Grow!`. Latían a la vez los de las cinco bestias, un 8 %, con el mismo verde que `Sell`, que es más grande.
- La meta solo cedía tras 180 s **a la vista**. Con la ventana abierta la línea no se ve, así que a quien abre y cierra casi no le corría el tiempo.

## Qué se ve

| Momento | Antes | Ahora |
|---|---|---|
| Sale la meta | Quieta, con `Shop` e `Index` latiendo al lado | Late la meta y nada más |
| Se toca | Cinco `Grow!` latiendo | Un solo botón late, morado, dice `To bed!` y un dedo lo toca. Dos toques en total |
| No la acuesta | Hasta 3 minutos o más | A los 35 s de abrir la ventana sale `Go get one more beast!`, con la flecha |
| Junto a la cinta, con otra meta | Latía `Train` | `Train` solo late si la meta se hace en la cinta |

## Decisiones

- **BH-D01.** La cama se usa desde la ventana, no andando hasta ella: son dos toques desde cualquier sitio.
- **BH-D02.** `To bed!` siempre, también cuando no se pide: una cosa, un nombre. Lo que se gana lo dicen el cartel de la cama (`Grow BIG beasts here!`) y la tarjeta (`Bigger in`). En español, `A la cama`, sin signos: con ellos la letra bajaba a 11 px. La meta en español pasa a `¡Lleva una a la cama!`.
- **BH-D03.** El dedo señala a la primera que puede crecer, que suele ser la que menos da. Dónde cae la mano se cambió en BJ, abajo.
- **BH-D04.** Lo que llama a apretar late por turnos: cama, meta, cinta, tienda y marca `!`. Lo reparte `Motion`, que ya sabe qué se ve: si el primero se esconde, pasa al siguiente. La marca `!` sigue a la vista, quieta.
- **BH-D05.** Quien abrió la ventana tiene 35 s de reloj (`NapTrySeconds`). Con ella abierta no cede, porque el dedo sigue ahí. Quien no toca la meta la ve 30 s, no 180 (`NapSeconds`; fueron 60 hasta que J1 midió la espera, PM-D29).
- **BH-D06.** `Go get one more beast!` no es una meta nueva ni paga aparte: es un encargo del cliente hasta traer una, 2 minutos como mucho y nunca con el corral lleno. No cambia el perfil ni el número de las metas. En la cinta se lee la velocidad, porque desde allí no se va a por nadie. Calla si la meta siguiente ya manda a por una bestia: con el orden nuevo de J1 no salen dos viajes seguidos.
- **BH-D07.** Acostar una más tarde se paga igual, y la siguiente visita lo vuelve a pedir, como en AJ.
- **BH-D08.** La flecha que lleva a Sam la primera noche espera mientras se pide la cama. No gasta su minuto.
- **BH-D09.** El intento se olvida cuando una bestia se acuesta o no queda ninguna que pueda crecer (2026-12-26, visto por Q1). Antes quedaba apuntado: diez minutos después, al despertar la bestia, la
  línea mandaba a por otra y tapaba la meta. Acostar una también acaba el encargo si ya había salido, y quien vende la única que tenía vuelve a tener su tiempo con la siguiente.

## Las metas que vienen después

J1 cambia su orden y sus números en `metas-orden`; esto es lo que hay en `tanda-1`.

Jugadas hasta `Buy 3 upgrades`: `Reach 300 Speed` lleva a la cinta (26 s) y `Buy 3 upgrades`, a su círculo, donde ya se compró en la guía. Las monedas alcanzaban (3.343). Después viene `Reach 1,000 Speed`, otra vez la cinta: unos dos minutos a 5 por segundo. No la jugué.

## Jugado en Studio (2026-12-26, 01:20 a 02:10)

iPhone 7 simulado, con clics del simulador.

| Qué | Resultado |
|---|---|
| Meta, `To bed!`, cerrar y cobrar | La bestia duerme y la meta paga 924 |
| Meta, cerrar sin acostar y esperar | A los 35 s, `Go get one more beast!` y la flecha |
| Traer otra | Sale `Reach 300 Speed` |
| Subir a la cinta con ese encargo | Se lee `Reach 300 Speed` y, al lado, `Train` está quieto hasta subir |
| Qué late, medido 3 s | Con la meta, solo ella; en la ventana, un botón y su dedo |

Lámina `bh-cama.png` y tres clips de 11 a 18 s (`bh-cama-acostar`, `bh-cama-dedo`, `bh-cama-cede`), en `D:\desa-studio-trabajo\autonomo\galeria\`.

## Comprobado

- Cada cambio, con su prueba vista en rojo: `GoalControlsNap.spec`, `OneCall.spec`, `Motion.spec`, `GoalLine.spec`, `PenDream.spec` y `TutorialView/Asked.spec`.
- `Layouts` gana dos estados: `Pen.ToBed` y `Hud.Another`.
- Revisión con contexto limpio: dos fallos reales, arreglados con su prueba. A quien leyó mucho rato la línea además de intentarlo no se le mandaba a por otra; y en la cinta salía el encargo.
- En la nube, con el código final y en doce grupos (interfaz, controladores, reglas y configuración hasta la H, metas, `Layouts` y `CleanScreen`): 0 en rojo y 34 saltadas, que ya se saltaban. Tipos, formato y arquitectura limpios.
- Sin conflictos con `tanda-1`. Con `metas-orden` (J1) chocan `game.csv`, que se regenera, y `TutorialView/Calls.luau`, donde hay que conservar `isNapAsked`.

## Se queda como está

- Los letreros y círculos del mundo (`StandBoard`, `StandRing`) laten por su cuenta cuando alcanza para algo. No son botones de la pantalla.
- `Sell`, tras el primer toque, late para pedir el segundo aunque esté el dedo: lo empezó el jugador.
- La flecha de la bestia dorada que alguien dejó sin recoger puede verse a la vez que esta meta.

## Sin comprobar

- La puerta completa, que corre en `tanda-1`.
- Un niño, un teléfono y un mando de verdad.
- En Studio, la espera de la flecha de Sam (BH-D08) y que el encargo calle ante otro viaje: solo en la nube.
- El español y el portugués, medidos en la nube pero no fotografiados.

## BJ · La mano no cae sobre `Sell` (2026-12-26, rama `bj-mano`)

La mano salía de abajo y quedaba entera sobre `Sell`: un niño que la tocara estaba tocando vender.

- **BJ-D01.** Viene de arriba, con la punta en el borde de `To bed!`. Debajo de ella solo hay lo que da la bestia, que no se aprieta.
- **BJ-D02.** Tocar la mano aprieta `To bed!`: los niños tocan la mano, no lo que señala.
- **BJ-D03.** Mientras la mano la señala, esa bestia tiene `Sell` apagado; vuelve en cuanto la mano se va. Con mando, la ventana empieza en `To bed!`.
- **BJ-D04.** Las demás se siguen vendiendo con dos toques: `Sell` y, antes de 3 s, `Sure?` en rojo. Un doble toque rápido cuenta como uno. Ya era así, no se ha añadido nada.
- **BJ-D05.** El dedo de `Capture`, tras un toque corto en teléfono, pisaba `Calm` por unos 7 px en lo alto de su salto. Entra 12 px más en su botón.
- **BJ-D06.** `Layouts` tiene una regla nueva, para todos los estados y aparatos: ninguna mano, en su punto más grande, sobre otro botón, el salto ni la palanca (`tests/client/FingerRules.luau`). Falló con las dos manos antes del arreglo. El idioma no mueve los botones, así que no hace falta repetirla.

Jugado en un iPhone 7 simulado: dos toques en `Sell` de la señalada no venden, un toque en la mano la acuesta, y la mano de `Capture` queda lejos de `Sprint`. Lámina: `D:\desa-studio-trabajo\autonomo\galeria\bj-mano.png`.

Sin comprobar: un teléfono y un mando de verdad. Si la meta llegara con `My Pen` ya abierta y el foco del mando en ese `Sell`, el foco se queda en un botón apagado hasta moverlo.
