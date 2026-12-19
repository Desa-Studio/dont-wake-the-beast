# 002 · Cambio de estilo: de vóxel de tacos a low poly

| Campo | Valor |
|---|---|
| Fecha | 2026-12-19 |
| Estado | Borrador, pendiente de la aprobación del usuario |
| Cambia | D01, D54, D60, D91 y D95 de [decisions.md](decisions.md); el apartado «El aspecto» y los pasos 3 a 5 de «Cómo funciona» de [spec.md](spec.md) |
| Al aprobarse | Su contenido pasa a `spec.md` (versión 3), sus decisiones se anotan desde D105 y este archivo se borra |

## Por qué

El usuario pidió ver la Snorehorn en cada estilo de diseño de Roblox y eligió el low poly. Su
motivo, con sus palabras: «el diseño es la mejor alternativa entre algo de "juego" y realista, es
como un punto medio».

De ahí sale el criterio para todo lo que este documento no nombra: la criatura tiene que leerse
como un animal de verdad (anatomía, proporciones y postura creíbles) dibujado con la economía de
un juego (caras planas a la vista, colores lisos, nada de textura). Ni un muñeco de bloques ni un
modelo realista.

## Lo que decidió el usuario

| Decisión | Sus palabras | Fecha |
|---|---|---|
| El estilo es low poly | «Low Poly» y el motivo de arriba | 2026-12-19 |
| La Snorehorn lleva la silueta C: joroba alta cubierta de púas cortas, barba y mechón en el pecho, cuartos traseros estrechos, colmillos más largos | «Silueta C» | 2026-12-19 |
| La Snorehorn va a unos 3.000 triángulos | «3mil triangulos» | 2026-12-19 |
| El cuerno de la Snorehorn es de ariete: nace de la frente, apunta hacia delante y sube en la punta | «2. de ariete» (el gancho anterior «se ve raro») | 2026-12-19 |

## Lo que propone el constructor

El usuario lo corrige al revisar este documento.

- **Es para todas las bestias.** D11 sigue en pie: una sola receta. La Meadow Snoozer y la Dandy
  Dozer, aprobadas en vóxel, se rehacen en low poly después de la Snorehorn y vuelven a pasar su
  segunda y su tercera puerta. Se le dijo al usuario y no lo corrigió.
- **Sin textura.** Un color liso por material de la ficha, guardado en los vértices. La textura de
  taco desaparece de las criaturas nuevas.
- **Caras planas a la vista.** Cada cara se ilumina entera con un solo tono, como en las láminas
  que eligió.
- **Presupuesto de triángulos por criatura, escrito en su ficha.** De partida: Common 2.000,
  Uncommon 2.500, Rare 3.000, Epic 4.000 y Legendary hasta 6.000. Tope de 8.000 de cerca y de
  1.000 en cada malla lejana. Sustituyen a los 16.000 y 2.500 de D91 y siguen sin medir en un
  teléfono.
- **La regla «Mucho detalle» se reescribe.** Nació cuando el detalle se medía en ladrillos. Pasa a
  decir que el detalle está en la silueta: púas, colmillos, pezuñas y articulaciones que se leen a
  la distancia de juego.
- **La Snorehorn duerme de bruces.** Con el cuerno de ariete, «con el cuerno clavado en la hierba»
  pide que baje la cabeza y deje la grupa algo levantada. Se afina al esculpirla; si no queda bien,
  el constructor le propone al usuario otra postura antes de la segunda puerta.

## Objetivos

- Que una criatura salga en low poly desde su ficha con las mismas órdenes y las mismas tres
  puertas de hoy.
- Que lo que el usuario aprueba en la lámina sea, triángulo por triángulo, lo que se sube a Roblox.
- La Snorehorn, con la silueta C y el cuerno de ariete, dentro del juego a unos 3.000 triángulos.
- La Snoozer y la Dandy Dozer rehechas en el mismo estilo.

## Fuera de alcance

- Cambiar cómo se anima: siguen las piezas rígidas movidas por el cliente (D65) y las seis
  animaciones.
- Cambiar las fichas en lo que no toca al estilo: volúmenes, huesos, materiales, posturas y
  bestiario se conservan.
- Mantener el generador de vóxel de tacos como segunda opción. Queda en el historial de git.
- Texturas pintadas, materiales PBR y piel con huesos.
- Mutaciones y tamaños (R002-T021 y R002-T022): siguen después, sin cambios de diseño. Una
  mutación sigue siendo una variante de la ficha con mallas propias (D96).

## Qué sería un fracaso

- Criaturas que parezcan armadas con bloques o con primitivas pegadas: es lo que el usuario
  descartó al elegir.
- Criaturas tan lisas que dejen de leerse como low poly.
- Que la pieza de una pata o de la cabeza enseñe un hueco al girar.
- Que la lámina aprobada y la malla subida no sean la misma.
- Que el juego deje de dibujar la Snoozer y la Dandy Dozer mientras se rehacen.

## Restricciones

- Las de `spec.md`: guía de ingeniería, Blender sin interfaz y con `--factory-startup`, sin
  `Humanoid`, transparencia 0 o 1.
- Hasta 9 huesos y 2 piezas que brillan por criatura (D101).
- Una malla de Roblox admite un número limitado de triángulos; el constructor lo comprueba en la
  documentación antes de fijar los topes.
- Cada subida a Roblox crea un recurso permanente.

## Enfoques considerados

1. **Suavizar y reducir con Blender.** El generador sigue esculpiendo la ficha sobre una rejilla
   fina. De cada pieza toma su cáscara, lleva sus vértices a la superficie lisa de los volúmenes y
   Blender la reduce a su parte del presupuesto de triángulos. Es lo que produjo las láminas que
   el usuario eligió, cambia una sola etapa del generador y usa un reductor probado. A cambio,
   Blender pasa a hacer falta para medir los triángulos, no solo para pintar y exportar.
   **Elegido por el constructor:** el usuario habla de resultados y deja el cómo.
2. **Reductor propio en Python.** Lo mismo, con la reducción escrita por nosotros. No depende de
   Blender para comprobar, pero es código delicado que habría que escribir y mantener, y su
   resultado no es el que el usuario vio.
3. **Una primitiva facetada por volumen.** Cada elipsoide o cápsula de la ficha sale como una
   forma de pocas caras, sin fundirse con las demás. Es lo más simple, pero pierde la anatomía
   fundida que el usuario eligió y cae en el primer fracaso de la lista.

## Cómo funciona

Lo que no aparece aquí queda como está en `spec.md`.

1. **Ficha.** Gana dos cosas y pierde una:
   - `triangles`: el presupuesto de la criatura de cerca. Es un techo: el reductor se queda en
     él o por debajo, y `check` falla si la criatura lo pasa o pasa el tope general. Los «unos
     3.000» de la Snorehorn son 3.000 como máximo.
   - Una cápsula puede afilarse: lleva un radio en cada extremo. Cuernos, púas, colmillos y orejas
     acaban en punta.
   - `studs_per_brick` deja de escribirse. La rejilla ya no se ve: su celda sale del tamaño de la
     criatura.
2. **Esculpido.** Igual que hoy, sobre una rejilla fina que solo sirve de andamio. De ella salen,
   como hoy, qué celda es de qué volumen, de qué material y de qué hueso.
3. **Piezas.** Una por hueso, con el mismo reparto de hoy: sus celdas, más las celdas ocultas
   dentro de la bola de su articulación. La pieza es una malla cerrada. Los vértices de su cara
   exterior se llevan a la superficie lisa de los volúmenes; los de los cortes interiores se
   quedan donde están, porque en reposo no se ven y al girar enseñan la bola.
4. **Reducción.** Blender reduce cada pieza a su parte del presupuesto, repartido según la
   superficie de cada una, y devuelve las mallas reducidas al generador. Las mallas salen con caras
   planas: cada cara con su propia normal y sus propios vértices.
   Sin Blender no hay mallas reducidas: `check`, `silhouette`, `preview`, `approve` y `export` lo
   piden y se niegan si falta. Las pruebas que lo usan se saltan cuando no está instalado, como
   hoy. La puerta del juego, `lune run tools/check`, no corre el generador y no cambia.
5. **Color.** Cada cara lleva el color principal de su material. Sin tonos de luz y sombra por
   ladrillo: la sombra la pone la luz del juego. Las piezas que brillan siguen siendo de un solo
   color y de neón.
6. **Malla lejana.** Como hoy, la criatura entera esculpida en su pose (dormida y de pie), con el
   mismo proceso y un presupuesto menor.
7. **Lámina y GIF.** Se pintan con las mallas reducidas, sin tacos. La silueta sigue en gris.
8. **Aprobación.** `approve` guarda también las mallas reducidas. `export` y `luau` trabajan con
   esas mallas guardadas, no con una reducción nueva.
9. **Identidad.** «La misma criatura» pasa a ser su ficha esculpida (rejilla fina, huesos,
   presupuesto y animaciones), no sus triángulos. Así, cambiar de versión de Blender sigue sin
   contar como regresión.
10. **Comprobaciones.** Las de triángulos usan el presupuesto y los topes nuevos. La de «al menos
    50 ladrillos» desaparece. Las de proporción (cabeza, ojos, brillo, tamaño, pies en el suelo)
    se miden sobre la rejilla fina, como hoy.

## En el juego

- El dibujante de criaturas deja de poner textura a una criatura que no la trae: su módulo de
  datos lleva `TextureId` vacío. El material sigue siendo `SmoothPlastic`.
- Nada más cambia: piezas, pivotes, animaciones, niveles de dibujo y nivel de brillo son los de
  hoy.

## La Snoozer y la Dandy Dozer mientras tanto

- Sus módulos de datos y sus recursos de Roblox no se tocan: el juego las sigue dibujando en vóxel
  hasta que su versión low poly pase la tercera puerta y se suba.
- En el generador quedan marcadas como aprobadas en el estilo anterior. `check --all` las nombra
  como pendientes de rehacer y no falla por ellas. `luau` se niega a reescribir su módulo de
  datos, que se queda como está, y las sigue listando en el índice.
- Al rehacerse, sus fichas conservan anatomía y postura. Lo que acababa en cilindro pasa a acabar
  en punta donde tenga sentido (las cerdas de la Snoozer, la cornamenta de la Dandy Dozer).
- Los recursos de vóxel ya subidos se quedan en la cuenta, sin usar.

## Orden del trabajo

1. **Prueba corta con la Snorehorn.** Una pata y la cabeza reducidas, subidas al laboratorio y
   giradas en Studio. Responde a tres dudas antes de construir el resto: si la unión entre piezas
   se ve limpia en reposo y al girar, si Roblox respeta las caras planas y el color de los
   vértices sin textura, y cuánto tarda la reducción.
   Si alguna de las tres sale mal, el constructor se detiene y se lo cuenta al usuario con lo que
   vio. No cambia de enfoque por su cuenta, y el paso 2 no empieza hasta que la prueba pase.
2. **El generador en low poly**, con sus pruebas: ficha, piezas lisas, reducción, malla lejana,
   comprobaciones, identidad, lámina, exportación y módulos de datos.
3. **El juego** dibuja una criatura sin textura.
4. **La Snorehorn**, con la silueta C y el cuerno de ariete: segunda puerta, tercera puerta,
   subida y dentro del juego.
5. **La Snoozer y la Dandy Dozer** en low poly, con sus puertas.
6. Sigue el plan de S3 donde estaba: Thundernap, mutaciones, tamaños y Meadow entero en el juego.

## De dónde sale la silueta C

Lo que el usuario eligió son dos láminas, guardadas con los guiones que las hicieron en
[trials/P4-low-poly/](trials/P4-low-poly/):

- `lowpoly_proposals.png`, fila C: la silueta. Sus volúmenes están en la función `design_c` de
  `lowpoly_proposals.py`.
- `horn_options.png`, fila 2: el cuerno de ariete. Su recorrido está en la entrada `h2` de
  `horn_options.py`.

La ficha de la Snorehorn se escribe desde esos números, sobre `creatures/fichas/meadow_rare.toml`.
Los guiones son de exploración: sirven de referencia y no entran en el generador. El usuario
vuelve a juzgar la silueta en su segunda puerta.

## Lo que cambia en los documentos

- `spec.md`: «El aspecto», los pasos 3 a 5 de «Cómo funciona», el presupuesto y la referencia de
  aspecto. El Stud Voxel Pack deja de ser la referencia.
- `decisions.md`: decisiones nuevas desde D105 para el estilo, el motivo, el alcance, los
  presupuestos, la ficha, la identidad y la transición de las dos criaturas aprobadas.
- `creatures/rules.md`: «Estilo» y «Mucho detalle». «Nada de aspecto de mob de Minecraft» y
  «Acurrucada es acurrucada de verdad» se quedan.
- `creatures/README.md` y la skill `creature-generator`: lo que dicen de ladrillos y tacos.
- `bestiario.md`: la línea de la Snorehorn (silueta C, cuerno de ariete, duerme de bruces).
- `plan-s3.md`, `tasks.json` y `tasks.md`: las tareas nuevas, delante de las que quedan de S3.

## Lo que queda al constructor

El tamaño de la celda de la rejilla, cómo se reparte el presupuesto entre piezas, los ajustes del
reductor, cómo se protege el borde de una pieza al reducirla, el formato en que se guardan las
mallas reducidas, el nombre de las claves nuevas de la ficha, cómo se marca una criatura aprobada
en el estilo anterior y qué hacer con el código de tacos que ya no se usa.
