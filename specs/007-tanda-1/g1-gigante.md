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

- **G1-D09 · Los ojos salen de los cubos de la cabeza.** Unas piezas aparte sobresalían como unas gafas. `py -m mapgen.eyes` lee
  la malla y dice dónde se abre cada ojo; se corre otra vez si la malla cambia. Moverlos: `GIANTS`, en `mapgen/eyes.py`.
- **G1-D10 · Quien carga lee un aviso, `The Bull woke up!`,** y no una orden: su `Calm` es para su bestia. Mientras el Gigante se
  remueve no hay barra. Ayudar da la insignia `GiantCalmed`.
- **G1-D11 · En el tutorial habla el paso, no el Gigante.** El nuevo lee una línea de 4 s cuando ve al Gigante (`The Bull woke
  up!`), para saber por qué late el suelo, y otra con su final. No lleva flecha ni orden. Al acabar el tutorial sale la barra.
- **G1-D12 · Pulsar `Calm` otra vez no suelta al Gigante** (2026-12-25), como B-D08 con la calma normal: un niño asustado
  pulsa muchas veces y la segunda deshacía la primera. Lo sueltan andar, irse o coger una bestia, como antes. Cada pulsación
  pide empezar, también mientras calma, y el servidor no cambia nada: así quien da un paso y pulsa enseguida vuelve a
  empezar, aunque su pantalla tarde medio segundo en saber que lo soltó. El servidor aún entiende la orden de parar, pero
  el juego ya no la manda. Deshacerla: `GiantControls.press`.

## Los efectos

**Efecto:** El gigante se despierta
**El jugador siente / hace después:** «¡ay, que se despierta!» / corre a un punto de luz y pulsa `Calm`
**Cada cuánto pasa en un servidor de 8:** cada 30 min   **Peldaño:** 4
**Se ve desde:** 120 studs el ojo (18 px) y 600 los rayos de los puntos, que crecen con la distancia (≥ 6 px)
**Cómo se entera quien está lejos:** la barra y su flecha, y los rayos: salen del estado `giant`, no del modelo
**Silueta en gris:** un ojo claro con raya oscura bajo un párpado, y seis columnas finas en fila
**Claro / cuerpo / oscuro:** blanco del ojo / iris ámbar / borde y pupila pardos

| t (s) | Fase | Capa | Con qué | Números |
|---|---|---|---|---|
| 0 a 15 | Anticipación | Pájaros | 12, de bloques | suben 70 studs en 7 s |
| 0 a 15 | Anticipación | Latido del suelo | `Effects.shake` y polvo | cada 2,4 s, hasta 0,9 studs, nada a más de 420 |
| 15 a 75 | Resto | Ojo | un cubo sobre cada cubo de la cabeza (`Config/GiantEyes`); el párpado es la cabeza misma | se abre con el tiempo y se cierra con la calma |
| 15 a 75 | Resto | Respiración, vapor | la malla se estira; 1 emisor | hasta 3 veces más honda y rápida |
| 0 a 75 | Resto | Luz de atardecer | `AmbienceView.setLayer` | hasta el 75 % sin tocar el cielo ni la hora, 2,5 s en llegar |
| 75 | Salida | Puntos | se van | los rayos, con el final |

**Texto:** `The Bull is stirring!`, `Calm the Bull!`   **Momento para el sonido:** `GiantControls.Changed`; sin sonido puesto
**En `Low`:** el ojo, los puntos, la luz y el texto   **Con menos movimiento:** lo mismo, y respira como dormido
**Coste en el peor fotograma:** 40 partículas, 24 piezas de pájaro, unas 230 de ojos, de un stud, 12 de puntos, ninguna luz

**Efecto:** Se duerme: la ola tibia
**El jugador siente / hace después:** alivio, «lo hicimos» / mira lo que cobró y sale a capturar tranquilo
**Cada cuánto pasa en un servidor de 8:** cada 30 min   **Peldaño:** 4
**Se ve desde:** todo el mapa: la ola pasa por donde está cada uno
**Cómo se entera quien está lejos:** la ola sale del sitio del gigante, que está en `GiantLooks`, no de su malla
**Silueta en gris:** una franja clara de lado a lado que avanza, con un velo encima
**Claro / cuerpo / oscuro:** oro / melocotón / sin capa oscura: no toca nada, pasa

| t (s) | Fase | Capa | Con qué | Números |
|---|---|---|---|---|
| 0 a 3,4 | Anticipación | Bostezo | la malla sube | un 8,5 % |
| 0 a 5 | Golpe | Franja, velo y cresta | 3 `Beam` por lado | sale a 24 studs/s y gana 120 por segundo; 90 de fondo, 70 de alto, cresta de 12 |
| al pasar | Resto | Motas junto al jugador | 1 emisor | 40/s durante 1,6 s |
| al pasar + 5 | Salida | Luz tibia | `AmbienceView.setLayer` | 65 % como mucho; entra en 1,25 s |

**Texto:** `Good night, Bull!`, `+1.2K coins`   **Momento para el sonido:** `GiantControls.Changed` con `ending = "Calmed"`
**En `Low`:** el texto, y el ojo que se cierra   **Con menos movimiento:** lo mismo
**Coste en el peor fotograma:** 64 partículas, 2 piezas, ninguna luz; sin `Flash`

**Efecto:** Estornuda: las hojas
**El jugador siente / hace después:** risa / sigue jugando, sin perder nada
**Cada cuánto pasa en un servidor de 8:** cada 30 min, si nadie lo calma   **Peldaño:** 4
**Se ve desde:** todo el mapa, como la ola
**Cómo se entera quien está lejos:** igual que la ola
**Silueta en gris:** una nube baja que corre y trozos cuadrados que giran
**Claro / cuerpo / oscuro:** arena / hojas verdes, doradas y rojas / tierra

| t (s) | Fase | Capa | Con qué | Números |
|---|---|---|---|---|
| 0 a 1,2 | Anticipación | Le pica la nariz | la malla se encoge | un 5 %; `Ah... aah...` |
| 1,2 | Golpe | Sacudida, soplido y hojas de la nariz | `Effects.shake`, vapor, 1 emisor | 2 studs, 1,6 s; 24 nubes y 60 hojas |
| 1,2 a 5 | Golpe | Polvo que corre | 3 `Beam` por lado | sale a 90 studs/s y gana 220 por segundo; 60 de fondo, 46 de alto, cresta de 14 |
| al pasar | Resto | Hojas junto al jugador | 1 emisor | 52/s durante 1,5 s, caen girando |
| al pasar + 4 | Salida | Luz de polvo | `AmbienceView.setLayer` | 65 % como mucho; entra en 1 s |

**Texto:** `ACHOO!`, `Hee hee! No harm done!`   **Momento para el sonido:** `Changed` con `ending = "Sneezed"`, más 1,2 s
**En `Low`:** el texto   **Con menos movimiento:** lo mismo
**Coste en el peor fotograma:** 78 partículas al pasar y 84 en la nariz un instante, 2 piezas, ninguna luz; sin `Flash`

Ni el velo ni la cresta tapan más que un destello (`EffectLooks.Flash.Opacity`); lo vigila `Config/Giant.spec`.

## Evidencia

Jugado en Studio el 2026-12-24, un jugador, con el atajo `Wake the next giant`. Capturas en
`D:\desa-studio-trabajo\tanda1\capturas\g1\`.

| Criterio | Qué se vio |
|---|---|
| T1.3, T1.6 | Uno solo, con un toque de `Q`, calmó al Toro en 25 s y cobró 150 monedas |
| T2.1 | El botón pasa de `Calm it!` a `Shhh...`, sin gastar carga; el personaje hace el gesto de calmar |
| T2.2 | 667 × 375 y ventana de 775: la barra no pisa nada. En la ventana pisaba el reloj de la noche: corregido |
| T3.1 | Pájaros, vapor, ojo que se abre poco a poco y se cierra según se le calma, luz de atardecer |
| T3.2 | En `Low` (el PC cargado bajó solo): ojo, puntos, luz y texto; ni hojas ni ola |
| T4.1 | La Tortuga estornuda y las hojas pasan por `Volcano`, a 1.785 studs, cuatro segundos después; el Cocodrilo, visto desde la plaza |
| T4.2 | La ola cruza dorada sin blanquear la pantalla, y ninguna hoja nace pegada a la cámara |

Q1 lo jugó con dos jugadores: los dos ven lo mismo y calmarlo entre dos funciona. La Tortuga despertó también sola, a su hora y sin
atajo, a las 19:02. Los seis, de frente y con los ojos abiertos, en `frente-*.jpg`: en el Cocodrilo, el Dragón, el Oso y la Salamandra
se pusieron abiertos con el módulo del juego, sin esperar a que despertaran.

**Sin ver:** ocho jugadores a la vez, y el aviso de quien carga. Los cubren pruebas, no una partida.
