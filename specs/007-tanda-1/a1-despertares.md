# 007 · A1 Despertares con carácter

Segundo punto de la lista que aprobó el usuario el 2026-12-24. Todo es dibujo del cliente: el servidor no cambia ni una posición, ni un
tiempo de huida, ni una regla.

## Qué verá el jugador

Cerca de una bestia dormida, todo el mundo anda de puntillas; quien se para se lleva un dedo a los labios. Si corres, la bestia abre un
ojo y te mira. En brazos se la ve ponerse nerviosa a la vez que baja su barra, y si se despierta monta una rabieta que es suya: una pisa
fuerte, otra se tira de panza, otra gira como una peonza.

## Criterios

**T1 · De puntillas y silencio**
1. Quien anda a menos de 25 studs de una dormida va encogido y de puntillas; a 28 vuelve a andar normal, sin parpadeo entre medias.
2. Quien usa `Sprint` no va de puntillas. Quien entrena, tira del carro, carga, captura o calma sigue con su postura de siempre.
3. Parado dos segundos, dedo a los labios durante 2,5 s; se repite cada 9 s mientras siga quieto. Al andar, vuelve a las puntillas.
4. La mano llega a la boca en un avatar R15, en uno R6 y en uno de otro tamaño.
5. Lo ven los demás jugadores. Nada viaja por la red.

**T2 · Las ocho rabietas**
1. Cada una de las 25 especies tiene una de las ocho, y ninguna de las ocho se queda sin especie.
2. Dura de 1,2 a 2 s; la de una `Legendary`, 2 s y con el gesto más grande.
3. Acabada la rabieta, el dibujo corre donde le toca en medio segundo como mucho, y entre tanto nunca se aleja más de 4 studs de ahí.
4. Se ven tres a la vez como mucho; las demás tiemblan como hoy.
5. En `Low`, el gesto sin partículas. Con menos movimiento pedido en Roblox, la mitad del gesto.
6. Vale para las bestias de modelo y para las de bloques.

**T3 · Se ve venir**
1. Con la barra en 50 mueve una oreja; en 25, un ojo entreabierto y un gruñido que la sacude; en 10, forcejea.
2. `Calm` la devuelve al escalón que toque. Quien mira a otro jugador ve el escalón de su `Mood`: el cliente ajeno no tiene la barra.

**T4 · Te ha oído**
1. Al usar `Sprint` a menos de 12 studs, la dormida abre un ojo y gira hacia ti durante los 10 s de `NoticeSeconds`.

**T5 · Coste**
1. Con ocho jugadores y ocho bestias en brazos, lo nuevo cabe en 0,3 ms por fotograma en el PC de desarrollo.

## Decisiones

- **A1-D01 · Quien corre se reconoce por su paso.** El cliente sabe el `Sprint` del jugador local; el de los demás no viaja, así que se
  compara su paso con el que da su `Speed`. Cerca del tope de velocidad `Sprint` apenas suma y otro jugador puede verse de puntillas
  corriendo. Deshacerla: un atributo del servidor.
- **A1-D02 · El dedo en los labios va y viene** (2,5 s de cada 9): fijo durante minutos parecería un fallo.
- **A1-D03 · La rabieta mueve la bestia entera,** no sus patas: así vale igual para las de modelo y las de bloques, y para las que lleguen.
  Las de modelo suman además sus clips `Awake` y `Run`. Deshacerla: un clip por rabieta en el generador.
- **A1-D04 · El dibujo se queda atrás mientras dura.** El servidor la echa a correr al segundo y la rabieta dura hasta 2 s; el dibujo la
  espera con una correa de 4 studs y la alcanza en 0,4 s. Quien va a atraparla puede verla a 4 studs de donde está.
- **A1-D05 · Una criatura con modelo no mueve la oreja: se estremece,** y al oírte gira el cuerpo entero. Duerme en una sola malla, sin
  orejas ni cabeza sueltas. Deshacerla: mallas dormidas con esas piezas aparte.
- **A1-D06 · El ojo que se abre es una pieza puesta encima,** en el sitio que dice la ficha de la criatura (`Config/Tantrums.Eyes`). Cada
  criatura nueva necesita su línea; sin ella, el ojo sale sobre el hocico.
- **A1-D07 · Solo tú ves que te ha oído a ti.** El aviso es de cada jugador en el servidor, y el cliente ajeno no lo sabe.
- **A1-D08 · Con menos movimiento pedido, el dedo a los labios se ve entero:** a medias no dice nada, y es una postura quieta.
- **A1-D09 · Ninguna rabieta se repite dentro de un bioma.** En los viajes se despiertan juntas las del mismo sitio.
- **A1-D10 · En `Low`, los ojos abiertos de las de bloques siguen brillando.** Son una o dos piezas pequeñas y sin luz propia, y apagarlas pide seguir todas las del dibujo, lo que apagaría otras que `Low` conserva.
- **A1-D11 · La reserva de los corrales guarda doce dibujos de cada clase como mucho.** Una clase es especie, mutación, tamaño y si es de bloques. Lo que pase de ahí se destruye y se vuelve a hacer si hace falta.
- **A1-D12 · Las dormidas del mundo se buscan una vez por fotograma** y se olvidan en cuanto una cambia. Quien pregunta con otro radio filtra la misma lista.
- **A1-D13 · Una bestia de bloques llevada va soldada a un eje que no se ve,** y por fotograma se escriben el eje y el cuerpo, que respira aparte. Solo la llevada: las del mundo y los corrales siguen igual.
- **A1-D14 · De una criatura llevada se escribe lo que se ve.** Las piezas ocultas se quedan atrás y se colocan en el fotograma en que se muestran.
- **A1-D15 · La tranquila que lleva otro a más de 120 studs se mueve una de cada dos veces,** todas las de una carreta a la vez. La propia, la inquieta y la despierta, siempre.

## Evidencia

En `D:\desa-studio-trabajo\tanda1\informes\a1.md` y `capturas\a1\`.
