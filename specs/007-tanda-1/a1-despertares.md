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
3. Acabada la rabieta, el dibujo está donde el cuerpo del servidor en medio segundo como mucho, y nunca se aleja de él más de 4 studs.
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
