# 002 · Generador de criaturas

| Campo | Valor |
|---|---|
| Version | 2 |
| Date | 2026-12-13 |
| Status | Aprobada por el usuario el 2026-12-13 |
| Fuente | Conversación con el usuario del 2026-12-13 y entrevista de 46 preguntas en tres rondas |
| Norma técnica | [Guía de ingeniería](../../docs/guia-de-ingenieria.md) |
| Decisiones | [decisions.md](decisions.md) (D01 a D102) |
| Tareas | [plan.md](plan.md), [tasks.json](tasks.json) (autoritativo) y [tasks.md](tasks.md) |
| Referencia de aspecto | Stud Voxel Pack de LihFolk, en `kit-folk/` (fuera de git); su auditoría está en [docs/kit-auditoria/03-modelos-de-bloques.md](../../docs/kit-auditoria/03-modelos-de-bloques.md) |

## Problema y resultado

Las bestias de Don't Wake the Beast! son hoy listas de cinco a siete cajas escritas en el código.
Se ven infantiles y todas se parecen. El usuario quiere bestias que impongan: acercarse a una
bestia dormida es el corazón del juego, y con cajas no funciona.

El Stud Voxel Pack demuestra el aspecto que se busca (sus jefes: anatomía esculpida, nada tierno),
pero no sirve tal cual: no genera nada solo, sus jefes pesan demasiado para decenas de bestias en
un teléfono y salen sin animaciones, sus criaturas ligeras son tiernas por diseño, y no trae
licencia.

Resultado: un generador propio de criaturas para Roblox y una skill que lo maneja. De la ficha de
una criatura salen su modelo, sus animaciones, las imágenes para revisarla y los archivos que el
juego necesita. Cada corrección del usuario queda escrita, así que el generador mejora con cada
criatura.

Éxito de la primera versión: la Meadow Snoozer, generada de principio a fin, aprobada por el
usuario en sus tres puertas y vista dormida dentro del juego sin pasar de su presupuesto.

## Lo que decidió el usuario

El detalle y el origen de cada una están en `decisions.md`.

**El generador**
- Es propio; el pack es solo referencia de técnica y de aspecto (D02). Va primero: el trabajo de
  bestias del juego espera (D03). Hace solo criaturas (D04).
- Se construye para este juego, pero general por diseño (D09). Lo maneja cualquier agente del
  equipo (D10), y mejora poco a poco con cada modelo (D08).
- Empieza con cuatro formas de cuerpo: cuadrúpedo, bípedo, reptante y masa sin patas (D26).
- Avanza por hitos de calidad, sin fecha. La fecha del lanzamiento se vuelve a planificar cuando
  las cuatro bestias de Meadow estén dentro del juego (D25).

**El aspecto**
- Vóxel de tacos en la línea de los jefes del pack; nada infantil. Las interfaces no cambian (D01).
- Una sola receta esculpida para todas; las pequeñas llevan menos ladrillos, no otro estilo (D11).
- Cuerpo serio, sueño gracioso (D12). La base puede ser cualquier criatura, no solo un animal
  real (D13).
- Un rasgo que brilla por bestia, más intenso cuanto más rara. Dormida, ojos cerrados; al
  despertar, ojos hundidos de un solo color brillante, con ceño, sin pupila ni destellos (D14, D38).
- Cuerpos de tonos naturales y algo apagados; el color vivo se reserva para el brillo (D37).
- Sin contorno negro, ni en el juego ni en las láminas (D36).
- Amenazante sí (colmillos, garras, púas, hueso a la vista); sangre, heridas y vísceras no (D28).
- La rareza se nota por el tamaño y por cuánto brilla, sin etiquetas ni auras (D31).
- Un tema por bioma: Meadow, pasto y madriguera; Swamp, anfibios, reptiles y barro; Canyon,
  acorazadas, roca y hueso; Legendary, las míticas (D27).

**Tamaño, mutaciones y variedad**
- La común del prado es algo menor que un personaje (D07). El tamaño crece con la rareza, hasta
  unas dos veces y media un personaje en las Legendary (D15).
- Tres tamaños por especie: pequeña (−20 %), normal y grande (+25 %). La grande pesa más, paga más
  y cuesta más llevarla; sus números se fijan en la spec del juego (D06, D16, D47).
- Los tamaños se hacen estirando el modelo (D32).
- Tres mutaciones: Golden, Crystal y Shadow. Cambian la paleta y añaden un rasgo de forma, y se
  ven con la bestia dormida (D17, D33).
- Sin variedad entre individuos en la primera versión (D48).

**Animaciones**
- Toda bestia tiene animación de dormida (D05). Son seis: `Sleep`, `Stir`, `Awake`, `Idle`, `Walk`
  y `Run` (D18, D39).
- Dormir: respira, ronca con una burbuja y a veces se sacude, en una de cuatro posturas (ovillo,
  panza arriba, cabeza sobre las patas, de pie). Sin «Zzz» (D30).
- En el corral las bestias están despiertas y caminan por todo el corral (D39).

**Rendimiento**
- Lo que pueda sobrecargar un dispositivo es un ajuste que se desactiva: «Beast effects» con Auto,
  High y Low. En Low se apagan partículas, halo del brillo y animación de las lejanas; el modelo es
  el mismo (D19, D29).
- Criterio mientras no haya teléfono real: Galaxy A06 simulado en Studio a 30 fotogramas por
  segundo con el peor caso a la vista (D35).

**Cómo se trabaja**
- El usuario pide una criatura de dos formas: pide ideas, o da una referencia completa (D41).
- El agente propone el bestiario de las 15 especies, una línea por criatura, y el usuario lo
  corrige (D23). Los nombres de hoy se quedan (D22). La primera es la Meadow Snoozer (D34).
- Tres puertas por criatura: la línea del bestiario, la silueta esculpida en gris y la versión con
  color y animaciones (D42). Solo el usuario aprueba (D21).
- Al usuario le llega la versión que el agente da por buena, junto a la anterior (D43): lámina con
  todas las vistas, un GIF por animación y un GIF dando la vuelta completa (D20, D40).
- Una corrección general se escribe como regla en la skill y se le enseña al usuario; una
  particular se queda en la ficha (D44). Se registra cuántas rondas necesita cada criatura; la
  meta es que cada una necesite menos (D45).
- Una criatura hasta aprobar la primera; después, hasta tres en paralelo (D46).
- Sin imágenes de concepto obligatorias: la silueta en gris hace ese papel (D49).
- El generador saca también un retrato por criatura y mutación (D50). El sonido queda fuera (D51).
- El contraste con el mundo de bloques lisos se acepta por ahora (D52).

**Permisos permanentes dentro de esta spec (D24)**
- Ejecutar Blender y el generador, hacer commits, integrar en `main`, subir modelos a Roblox y
  subir el plan a Linear, sin pedir permiso cada vez.
- Lo único que espera al usuario es la aprobación del aspecto en las tres puertas.

## Lo que decidió el constructor

El usuario lo corrige al revisar este documento.

- **Piezas rígidas (D65).** Una criatura es un conjunto de piezas rígidas, una por hueso, que el
  cliente mueve con los datos de cada animación. Sin piel y sin `Humanoid`: es la regla 1 de
  rendimiento de la guía.
- **Dos niveles de dibujo (D53).** De cerca, la criatura con sus piezas y su animación. De lejos o
  en Low, una sola pieza con la pose congelada. El peor caso son unas 120 bestias a la vista
  (cuatro corrales llenos de 30 más las del campo): con ocho piezas cada una no cabrían.
- **Presupuesto de partida (D54):** ocho piezas y 5.000 triángulos por criatura de cerca, una
  textura de taco de 512 px compartida por todas y el color en los vértices. La prueba P2 lo mide
  y lo fija.
- **La ficha es la verdad (D55).** Un archivo por criatura con medidas en studs, anatomía, paleta,
  huesos, postura de dormir y animaciones. Si hay imagen de referencia, el agente la lee y la
  traduce a la ficha; desde la primera puerta manda la ficha.
- **Comprobaciones antes de enseñar (D56).** El generador mide lo que se puede medir (altura
  frente al personaje, proporción cabeza/cuerpo, número de colores, triángulos, piezas) y no
  entrega una criatura que incumpla una regla de la skill.
- **Animaciones (D57).** `Stir` sustituye al giro de cuerpo entero de hoy. Todas se repiten en
  bucle salvo `Awake`, que suena una vez. El cambio entre dos se funde en 0,2 s.
- **Mutaciones (D58).** Piezas añadidas a la criatura base más un cambio de color hecho en el
  cliente. Si el tinte no funciona sobre el color de los vértices, P2 decide la alternativa.
- **Origen y cuerpo (D59).** El modelo nace centrado en el cuerpo del servidor y mirando al
  frente. El tamaño del cuerpo del servidor sale de la ficha, y con el tamaño (pequeña, normal,
  grande) se escalan juntos el dibujo y el cuerpo.
- **«Idéntica» (D60).** Una criatura aprobada es su rejilla de ladrillos y sus datos exportados.
  Si un cambio del generador los altera, es una regresión; cambiar de versión de Blender no lo es.
- **El dibujante del juego es de esta spec (D61).** El módulo de cliente que dibuja y anima las
  criaturas se escribe aquí, en Luau estricto, con pruebas y bajo `lune run tools/check`.
- **Subida a Roblox (D62).** La hace el agente por Open Cloud a la cuenta donde están los iconos,
  por tandas, cuando una criatura pasa su tercera puerta.
- **Sin código del pack (D63).** Todo se escribe desde cero; sus ejemplos se miran y no se
  redistribuyen.
- **Vive en este repositorio (D64).** Generador, fichas, skill y resultados aprobados. Las
  versiones intermedias se quedan fuera de git.

## Objetivos

- Generar una criatura completa desde su ficha con un solo comando, sin retoques a mano.
- El aspecto de los jefes del pack con un peso que quepa en un teléfono.
- Que el usuario juzgue cada criatura entera, por todos sus lados y en movimiento, antes de que
  entre en el juego.
- Que cada ronda de revisión deje el generador mejor para la criatura siguiente.

## Fuera de alcance

- Carros, obstáculos, edificios y decorado. Llevar el mundo al estilo de las bestias.
- Un visor interactivo en una página. Queda como mejora posterior.
- Generar con IA la malla final. La generación de Studio se probó el 2026-12-13: da piezas únicas
  sin huesos y de estilo poco controlable.
- Alas, tentáculos y varias cabezas en la primera versión. Llegan con las Legendary.
- El sonido, y las reglas del juego sobre el tamaño y el paseo por el corral (spec 001).

## Qué sería un fracaso

- Criaturas tiernas, de cabeza grande y ojos redondos.
- Criaturas que se ven bien en la lámina y no caben en el presupuesto, o que en el juego se ven
  distintas de la lámina.
- Un generador que exige retocar cada modelo a mano.
- Depender del pack para generar o para publicar.

## Restricciones

- Guía de ingeniería, «Rendimiento»: sin `Humanoid`, mallas y texturas reutilizadas, textura de
  512 px como máximo, transparencia 0 o 1, efectos cosméticos en el cliente.
- Presupuesto orientativo del dispositivo base: 1.000 llamadas de dibujo y 1.000.000 de triángulos
  para todo lo que se ve.
- Blender se ejecuta sin interfaz y con `--factory-startup`.
- Las mallas subidas a Roblox pasan por moderación.
- Este equipo tiene Blender 5.2 y Python con numpy y Pillow. No tiene ffmpeg.

## Enfoques considerados

1. **Capa fina sobre el pack.** Una skill con nuestras reglas que usa los guiones del pack. Lo más
   rápido; ata al juego a dos métodos que no encajan y a un paquete sin licencia.
2. **Generador propio.** Guiones nuestros, con el pack solo como referencia. Control total; tarda
   más en dar la primera bestia. **Elegido por el usuario.**
3. **Mixta.** Empezar sobre el pack y pasar a código propio lo que se quede corto. Era la
   recomendación del agente.

Sobre el calendario, el usuario eligió hacer primero el generador, frente a hacerlo en paralelo
con los sprints o hacer esperar solo al lanzamiento.

## Cómo funciona

1. **Petición.** El usuario pide ideas (el agente propone tres, una línea cada una) o da una
   referencia completa.
2. **Ficha y primera puerta.** El agente escribe la ficha y enseña la línea del bestiario: qué
   es, sus rasgos, qué brilla, cómo duerme y su tamaño.
3. **Esculpido y segunda puerta.** El generador modela la anatomía con volúmenes redondeados que
   se funden y la convierte en ladrillos sobre una rejilla. La resolución de la rejilla es el
   mando que cambia detalle por peso. El usuario ve la silueta en gris, por todos sus lados.
4. **Color y tacos.** Cada ladrillo toma un color de una paleta corta, con un papel fijo por tono
   (luces arriba, tono principal, lados, sombra debajo). Los tacos son una textura cuadrada sobre
   una sola rejilla continua.
5. **Piezas y huesos.** Cada ladrillo va al hueso que le toca y cada hueso sale como una pieza
   rígida, sin caras ocultas y con las coplanarias fundidas. Sale también la versión de una pieza.
6. **Animaciones.** Cada una es una función del tiempo que da el giro de cada hueso, a 30
   fotogramas por segundo, y se exporta como datos.
7. **Vista previa y tercera puerta.** Blender pinta la lámina, un GIF por animación y el de la
   vuelta completa, con una figura de tamaño de personaje al lado. Antes de enseñarla, el agente
   la revisa, corrige y repite.
8. **Exportación y subida.** Con la tercera puerta aprobada: mallas subidas a Roblox, módulos de
   datos de piezas y de animaciones, variantes de mutación y de tamaño, y el retrato.

## Qué produce

Por criatura aprobada: la ficha, la lámina, los GIF, el retrato, las mallas en Roblox y dos
módulos de datos. En el juego, el dibujante de criaturas del cliente sustituye a las listas de
cajas de hoy.

## La skill

Una skill del proyecto que dice al agente cómo atender una petición, escribir una ficha, correr el
generador, revisar una lámina y pasar las tres puertas, con las reglas de aspecto vigentes y la
lista de lo rechazado. Se escribe con `superpowers:writing-skills` y se prueba con casos.

## Primeros hitos

- **P1 · Blender en este equipo.** Un guion mínimo nuestro corre sin interfaz y pinta una imagen.
- **P2 · Camino a Roblox.** Un modelo de prueba de piezas rígidas, con color en los vértices y
  textura de tacos, subido a Roblox y animado desde el cliente. Mide el peor caso de 120 copias en
  el Galaxy A06 simulado, fija el presupuesto y decide las dudas de D54 y D58.
- **H1 · La Meadow Snoozer**, de principio a fin, aprobada en sus tres puertas y dentro del juego.
- **H2 · Las cuatro de Meadow**, con mutaciones y tamaños, dentro del juego.
- **H3 · Swamp, Canyon y Legendary** (once criaturas más).

## Efecto en la spec 001

Al aprobarse este diseño se anota en la spec 001:

- El trabajo de bestias queda en pausa. Los otros dos desarrolladores siguen con lo del sprint 5
  que no depende del aspecto. `main` está en `a3470f8`; R001-T105 (barro) tiene un commit sin
  revisar en su rama y R001-T064 (interfaz del carro) tiene cambios sin commit en su carpeta.
- D17 de la spec 001 cambia para las bestias. La interfaz no cambia.
- R001-T069 (aspecto de las once especies nuevas) se sustituye por los hitos de esta spec.
- Reglas nuevas del juego que nacen aquí: el tamaño como rasgo de la bestia, el paseo de las
  bestias por el corral, el ajuste «Beast effects» y quitar el «Zzz».

## Lo que queda al constructor

Nombres y rutas de los archivos, el formato exacto de la ficha, las fórmulas del esculpido, cómo
se reparten los ladrillos entre huesos, el formato de los módulos de datos, cómo se prueba el
generador y a qué distancia cambia el nivel de dibujo.
