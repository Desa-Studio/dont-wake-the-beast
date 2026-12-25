# 011 · AK Llegar a los sitios

Rama `ak-llegar`, con `tanda-1` (`2e9d1081`) unida. Sale de la hora jugada en AF: las flechas se apagaban a medio camino, corrí al revés buscando al Toro y nunca supe dónde estaba Sam.
Lámina: `D:\desa-studio-trabajo\autonomo\galeria\ak-llegar.png`.

## Qué ve el jugador

1. **`Go get it!` lleva hasta la bestia.** Las flechas duran hasta llegar, con un tope de 120 s. Si se la lleva otro: `Somebody else got it!`. Si ya no está: `It's gone! Find another one!`.
2. **El Gigante dice qué paga y por dónde está.** `Calm it for +891!`, una flecha tan grande como su ojo (de 26 a 56 px) y flechas en el suelo para quien está libre. A quien no llega a tiempo no lo
   manda: `Too late for the Bull this time!`, 4 s, y vuelve su objetivo.
3. **`Snoozy Sam is at the plaza! Go see!`**, y flechas hasta él para quien nunca le compró.
4. **En el teléfono, la cámara de la caminadora se queda detrás del corredor.** La pared morada era el letrero del corral.

## La pared morada

Era el letrero con el nombre del corral, del color del corral. En el teléfono, la cámara giraba hacia la plaza y, al acabar el giro, volvía de golpe a mirar al corral, con el letrero
delante. La cámara táctil de Roblox se coloca sola detrás del personaje y deshacía el giro. En PC no pasa. Medido en Studio: el ángulo llegaba a −172° y saltaba a 0°. Con `CameraType.Track`
mientras se entrena se queda en −180°, y al bajar vuelve la cámara del jugador (`TreadmillView/RunCamera`).

## Cuánto se tarda en llegar al Gigante

Un jugador nuevo, a 16 studs por segundo y rodeando lo sólido (`tests/balance/GiantWays.spec`). Desde el aviso, uno solo tiene 50 s para llegar: dura 75 y calmarlo pide 25.

| Desde | A la Tortuga | Al Toro |
|---|---|---|
| Los ocho corrales | de 1,7 a 7,3 s | de 15,9 a 22,8 s |
| El fondo de `Meadow` | 24 s | de 6,4 a 11 s |

**Sobra tiempo desde cualquier sitio.** Mis dos retrasos de la hora fueron por decidir tarde y por correr al revés, no por la distancia.

## Decisiones

| Id | Regla | Motivo | Deshacerla |
|---|---|---|---|
| AK-D01 | A una bestia con nombre, rareza, mutación o bioma, 120 s; a cualquier otra cosa, 60 | Al rejugar, «Bring home 4 beasts» se apagó a 150 studs de la bestia con los 30 s de antes | `Asked.luau` |
| AK-D02 | Si la bestia desaparece, espera 3 s antes de decirlo | Al amanecer nacen otras en el acto | `GONE_SECONDS` |
| AK-D03 | Se cuenta el camino como 1,25 veces la línea recta, más 3 s para pararse | Nunca promete menos de lo que se tarda, y la prueba lo vigila | `Config/Giant` |
| AK-D04 | Con más jugadores, se cuenta con que vayan todos | Contando con uno solo, en un servidor lleno no se llamaría a nadie | `GiantRules.isWorthGoing` |
| AK-D05 | Quien va tarde una vez no vuelve a ser llamado a ese Gigante; quien llegó lo ve hasta el final, sin flechas | Sin eso el aviso parpadeaba al borde de la luz | `GiantControls.calls` |
| AK-D06 | A Sam, 60 s como mucho por sesión, y nunca a quien ya le compró | No se guarda quién lo visitó sin comprar: habría que cambiar el perfil | `Calls.luau` |
| AK-D07 | Orden de las flechas: tutorial, lo que pide el jugador, el Gigante y Sam | Lo que él pide manda | `TutorialView` |
| AK-D08 | Las flechas de una meta acaban cuando se cumple o se cobra esa meta, no cuando la línea enseña otra | De camino a una bestia, la línea cambia sola: una mutante, un vecino que pide ayuda, las monedas de la bebida | `GoalRules.isOver` |
| AK-D09 | Mientras el jugador sigue un camino que pidió, la barra del Gigante no lleva flecha; conserva premio y distancia | El suelo llevaba a un sitio y la barra a otro | `TutorialView.isAsked` |
| AK-D10 | Sam solo llama desde la plaza y las parcelas; su minuto no corre en un bioma | Sacaba del bioma a quien estaba cazando | `Calls.luau` |

## Los 20 minutos otra vez

Desde cero, a ritmo real, en iPhone 7 simulado a 640 × 360 y con el dedo, sobre `56eabaaa` (antes de unir `tanda-1`). Duró 19 minutos. **No corrí al revés ni una vez.**

- **Min 2½:** entreno viendo al corredor y la plaza, sin pared.
- **Min 7:** sale la Tortuga y voy en la dirección buena a la primera. No llego, porque me quedé 13 s en la tienda y tardo unos 10 s en cada orden. El juego me lo dice.
- **Min 10½:** me bajo de la caminadora y las flechas me llevan a Sam, a 190 studs, en medio minuto.
- **Min 13¾:** `Go get it!`. A los 30 s las flechas siguen; a los 58 estoy delante de la Epic.
- **Min 17¼:** la petición general se apaga a medio camino. Corregido después (AK-D01).
- Perdí tres bestias, por hoyos, por choques y por mis pausas. La Epic, con `Calm x2`: es lo que arregla J1, que ahí aún no estaba.
- Mi ventana de Studio se minimizó dos veces y no pintaba el mundo. No es del juego.

## Comprobado

- **Rojo primero:** 15 pruebas fallaron contra el código de antes; luego 5, 1 y 3 más, una tanda por arreglo.
- **Sobre la unión, en la nube:** 1.268 + 575 + 482 en verde (controladores, interfaz, distribución en pantallas, reglas, Gigante y Sam). Tipos, linter y arquitectura, limpios.
- **Revisión con contexto limpio:** ocho hallazgos. Corregí seis; el mayor, que alguien al lado del Gigante leía que estaba lejos. De los otros dos, uno lo acepto (AK-D06) y el otro es el tamaño del commit. Dos fallos más los encontré jugando.
- **Segunda revisión, ya unida a `tanda-1`:** tres hallazgos, los tres corregidos con prueba en rojo primero (AK-D08 a AK-D10).
- 512 textos con su español y su portugués.

## Sin comprobar

- **Llegar a tiempo y calmar a un Gigante jugando.** En los 20 minutos llegué tarde al único que salió. Los avisos de la lámina son de después: lo desperté con el atajo de desarrollo y me coloqué a mano.
- **Con dos jugadores:** `Somebody else got it!` solo está en pruebas.
- `It's gone!`, tampoco visto jugando.
- Lo último (60 s para la petición general, ninguna flecha a un Gigante ya visitado y AK-D08 a AK-D10) tiene pruebas, pero no se ha vuelto a jugar. Tampoco la unión con `tanda-1`.
- Un teléfono de verdad, sobre todo la cámara de la caminadora. Y la puerta completa, que corre el orquestador.
