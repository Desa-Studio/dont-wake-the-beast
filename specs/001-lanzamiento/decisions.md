# 001 · Decisiones

La numeración `Dnn` empieza en este repositorio y es compartida por todas sus specs. Todas son del
2026-12-11.

- **D01 a D16** las tomó el usuario con sus palabras, en la conversación o en la entrevista.
- **D17 a D30** son propuestas del agente que el usuario aprobó en la entrevista: respondió «sí a
  todas» a la primera ronda y fijó que toda pregunta que no corrigiera quedaba aprobada. La
  pregunta de origen va entre paréntesis (`Q1` a `Q44`).
- **D31** reúne los ajustes del agente tras la revisión independiente. El usuario los aprobó con la
  spec el 2026-12-11.
- **D32 a D35** son decisiones de constructor tomadas al escribir el plan.
- **D36 a D41** quedan reservadas para las seis pruebas técnicas del sprint 1, y **D43** para las
  dos pruebas de recursos de R001-T009.
- **D42** fija el kit de recursos de terceros tras su auditoría.
- **D44** la tomó el usuario el 2026-12-12.

La versión 1 de esta spec, con el viaje en carro desde el primer minuto, no llegó a aprobarse. Esta
lista la sustituye entera.

## D01 · Juego nuevo, tres personas, tres semanas

«Abandonamos el desarrollo de Build An AI Lab. Esta nueva idea será desarrollada por 3 personas
para un lanzamiento en 3 semanas».

- **Regla:** este es el juego del estudio. Éxito: al menos 1.000 jugadores simultáneos cada día y
  buenos ingresos en Robux.
- **Coste si es un error:** el trabajo del juego anterior queda en su repositorio, sin tocar.

## D02 · Los carros se tiran a pie

Elegido frente a conducir un vehículo.

- **Regla:** el carro se mueve con los controles normales del personaje.
- **Coste si es un error:** añadir conducción reescribe la entrada y el movimiento.

## D03 · Otro jugador solo atrapa lo que se te escapa

Elegido frente a no interferir nada y a poder despertar la carga ajena.

- **Regla:** nadie toca la carga de otro. Una bestia que escapa queda suelta unos segundos y
  cualquiera la puede capturar.
- **Coste si es un error:** permitir más interferencia exige diseñar defensas y zonas seguras.

## D04 · Repositorio desde cero

Tomada tras la auditoría del juego anterior: ningún archivo en modo estricto, sin linter ni
formato, nunca publicado.

- **Regla:** del juego anterior entra solo el diseño de la validación de acciones, reescrito.
- **Coste si es un error:** ninguno; el código anterior sigue disponible para consulta.

## D05 · Plan por sprints, uno por funcionalidad

- **Regla:** cada sprint entrega una funcionalidad. Sus tareas cubren planificar, construir y
  probar, con buenas prácticas de Luau.
- **Coste si es un error:** ninguno técnico; cambia solo la forma del plan.

## D06 · La guía de ingeniería es la base técnica

`docs/guia-de-ingenieria.md` sale de seis informes de investigación y tres pasadas de verificación.

- **Regla:** el código cumple la guía. Sus elecciones «por probar» se resuelven en el sprint 1 y
  cada resultado se anota como una decisión nueva.
- **Coste si es un error:** una regla de la guía se cambia con una decisión; el código escrito bajo
  la regla vieja se adapta en una tarea propia.

## D07 · Los tres desarrollan con asistencia de IA

«Cada uno desarrollará mediante asistencia de IA, usando skills, mcps, herramientas, etc. que
definamos antes del desarrollo».

- **Regla:** el kit de trabajo con IA se define en el sprint 1, antes del código del juego, y es
  el mismo para los tres. Mundo, bestias e interfaz se generan desde código y configuración.
- **Coste si es un error:** si alguien modela o dibuja, sus piezas sustituyen a las generadas sin
  cambiar reglas ni servicios.

## D08 · Grupo, organización y calendario

- **Regla:** el juego se publica bajo el grupo del estudio. El repositorio vive en la organización
  del estudio en GitHub. El usuario crea el universo de pruebas. El equipo trabaja todos los días
  hasta el 1 de enero. El teléfono Android de referencia está por definir.
- **Coste si es un error:** mover el juego a otro dueño cambia claves e identificadores, no código.

## D09 · Se empieza cargando en brazos (Q4)

«La primer interacción será sin carro. La idea es que el jugador capture y lleve cargando a la
base».

- **Regla:** el jugador nuevo captura y lleva la bestia en brazos. Los carros se ganan después.
- **Coste si es un error:** dar un carro inicial es una entrada de configuración.

## D10 · El `Speed` se entrena en una caminadora propia (Q4, Q29)

«Cada jugador tendrá su caminadora en frente de su corral, la caminadora también mejora con los
rebirth».

- **Regla:** una caminadora por jugador, frente a su corral, que solo él usa. Su nivel es el
  número de renacimientos del jugador.
- **Coste si es un error:** pasar a caminadoras compartidas cambia el mapa y añade reglas de turno.

## D11 · Diez renacimientos y cinco carros (Q16)

«10 renacimientos y 5 vehículos, cada dos renacimientos se obtiene una carreta».

- **Regla:** carros en los renacimientos 2, 4, 6, 8 y 10.
- **Coste si es un error:** renacimientos y carros son filas de datos.

## D12 · Corrales en fila, con cartel (Q25)

«No quiero que sean ranchos, sino corrales y ya, cada corral de un jugador al lado de otro corral
con un cartel o identificador del jugador».

- **Regla:** ocho corrales uno junto a otro; cada uno con el cartel de su dueño.
- **Coste si es un error:** la distribución es configuración del mundo.

## D13 · Biomas consecutivos (Q27)

«Las zonas de los mapas deben ser consecutivas, seguida una de la otra».

- **Regla:** `Meadow`, `Swamp` y `Canyon` en línea. Volver de uno cruza los anteriores.
- **Coste si es un error:** reordenar biomas regenera el mundo; no toca reglas.

## D14 · Cobro a mano con monedas dibujadas limitadas (Q24)

«Puede ser que hayas generado 10k de valor en monedas, pero no tendrás renderizadas 10k monedas».

- **Regla:** las monedas se cobran pisando una placa. Se dibujan 20 como máximo y un rótulo
  muestra el total.
- **Coste si es un error:** el tope es un número de configuración del cliente.

## D15 · Escalera de `Speed`; monedas solo x2 (Q34, Q41)

«Pase x2 speed debe ser consecutivo»; «Monedas no tendrá escalera, solo será x2».

- **Regla:** `Speed` x2, x4, x8 y x16, cada escalón con el anterior ya comprado. Un único pase
  `2x Coins`.
- **Coste si es un error:** añadir o quitar escalones es configuración de la tienda.

## D16 · El juego se llama Don't Wake the Beast! (Q40)

«Don't Wake the Beast! suena mejor, una categoría más abierta ya que no será como tal de
brainrots».

- **Regla:** ese es el título. Las criaturas son «bestias», diseños propios. La carpeta del
  proyecto es `dont-wake-the-beast` (Q42).
- **Coste si es un error:** el título es un valor de configuración y la página del juego.

## D17 · Identidad: dueño de un corral, cómico, de bloques con neón (Q1, Q2, Q3, Q7, Q8)

- **Regla:** el jugador es el dueño de un corral de bestias raras. Público de 9 a 14 años, en
  teléfono, en sesiones de 10 a 20 min. Tono cómico y luminoso. Estilo de bloques con acentos de
  neón. Cámara y control normales, con `Sprint`, `Calm` y `Capture` como botones propios.
- **Coste si es un error:** el tono y el estilo afectan a modelos, sonidos y textos, no a reglas.

## D18 · La barra `Sleep` es la regla del viaje, y perder es perder (Q6, Q12, Q19)

- **Regla:** la barra baja con el tiempo y con los tropiezos, también a pie; saltar con carga quita
  `Sleep`. En brazos se lleva una bestia, y con la barra a cero se escapa. Una bestia que escapa se
  pierde entera, salvo la del tutorial.
- **Coste si es un error:** las reglas son funciones puras con sus números en configuración.

## D19 · `Speed`, peso e indicador (Q11, Q18, Q20, Q23)

- **Regla:** el peso de la carga frena al jugador, más cuanto más rara la bestia. En un carro el
  peso se suma y cuenta la mitad. Cada bestia dormida muestra si el jugador llega bien, va justo o
  no puede. `Speed` crece a los miles; la velocidad real tiene un tope cercano al triple.
- **Coste si es un error:** la curva y los umbrales son configuración.

## D20 · Las monedas compran mejoras sin azar (Q14)

- **Regla:** `Pen`, `Feeder`, `Calm Kit`, `Soft Grip`, `Cage`, `Suspension`, biomas,
  `Energy Drink` y reparación al instante. `Speed` se gana solo entrenando. Como se venden
  paquetes de monedas, nada comprable con monedas tiene un resultado al azar.
- **Coste si es un error:** añadir un objeto es una entrada de configuración; añadir uno con azar
  exige la pantalla de probabilidades y la consulta de política por jugador.

## D21 · Qué reinicia y qué conserva un renacimiento (Q15, Q21)

- **Regla:** reinicia `Speed`, monedas y mejoras compradas con monedas, salvo `Pen`. Conserva
  bestias, capacidad del corral, colección, carros, biomas y compras de Robux. Primer renacimiento
  hacia el minuto 15 y segundo hacia el 40.
- **Coste si es un error:** la lista de lo que se reinicia vive en una función pura con su prueba.

## D22 · Huecos y jaula de cada carro (Q13, Q22)

- **Regla:** de 2 a 6 huecos y de 100 a 300 de vida. La jaula aguanta a una bestia despierta
  mientras tenga vida.
- **Coste si es un error:** son datos por carro.

## D23 · Bestias sueltas, ayuda con `Calm` y legendaria (Q30, Q31, Q32)

- **Regla:** una bestia suelta dura 10 s y la captura quien tenga los brazos libres o un hueco.
  Un jugador puede gastar su `Calm` en la carga de otro. Cada 10 a 15 min aparece una bestia
  `Legendary` anunciada a todo el servidor.
- **Coste si es un error:** cada una se quita sin tocar las demás.

## D24 · Servidores de ocho y biomas por monedas (Q28, Q33)

- **Regla:** ocho jugadores por servidor. Los biomas se abren con monedas, sin pedir
  renacimientos.
- **Coste si es un error:** son valores de configuración.

## D25 · Tienda del lanzamiento (Q34, Q35)

- **Regla:** escalera de `Speed`, `2x Coins`, `Auto Collect`, `VIP`, paquetes de monedas,
  `Calm Refill`, `Instant Repair` y `Second Chance`. No se venden renacimientos. `Second Chance` se
  ofrece solo al perder una bestia `Rare` o superior, o con mutación, una vez por viaje.
- **Coste si es un error:** cada producto es una entrada de configuración y su manejador.

## D26 · Inactividad, regreso, recompensas diarias e idioma (Q36, Q37, Q38, Q39)

- **Regla:** se puede entrenar sin atender. Sin conexión el corral acumula hasta 2 h y el `Speed`
  no crece. Las recompensas diarias quedan fuera del lanzamiento. Inglés, con traducción automática
  a español y portugués.
- **Coste si es un error:** son reglas independientes entre sí.

## D27 · La primera sesión (Q17)

- **Regla:** seis pasos: capturar, llevar al corral, cobrar y subir a la caminadora, entrenar,
  traer una bestia más rara con `Calm`, comprar una mejora.
- **Coste si es un error:** el tutorial es una máquina de estados que escucha al resto.

## D28 · Siete sprints, fecha fija y orden de recorte (Q43, Q44)

- **Regla:** siete sprints de tres días. La fecha se mantiene y sale alcance en este orden: bestia
  `Legendary`, colección, pase `VIP`, bioma `Canyon`, y los carros cuarto y quinto junto con los
  renacimientos 7 a 10. El control del viaje al cerrar el sprint 2 gasta un día como máximo.
- **Coste si es un error:** si el usuario prefiere mover la fecha, el orden de recorte deja de
  aplicarse.

## D29 · Detalles que fijó el agente

Presentados al usuario al cerrar la entrevista, sin corrección.

- **Regla:** no se entrena con carga. `Second Chance` devuelve la carga dormida con `Sleep` a 50.
  Dos cargas de `Calm` al empezar, que se rellenan en el corral. Doce especies en cuatro rarezas
  más tres `Legendary`. Mutaciones al 5 %, 1 % y 0,2 %. Corral de 10 a 30. La capacidad del corral
  se conserva al renacer. El escape abre una ventana de 5 s, ampliable a 30 s mientras se resuelve
  la compra, y un recibo tardío se guarda para el siguiente escape.
- **Coste si es un error:** son valores de configuración, salvo la ventana de escape, que si se
  quita obliga a retirar `Second Chance`.

## D30 · El final del juego (Q16)

- **Regla:** décimo renacimiento, quinto carro y colección completa.
- **Coste si es un error:** ampliar el final es añadir filas de datos.

## D31 · Ajustes tras la revisión del diseño

Decisiones del agente al incorporar la revisión independiente de la versión 2. El usuario las
recibió con la spec y las aprobó el 2026-12-11; la primera corrige una regla que él había aprobado
antes.

- **Regla:** quien pierde una bestia no puede capturarla mientras está
  suelta. Sin esta regla, al escaparse de los brazos el dueño la recuperaba en segundo y medio y
  «perder es perder» (D18) dejaba de cumplirse. Sustituye al «tú incluido» de la propuesta
  original de D03.
- **Regla:** llegar con `Sprint` impide capturar esa bestia a ese jugador durante 10 s, en vez de
  hacerla desaparecer para todos. Los jugadores no chocan entre sí ni con carros ajenos.
- **Regla:** un viaje va de la primera bestia cargada a la carga vacía. En la zona de entrega del
  corral propio las barras se detienen. Con el carro fuera, los brazos no cargan.
- **Regla:** renacer borra todo el saldo de monedas, también las compradas, con aviso previo. Los
  escalones de `Speed` son productos guardados en el perfil. La colección se completa con las doce
  especies.
- **Regla:** el control del sprint 2 se juega en `Meadow` con baches y un `Speed` fijado por
  configuración. Las piezas base de la interfaz salen del sprint 1 ya con acabado.
- **Coste si es un error:** cada una es una regla aislada en `Rules` o un valor de configuración.

## D32 · Hasta el sprint 6, todo escape suelta la carga al instante

Decisión de constructor al escribir el plan. La ventana de escape existe para proteger la compra
de `Second Chance`, y la tienda llega en el sprint 6.

- **Regla:** del sprint 2 al 5 no hay ventana: la carga queda suelta en cuanto escapa. La ventana
  y `Second Chance` entran con R001-T077.
- **Coste si es un error:** adelantar la ventana es mover una tarea, sin tocar el resto del viaje.

## D33 · Cada sprint abre con su plan detallado y sus contratos

Decisión de constructor, que aplica D05.

- **Regla:** del sprint 2 al 7, la primera tarea escribe `plan-s<N>.md` con los pasos de cada
  tarea, y la segunda fija los contratos: acciones de red, claves de estado, tipos y esqueletos de
  módulo. Las demás tareas del sprint dependen de los contratos.
- **Coste si es un error:** sin contratos, las tres líneas se pisan los mismos archivos.

## D34 · Cada prueba técnica deja su resultado en un archivo

Decisión de constructor.

- **Regla:** cada prueba anota qué se corrió, la salida real y la decisión en
  `specs/001-lanzamiento/trials/Dnn-*.md`. R001-T021 pasa esos resultados a este registro y a la
  tabla de elecciones de la guía.
- **Coste si es un error:** ninguno; es un lugar donde escribir.

## D35 · Reparto por sprint de las piezas que la spec no situaba

Decisión de constructor.

- **Regla:** las cuatro especies de `Meadow` y la ayuda con `Calm` van en el sprint 2; las
  mutaciones, en el 3; el carro se concede en el 4 y se juega en el 5.
- **Coste si es un error:** mover una de estas piezas es mover una tarea.

## D42 · Kit de recursos de terceros

Decisión del agente tras auditar los paquetes de FOLK REPO que el usuario eligió y descargó
(`docs/kit-auditoria/`). Precisa D07.

- **Regla:** se usan el vault LihFolk V2 (2.5.0) como base de conocimiento, las caminadoras, el
  paquete de modelos y el constructor de mapas, con las condiciones de
  `docs/kit-auditoria/README.md`. Los paquetes viven fuera del historial de git y su código Luau
  es referencia que se reescribe. La interfaz la fija D44. Las reglas, el mundo jugable y la interfaz salen de código;
  los modelos salen de las skills de Blender y se suben a Roblox bajo el grupo. El usuario informó
  el 2026-12-11 de que el estudio tiene autorización del autor para compartir las skills; los tres
  usan la copia auditada de `kit-folk/`.
- **Coste si es un error:** quitar un paquete deja sin su fuente a los modelos que dependían de
  él; el código del juego no depende de ninguno.

## D44 · La interfaz se construye sobre Stud UI Clean, sin react-lua

Decisión del usuario el 2026-12-12: «Stud UI Clean como base, sin react-lua». Sustituye la elección
de interfaz de la guía y la parte de interfaz de D42.

- **Regla:** las piezas base de la interfaz son un porte de Stud UI Clean (licencia MIT) a nuestro
  estándar: modo estricto, archivos pequeños, nombres en inglés, actualización por datos mediante
  asas tipadas, un único bucle de animación, foco de mando y limpieza de recursos. Las texturas y
  los iconos son copias propias subidas bajo el grupo. El juego no depende de ninguna librería de
  interfaz. Los efectos por rareza de Toybox sirven de referencia.
- **Coste si es un error:** las pantallas dependen de las piezas, no del kit de origen; cambiar de
  enfoque reescribe `UI/Primitives` y deja intactos el estado y los controladores.
