# 003 · Mapa vóxel: tierra de bestias gigantes

| Campo | Valor |
|---|---|
| Version | 2 |
| Date | 2026-12-22 |
| Status | Aprobada por el usuario el 2026-12-22 (versión 2) |
| Fuente | Conversación con el usuario del 2026-12-22 |
| Norma técnica | [Guía de ingeniería](../../docs/guia-de-ingenieria.md) |
| Decisiones | [decisions.md](decisions.md) |
| Imágenes | [concepto/](concepto/): maquetas de Blender que fijan forma, tema y cantidad de elementos. Las piezas finales se modelan aparte |

Medidas en studs. Un personaje mide unos 5 de alto. Los textos que ve el jugador van en inglés.

## Problema y resultado

El mapa funciona pero se ve vacío: corrales grises, una plaza sin nada encima y tres etapas llanas
con adornos sueltos. Además todo mide lo mismo de ancho, así que salir de casa no se nota.

Resultado: un mapa vóxel con tacos, muy detallado, con una base ancha y etapas más estrechas y
centradas. Cada zona se reconoce de un vistazo y cuenta lo mismo: esta es tierra de bestias
gigantes, y algunas siguen dormidas.

## Lo que pidió el usuario

- Vóxel, no low poly, con tacos de ladrillo de Roblox (muestra D de la lámina de detalle).
- Ancho grande solo en la base (corrales y plaza); las etapas, más estrechas y centradas.
- Etapas largas: 200 × 400 cada una.
- Mapa muy detallado, con muchos elementos; ninguna etapa plana ni vacía.
- Suelo por donde se camina llano, muy vestido, con el relieve a los lados.
- Tema: tierra de bestias gigantes (huesos, huevos, nidos, huellas, gigantes dormidos).
- En la plaza, exhibición de carros y mercado.
- Tras ver el primer concepto: un poco menos de elementos en las etapas (un poco, no mucho) y más
  variedad de gigantes y esqueletos, sin repetir animal entre zonas.

## Objetivos

1. Desde cualquier punto de una etapa, mirando a cualquier lado, se ven al menos una pieza grande y
   tres tipos de elemento pequeño.
2. Una captura sin interfaz basta para saber en qué zona está el jugador.
3. El paso de la base a Meadow se nota: el mapa se cierra y se cruza un portón.
4. El juego mantiene su ritmo: las pruebas de `tests/balance/` siguen dentro de sus ventanas.
5. El mapa cabe en el teléfono de gama baja que el equipo elija como referencia.

## No objetivos

- Rampas, puentes que se pisan o desniveles en la zona de juego.
- Funciones nuevas en la plaza: mercado y carros son para mirar.
- Cambiar las bestias (siguen en low poly, spec 002), los carros del juego o la interfaz.
- ~~Un cuarto bioma.~~ Sustituido por D33: el mapa tiene cinco etapas.

## Anti-objetivos (fallaría aunque se vea bien)

- Que una pieza esconda a una bestia dormida o atrape a un jugador o a un carro.
- Que el adorno se confunda con un obstáculo, o un obstáculo con un adorno.
- Que el teléfono baje de 30 fotogramas por segundo.
- Que las tres etapas parezcan la misma con otro color.

## Forma y medidas

```
        ┌──────────┐
        │  Canyon  │ 200 × 400
        ├──────────┤ portón
        │  Swamp   │ 200 × 400
        ├──────────┤ portón
        │  Meadow  │ 200 × 400
   ┌────┴──────────┴────┐ portón
   │ carros  plaza mercado│ 368 × 60
   ├──┬──┬──┬──┬──┬──┬──┤
   │  8 corrales 40 × 50  │ 368 × 50
   └──────────────────────┘
```

- La plaza sobresale 84 a cada lado de la boca de Meadow. En esos dos hombros van el mercado y los
  carros, contra un talud: no estorban el camino a casa.
- Los muros invisibles siguen la forma nueva, también en los dos escalones.
- Cada etapa se reparte a lo ancho:

| Franja | Dónde | Qué lleva |
|---|---|---|
| Campo | los 152 centrales | Bestias, obstáculos, camino, y elementos bajos, finos o altos |
| Margen | 24 a cada lado | Piezas grandes y sólidas que se rodean. Aquí no duerme ninguna bestia |
| Ladera | fuera del muro | Terrazas, bosque y gigantes. Solo para ver |

- El camino serpentea por el centro, de portón a portón, con 14 de ancho. Se camina igual de rápido
  dentro que fuera: guía la vista, no cambia el juego.

### Ajustes para conservar el balance

Al estrechar, los mismos obstáculos quedarían más del doble de juntos. Se ajustan para que un viaje
recto se cruce con tantos como hoy:

| Obstáculo | Swamp | Canyon |
|---|---|---|
| Barro | 16 → 7 | 8 → 4 |
| Rocas | — | 24 → 10 |
| Bestias salvajes | — | 4 con recorrido de 80 → 2 con recorrido de 70, al mismo paso |

Los baches ya cubren de lado a lado y no cambian de regla. El número de bestias por etapa tampoco
cambia. Son valores de partida. La simulación de balance no cuenta obstáculos, así que una prueba nueva
compara los cruces esperados con los de hoy, y el resultado se juega en las tres etapas.

## Base

### Corrales

Ocho parcelas iguales en forma; cambia el color de cada una (rojo, naranja, amarillo, verde,
turquesa, azul, morado, rosa) en tejado, felpudo, tablero y portón.

- Suelo de arena con paja donde duermen las bestias, y un felpudo con una huella en la zona de entrega.
- Valla de madera con remates de hueso a los lados y detrás.
- Entrada con dos colmillos pegados a las esquinas, que se curvan hacia dentro por encima de las
  cabezas. Hueco libre de 34: el carro aparcado queda a la izquierda y tiene que salir recto.
- El cartel del dueño cuelga entre los colmillos, por encima de las cabezas, con los mismos tres datos.
- Establo pequeño, bebedero, comedero y pacas en las esquinas del fondo, fuera del recorrido de las
  bestias y del sitio del carro.
- Placa de cobro dorada con forma de moneda.
- La caminadora y sus once aspectos no cambian.

### Plaza

- Losas de piedra con dos caminos de tierra: uno a lo largo de los corrales y otro a la boca de
  Meadow, con una huella gigante incrustada en el cruce.
- **Mercado**, en un hombro: cuatro puestos con toldo a rayas (comida para bestias, pociones, huevos
  y paja), barriles, cajas, sacos y pacas.
- **Exhibición de carros**, en el otro: los cinco carros sobre pedestales, cada uno con el rótulo del
  renacimiento que lo da (`Rebirth 2`, `Rebirth 4`…). Usa el aspecto real de cada carro.
- Farolas de hueso, arbustos con bayas y un nido con huevos gigantes a cada lado de la boca.
- **Telón de fondo:** detrás de los corrales, una tortuga gigante dormida con árboles en el caparazón.

## Portones

Un arco con farolillos colgando, de lado a lado de la etapa, distinto en cada una: dos colmillos de
mamut enfrentados (Meadow), un espinazo de serpiente (Swamp) y roca a franjas con fósiles (Canyon).
Va uno a la entrada de cada etapa, con el color de la zona a la que da paso. El de Meadow está siempre abierto.
En los de Swamp y Canyon, la barrera translúcida de hoy llena el arco para quien no los ha comprado.

## Las tres etapas

| | Meadow | Swamp | Canyon |
|---|---|---|---|
| Idea | El prado del gigante dormido | El pantano que mira | El cementerio del dragón |
| Luz | Mañana clara | Verde y brumosa, con brillos | Atardecer dorado |
| Colores | Verde vivo, camino claro, agua azul | Verde oliva, turquesa, violeta | Arcilla, crema, turquesa en los cristales |
| Gigante dormido | Toro cornudo con hierba en el lomo | Cocodrilo con musgo, tumbado en la orilla | Dragón con las alas plegadas, en su cueva del lado oeste |
| Pieza central, sobre el camino | Costillas de mamut | Cráneo de serpiente con ojos que brillan: se pasa por su boca | Huesos de una garra gigante: se pasa bajo los dedos |
| Otros huesos | Cráneo de mamut con colmillos, junto al muro | Espinazo de la serpiente, que entra y sale del suelo | Cráneo de tres cuernos medio enterrado, junto al muro, y fósiles en las paredes |
| Margen | Nidos con huevos, robles, rocas con musgo | Setas gigantes, árboles muertos con lianas | Chimeneas de roca a franjas, nidos, cristales |
| Suelo | Arroyo poco profundo, charcas con forma de huella, flores por colores, setas, troncos | Charcas turquesa con nenúfares y juncos, setas que brillan, barro con burbujas | Montones de huesos, cactus con flor, matas secas, marcas de garras |
| Aire | Nubes, mariposas | Luciérnagas, niebla baja | Polvo dorado |
| Ladera | Bosque de robles y pinos en terrazas | Bosque de setas y árboles caídos | Paredes de estratos con nidos y chimeneas |

- **Frost y Volcano** (D33) siguen a Canyon con las mismas medidas y reglas. Su concepto lo da la lámina de
  `mapgen`, porque el usuario no llegó a ver uno:

| | Frost | Volcano |
|---|---|---|
| Idea | La banquisa que respira | El corazón de la tierra |
| Luz | Atardecer azul y frío, con auroras verdes y violetas | Rojo y ceniza, con brillos de lava desde abajo |
| Colores | Nieve, azul hielo, turquesa; acentos violeta | Basalto, ceniza, obsidiana morada; acentos naranja |
| Gigante dormido | Oso polar enroscado, con nieve en el lomo | Salamandra negra con manchas que brillan, enroscada en su terraza |
| Pieza central, sobre el camino | Mandíbula de ballena: dos huesos que se cierran en punta sobre el camino | Alas de pterosaurio: los huesos de las dos alas abiertas forman el paso |
| Otros huesos | Cráneo y espinazo de la ballena, medio hundidos en el hielo, junto al muro | Cráneo con cresta del pterosaurio, junto al muro |
| Portón | Arco de hielo con carámbanos | Columnas de basalto con dintel de obsidiana y grietas de lava |
| Margen | Agujas de hielo, pinos nevados, iglús con huevos | Columnas de basalto, conos que humean, nidos con huevos de fuego |
| Suelo | Charcas heladas con grietas, montones de nieve, bayas azules, huellas | Ríos de lava decorativos pegados a los márgenes, grietas que brillan, flores de fuego, ceniza |
| Aire | Copos lentos y auroras | Ascuas |
| Ladera | Terrazas de hielo y nieve con pinos nevados | Terrazas de basalto con cascadas de lava; al fondo, el volcán cierra el mapa |

- **La lava es solo para ver:** ningún jugador puede creer que quema y rodearla. Va en los márgenes y las
  laderas, nunca en el camino, y no tiene regla.
- **Variedad:** ningún gigante, cráneo ni portón se repite entre zonas; cada uno es de un animal
  distinto. Los gigantes quedan enteros fuera de los 200 × 400 jugables; el dragón, en una
  cueva abierta en el lado oeste de Canyon, hacia su final (D37).
- **Carga:** entre un cuarto y un tercio menos de elementos que en el primer concepto. Entre dos piezas grandes
  queda siempre un tramo tranquilo, con suelo a la vista.
- **Agua:** arroyo y charcas quedan medio stud hundidos a la vista. No frenan ni quitan `Sleep`.
- **Obstáculos:** baches, barro, rocas y bestias salvajes conservan su regla y su zona. Cambian de
  aspecto, y cada tipo usa un color que ningún adorno repite.
- **Vida:** los gigantes respiran despacio y los farolillos se mecen. Todo ese movimiento se apaga con
  el ajuste de efectos.
- **La luz cambia** en unos dos segundos al cruzar un portón, solo para ese jugador.

## Reglas de las piezas

1. Un taco por stud, alineados en todo el mapa. Las piezas se giran en cuartos de vuelta.
2. En el campo, una pieza mide menos de 1,3 de alto, o menos de 1,5 de grueso, o empieza por encima de
   7. Es la regla actual contra esconder bestias (`DecorRules`). Las únicas excepciones son las
   piezas centrales y los otros huesos de la tabla.
3. Una pieza central deja un paso de 20 de ancho y 12 de alto, o más, y por debajo solo tapan sus
   patas. Ninguna bestia duerme a menos de 30 por delante ni por detrás de una pieza central
   o de un cráneo.
4. Las piezas sólidas tienen sitio fijo, lejos de las filas de baches. Las bestias, el barro, las
   rocas y las patrullas, que salen de la semilla, las evitan con 4 de separación.
5. Lo que es sólido lo pone el servidor y chocar con ello no quita `Sleep`. Lo demás lo dibuja cada
   cliente y no choca.
6. Ningún texto se modela: los rótulos son de Roblox.
7. Las piezas pequeñas de un mismo tipo comparten modelo; varían en giro, tamaño y color.

## Enfoques considerados (cómo se construye)

| Enfoque | A favor | En contra |
|---|---|---|
| **1. Piezas modeladas en Blender por código y subidas a Roblox; el juego las coloca (elegido)** | Detalle de verdad; cada modelo se carga una vez y se repite; las medidas siguen en `Config` | Hay que subir modelos, y cada subida es permanente |
| 2. Todo con bloques de Roblox | No se sube nada | Un roble de este detalle son cientos de bloques; el teléfono no lo aguanta |
| 3. El mapa entero como un solo modelo | Rápido de montar | Se pierde la semilla, los corrales por jugador y el recorte de `Canyon`; cada cambio obliga a subirlo todo |

El usuario dejó la técnica en manos del constructor. Se parte del método de `roblox-map-builder`
(piezas, revisión de cerca, límites estrictos) y del modo de llevar los tacos a Roblox del paquete
vóxel (color por vértice multiplicado por la textura del taco). El código de ambos se queda fuera del
repositorio; el nuestro es propio.

## Límites de rendimiento

Valores de partida, por medir:

- 250.000 triángulos de decorado a la vista en el peor punto; 60 modelos distintos en todo el mapa.
- 1.500 triángulos por pieza pequeña, 4.000 por árbol o roca, 15.000 por gigante o cráneo.
- El suelo son bloques de Roblox con el taco como material, no modelos.
- Si no cabe, se recorta en este orden: árboles de las filas traseras, flores y matas, animaciones,
  piezas del margen. Los gigantes, los portones y las piezas centrales se quedan.

## Orden de trabajo

1. **Prueba técnica:** una pieza con tacos subida al laboratorio, vista en Studio y medida. Si el taco
   no se ve bien sobre un modelo, se replantea la técnica antes de seguir.
2. **Forma nueva:** ancho, muros, obstáculos y balance, todavía con el aspecto de hoy.
3. **Base,** después **Meadow,** **Swamp** y **Canyon.** Cada zona pasa por dos revisiones del usuario:
   las piezas de cerca y la zona dentro del juego.
4. **Luz, movimiento y medida final** en teléfono.

## Aceptación

- **M01:** un jugador sale de su corral, cruza la plaza y entra en Meadow sin chocar con nada en línea
  recta desde ninguna de las ocho parcelas.
- **M02:** con 20 semillas, ninguna bestia, bache, barro ni roca cae dentro de una pieza sólida ni
  fuera de los 200 de ancho.
- **M03:** el quinto carro, cargado, va y vuelve de Canyon por el centro sin engancharse.
- **M04:** nadie sale del mapa por los escalones entre la plaza y Meadow.
- **M05:** con 20 semillas, toda bestia dormida se ve desde algún punto del camino a menos de 100.
- **M06:** quien no compró Swamp ve el portón cerrado, y quien lo compró lo cruza.
- **M07:** las pruebas de balance pasan en sus ventanas actuales, y los cruces esperados con cada
  obstáculo quedan a menos de un 20 % de los de hoy.
- **M08:** en el teléfono de referencia, el recorrido de los corrales al fondo de Canyon y vuelta se
  mantiene en 30 fotogramas por segundo o más.
- **M09:** el usuario aprueba cada zona vista dentro del juego.

## Relación con otras specs

- Cambia el ancho común de D78 y las cantidades de D80 (spec 001), y sustituye el aspecto de biomas,
  plaza y barreras de R001-T069.
- D17 pedía bloques con neón: el vóxel con tacos lo cumple; el neón queda en farolillos, setas,
  cristales y ojos.
- La rama parte de `noche-2026-12-22`, que todavía no está en `main`: esta spec se integra después de
  ella.

## Pendiente de personas

- El teléfono Android de referencia, que la spec 001 también espera. Hace falta para el paso 4 del
  orden de trabajo y para M08; hasta entonces los límites de rendimiento son una estimación.

## Lo que queda al constructor

- Posición exacta y número de cada pieza, dentro de las reglas de arriba.
- Paletas finales y variantes de cada modelo.
- Cómo se reparten los módulos, dentro de la guía de ingeniería.
- Los números de luz de cada zona, partiendo de los que fijó D115.
