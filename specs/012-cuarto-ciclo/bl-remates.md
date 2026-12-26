# BL · Tres remates de la cinta, el corral y Sam (2026-12-26, rama `bl-remates`)

Siguen a `bk-bajar.md`. BL-D01 sustituye a BK-D03, y BL-D04 a BK-D08.

## Decisiones

- **BL-D01.** Tras renacer, la meta que se hace fuera de la cinta también se lee en ella, y tocarla baja y guía.
- **BL-D02.** Si esa meta aparece mientras se entrena, como al cobrar `speed800`, llama 20 s: `Stop` late y callan la tarjeta y las burbujas. Pasados los 20 s, quien sigue es que quiere entrenar, y solo queda la línea.
- **BL-D03.** Quien ya subió con esa meta pendiente no recibe la llamada, tampoco si otra se cruza y vuelve la primera. Hasta el primer renacer nada cambia: llama hasta que baja.
- **BL-D04.** Si las monedas para ampliar llegan con la ventana abierta, la carta pasa delante y se abre hueco en 0,3 s. Espera a que nadie toque: ni una venta a medias, ni un toque o deslizamiento en el último segundo, ni el ratón encima de un botón, ni la fila corrida, ni la compra ya pedida, ni el foco del mando en ella.
- **BL-D05.** Recién llegada delante, su botón no compra durante 0,8 s: un toque que iba a la carta de antes no gasta. Las demás piden dos toques para vender.
- **BL-D06.** El cartel de Sam se transparenta como su carro, un 75 % si está en medio. Lo escrito en él se apaga entero, porque no se funde con la madera. Solo lo ve ese jugador.

## Jugado en Studio (iPhone 7 simulado, con un renacer hecho)

| Qué | Resultado |
|---|---|
| Cobrar `speed800` en la cinta | `Haul a Swamp beast home`, sin tarjeta ni burbujas |
| Seguir 21 s más | Vuelven la tarjeta y las burbujas; la línea se queda |
| Tocar `Sell` y recibir 900 monedas | Nada se mueve hasta que caduca la venta; luego la carta crece desde el borde |
| Ampliar entonces | 400 monedas y la bestia entra: 11 en el corral |
| Cámara del juego detrás del cartel | Se ve al jugador; de frente, el cartel entero |

Lámina: `D:\desa-studio-trabajo\autonomo\galeria\bl-remates.png`.

## Comprobado

- Cada cambio, con su prueba vista en rojo: `OffTreadmill.spec`, `FullPenRoom.spec` y `PeddlerVeil.spec`.
- `CleanScreen` avisó de la línea nueva en la cinta. Ahora fija dos momentos: `Training`, donde quien entrena por gusto con algo pendiente ve la línea y la tarjeta (en teléfono, ocho piezas; antes, siete), y `Training done`, donde la línea ocupa el sitio de la tarjeta (siete).
- Revisión con contexto limpio, sin nada que bloquee. Arreglado con prueba: una meta que ya estaba volvía a llamar tras cruzarse otra, y la carta podía moverse mientras se compraba. También dejó de mirar en cada fotograma.
- En la nube, en doce grupos: solo `CleanScreen` en rojo, por lo de arriba, y en verde tras fijarlo. Después se unió `tanda-1` (5e01444e) y se repitieron las pruebas de lo tocado, `Layouts` y `CleanScreen`. Tipos, formato y arquitectura limpios.

## Sin comprobar

- La puerta completa, que corre en `tanda-1`.
- Un teléfono y un mando de verdad. En el simulado, tras un toque el botón no se queda marcado como pulsado; si en uno real se quedara, la carta seguiría al final, como antes.

## BM · Cierre (2026-12-26, rama `bm-cierre`)

- **BM-D01.** En teléfono, quien sigue en la cinta con algo pendiente fuera ve la meta plegada: a los 20 s de la llamada, o al subir si ya estaba. Tocarla dice la meta, baja y guía.
- **BM-D02.** La esquina queda como en un bioma, «menú + ficha», y la tienda pasa dentro del menú mientras tanto. Sin eso la ficha sería la octava pieza. Lo decide un solo sitio, `Moment.folds`, para la línea y para los botones.
- **BM-D03.** En tableta y PC la línea sigue entera: hay sitio. Hasta el primer renacer no se pliega, porque llama hasta que baja.
- **BM-D04.** Los cuatro puestos, el de `Golden Hour` y el de Sam se transparentan con la misma pieza, `UI/World/Veil.luau`. El círculo del puesto no se toca.
- **BM-D05.** Por fotograma, un cartel que no puede tapar cuesta una distancia: está más lejos de la cámara que el jugador. Si puede tapar, se calcula, y solo se escribe en él cuando cambia.

| Jugado en Studio (iPhone 7 simulado) | Resultado |
|---|---|
| Cobrar `speed800` y seguir 23 s | Menú y `Goal`; siete piezas, más el reloj cuando es de noche |
| Tocar `Goal` | Baja, dice `Haul a Swamp beast home` y sale la flecha |
| Cámara detrás de cada puesto y de `Golden Hour` | 75 % transparente y sin letras; el círculo, entero |
| De frente, en mejoras, biomas y `Golden Hour` | Entero otra vez |

Pruebas vistas en rojo: `GoalTile.spec`, `Stands.spec`, `NightView/GoldenHour.spec` y `CleanScreen`, que vuelve a siete. `Layouts` gana `Hud.TrainsAnyway`. Una revisión con contexto limpio halló que el cartel borraba también el círculo del puesto; arreglado con su prueba. En la nube, en doce grupos: 3.848 pasan, 0 en rojo y 34 saltadas, que ya se saltaban. Después se puso sobre `tanda-1` (00a05ac9) y se repitió lo que ambos tocan.

Sin comprobar: la puerta completa y un teléfono de verdad. Lámina: `D:\desa-studio-trabajo\autonomo\galeria\bm-cierre.png`.

## BN · Una sola cuenta por consulta (2026-12-26, rama `bn-pliegue`)

- **BN-D01.** `Moment.folds` rehacía los datos de la meta siete veces por consulta mientras se entrena; ahora, una. `OffTreadmill.look` pregunta una vez adónde manda la línea y responde las dos cosas: si llama y si deja entrenar con algo pendiente.
- **BN-D02.** El destino (`Tutorial.Sending`) lleva el Id de la meta con la que se calculó, y `Sends` busca la bestia con la vista que ya tiene, en vez de pedirla otra vez. Nada cambia en pantalla.

Medido en la nube antes del arreglo, con el HUD de teléfono entero durante 10 s simulados: 14,8 consultas por segundo y 7,00 cuentas en cada una, 1,5 ms de los 9,6 ms por segundo de todos los fotogramas. Con el renacer listo queda una cuenta más, la del bioma que falta.

Prueba nueva en `GoalTile.spec`, vista en rojo sin el arreglo (7 cuentas) y en verde con él (1). En la nube, en doce grupos: 3.864 pasan, 0 en rojo y 34 saltadas, que ya se saltaban. Tipos, formato y arquitectura limpios. Una revisión con contexto limpio no halló nada que bloquee.

Sin comprobar: la puerta completa, el tiempo por fotograma después del arreglo y una partida en Studio.
