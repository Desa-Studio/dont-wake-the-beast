# 007 · G1 El Gigante despierta

## Qué verá el jugador

Cada media hora, dos minutos después de amanecer la sexta noche, uno de los gigantes dormidos del mapa empieza a
despertarse en todos los servidores a la vez. Todos corren a calmarlo.

| Momento | Dura | Qué pasa |
|---|---|---|
| Se remueve | 15 s | El suelo late, salen pájaros, respira deprisa. `The Bull is stirring!` y una flecha |
| Despierta | 60 s como mucho | Abre un ojo poco a poco. Barra común, `Calm the Bull!`. Seis puntos brillan delante de él |
| Se duerme | 15 s | Bosteza, cierra el ojo y una ola tibia cruza el mapa. Quien ayudó cobra |
| … o estornuda | 15 s | Hojas y polvo por todo el mapa, y una risa. Nadie pierde nada |

## Criterios

**T1 · Reglas y servicio**
1. Dos servidores con la misma hora despiertan a su gigante en el mismo segundo, cada 1.800 s de reloj.
2. La Tortuga y el Toro se turnan. Otro gigante solo sale si todos los del servidor tienen su bioma abierto y
   llegan a él andando en 45 s.
3. Un jugador solo, que tarda en llegar 30 s, lo calma. Con ocho, lo calman tres que ayuden 32 s cada uno.
4. Quien entra a mitad no sube la meta; quien sale la baja, y lo que ya calmó se queda.
5. Solo cuenta estar quieto, con las manos vacías, cerca de él o en un punto, por donde se ha llegado andando.
   Pedirlo muchas veces, desde lejos o sin gigante no da nada.
6. Cobra quien ayudó 5 s o más, una vez y solo con el final bueno. Quien se fue no cobra.
7. Con el final bueno ninguna barra baja sola durante 60 s, tampoco la de quien entra o captura entonces. Con el malo
   nada cambia. Mientras dura, las barras y el camino de quien carga son los de siempre.

**T2 · La barra y el gesto**
1. El mismo botón y la misma tecla de `Calm`. No gasta cargas. Andar lo suelta.
2. La barra no tapa las barras de sueño en 667 × 375. Quien carga ve una línea pequeña, no la barra.
3. Dice cuántos ayudan, y a cada uno cuándo ha ayudado bastante para cobrar.

**T3 · Que se mueva**
1. En orden: respira deprisa, tiembla el suelo, se abre el ojo. El ojo se cierra según sube la barra.
2. Con `Beast effects` en `Low` o menos movimiento quedan la luz, el ojo y el texto, sin temblor ni barridos.

**T4 · Los dos finales**
1. Se ven desde la plaza y desde `Volcano`: la ola, o las hojas, pasan por donde está cada jugador.
2. Ninguno aclara la pantalla más de lo que deja `Config/EffectLooks`.

**T5 · Ritmo:** el primer renacimiento sigue entre 720 y 1.080 s, el segundo entre 2.100 y 2.700, y ninguno se
adelanta más de un 5 % con el gigante cobrado cada media hora.

## Decisiones

- **G1-D01 · «Que todos puedan llegar» cuenta también los pasos.** Quien acaba de renacer tiene `Volcano` abierto y anda
  a 16 studs/s: tardaría dos minutos. Un gigante lejano sale si todos llegan desde la plaza en 45 s. Deshacerla: una
  línea de `GiantRules.isOpenTo`.
- **G1-D02 · La meta son segundos de calma:** 25 para uno y 10 más por cada otro jugador. Se fija al despertar y solo
  puede bajar. Deshacerla: dos números de `Config/Giant`.
- **G1-D03 · Dormir más hondo es que las barras no bajen solas,** con `Trip.hold`, como en la noche. Bajar a medias pediría
  tocar `Meters`, de otra línea, y se notaría menos. Los baches siguen quitando.
- **G1-D04 · Quien carga no ayuda.** Su botón de `Calm` sigue siendo el de su bestia: el gigante no le cambia nada.
- **G1-D05 · Un toque basta:** se calma mientras se está quieto. Mantener el dedo 40 s cansa en un teléfono.
- **G1-D08 · Paga minuto y medio de lo que rinde el corral, 150 monedas como poco.** Ayudar cuesta entre 40 y 60 s con el
  camino: con un minuto justo salía a deber. En el simulador adelanta el primer renacimiento un 2,8 % en el peor caso.
- **G1-D07 · Lo cobrado se recuerda en cada servidor, no en el perfil.** Todos despiertan a la vez: quien acaba pronto y
  salta a otro puede ayudar 5 s y cobrar otra vez. Cerrarlo pide un campo más en el perfil, de J3; hoy da
  menos que quedarse jugando lo que tarda el salto.
- **G1-D06 · Los puntos de la Tortuga están en la plaza,** delante de los corrales: detrás hay callejones sin salida, y
  desde la plaza se le ve la cara.
