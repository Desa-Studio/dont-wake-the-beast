# 002 · Dormir como un animal de verdad

| Campo | Valor |
|---|---|
| Fecha | 2026-12-19 |
| Estado | Borrador, pendiente de la aprobación del usuario |
| Cambia | D12, D30, D57, D99 y D107 de [decisions.md](decisions.md); «Animaciones» y los pasos 5 a 7 de «Cómo funciona» de [spec.md](spec.md); la columna «Duerme» del [bestiario](bestiario.md) |
| Al aprobarse | Su contenido pasa a `spec.md` (versión 4), sus decisiones se anotan desde D119 y este archivo se borra |

## Por qué

En la tercera puerta de la Snorehorn el usuario no aprobó cómo duerme, ni ella ni las demás:
«Tenemos que mejorar la manera y animaciones de sleep de las bestias, tienen que verse reales, las
que has recomendado hasta el momento no se ven naturales, sino animaciones sin sentido forzadas».

Acercarse a una bestia dormida es el corazón del juego: es como más tiempo se ve a cada bestia.
El criterio para todo lo que este documento no nombra: dormida, la bestia se tiene que poder
poner al lado de una foto del animal real en que se basa.

## Lo que decidió el usuario

| Decisión | Sus palabras | Fecha |
|---|---|---|
| La postura y las animaciones de dormir tienen que verse reales, en todas las bestias | La cita de arriba | 2026-12-19 |
| La referencia es el animal real de cada bestia | «Usa el animal real» | 2026-12-19 |
| La Snorehorn duerme sobre el vientre, como un jabalí | «1. Sobre el vientre», entre las tres posturas de la prueba [P5](trials/P5-dormir/P5-dormir.md) | 2026-12-19 |

La regla ya está en `creatures/rules.md`: «Dormir como un animal de verdad».

## Por qué hoy se ve forzado

- Cada pata es una sola pieza rígida que gira desde el hombro: no se dobla por el codo ni por la
  rodilla y no puede recogerse bajo el cuerpo.
- El cuerpo es rígido y se apoya en un punto, como un globo.
- La animación de dormir sube y baja a la bestia entera, cabecea y da un tirón de pata: los
  mismos gestos para todas, sin relación con el animal.
- Las posturas salían de cuatro moldes (D30) o de un chiste (la Snorehorn de bruces, D107).

## Lo que propone el constructor

El usuario lo corrige al revisar este documento.

- **Un cuerpo dormido propio.** Dormida, la bestia se dibuja con una malla esculpida entera en su
  postura real, no con las piezas que la animan despierta. Es lo que enseñó la prueba P5.
- **Respira cambiando de tamaño.** El cuerpo dormido se ensancha y sube un poco al inspirar,
  despacio, apoyado en el suelo. Nada más se mueve mientras duerme.
- **La burbuja del ronquido se queda** (D30), saliendo del hocico. Es lo único que no es de animal
  real; si el usuario la quiere fuera, es quitar una línea.
- **Sin tirones, cabeceos ni balanceos.** Desaparecen los gestos de `Sleep` de hoy.
- **`Stir` (inquieta) es la misma malla respirando más rápido y más corto.** El juego todavía no
  usa `Stir`; lo estrenará R002-T026. Un gesto más rico se diseña entonces, con una referencia.
- **Al despertar hay un cambio de malla.** Las piezas rígidas no llegan a la postura real, así que
  en el primer fotograma de `Awake` el juego esconde el cuerpo dormido y enseña las piezas,
  tumbadas como pueden, que se levantan. El cambio se cubre con el gesto con que empieza `Awake`.
  **Es la parte menos segura del diseño:** se prueba en Roblox antes de construir (P6) y el
  usuario la ve en la tercera puerta.
- **Cada bestia, su postura, de su animal.** La columna «Duerme» del bestiario deja los cuatro
  moldes y pasa a decir la postura y el animal que copia. De partida: Meadow Snoozer, en ovillo
  como un tejón; Dandy Dozer, acurrucada como el perro de la foto del usuario (su regla
  «Acurrucada es acurrucada de verdad» sigue en pie); Snorehorn, sobre el vientre; Thundernap,
  echada sobre el vientre como un bisonte. Cada una se enseña en su segunda puerta.
- **«Cuerpo serio, sueño gracioso» (D12) deja de valer** en su segunda mitad: el sueño es real.

## Objetivos

- Que la bestia dormida tenga las patas recogidas por sus articulaciones y el peso apoyado en el
  suelo, en la postura de su animal.
- Que respire despacio y que no haga nada más mientras duerme.
- Que la postura se escriba en la ficha y salga del generador, como todo lo demás.
- Que lo que el usuario aprueba dormida en la lámina sea lo que ve dormida en el juego.

## Fuera de alcance

- Cómo se mueve despierta: `Idle`, `Walk` y `Run` no cambian.
- Un despertar continuo, con las patas desdoblándose. Pide más articulaciones en las piezas
  (de 9 a unas 20 por bestia); queda como mejora si el cambio de malla no convence.
- Gestos dormida más allá de respirar: oreja, cola, cambio de postura.
- Mutaciones y tamaños (R002-T021 y R002-T022): siguen después; cada mutación tendrá también su
  cuerpo dormido.

## Qué sería un fracaso

- Una bestia dormida que parezca la de pie tumbada, o muerta.
- Una parte que flota, atraviesa a otra o se dobla al revés.
- Una respiración que se vea como un bote, o que haga crecer a ojos vista la cabeza o el cuerno.
- Un despertar en el que se note que una bestia sustituye a otra.
- Que la lámina y el juego no enseñen la misma postura.

## Restricciones

- Las de `spec.md`. Además, de la guía de ingeniería: transparencia 0 o 1 (no se puede fundir una
  malla con otra), un bucle por sistema que reutiliza sus tablas, nada creado en caliente.
- El juego anima como mucho las 40 criaturas más cercanas y cambia al nivel lejano a 60 studs.
- El techo de triángulos de la ficha vale también para la bestia dormida.
- La Snoozer y la Dandy Dozer siguen en el juego en vóxel hasta que se rehagan (D113).

## Enfoques considerados

1. **Un cuerpo dormido propio** (elegido por el constructor). La bestia dormida es una malla
   esculpida en su postura; respira por tamaño; al despertar se cambia por las piezas. Da las
   posturas de la prueba P5, y es lo más ligero: una bestia dormida pasa de 9 piezas a 1 o 2, y
   casi siempre están dormidas. A cambio hay una malla más por criatura que subir y un cambio de
   malla al despertar.
2. **Más articulaciones en las piezas.** Patas en dos o tres tramos y lomo en tres: las mismas
   piezas se tumban y se levantan sin cortes. Sube de 9 a unas 20 piezas por bestia (tope de D101
   y coste en un teléfono sin medir), añade uniones a la vista en codos y rodillas, y un cuerpo
   de piezas rígidas no apoya el peso como uno esculpido.
3. **Afinar los ángulos de hoy.** No llega: con una pata de una pieza no hay postura real.

## Cómo funciona

Lo que no aparece aquí queda como está en `spec.md`.

1. **Ficha.** Gana la postura de dormir de verdad:
   - Un **esqueleto de esculpir**, con más articulaciones que piezas tiene la bestia: codo y
     muñeca, rodilla y corvejón, cuello, y el lomo en tramos. Dice de qué tramo es cada volumen y
     dónde gira. Solo sirve para esculpir a la bestia dormida; el juego no lo ve.
   - La **postura**: cuánto gira cada articulación, sobre qué lado se echa y cuánto se asienta en
     el suelo. Va con una línea que dice qué animal y qué conducta copia.
   - Lo que hoy dice la ficha de dormir (`sleep` y `sleep_pose`) pasa a ser solo la postura de las
     piezas al empezar a levantarse.
   - El esqueleto de esculpir se escribe a mano en cada ficha y no depende de la forma del cuerpo:
     vale igual para un cuadrúpedo que para un reptante. Este trabajo lo estrena con cuadrúpedos,
     que son los únicos que tienen animaciones hoy; las otras formas lo usarán cuando lleguen.
2. **Esculpido dormida.** El generador esculpe a la bestia entera en esa postura, como una sola
   malla, y corta lo que queda bajo el suelo: así descansa sobre zonas planas. Sin los ojos (van
   cerrados). Lo que brilla sale como una malla aparte, porque en el juego es de neón.
3. **Dos tamaños de la misma malla.** La de cerca, con el techo de triángulos de la ficha; la de
   lejos, con el techo lejano de hoy. Sustituye a la malla lejana dormida de hoy, que salía de
   las piezas rígidas.
4. **Respiración.** Es un dato, no una animación de huesos: cuánto dura el ciclo, cuánto sube y
   cuánto se ensancha. De partida, los de la prueba P5: 4 s, 2,5 % más alta y 1,5 % más ancha,
   1,6 s inspirando y 2,4 s espirando. `Stir`: 1,6 s y la mitad de recorrido.
5. **Comprobaciones.** Dormida: nada bajo el suelo ni flotando, dentro del techo de triángulos, y
   la huella en el suelo anotada en la lámina. La identidad de la criatura incluye su postura.
6. **Lámina y GIF.** La lámina gana una fila con la bestia dormida (tres cuartos, de lado y desde
   arriba). La vuelta completa enseña el cuerpo dormido. `Sleep.gif` es la respiración. `Awake.gif`
   enseña el cambio de malla tal como lo hará el juego. La segunda puerta juzga también la
   postura dormida.
7. **Exportación.** El archivo que se sube lleva además el cuerpo dormido de cerca y, si algo
   brilla, su malla de brillo dormida. `assets.json` gana sus identificadores.

## En el juego

- **Dormida de cerca:** el cuerpo dormido (una pieza, o dos si algo brilla) en vez de las piezas.
  Respira: cada fotograma cambia su tamaño y lo recoloca para que siga apoyado en el suelo.
- **Dormida de lejos:** la malla lejana dormida, quieta, como hoy.
- **En brazos:** el mismo cuerpo dormido, quieto, como hoy es estática. En el corral no cambia
  nada: allí está despierta y quieta (D99).
- **Al despertar:** en el primer fotograma de `Awake` se esconde el cuerpo dormido y aparecen las
  piezas en su postura de levantarse. No hay fundido (transparencia 0 o 1).
- **La regla general:** el juego dibuja el cuerpo dormido siempre que hoy elegiría la animación de
  dormir, y las piezas en cualquier otro caso. Todo paso de una cosa a la otra es un cambio de
  malla. De dormida a despierta lo cubre `Awake`. De despierta a dormida (una bestia suelta que
  vuelve a dormirse) es un cambio seco, como hoy es una mezcla de 0,2 s; cubrirlo con un gesto de
  echarse queda fuera de alcance. Pasar de los brazos al corral no es un cambio: cada vista
  construye su dibujo.
- **Las dos formas conviven.** Una criatura sin cuerpo dormido (la Snoozer y la Dandy Dozer en
  vóxel, hasta que se rehagan) se sigue dibujando dormida como hoy, con sus piezas y su animación
  `Sleep`. Lo nuevo del tipo `Creature` es opcional y sus módulos no se tocan (D113).
- **Burbuja:** sale del punto del hocico de la postura dormida, como hoy.
- El tipo `Creature` gana el cuerpo dormido, su malla de brillo, la respiración y el punto del
  hocico dormida. `Sleep` y `Stir` dejan de ser animaciones de huesos.

## Orden del trabajo

1. **Prueba P6, en Roblox, con la Snorehorn de la prueba P5.** Tres preguntas antes de construir:
   - ¿Se ve bien la respiración por tamaño, de cerca y a la distancia de juego?
   - ¿Cuánto cuesta con 40 bestias respirando a la vez?
   - ¿Cómo se ve el cambio de malla al despertar, y qué gesto lo cubre mejor?
   Qué es pasar: a 12 studs no se nota que la cabeza o el cuerno crezcan ni que la punta de algo
   resbale por el suelo, y 40 bestias respirando añaden como mucho 0,5 ms por fotograma en este
   PC, medido como en la prueba P2 (que midió 1,20 ms para mover 600 piezas). Si no pasa, el
   constructor prueba antes la salida que cabe en este mismo enfoque: partir el cuerpo dormido en
   dos, un tronco que respira y el resto quieto. Si tampoco pasa, se detiene y se lo cuenta al
   usuario. Del despertar se le enseña un vídeo o GIF, salga como salga.
2. **El generador:** esqueleto de esculpir y postura en la ficha; esculpido dormida con el corte
   del suelo; mallas de cerca y de lejos; respiración; comprobaciones; lámina; exportación y
   módulos de datos.
3. **El juego:** dibujar el cuerpo dormido, respirar, cambiar al despertar, en brazos y en el
   corral.
4. **La Snorehorn:** su ficha con la postura 1, la postura dormida por su segunda puerta y la
   tercera puerta entera, con captura dentro del juego.
5. **La Snoozer y la Dandy Dozer** (R002-T044 y R002-T045) nacen ya con su cuerpo dormido.

## Lo que cambia en los documentos

- `spec.md`: «Animaciones», los pasos 5 a 7 de «Cómo funciona», «Qué produce».
- `decisions.md`: decisiones nuevas desde D119.
- `bestiario.md`: la columna «Duerme» y su leyenda.
- `creatures/README.md` y la skill `creature-generator`: la ficha, la lámina y las puertas.
- `plan-low-poly.md`, `tasks.json` y `tasks.md`: tareas nuevas antes de terminar R002-T024.

## Lo que queda al constructor

El formato exacto del esqueleto de esculpir y de la postura en la ficha (la prueba P5 tiene uno
que funciona: `rig.py` y `postures.py`), cómo se reparte el techo entre el cuerpo dormido y su
brillo, cómo se guarda la respiración, cómo recoloca el juego la malla al cambiarle el tamaño, la
postura de las piezas al levantarse y el gesto que cubre el cambio, y qué hacer con las
animaciones `Sleep` y `Stir` de huesos que ya no se usan.
