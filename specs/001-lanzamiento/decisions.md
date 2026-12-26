# 001 · Decisiones

La numeración `Dnn` empieza en este repositorio y es compartida por todas sus specs. D01 a D35 son
del 2026-12-11.

- **D01 a D16** las tomó el usuario con sus palabras, en la conversación o en la entrevista.
- **D17 a D30** son propuestas del agente que el usuario aprobó en la entrevista: respondió «sí a
  todas» a la primera ronda y fijó que toda pregunta que no corrigiera quedaba aprobada. La
  pregunta de origen va entre paréntesis (`Q1` a `Q44`).
- **D31** reúne los ajustes del agente tras la revisión independiente. El usuario los aprobó con la
  spec el 2026-12-11.
- **D32 a D35** son decisiones de constructor tomadas al escribir el plan.
- **D36 a D41** recogen las seis pruebas técnicas del sprint 1, corridas el 2026-12-12. Cada una
  remite a su informe en `trials/`. **D43** queda reservada para las dos pruebas de recursos de
  R001-T009.
- **D42** fija el kit de recursos de terceros tras su auditoría.
- **D44** y **D51** las tomó el usuario el 2026-12-12.
- **D45 a D50 y D52** reúnen las decisiones que el agente tomó al ejecutar el sprint 1, sacadas
  del registro de ejecución y agrupadas por tema. Solo quedan las que siguen obligando. D52 lleva
  además dos reglas del usuario, marcadas como suyas.
- **D53 a D57** quedan reservadas para las decisiones de constructor que propone
  [plan-s2.md](plan-s2.md#decisiones-propuestas); cada una la escribe aquí la tarea que la
  implementa.
- **D56** la escribe R001-T028 (2026-12-13): reaparición por punto, con id nuevo.
- **D57** la escribe R001-T030 (2026-12-13): el vigía de movimiento bajo Server Authority.
- **D58** la tomó el usuario el 2026-12-13, al responder las preguntas del plan del sprint 2.
- **D59** sale de la revisión con contexto limpio de R001-T027, el 2026-12-13.
- **D60** sale de la revisión de R001-T029 (2026-12-13).
- **D61** sale de un defecto visto en Studio con R001-T099 (2026-12-13): las acciones del juego
  las crea el servidor.
- **D62 a D67** son decisiones de constructor del plan del sprint 3
  ([plan-s3.md](plan-s3.md#decisiones-de-este-plan)), escritas con él en R001-T034 (2026-12-13):
  cobro en la placa, monedas sin cobrar, perfil versión 2, mejoras, corral lleno y mutaciones.
- **D68** sale de la revisión con contexto limpio del plan del sprint 3 (2026-12-13): plazos de
  carga y mensajes de fin de sesión por causa. Su texto nuevo espera el visto bueno del usuario.
- **D69** sale de R001-T040 (2026-12-13): la banda de neón que distingue a una bestia mutada.
  Espera el visto bueno visual del usuario.
- **D70** sale de la revisión de R001-T038 (2026-12-13): qué tiempo devuelve un Calm cancelado
  cuando varias causas detienen la misma barra. Precisa D59.
- **D71 a D75** son decisiones de constructor del plan del sprint 4
  ([plan-s4.md](plan-s4.md#decisiones-de-este-plan)), escritas con él en R001-T045 (2026-12-13):
  entrenamiento, caminadora y bebida, renacimiento, perfil versión 3 y guardado agrupado.
- **D76** sale de R001-T054 (2026-12-13): cuándo coloca `Characters.place` un personaje con
  `Movement.teleport` y cuándo con `PivotTo`. Precisa D57.
- **D77 a D82** son decisiones de constructor del plan del sprint 5
  ([plan-s5.md](plan-s5.md#decisiones-de-este-plan)), escritas con él en R001-T058 (2026-12-13):
  carro, biomas y barreras, perfil versión 4, obstáculos, especies y `Legendary`, y ritmo.
- **D83** sale de la spec 002 (2026-12-13): el usuario abre el generador de criaturas y pone en
  pausa el trabajo de bestias de esta spec. Modifica D17.
- **D85 a D94** son decisiones provisionales del plan del sprint 6
  ([plan-s6.md](plan-s6.md#decisiones-de-este-plan)), tomadas de noche el 2026-12-22 sin el usuario
  (R001-T071): tienda, recibos, pases, precios, ventana de escape, tutorial, analítica, perfil
  versión 5, compras de prueba y reparto. Esperan su visto bueno.
- **D95 a D107** son decisiones provisionales del plan del sprint 7
  ([plan-s7.md](plan-s7.md#decisiones-de-este-plan)), tomadas de noche el 2026-12-22 sin el usuario
  (R001-T085): colección, tamaños, perfil versión 6, ajustes, corral vivo, brazos, sin Zzz, sonido,
  teclas, medidas, tope de paquetes, repaso de pantallas y reparto. Esperan su visto bueno.
- **D108** sale de R001-T107 (2026-12-22), provisional, tomada de noche sin el usuario: cómo se mide
  que el 10.º renacimiento tarda más que el 9.º. Precisa D82.
- **D112** sale de R001-T070 (2026-12-22), provisional, tomada de noche sin el usuario: el carro
  atraviesa a las bestias dormidas y vender con el corral lleno pide dos pulsaciones. Precisa D77
  y D66.
- **D117** sale de R001-T089 (2026-12-22), provisional: balance final. Sustituye a D108 y precisa D82.
- **D118** sale de R001-T121 (2026-12-22), provisional: andando también se baja de la caminadora. Precisa D71.
- **D119** sale de R001-T094 (2026-12-22), provisional: las pestañas, las tarjetas y el premio del panel de colección salen de `Config`. Precisa D95.
- **D120** sale de R001-T110 (2026-12-22), provisional: los ajustes se guardan con el perfil, sin pedir un guardado propio. Precisa D98.
- **D122**, **D123** y **D124** salen de R001-T120 (2026-12-23), provisionales: etiquetas de tamaño, el hueco de una grande en brazos y carro,
  y la marca de peso que cuenta la carga.
- **D121** sale de R001-T092 (2026-12-23), provisional: cómo entra y sale el foco, y una tecla de menú también en el
  teclado. Precisa D103.
- **D125** sale de R001-T093 (2026-12-23), provisional: un salto que ningún paso explica no entrega ni repara la jaula. Precisa D57.
- **D126** la escribe R001-T095 (2026-12-23), provisional: cómo se ven las ventanas y sus cinco estados.
- **D127** sale de R001-T116 (2026-12-23), provisional: qué manda en la pantalla cuando varias cosas quieren el mismo sitio, y
  qué se avisa. Precisa D89 y D106.
- **D128** sale de R001-T090 (2026-12-23), provisional: cada bestia conserva su hueco del corral, y de lejos se anima un
  fotograma sí y otro no. Precisa D99 y D104.
- **D129** la escribe R001-T122 (2026-12-23), provisional: tienda, colección y ajustes con los estados de D126, y un guardado que falla
  no hace fallar lo que ya se hizo.
- **D136** la escribe R001-T097 (2026-12-23), provisional: tres rarezas del viaje que se quedan. Salta D130 a D135, que son de la spec 002.
- **D139** y **D140** son del usuario (2026-12-23): `Speed` hasta x256 con los precios en Robux, y la tabla de líderes. Amplían D15 y cambian
  D86 y D88. Saltan D137 y D138, que son de la spec 002.
- **D141** es del usuario (2026-12-23): el juego sale con el mapa nuevo.
- **D142** (2026-12-23), decisión de constructor: un producto que no sirve paga monedas según su precio. Cambia D86, D105 y D139.
- **D144** (2026-12-25), del orquestador con la autonomía que le dio el usuario: el primer `Second Chance` es gratis y la oferta no mete
  prisa. Cambia D89, los 5 s de «Escape» y E18.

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

## D36 · Se quedan Rojo 7.7.1 y Wally 0.3.2

Resultado de la prueba técnica de R001-T002, el 2026-12-12:
[trials/D36-rojo-y-wally.md](trials/D36-rojo-y-wally.md).

- **Regla:** Rojo 7.7.1 construye el juego y el proyecto de pruebas con archivos `.luau`. Wally
  0.3.2 instala los paquetes, con `wally.lock` en git, y luau-lsp 1.70.1 resuelve sus tipos por
  el mapa de fuentes de Rojo: un error sembrado sobre un `Trove` dio el tipo real, no `any`.
  pesde no entra. Las versiones de Jest instaladas en esta prueba las cambia D38, y el origen de
  las definiciones de Roblox para el analizador lo fija D37.
- **Coste si es un error:** pasar a pesde, que instala del mismo registro; el código no cambia.

## D37 · La puerta y el editor usan el analizador de tipos nuevo

Resultado de la prueba técnica de R001-T005, el 2026-12-12:
[trials/D37-analizador-de-tipos.md](trials/D37-analizador-de-tipos.md). La descarga de las
definiciones la autorizó el usuario ese mismo día.

- **Regla:** `luau-lsp analyze` corre con `LuauSolverV2` activado en `.luau-analyze.json`, sobre
  `src`, `tests` y `tools`. Con él el repositorio da cero errores y ningún falso positivo obliga a
  usar `any`; los cinco defectos sembrados (formato, linter, tipos, arquitectura, prueba rota)
  fallan cada uno en su paso de `tools/check`.
- **Regla:** la configuración congelada se tipa con campos `read`, y un diccionario se declara con
  su tipo y se congela en una sentencia aparte. El analizador antiguo rechaza `read`, así que no
  conviven.
- **Regla:** las definiciones `globalTypes.d.luau` de luau-lsp, con la etiqueta de la versión que
  fija `rokit.toml`, están en `types/` (hasta el 2026-12-26 se descargaban; BA-D06). Los tipos de Lune salen de
  `lune setup`, que cada máquina corre una vez. El editor activa el mismo analizador en
  `.vscode/settings.json` (R001-T008).
- **Coste si es un error:** volver al antiguo (`--flag:LuauSolverV2=false`) obliga a quitar los
  `read` de toda la configuración.

## D38 · Pruebas con `roblox/jest` 3.21.0 y `jest-roblox` en Studio oculto

Resultado de la prueba técnica de R001-T003, el 2026-12-12:
[trials/D38-jest-roblox.md](trials/D38-jest-roblox.md). El usuario eligió ese día el paquete de
Jest y subió el criterio de tiempo de 15 s a 30 s.

- **Regla:** Jest-Lua es `roblox/jest` y `roblox/jest-globals` 3.21.0. `jsdotlua/jest` 3.10.0
  queda descartado: devuelve el resultado al revés (`TestScheduler.lua`, línea 434) y la puerta
  daría verde con pruebas rotas.
- **Regla:** la puerta corre `jest-roblox` 0.4.12 con el backend `studio-cli`, que abre Studio
  oculto; Studio tiene que estar instalado y con la sesión iniciada. Diez corridas seguidas dieron
  el mismo resultado, entre 19,2 y 22,3 s, de los que unos 16,5 s son el arranque de Studio. El
  criterio es 30 s por corrida.
- **Coste si es un error:** cambiar el comando de pruebas en `tools/check`. La reserva, un script
  `runCLI` propio, paga el mismo arranque con Studio cerrado.

## D39 · Se publica con `tools/publish` por la API de Assets

Resultado de la prueba técnica de R001-T006, el 2026-12-12:
[trials/D39-publicacion-open-cloud.md](trials/D39-publicacion-open-cloud.md).

- **Regla:** se publica con `lune run tools/publish -- <staging|production>`. El script sube el
  lugar con `PATCH /assets/v1/assets/{lugar}` y espera a que termine la operación, con una clave
  de usuario limitada a la experiencia y con el permiso `universe:publish`. El permiso
  `universe-places:write` solo guarda una versión sin publicarla.
- **Regla:** antes de publicar se cierra el lugar en Studio. Con el lugar abierto, la operación
  falló con «Server is busy»; cerrado, el mismo comando publicó la versión 4. Lo apoya un solo
  caso, y el script avisa de ello cuando el servidor responde así.
- **Regla:** la publicación manual desde Studio queda como reserva. El flujo `publish` de GitHub
  no se ha ejecutado todavía.
- **Coste si es un error:** publicar a mano desde Studio mientras se arregla el script.

## D40 · Server Authority para todo el proyecto

Decisión del desarrollador que hizo la prueba técnica de R001-T013, el 2026-12-12:
[trials/D40-server-authority.md](trials/D40-server-authority.md). Faltan las confirmaciones de los
otros dos desarrolladores; R001-T014 ya se construyó sobre ella.

- **Regla:** `default.project.json` activa en `Workspace` `AuthorityMode = Server`,
  `NextGenerationReplication`, `PlayerScriptsUseInputActionSystem`, `SignalBehavior = Deferred`,
  `UseFixedSimulation` y `StreamingEnabled`. El servidor simula y el cliente predice.
- **Regla:** la lógica que afecta a la simulación (peso, sueño de la bestia) va en un
  `ModuleScript` compartido atado con `RunService:BindToSimulation`, y la entrada se lee del Input
  Action System.
- **Probado:** en Studio, con 4G simulado (unos 116 ms) y 3G (371 ms), la caja en brazos y el carro
  de prueba recorrieron la pista sin un solo salto, también a velocidad x1,4. Las tres trampas del
  cliente (triplicar `WalkSpeed`, escribir su posición 40 studs más allá, darse 150 studs/s) no
  movieron al personaje en el servidor; en el modo de reserva las dos primeras pasaron. El
  desarrollador recorrió la pista publicada en su teléfono y la dio por buena («Estuvo bien»), sin
  cifras, modelo ni capturas.
- **Sin probar:** varios jugadores, el teléfono de referencia de gama baja y el carro del juego con
  su lógica propia. Se revisa si la prueba de rendimiento con varios jugadores del sprint 3 muestra
  saltos.
- **Coste si es un error:** rehacer el movimiento sobre el modo de reserva (el cliente mueve, el
  servidor vigila, reglas R-MOV del informe 04) y escribir la vigilancia que hoy hace el motor.

## D41 · ProfileStore guarda en `PlayerProfiles` con la clave `Player_<UserId>`

Resultado de la prueba técnica de R001-T017, jugada por el usuario (el desarrollador de D40) en el lugar publicado entre
las 01:00 y las 01:05 UTC del 2026-12-13: [trials/D41-profilestore.md](trials/D41-profilestore.md).
El usuario confirmó el 2026-12-12 el almacén, la clave y el texto de sesión terminada.

- **Regla:** el guardado es ProfileStore, copiado en `vendor/` del commit `45c9847` (2025-07-31),
  con el almacén `PlayerProfiles` y la clave `Player_<UserId>`. Lo añadido al perfil se guarda al
  terminar la sesión del perfil; el cierre del servidor lo hace el `BindToClose` del propio
  ProfileStore. Al jugador expulsado se le muestra «Your session on this server ended. Your
  progress is safe. Please rejoin.». (Modificada por D68: ese texto queda para el cierre del
  servidor; cuando otro servidor toma el perfil, el mensaje es otro.)
- **Probado:** salir y volver, la misma cuenta en dos dispositivos y un reinicio de servidores. El
  usuario informó «Listo, los tres recorridos funcionaron»; la entrada leída después por Open
  Cloud tenía 9 bestias, la sesión liberada y la etiqueta `UserIds` del jugador.
- **Sin ver:** los conteos de cada recorrido, qué mensaje leyó el dispositivo expulsado y por qué
  el almacén cuenta tres sesiones donde los recorridos piden al menos cuatro.
- **Coste si es un error:** cambiar el almacén o la clave deja atrás lo guardado; se cambia antes
  de la primera publicación en producción o con una migración de datos.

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

## D45 · Qué analiza la puerta y qué vigila `tools/arch`

Decisión del agente al ejecutar el sprint 1 (registro de ejecución). Reúne lo decidido en
R001-T004, R001-T005, R001-T007 y R001-T017 y en la revisión final de las herramientas.

- **Regla:** el mapa de fuentes del análisis sale de `test.project.json`, que resuelve también
  `tests/`. El paso de pruebas de `tools/check` corre además `lune run tools/tests/arch.test`, la
  suite de los scripts de `tools/`, y acepta `--backend` para la integración continua.
- **Regla:** las reglas de `tools/arch` viven en `tools/lib/`, para que su prueba las importe sin
  ejecutar el programa. En `Services`, `Controllers` y `CrossCutting` un módulo no importa a otro
  del mismo nivel; en las capas 0 a 3 y en `UI` y `State` sí puede. Un `require` que no se
  resuelve a un archivo del repositorio es una infracción, y un `local` que no es una ruta
  estática no sirve de alias para un `require`.
- **Regla:** texto vetado en `Rules` y `Config`: `os.clock`, `os.time`, `os.date`, `tick()`,
  `time()`, `DateTime.now`, `math.random`, `math.randomseed`, `Random.new()` sin semilla, `Instance.new`,
  `task.wait`, `task.delay`, `task.spawn`, `task.defer`, `game` y `workspace`.
- **Regla:** tres reglas más: `placement` (todo archivo de `src/` es un `.luau` dentro de una
  carpeta con capa), `game-project` (`default.project.json` no monta `tests/` ni `DevPackages` ni
  activa `LoadStringEnabled`) y `dev-tools` (`Config/DevTools` nombra solo el universo de pruebas
  de `docs/entorno.md`, que no puede ser el de producción).
- **Regla:** el hook de git (`core.hooksPath`) se activa al integrar en `main`. Antes bloquearía los
  commits de las sesiones que trabajan en `main`, donde `tools/check` aún no existe.
- **Coste si es un error:** una regla de más bloquea código válido hasta que se ajusta su lista en
  `tools/lib/`; una de menos deja pasar lo que la guía prohíbe.

## D46 · Configuración de las pruebas y proyecto de pruebas

Decisión del agente al ejecutar el sprint 1 (registro de ejecución). Reúne lo decidido en
R001-T003, R001-T006, R001-T007, R001-T014 y R001-T018.

- **Regla:** `jest.config.luau` declara un proyecto en línea con
  `include = { "tests/**/*.spec.luau" }`. `jest-roblox` 0.4.12 no acepta un proyecto que apunte a
  `ReplicatedStorage/Tests`.
- **Regla:** `test.project.json` activa `LoadStringEnabled` en `ServerScriptService`, porque la
  ejecución de Luau de Open Cloud no trae `loadstring` y Jest lo necesita. El juego no lo lleva
  (D45).
- **Regla (2026-12-23):** la suite usa `jest.project.json`, que es `test.project.json` sin los dos
  `Main`. Con ellos, el servidor del juego corría dentro de las pruebas y sus bestias, de semilla al
  azar, hacían caer a ratos `Arrivals.spec`. `test.project.json` queda para jugar en Studio y para el
  mapa de fuentes del análisis de tipos.
- **Regla:** de los ajustes de Server Authority, `test.project.json` lleva solo
  `SignalBehavior = Deferred` y `StreamingEnabled`. Con `AuthorityMode = Server`, o con los otros tres ajustes,
  `jest-roblox` termina con «ExecuteRunModeAsync ended the test session early». El modo exacto del
  juego se prueba jugando en Studio.
- **Regla:** las pruebas de entrada disparan `InputAction` reales con un `InputBinding` de tipo
  `Scriptable`. `GetConnections` no existe en el lugar de pruebas, así que el cableado de eventos
  de la interfaz se prueba espiando `trove:Connect` y `Layers.wire`.
- **Regla:** las pruebas de los scripts de `tools/` viven en `tools/tests/cases/` y corren en la
  suite `arch.test`.
- **Coste si es un error:** las pruebas no corren en el modo exacto del juego ni prueban que el
  motor dispare los eventos; lo cubre la partida en Studio de cada tarea.

## D47 · Arranque, sesiones y guardado en el servidor

Decisión del agente al ejecutar el sprint 1 (registro de ejecución). Reúne lo decidido en
R001-T010, R001-T014, R001-T015, R001-T017 y R001-T019 y en sus revisiones.

- **Regla:** `Types/Context.luau` declara un tipo de interfaz por módulo y cada módulo se
  comprueba contra el suyo al devolverse, para que la capa 0 no importe `Services`. Los tipos del
  cliente van en `Types/ClientContext.luau`. `Types/Packages.luau` reexporta los tipos de Signal y
  Trove desde `Packages._Index`, con su versión en la ruta.
- **Regla:** `Lifecycle.run(modules, deps)` recibe las dependencias del motor (reloj, red,
  fotograma, almacén). Cada `Main` pasa el registro tipado que espera y `Lifecycle.run` lo
  comprueba antes de `init`.
- **Regla:** `PlayerSession.markReady` es el único que pasa una sesión a lista, y solo desde
  `loading`. `PlayerSession.observe` entrega también las sesiones que ya estaban abiertas.
- **Regla:** la librería Signal llama primero a la conexión más nueva, así que un módulo puede
  enterarse de una sesión antes que su dueño. Las consultas por sesión crean lo que falta
  (`World.plotOf` asigna la parcela) y no pisan lo que otro ya puso (`Movement` guarda
  `factors[session] or 1`). Nota (R001-T106): por el mismo orden, la caminadora oye
  `CharacterAdded` después de `Movement`; por eso `Movement` da al personaje nuevo el factor de
  `MovementRules` en vez del 0 de la cinta, aunque la caminadora aún no lo haya bajado.
- **Regla:** guardado: la plantilla trae `createdAt = 0`, que `ProfileRules.markCreated` rellena
  con la hora de creación del almacén; se migra y después se llama a `Reconcile`; `migrate`
  trabaja sobre una copia y solo la vuelca si termina; la carga se intenta tres veces, 60 s cada
  una, antes de expulsar (Modificada por D68: 90 s por intento y 5 s entre dos que fallan al
  momento); `vendor/` queda fuera del análisis de tipos. La entrega al corral guarda
  en el acto con `Persistence.saveNow` (Modificada por D75: con `Persistence.saveSoon`).
- **Regla:** `Services/DevTools` es un servicio más de `Main`, apagado (`deps.devTools == nil`)
  fuera de Studio y del universo de pruebas. No guarda por su cuenta y escribe `profile.beasts`
  directamente: es un atajo de ensayo, no una regla del perfil.
- **Hueco conocido:** entre el fin de la sesión del perfil y la salida del jugador la sesión sigue
  lista, y lo que un servicio escriba en ese instante no se guarda.
- **Coste si es un error:** cada función pública se declara dos veces, en su módulo y en
  `Context.luau`; al subir Signal o Trove la puerta falla en `Types/Packages.luau` hasta tocarlo.

## D48 · Red: acciones, rechazos, `opId` y estado hacia el cliente

Decisión del agente al ejecutar el sprint 1 (registro de ejecución). Reúne lo decidido en
R001-T011, R001-T012, R001-T019 y R001-T020.

- **Regla:** el transporte llega por `deps` (`ServerDeps.net`, `ClientDeps.net`) y sus tipos viven
  en `Types/Context.luau`. Los remotos cuelgan del `ModuleScript` `Net`. Todo valor del cliente se
  tipa `unknown` hasta validarlo.
- **Regla:** además de los códigos de rechazo de la guía están `in_progress` (el mismo `opId`
  mientras su primera ejecución sigue en curso), `too_soon` (terminar una captura antes de
  tiempo; la captura sigue) y `no_capture`. `server_error` también se recuerda por `opId`. Sin
  sesión, o con la sesión cerrándose, se responde `not_ready` tras comprobar la forma y antes del
  límite de frecuencia.
- **Regla:** el cliente usa un `opId` nuevo en cada reintento, porque el servidor repite la primera
  respuesta, `too_soon` incluido. La espera de captura cuenta desde el `ok` de `CaptureStart`, y
  un `too_soon` se reintenta una vez.
- **Regla:** `PlayerStateSync` es un módulo de ciclo de vida en `Infra` con un único `Heartbeat`
  que vacía los cambios; tras `ready`, el primer envío es la instantánea completa. El mensaje es
  `{ values, cleared }`; un valor igual no cuenta como cambio y una tabla cuenta siempre. Si el
  envío lanza, el mensaje se descarta y se cuenta `send_failed`: ese jugador queda atrasado en
  esa clave hasta el siguiente cambio. (Modificado por R001-T103: si el envío lanza, cada clave
  va en un mensaje propio; las que fallan siguen marcadas como cambiadas y se reintentan en cada
  envío siguiente; `send_failed` y su aviso cuentan una vez por racha de fallos.)
- **Regla:** en el cliente, `useClientState(key, onChange)` devuelve una conexión; no hay
  componentes de react-lua (D44).
- **Coste si es un error:** un código de rechazo de más se quita con una línea y su prueba; cerrar
  el hueco de `send_failed` pide guardar las claves no entregadas (cerrado por R001-T103).

## D49 · Mundo, movimiento y bestias

Decisión del agente al ejecutar el sprint 1 (registro de ejecución). Reúne lo decidido en
R001-T014, R001-T015, R001-T016, R001-T019 y R001-T020.

- **Regla:** la velocidad del personaje la fija el servidor en el `Humanoid`, fuera de la
  simulación, y el cliente la predice sin saltos (D40 lo vio a x1,4). Es una excepción a la regla
  de D40 de pasar por `BindToSimulation`: no se mueve ni se marca como fallo. Las teclas son datos de
  `Config/Input`. El `InputContext` lo crea el cliente y el servidor no lo ve: si una tarea
  necesita la entrada dentro de la simulación, el servidor crea el `InputContext` bajo cada
  `Player`.
- **Regla:** ningún `ProximityPrompt` usa una tecla de `Config/Input`, porque en rango se la quita
  a la acción. El de `DevTools` usa `B` y `DPadUp`.
- **Regla:** la fila de parcelas va sobre X con el frente en z = 0; la plaza y los biomas siguen
  hacia z negativo, y `biome().start` es la distancia desde el frente de la fila.
  `WorldLayout.plot` da también `penSize` y `treadmillSize`, y corral, zona de entrega y
  caminadora son fracciones de la parcela. Una prueba exige `Game.MaxPlayers <= World.PlotCount`;
  una parcela no se reasigna al liberarse.
- **Regla:** `meadow_common` («Meadow Snoozer») tiene valores provisionales hasta el balance del
  sprint 2. `canCapture` comprueba en el orden `too_far`, `no_room`, `not_available`, `noticed`,
  `lost_it`. `BeastFsm` tiene `Penned` sin salidas, y el evento de captura sale del estado de la
  bestia, de modo que una bestia suelta se vuelve a capturar.
- **Regla:** el modelo de una bestia lleva la etiqueta `Beast` y los atributos `BeastId`,
  `Species` y `State`. Cargada, sigue en el mundo con el atributo `Carrier` (el `UserId` de quien
  la lleva), sin colisión y con `ModelStreamingMode = Persistent`; sale del mundo al entregarse.
  Si el jugador sale, la carga queda suelta en el suelo donde estaba.
- **Coste si es un error:** una corrección visible al cambiar la velocidad con latencia alta, y una
  lectura de entrada en el servidor que siempre da falso si se olvida quién crea el
  `InputContext`. Lo demás son datos o funciones de un solo módulo.

## D50 · Cliente e interfaz

Decisión del agente al ejecutar el sprint 1 (registro de ejecución). Reúne lo decidido en
R001-T018 y R001-T020 y en sus revisiones.

- **Regla:** la escala de la interfaz no baja de 0,8 y el área táctil mínima es de 56 px de
  referencia, 44,8 px reales; el kit bajaba a 0,52. Ventanas y avisos van dentro de
  `CoreUISafeInsets`, con tamaño relativo y un máximo.
- **Regla:** `Motion.start` devuelve la función que para el bucle; cada pieza libera sus propios
  registros de giro y pulso.
- **Regla:** el cliente dibuja sus propios bloques de cada bestia y oculta en local el `Body` del
  servidor; un modelo sin `Body` no se dibuja ni se captura. `BeastBlocks` vive dentro de
  `Controllers/BeastView/`, y `Carry` lo usa por `ctx.BeastView.buildDrawing`.
- **Regla:** el botón `Capture` pasa por `Input.bindButton`: toque, `E` y `ButtonX` llegan por el
  mismo camino. El botón deja libre el de salto de Roblox. `Input.release` crea un `InputBinding`
  `Scriptable` nuevo en cada llamada, porque uno reutilizado no soltaba la acción; no se sabe por
  qué. (Sustituida por D61: `Input.release` ya no escribe el estado del motor.)
- **Coste si es un error:** dos copias de cada bestia por cliente, y una interfaz que ocupa más en
  un teléfono pequeño.

## D51 · Solo horizontal

Decisión del usuario el 2026-12-12: «Solo horizontal».

- **Regla:** el juego no gira a vertical en el teléfono. `default.project.json` fija
  `StarterGui.ScreenOrientation = LandscapeSensor`. Las pantallas se diseñan y se prueban solo en
  horizontal; las capturas en vertical que pedía R001-T018 no aplican.
- **Coste si es un error:** admitir vertical obliga a recolocar todas las pantallas y a probarlas en
  las dos orientaciones.

## D52 · Integración continua, publicación, claves y ramas

Decisión del agente al ejecutar el sprint 1 (registro de ejecución). Reúne lo decidido en
R001-T006, R001-T007, R001-T008, R001-T017 y en la revisión de R001-T007. Dos reglas son del
usuario y lo dicen.

- **Regla:** `ci.yml` corre la puerta en cada push y cada pull request, con las acciones fijadas
  por SHA, `lune setup` y las pruebas por Open Cloud (`--backend open-cloud`) en el lugar de CI
  cuyo id guarda `docs/entorno.md`.
- **Regla:** la integración continua usa el entorno `ci` de GitHub, con la clave `dwtb-ci`,
  limitada a la experiencia de pruebas y a `universe-places:write` y `luau-execution-session`. La
  clave `dwtb-staging`, que publica, va en el entorno `staging`. Las dos las genera y guarda el
  usuario; el secreto se llama `ROBLOX_OPEN_CLOUD_API_KEY` en los dos entornos.
- **Regla:** la concurrencia de la CI es por rama (`ci-${{ github.ref }}`): una corrida nueva
  cancela solo la anterior de su rama, y en `main` ninguna. La cambió el agente cuando el usuario
  pidió «haz lo mejor».
- **Regla (usuario, 2026-12-13):** publica en staging el agente, con
  `lune run tools/publish -- staging` y la variable de usuario `ROBLOX_OPEN_CLOUD_API_KEY` cargada
  en el proceso. `tools/publish` acepta además `--project <archivo>` y `--dry-run`.
- **Regla (usuario, 2026-12-12):** las ramas del sprint 1 van apiladas: cada rama de tarea sale de
  la anterior, en orden de ejecución, y `main` no se toca hasta que el usuario pida integrar.
- **Regla:** `.mcp.json` registra el MCP de Roblox Studio, con el lanzador que instala Studio, y el
  de Linear.
- **Coste si es un error:** una clave con permisos de más deja que cualquier rama subida publique o
  toque datos de prueba; con tres personas subiendo, una corrida cancelada es un commit sin probar
  que se relanza a mano; y una corrección en una rama temprana de la pila hay que llevarla a todas
  las siguientes.

## D53 · Reloj compartido del viaje

Decisión de constructor que propone [plan-s2.md](plan-s2.md#decisiones-propuestas) (conflicto C6) y
escribe R001-T023.

- **Regla:** `ServerDeps` y `ClientDeps` llevan `serverTime`, que en los dos `Main` es
  `Workspace:GetServerTimeNow()`. Todo instante que viaja al cliente para calcular algo (el `at`
  de la barra `Sleep`, el `endsAt` de un `Calm`) se mide con él.
- **Regla:** `deps.clock` (`os.clock`) sigue para lo que solo ve el servidor: esperas de captura,
  ritmo de los bucles, límites de frecuencia. Un servicio sin `serverTime`, como el de una prueba
  que no lo pasa, cae en `clock`. Los arneses de pruebas dan a los dos el mismo `FakeClock`.
- **Regla:** `ServerDeps.seed` es la semilla del azar del servidor (`Random.new():NextInteger(1,
  2^30)` en `Main`, 1 en las pruebas si no se pide otra).
- **Coste si es un error:** `GetServerTimeNow` se sincroniza con el servidor y puede ir unos
  milisegundos por detrás o por delante; la barra del cliente se recalcula en cada evento del
  servidor, así que el error no se acumula. Cambiar de reloj es tocar los dos `Main`.

## D54 · Balance de partida de Meadow

Decisión de constructor que propone [plan-s2.md](plan-s2.md#decisiones-propuestas) y escribe
R001-T026. Sustituye los valores provisionales de `meadow_common` de D49.

- **Regla:** `Config/Beasts` tiene las cuatro especies de `Meadow`, en este orden, con estos
  valores de partida (`weight`, `sleepDrain` por segundo, `cageDamage`, `coinsPerSecond`):
  `meadow_common` «Meadow Snoozer», `Common`: 8, 1,8, 5, 1; `meadow_uncommon` «Dandy Dozer»,
  `Uncommon`: 20, 2,2, 8, 3; `meadow_rare` «Snorehorn», `Rare`: 35, 2,4, 12, 8; `meadow_epic`
  «Thundernap», `Epic`: 70, 3,0, 18, 20. La curva de `Speed` y peso, las bandas de aparición y el
  pasillo de baches son los de las tablas de partida de `plan-s2.md`.
- **Regla:** son valores de partida: el control del viaje de R001-T033 los ajusta, y cada ajuste
  cambia `Config` y `docs/balance.md`, que guarda las tablas y lo que dan con `FixedSpeed = 0`.
- **Regla:** `Config/Validate` impide arrancar el servidor con datos rotos: `Main` llama a
  `Validate.assert()` antes de `Lifecycle.run`, que lanza `Config is invalid:` con un problema por
  línea. Comprueba cada campo de cada especie, que los números sean finitos y mayores que 0, que el
  `id` sea único, que el bioma exista (`Meadow`, `Swamp`, `Canyon`) y que, dentro de un bioma, cada
  rareza más alta tenga más de los cuatro números que las anteriores. El orden de las rarezas es
  `Beast.Rarities` en `Types/Beast`, que también usa `BeastRegistry.inBiome`.
- **Regla:** con el cálculo por tramos de `estimateSleep` (R001-T025), la bestia inquieta frena a
  quien la lleva pasado `RestlessAt`. Las cifras que el plan daba sin ese frenazo bajan: la `Rare`
  llega con 13,3 y no con 16, y la `Uncommon` con cuatro baches con 17,1 y no con 19. Ningún
  indicador cambia; `docs/balance.md` tiene las cifras recalculadas.
- **Coste si es un error:** cambiar un número es tocar `Config/Beasts` y `docs/balance.md`; si el
  control del viaje cambia la relación entre rarezas, `Validate` lo detecta al arrancar.

## D55 · Las cargas de `Calm` no se guardan

Decisión de constructor que propone [plan-s2.md](plan-s2.md#decisiones-propuestas) y escribe
R001-T027.

- **Regla:** cada sesión empieza con `CalmCharges` (2) cargas de `Calm`. Viven en el servidor
  (`Trip/Calm`), se publican en la clave `calmCharges` y no entran en el perfil: la spec no las
  lista en «Guardado».
- **Regla:** la zona de entrega del propio corral las rellena hasta `CalmCharges`, con carga o
  sin ella; la de otro jugador no.
- **Regla:** un `Calm` gasta su carga solo al completarse. Si se cancela (el que calma se mueve,
  pulsa `CalmCancel` o sale; el destino sale, se aleja más de `CalmDistance` o se queda sin
  carga), no gasta nada.
- **Coste si es un error:** salir y volver a entrar devuelve las dos cargas. Guardarlas sería un
  campo del perfil con su migración y su prueba.

## D56 · Reaparición por punto, con id nuevo

Decisión de constructor que propone [plan-s2.md](plan-s2.md#decisiones-propuestas) (conflicto C10) y
escribe R001-T028.

- **Problema:** la spec dice que «una bestia capturada reaparece en su bioma pasados 45 s, en otro
  punto», y `BeastFsm` tiene `Gone → Respawned → Sleeping`; pero una bestia capturada acaba
  `Penned` (en un perfil) o vuelve a la vida como suelta, nunca vuelve a dormir donde estaba.
- **Regla:** `Meadow` arranca con una bestia dormida en cada punto de `SpawnRules.points` (semilla
  del servidor, D53). `RespawnSeconds` (45) después de que la bestia de un punto se captura
  (`Sleeping → Carried`), el punto se vuelve a poblar con una bestia nueva, de su misma especie y
  con un `id` nuevo, en `SpawnRules.respawnPoint`: otro punto de su banda, a `RespawnShift` (20)
  studs o más del anterior. Da igual lo que pase después con la capturada (entregada, suelta,
  perdida o cancelada): el punto se rellena una sola vez por captura.
- **Regla:** `Gone → Respawned → Sleeping` queda sin uso; `BeastFsm` no cambia.
- **Regla:** el servidor borra el registro y el modelo de una bestia `Penned` o `Gone`
  `RecordKeepSeconds` (60) después; la entrada del corral vive en el perfil.
- **Coste si es un error:** con jugadores rápidos, un punto puede quedar vacío 45 s; cambiarlo es
  un número de `Config.Trip`. Volver a usar `Respawned` sería mantener el id de la capturada y
  separar su vida de la del punto.

## D57 · Vigía de movimiento bajo Server Authority

Decisión de constructor que propone [plan-s2.md](plan-s2.md#decisiones-propuestas) (conflicto C5) y
escribe R001-T030.

- **Problema:** con Server Authority (D40) el motor ya ignora la posición y la velocidad que escribe
  el cliente, y la guía de buenas prácticas de Roblox dice que sustituye las comprobaciones de
  velocidad y teletransporte del servidor. La guía de ingeniería («Red y autoridad», regla 10) y la
  spec («Viaje cancelado») piden igualmente corregir el movimiento imposible y cancelar el viaje.
- **Regla:** `Movement/Watch` mira, cada `CheckSeconds` (0,2 s), la posición que el propio servidor
  tiene del personaje, solo de quien lleva carga (peso en `Trip.loadOf`). Si el desplazamiento en XZ desde
  la última comprobación pasa de `BaseWalkSpeed · MaxFactor · segundos + MoveSlack` (48 studs/s más
  10 studs), vuelve a poner al personaje en la última posición válida (`PivotTo`) y cuenta
  `Movement.impossible_move`. Con `MoveWarnings` (3) avisos en `MoveWarnSeconds` (10 s) llama a
  `Trip.cancel`, cuenta `Movement.trip_cancelled` y lo escribe con `Log.warn`.
- **Regla:** no cuentan la altura (caer no es moverse), los `RespawnGraceSeconds` (2 s) que siguen a
  un personaje nuevo, ni el salto de `Movement.teleport`, que deja la posición válida en el
  destino. Todo código del servidor que mueva a un jugador que puede llevar carga usa
  `Movement.teleport`. Los segundos se miden desde la última comprobación, así que un servidor que
  se retrasa da más margen, no menos.
- **Regla:** el mismo bucle fija la velocidad (modificada por D71: con el `Speed` del jugador, y
  `WalkSpeed` 0 mientras entrena): `MovementRules.walkFactor` con `FixedSpeed`, el peso
  y la inquietud de `Trip.loadOf` y la bandera de `Sprint`, y escribe el `WalkSpeed` solo si el
  factor cambió. Un factor puesto a mano con `Movement.setWalkFactor` dura hasta la comprobación
  siguiente: lo que cambie la velocidad (mejoras de `Speed`) entra por las reglas, no por ahí. `SprintSet { on }` llama a `Movement.setSprint`. Un `Humanoid` que llega tarde
  recibe la velocidad al aparecer (`ChildAdded`), sin plazo. Se sigue con `Humanoid.WalkSpeed`
  (D49) aunque la guía de Roblox recomiende la Character Controller Library para juegos nuevos.
- **Coste si es un error:** un empujón de física legítimo de más de unos 20 studs en 0,2 s con carga
  devuelve al jugador atrás, y tres en 10 s le quitan la carga. Si el control del viaje lo ve,
  sube `MoveSlack` o se quita el vigía: es un submódulo con su prueba, y `Movement` no depende de
  él para la velocidad.

## D58 · Respuestas del usuario al plan del sprint 2

Decisión del usuario el 2026-12-13, al responder las cuatro preguntas abiertas de
[plan-s2.md](plan-s2.md#respuestas-del-usuario-2026-12-13): «Sí, acepto tus recomendaciones».

- **Regla:** la barra `Sleep` se detiene mientras dura un `Calm` (2 s), tanto la de quien se calma
  como la del jugador al que se ayuda, y vuelve a bajar cuando el `Calm` se completa o se cancela.
  Con la barra en 20 al empezar, `Calm` la deja en 55 (E04).
- **Regla:** el sprint 2 se juega con el `Speed` de un jugador nuevo:
  `Config.Movement.FixedSpeed = 0`.
- **Regla:** `Sprint` sigue en `LeftShift`. Si la prueba de R001-T031 muestra que activa el
  bloqueo del ratón de Roblox, `default.project.json` apaga `StarterPlayer.EnableMouseLockOption`.
- **Regla:** el servidor deja ayudar con `Calm` a otro jugador aunque quien ayuda lleve carga; el
  HUD ofrece ayudar solo con los brazos vacíos.
- **Coste si es un error:** cada regla es un valor de configuración o una regla aislada de `Trip`
  o del HUD. Quitar la pausa del `Calm` cambia la prueba de E04 y obliga a pedir el `Calm` antes,
  con la barra más alta.

## D59 · Un `Calm` cancelado no congela la barra

Decisión de constructor tomada en la revisión de R001-T027. Completa D58.

- **Problema:** con la pausa de D58, empezar un `Calm`, cancelarlo antes de los 2 s y volver a
  empezarlo (el límite de `CalmStart`, `{ 2, 2 }`, lo permite) dejaba la barra detenida sin gastar
  nunca una carga, también la de otro jugador.
- **Regla:** un `Calm` que termina sin completarse (el que calma se mueve, pulsa `CalmCancel` o
  sale; el destino sale, se aleja más de `CalmDistance` o se queda sin carga) devuelve lo que la
  barra habría bajado: al soltar su causa, cada barra de la carga calmada pierde
  `baseRate · (ahora − inicio del Calm)`, por `SleepRules.bump`, sin bajar de 0. Si así llega a 0,
  la bestia escapa por el camino normal, una sola vez.
- **Regla:** un `Calm` completado sigue D58: la barra estuvo detenida y sube `CalmGain`.
- **Regla:** el movimiento del que calma y la distancia al destino se comprueban en cada fotograma,
  como la captura en curso; la compleción, en el ciclo de 0,2 s.
- **Coste si es un error:** si dos causas detienen la misma barra a la vez (dos `Calm`, o un `Calm`
  en la zona propia), cancelar una le quita también el tiempo que la otra la habría detenido. Con
  `ArmSlots = 1` y la entrega inmediata del sprint 2 el caso es raro; afinarlo es guardar por barra
  el tiempo detenido solo por cada causa.

## D60 · Los baches cubren hasta los muros

Decisión de constructor tras la revisión de R001-T029. Corrige la tabla de Meadow de
[plan-s2.md](plan-s2.md#meadow-r001-t029-y-r001-t028).

- **Problema:** la tabla pedía 22 baches por fila dentro de `EdgeMargin` y la segunda fila de cada
  par desplazada medio periodo. Las dos cosas no caben a la vez (22 baches ocupan 346 de los 352
  studs útiles y el desplazamiento es de 8), y con los centros a `EdgeMargin` de los lados quedaba
  un carril sin baches junto a cada muro: un camino recto pegado al muro no cruzaba ninguno.
- **Regla:** cada fila es un bache cada `Width + Gap` studs de muro a muro, empezando donde dice la
  semilla. Los baches de los extremos se recortan a los lados de la franja y pueden quedar más
  estrechos. Cada fila tiene 23 o 24 baches. `EdgeMargin` vale solo para las bestias.
- **Garantía:** todo camino recto hacia la plaza, con cualquier semilla y en cualquier x donde
  quepa un personaje (`|x| ≤` ancho / 2 − 2), cruza al menos cuatro baches. Lo prueba
  `SpawnRules.spec` con 20 semillas.
- **Coste si es un error:** son datos y una función pura; volver atrás es tocar
  `SpawnRules.potholes` y su prueba.

## D61 · Las acciones del juego las crea el servidor

Decisión de constructor tras un defecto visto en Studio (R001-T099). Cambia el camino de la entrada
de D40 y D50.

- **Problema:** `Input` creaba en el cliente el `InputContext` `GameActions` bajo el `Player`. Con
  Server Authority el motor manda al servidor el estado de las `InputAction` del jugador, y el
  servidor no conocía ninguna: mientras se mantenía `E` o `LeftShift` escribía «Unknown action
  nil» en cada fotograma. La guía de Server Authority de Roblox pide que los `InputContext` cuelguen
  del `Player` y que los cree el servidor, clonados por jugador.
- **Regla:** `Infra/GameActions.build` crea el `InputContext` `GameActions` con una `InputAction`
  `Bool` por acción y sus enlaces de tecla y de mando, todo de la lista `Config/Input.Actions`. El
  servicio `PlayerInput` lo pone bajo cada jugador al abrirse su sesión (`PlayerSession.observe`,
  también los que ya estaban) y lo cuelga del `trove` de la sesión, que lo destruye al salir.
  `Main` le pasa `deps.inputOwnerOf`, que devuelve el propio `Player`; sin él no crea nada.
- **Regla:** el cliente no crea acciones. `Input.start` no espera: sigue el contexto si ya está bajo
  el `Player` o cuando llega (`ChildAdded`), y cada acción si llega después que el contexto.
  `Input.bindButton` vale antes y después de que lleguen: guarda el botón y lo enlaza al llegar su
  acción. Los enlaces de los botones táctiles siguen en el cliente, porque apuntan a su interfaz.
- **Regla:** `Input.release` ya no escribe el estado del motor (sustituye la regla de D50 sobre el
  `InputBinding` `Scriptable`): termina la acción para el juego, dispara `ActionEnded` en el acto y
  el `Released` del motor que llega después no termina nada. El estado de la acción es siempre el
  del dispositivo. Problema visto en Studio: tras completar una captura con `E` mantenida, al soltar
  `E` la acción `Capture` seguía pulsada (`GetState()` verdadero) y la pulsación siguiente no
  empezaba nada. Las pruebas en Studio oculto, con enlaces `Scriptable`, no lo reproducen; la causa
  probable es que, con Server Authority, un cambio de estado escrito por código se pierde al
  resimular y la tecla soltada ya no cambiaba nada. Además, en Studio oculto destruir el enlace
  que sostiene una acción no la suelta, y un enlace reutilizado que dispara `false` dos veces no
  hace nada la segunda: eso explica el «no se sabe por qué» de D50.
- **Coste si es un error:** si el contexto no llega, ninguna acción responde y no hay aviso; se ve
  en la primera partida. Volver atrás es devolver la construcción a `Input.start`. Si un botón
  táctil oculto bajo el dedo nunca avisa de que se levantó, la acción queda pulsada para el motor
  hasta el siguiente toque completo; se comprueba en el emulador de dispositivos.

## D62 · El cobro lo detecta el servidor en la placa

Decisión de constructor del plan del sprint 3 ([plan-s3.md](plan-s3.md#conflictos), conflicto C5).

- **Problema:** las fichas de R001-T035 y R001-T037 declaraban una acción `CollectCoins` que el
  cliente pediría al pisar la placa. La spec dice «las cobra pasando por una placa», y la
  integración continua no tiene física: un `Touched` del cliente no se puede probar allí.
- **Regla:** no hay acción de cobro. `Pen` mira, cada `Config.Movement.ZoneCheckSeconds` (0,1 s; eran 0,2 hasta R001-T097: a
  `Speed` alto se cruzaban los 6 studs entre dos miradas, y tampoco se entregaba. Con el servidor a 30 fotogramas por segundo la
  mirada puede tardar 0,13 s, y a 48 studs/s aún se cruza una zona de 6 studs sin que cuente: se asume), la
  posición que el servidor tiene de cada jugador; quien está sobre la placa de su propia parcela
  (`World.isOnCollectPlate`) cobra la parte entera de lo acumulado por `Wallet.change`, y la
  fracción se queda en el corral. La placa de otra parcela no cobra nada.
- **Regla:** cobra en el ciclo en que el jugador entra en su placa y, mientras sigue en ella, como
  mucho cada `Config.Economy.CollectEverySeconds` (0,5 s). Con menos de una moneda entera no hace
  nada: ni cambio de saldo, ni señal, ni publicación. (Precisado en la revisión del plan, para no
  escribir el saldo cinco veces por segundo.)
- **Regla:** la placa es un rectángulo de 6 × 6 studs (0,15 del ancho y 0,12 del fondo de la
  parcela) a la derecha de la zona de entrega: centro en `x = origen + 0,4 × PlotWidth`,
  `z = 0,5 × PlotDepth`. No toca la zona de entrega ni la caminadora.
- **Regla:** el pase `Auto Collect` (sprint 6) llama a la misma función de cobro sin mirar la placa.
- **Coste si es un error:** si se prefiere cobrar con un botón, se añade una acción que llama a
  `Pen.collect` con la comprobación de distancia; la regla de cobro no cambia.

## D63 · Monedas sin cobrar como función del tiempo

Decisión de constructor del plan del sprint 3. Aplica el patrón «Ingreso por marca de tiempo» de la
guía y el reloj compartido de D53.

- **Regla:** en la sesión, las monedas sin cobrar son `Uncollected = { value, at, rate }`, con `at`
  medido en `serverTime`. El servidor las reescribe solo en eventos (cargar, entregar, cobrar,
  vender, comprar, salir) y el cliente dibuja `value + rate × (ahora − at)` con la misma regla
  (`EconomyRules.accrued`). Con el jugador conectado no hay tope.
- **Regla:** el perfil guarda la pareja `uncollected` (lo acumulado hasta la última liquidación) y
  `settledAt` (cuándo fue, en segundos Unix de `deps.wallTime`, que en `Main` es `os.time`). Al
  cargar, se suma lo producido desde `settledAt` con el tope de `OfflineCapSeconds` (7.200 s) y,
  desde la spec 012, el de [AW](../012-cuarto-ciclo/aw-ausencia.md);
  con `settledAt = 0` (nunca liquidado) o con un reloj que va hacia atrás, nada. La pareja es
  siempre válida: si un servidor cae, lo producido desde la última liquidación cuenta al volver
  como ausencia, con su tope, y no se pierde nada más.
- **Regla:** `deps.wallTime` es obligatorio para `Pen` (`assert` en `init`): caer en `serverTime`
  o en `clock` daría un `settledAt` que no es hora Unix.
- **Regla:** además de en cada evento, `Pen` pone al día la pareja del perfil cada
  `Config.Economy.CheckpointSeconds` (60 s) sin publicar nada. El cierre del servidor no pasa por
  `Pen`, y sin este punto de control 3 h en línea volverían como 3 h de ausencia, recortadas a 2.
  (Añadida en la revisión del plan; se prefirió a escuchar `OnLastSave` del perfil porque no ata
  `Pen`, de la línea A, a la señal que añade R001-T102 en la línea B.)
- **Regla:** cobrar mueve la parte entera; la fracción se queda en el corral. El saldo es siempre
  un entero.
- **Regla:** vender una bestia paga `math.floor(SellSeconds × producción)`, con `SellSeconds = 60`
  y la producción de la propia bestia: especie por mutación, sin `Feeder` ni pases. `Validate`
  exige `coinsPerSecond` entero.
- **Coste si es un error:** cambiar el reloj guardado es tocar `Pen` y la migración siguiente. Si
  un servidor con la hora adelantada liquida un perfil, la carga siguiente que llegue antes de esa
  hora no suma ausencia y pone `settledAt` a la hora buena: el jugador pierde esa ausencia, una
  vez, y nunca recibe monedas de más.

## D64 · Perfil versión 2 y su migración

Decisión de constructor del plan del sprint 3 ([plan-s3.md](plan-s3.md#perfil-versión-2-y-su-migración)).

- **Regla:** el perfil versión 2 añade `coins`, `uncollected`, `settledAt` (todos 0) y `upgrades`
  (`Pen`, `Feeder`, `CalmKit`, `SoftGrip`, `Cage`, `Suspension`, todos 0). `beasts` es el corral y
  no cambia de forma. La capacidad no se guarda: sale del nivel de `Pen`.
- **Regla:** la migración 1 → 2 pone cada campo nuevo solo si falta y nunca toca `beasts`, así que
  repetirla no cambia nada. Su prueba usa `tests/fixtures/ProfileV1.luau`; `ProfileV2.luau` queda
  para la migración siguiente. Tras migrar, `migrate` rellena lo anidado que falte desde la
  plantilla (sin sobrescribir nada) y valida. Un perfil que no pasa `ProfileRules.validate` (con
  especies que `BeastRegistry` conoce y mutaciones de `Beast.Mutations`) no se carga y queda
  intacto.
- **Regla:** un corral con más bestias que su capacidad (posible en la versión 1, que no tenía
  tope) las conserva todas; no acepta otra hasta bajar de la capacidad.
- **Regla:** la migración se ensaya en staging antes de cerrar el sprint, con un perfil versión 1
  real, y el ensayo se anota en `trials/D64-migracion-perfil-v2.md`. Después del ensayo no se
  publica en staging ninguna versión anterior, porque no lee un perfil versión 2.
- **Coste si es un error:** un campo de más o de menos es otra migración, la 2 → 3.

## D65 · Mejoras con monedas: precios, efectos y reglas de compra

Decisión de constructor del plan del sprint 3. Los niveles y los efectos son de la spec; los
precios son valores de partida.

- **Regla:** precios en monedas, del nivel 1 al máximo: `Pen` 400, 1.200, 3.600, 10.000; `Feeder`
  100, 300, 900, 2.700, 8.000; `Calm Kit` 150, 600, 2.400; `Soft Grip` 120, 360, 1.080, 3.240,
  9.720; `Cage` 800, 2.400, 7.200, 21.600, 64.800; `Suspension` 600, 1.800, 5.400, 16.200, 48.600.
  Viven en `Config.Upgrades` y `Validate` exige que crezcan con el nivel.
- **Regla:** los efectos suman por nivel: `Pen` +5 de capacidad (10 a 30), `Feeder` +10 % de
  producción, `Calm Kit` +1 carga (2 a 5), `Soft Grip` −5 % de ritmo de la barra, `Cage` +25 de
  vida de la jaula, `Suspension` −10 % por tropiezo.
- **Regla:** una compra se rechaza, en este orden, con `max_level`, `needs_cart` (`Cage` y
  `Suspension` sin carro) y `no_coins`. El servidor calcula el precio, cobra por `Wallet`, sube el
  nivel, liquida el corral para que lo producido antes cuente al ritmo viejo y pide un guardado.
- **Regla:** `Calm Kit` da su carga al momento; `Soft Grip` vale para lo que se carga después de
  comprarlo.
- **Coste si es un error:** cambiar un precio es `Config.Upgrades` y volver a correr la simulación
  de R001-T043, con su nota en `docs/balance.md`.

## D66 · Corral lleno y venta

Decisión de constructor del plan del sprint 3.

- **Regla:** al entrar en la zona de entrega propia, una bestia que no cabe se queda en brazos con
  la barra detenida, y el cliente recibe la clave `fullPen` con su especie y su mutación. Salir de
  la zona la borra y la barra vuelve a bajar; salir del juego deja la bestia suelta, como cualquier
  carga.
- **Regla:** `ResolveFullPen { index, species, mutation }` se pide dentro de la zona propia:
  `index = 0` vende la que llega, que cuenta como entregada; `index >= 1` vende esa bestia del
  corral y deja entrar a la que llega, salvo que, vendida esa, el corral siga sin sitio (un corral
  cargado por encima de su capacidad, D64): entonces se rechaza con `still_full` sin tocar nada.
- **Regla:** `SellBeast { index, species, mutation }` se puede pedir desde cualquier sitio: el
  corral es del perfil y vender lejos no da ventaja. La especie y la mutación son la guarda: si la
  entrada de ese índice no coincide, se rechaza con `no_such_beast`. Dos entradas con la misma
  especie y mutación son intercambiables, así que el índice no necesita un id propio.
- **Coste si es un error:** pedir estar en el corral para vender es una comprobación de distancia
  en el manejador.

## D67 · Mutaciones al aparecer

Decisión de constructor del plan del sprint 3. Aplica D35 (las mutaciones van en el sprint 3).

- **Regla:** la mutación la tira `Population` con el `Random` sembrado del servidor (D53) cada vez
  que puebla un punto, al arrancar y al reponer: con `r = Random:NextNumber()`, `Shadow` si
  `r < 0,002`, `Crystal` si `r < 0,012`, `Golden` si `r < 0,062`, y nada en otro caso (5 %, 1 % y
  0,2 %). `Beasts.spawn` no tira: recibe la mutación que se le pase, para pruebas, `DevTools` y la
  `Legendary` del sprint 5.
- **Regla:** la mutación viaja con la bestia del mundo a la carga y al corral, se ve como un acento
  de color en material `Neon` (`Config.BeastLook.Mutations`) y se pierde con ella. Ninguna compra ni
  acción del cliente toca la tirada.
- **Coste si es un error:** son datos de `Config.Mutations` y una función pura de `SpawnRules`.

## D68 · Carga del perfil: plazos y mensajes por causa

Decisión de constructor del plan del sprint 3, escrita en la revisión del plan (conflicto C18).
Modifica D47 (plazo de carga) y D41 (texto único de sesión terminada).

- **Problema:** ProfileStore puede tardar unos 45 s en tomar una sesión abierta en otro servidor
  (`SESSION_STEAL = 40` más `FIRST_LOAD_REPEAT = 5` en `vendor/ProfileStore.luau`), y el plazo de 60 s por intento de D47 deja poco margen. Además, D41 da el mismo texto a
  todo fin de sesión, y cuando otro servidor toma el perfil lo hecho desde el último guardado se
  pierde: «Your progress is safe» no es cierto en ese caso.
- **Regla:** cada intento de carga tiene 90 s (`LoadAttemptSeconds`, valor de partida); entre dos
  intentos que vuelven sin perfil antes de su plazo se esperan 5 s (`LoadRetrySeconds`); con el
  almacén cerrándose no se reintenta. Siguen siendo tres intentos.
- **Regla:** al terminar la sesión del perfil sin pedirlo, se expulsa con
  `ServerClosingMessage` (el texto de D41) si la última razón fue `"Shutdown"`, y con
  `SessionMovedMessage` en otro caso. `SessionMovedMessage` es una propuesta, «Your game was opened
  on another server. Please rejoin.», **pendiente del visto bueno del usuario** (pregunta 3 del
  plan del sprint 3); hasta entonces se usa la propuesta.
- **Regla:** se expulsa primero y la sesión pasa a `closing` después (`PlayerSession.markEnded`),
  porque `Persistence.kick` no expulsa una sesión que ya está cerrándose.
- **Nota (R001-T106):** una sesión movida ya no está lista: `saveSoon` no guarda ni deja pendiente
  para ella, el bucle de `Persistence` suelta lo que tenía pendiente y la caminadora la baja sin
  abonar. Lo que esa sesión llegó a guardar fue con `saveNow` o con `saveSoon` antes del fin; lo
  escrito después se pierde, como dice el problema de arriba.
- **Coste si es un error:** son valores de `Config.Persistence` y un texto; cambiarlos no toca datos
  guardados.

## D69 · Banda de neón de las bestias mutadas

Sale de R001-T040. Completa D67.

- **Regla:** una bestia mutada, además de pintar sus bloques de neón con el color de su mutación,
  lleva una banda de neón (`MutationBand`) alrededor del torso, con el mismo color; sus medidas
  están en `Config.BeastLook.MutationBand` (grosor 0,15 y ancho 0,6). Se ve en el mundo y en brazos.
- **Porque:** los acentos propios de Dandy Dozer (255, 244, 150) y Thundernap (255, 220, 60) son
  casi del mismo color que `Golden` (255, 200, 40); solo repintando, una Golden no se distinguiría
  de esas especies.
- **Pendiente:** el visto bueno visual del usuario, como las demás decisiones de identidad visual
  (pregunta 8 de plan-s3.md). En Studio se comprobó leyendo los objetos (nariz y banda de 255, 200,
  40 en Golden; 120, 230, 255 en Crystal; 90, 40, 140 en Shadow), sin captura: el viewport no se
  dibujaba con la pantalla del equipo bloqueada.
- **Coste si es un error:** se borran la banda de `BeastBlocks` y un dato de `Config.BeastLook`.

## D70 · Calm cancelado con varias causas a la vez

Sale de la revisión de R001-T038. Precisa D59.

- **Regla:** `Trip/Holds` guarda, por cada carga, los segundos detenidos agrupados por el conjunto de
  causas que los detenían (la zona propia, cada `Calm` en curso). Un segundo es gratis si alguna de
  sus causas sale pagada: la zona propia o un `Calm` que se completa. Al cancelarse un `Calm`, la
  barra devuelve los segundos que ninguna causa pagada cubrió y que ningún otro `Calm` en curso
  sigue sosteniendo; los que aún sostiene otro `Calm` los devolverá ese si también se cancela.
- **Porque:** con la regla de D59 aplicada causa a causa, dos jugadores que cancelan y reempiezan
  `Calm` por turnos dejaban una barra detenida sin gastar cargas: nadie devolvía el tiempo en que
  los dos se solapaban.
- **Coste si es un error:** un `Calm` cancelado mientras otro se completa no devuelve su tiempo;
  es la regla de un módulo (`Holds.release`) y sus pruebas en `Trip/Holds.spec`.

## D71 · El entrenamiento es una función del tiempo

Decisión de constructor del plan del sprint 4 ([plan-s4.md](plan-s4.md#entrenamiento-d71)).
Aplica D10, D26 y el patrón «barra como función del tiempo» de la guía. Modifica D57: el bucle de
`Movement` deja de usar `FixedSpeed` y escribe `WalkSpeed` 0 a quien entrena.

- **Regla:** mientras un jugador entrena, su `Speed` es `Training = { speed, at, rate, boostedUntil }`
  con `at` y `boostedUntil` en `serverTime` (D53). `rate` es la ganancia por segundo sin la bebida;
  hasta `boostedUntil` se gana `DrinkFactor` veces `rate`. Servidor y cliente calculan el valor con
  la misma función, `TreadmillRules.speedAt`; el cliente lo dibuja sin esperar al servidor.
- **Regla:** un único bucle de `Treadmill`, cada `TickSeconds` (1 s), abona a cada jugador que
  entrena lo ganado desde su último abono (también la parte de un segundo), lo escribe en
  `profile.speed`, publica `speed` y `training` y comprueba que sigue encima. Al bajarse se abona
  hasta ese instante. Sin conexión no se entrena ni se abona nada.
- **Regla:** `TreadmillMount {}` se acepta solo con la sesión lista, sin carga (`carrying`) y con el
  personaje dentro del rectángulo de la caminadora de su propia parcela ampliado `MountReach` studs
  por cada lado (2, valor de partida; `too_far` en cualquier otro sitio, también en la caminadora de otro: E09). Montado, el servidor lo
  coloca en el centro de la cinta con `Movement.teleport` (D57) y `Movement` le pone `WalkSpeed` 0:
  corre en el sitio. Un jugador que ya entrena recibe `ok` sin cambios.
- **Regla:** deja de entrenar con `TreadmillDismount {}`, al saltar o morir (`deps.humanoidEvents`),
  al salir del rectángulo ampliado, al cargar una bestia, al llegar un personaje nuevo o quedarse
  sin él y al cerrarse la sesión. Sumar `Speed` por otra vía mientras entrena (`DevTools`) abona antes
  y empieza un `Training` nuevo. El juego no hace nada contra la desconexión por inactividad de Roblox (D26).
- **Coste si es un error:** si `WalkSpeed` 0 se ve mal con Server Authority en el teléfono, se cambia
  por anclar la raíz del personaje; es una línea de `Movement` y su prueba.

## D72 · Caminadora y Energy Drink: valores de partida

Decisión de constructor del plan del sprint 4 ([plan-s4.md](plan-s4.md#caminadora-configtreadmill)).

- **Regla:** `Speed` por segundo en el nivel 0 a 6 de la caminadora: 5, 8, 12, 18, 27, 40 y 60
  (cada nivel, ×1,5 redondeado); 90, 135, 200 y 300 en los niveles 7 a 10, que escribe R001-T051. El
  nivel es el número de renacimientos (D10). Son valores de partida en `Config.Treadmill`.
- **Regla:** `gainPerSecond = base del nivel × escalón × 1,1 con VIP × 2 con Energy Drink`; el
  escalón es 1, 2, 4, 8 o 16 (spec). Hasta el sprint 6 el escalón es 1 y no hay VIP.
- **Regla:** la Energy Drink dura 300 s (spec) y cuesta, según el nivel de la caminadora, 2.000,
  15.000, 50.000, 150.000, 400.000, 1.000.000 y 2.500.000 monedas en los niveles 0 a 6 (cerca del
  10 % de las monedas del renacimiento siguiente); R001-T051 añade los niveles 7 a 10 (6.000.000,
  14.000.000, 32.000.000 y 80.000.000). Comprar otra
  con una activa suma 300 s al final de la que corre.
- **Regla:** el perfil guarda el fin de la bebida en hora Unix (`drinkUntil`, 0 = ninguna): la
  bebida se gasta también sin conexión. Renacer no la quita: no es una mejora.
- **Coste si es un error:** son datos de `Config.Treadmill`. Que la bebida se pause sin conexión
  pediría guardar los segundos que quedan y ponerlos al día en cada guardado, como `Pen`.

## D73 · Renacimiento: requisitos, pago y orden del bloque

Decisión de constructor del plan del sprint 4 ([plan-s4.md](plan-s4.md#renacimientos-configrebirth)).
Aplica D11, D21 y D31.

- **Regla:** requisitos de partida (`Speed` mínimo y monedas en el saldo) de los renacimientos 1 a 6
  (el `Speed` pasa de los miles del primero a cientos de miles en los últimos; la velocidad real no
  pasa del triple; pregunta 1 de plan-s4.md):
  2.000 y 20.000; 9.000 y 150.000; 20.000 y 500.000; 40.000 y 1.500.000; 75.000 y 4.000.000;
  130.000 y 10.000.000. Los renacimientos 2, 4 y 6 dan un carro. R001-T051 añade del 7 al 10. Viven
  en `Config.Rebirth`; `Validate` exige que los dos requisitos crezcan.
- **Regla:** las monedas que pide son el pago y el saldo entero se va con ellas: `Wallet.change`
  con todo el saldo y el motivo `rebirth`. Las monedas sin cobrar se pierden (spec); el panel avisa
  de las dos cosas.
- **Regla:** `Rebirth` rechaza, en este orden, con `max_rebirths`, `carrying`, `training`,
  `needs_speed` y `needs_coins`. Aceptado, en un bloque sin esperas: cobra por `Wallet`, deja las
  mejoras salvo `Pen` a 0 (`Upgrades.restore`), pone el `Speed` a 0 (`Treadmill.resetSpeed`), borra
  las monedas del corral y lo liquida al ritmo nuevo (`Pen.resetCoins`), suma el renacimiento,
  dispara `Rebirthed` y guarda con `Persistence.saveNow`. El perfil queda igual que
  `RebirthRules.apply` del perfil de antes.
- **Regla:** al renacer, las cargas de `Calm` vuelven al máximo del `Calm Kit` nuevo. La bebida
  sigue.
- **Regla:** los precios de las mejoras de D65 no cambian: con ellos el jugador simulado compra
  todas las mejoras sin carro antes del primer renacimiento, y renacer las devuelve a 0. Ese es el
  ritmo de después de la primera mejora que R001-T043 vio rápido.
- **Regla:** la simulación de R001-T056 juega un jugador activo que entrena 30 s tras cada viaje,
  compra la mejora más barata que puede pagar, renace en cuanto puede y, con las monedas ya
  reunidas, entrena seguido hasta el `Speed` que falta. Con los valores de D72 y D73 el modelo del
  plan da el primer renacimiento hacia los 918 s y el segundo hacia los 2.433 s, y cada uno tarda
  más que el anterior. Solo hay `Meadow`: los renacimientos 3 a 6 se revisan en el sprint 5, con
  los biomas.
- **Coste si es un error:** son datos de `Config.Rebirth` y una función pura; cambiar el orden del
  bloque es tocar `Services/Rebirth` y su prueba contra `RebirthRules.apply`.

## D74 · Perfil versión 3; los carros se deducen de los renacimientos

Decisión de constructor del plan del sprint 4 ([plan-s4.md](plan-s4.md#perfil-versión-3-y-su-migración)).

- **Regla:** el perfil versión 3 añade `speed` (número finito ≥ 0), `rebirths` (entero de 0 al
  número de renacimientos de `Config.Rebirth`) y `drinkUntil` (hora Unix, 0 = ninguna). La
  migración 2 → 3 pone cada uno a 0 solo si falta. `ProfileRules.validate` los comprueba y exige
  además que `coins` sea entero.
- **Regla:** los carros no se guardan: el jugador tiene uno por cada renacimiento con carro que ya
  hizo (`RebirthRules.cartsFor`). La spec no los lista en «Guardado» y nada los quita.
- **Regla:** la migración se ensaya en staging antes de cerrar el sprint con un perfil versión 2
  real, y se anota en `trials/D74-migracion-perfil-v3.md`. Después no se publica en staging ninguna
  versión anterior.
- **Coste si es un error:** si un carro llega a tener estado propio que guardar, es la migración
  3 → 4 con un campo `carts`.

## D75 · Guardado agrupado

Decisión de constructor del plan del sprint 4. Recoge el aplazado del sprint 3 «Guardado agrupado
(saveSoon) en Persistence». Modifica D47 («la entrega al corral guarda en el acto»).

- **Regla:** `Persistence.saveSoon(session)` guarda al momento si el último guardado de esa sesión
  fue hace `SaveGapSeconds` (6 s, valor de partida que se comprueba contra el límite de escritura
  por clave de DataStore) o más; si no, deja uno pendiente, uno solo, que el bucle de `Persistence`
  hace al cumplirse el plazo. `saveNow` guarda siempre y cuenta como último guardado.
- **Regla:** entregar, vender, resolver el corral lleno, comprar una mejora y comprar la bebida usan
  `saveSoon`. Renacer usa `saveNow`.
- **Coste si es un error:** si el servidor cae, se pierde como mucho lo de los últimos 6 s; al
  salir el jugador o cerrarse el servidor ProfileStore guarda de todos modos.

## D76 · Colocar un personaje: teletransporte solo para el que ya existía

Sale de R001-T054 (2026-12-13), que recoge del sprint 3 «el `PivotTo` directo de `World.assign`
salta D57». Precisa D57.

- **Regla:** cuando `World.assign` da parcela a un jugador que ya tenía personaje (esperaba
  parcela y puede llevar carga), `Characters.place` lo mueve con `Movement.teleport`, para que el
  vigía de D57 sepa que el salto es del servidor.
- **Regla:** un personaje que aparece o reaparece se sigue colocando con `PivotTo`: el vigía ya
  olvida su última posición al reaparecer y le da `RespawnGraceSeconds`, así que no hay salto que
  castigar.
- **Motivo:** con `teleport` también al reaparecer, el vigía recordaba el punto de aparición y
  fallaban ocho pruebas de `Trip`.
- **Coste si es un error:** ninguno en partida. Si se quiere `teleport` siempre, el arnés de
  pruebas tiene que avisar al vigía en `moveTo`.

## D77 · El carro: enganche físico, estados y jaula como función del tiempo

Decisión de constructor del plan del sprint 5 ([plan-s5.md](plan-s5.md#carros-configcarts-d77)).
Aplica D13, D19, D22, D23, D40, D50 y D74.

- **Regla:** el carro es un ensamble del servidor: un único cuerpo invisible con las propiedades
  físicas de la prueba D40, enganchado a la raíz del personaje con un `RodConstraint` de 4 studs, sin
  `SetNetworkOwner`, en el grupo de colisión `Carts`, que no choca con personajes ni con otros
  carros. Cada cliente dibuja su aspecto encima (`Config.CartLooks`); el temblor es solo del dibujo.
- **Regla:** el carro de un jugador es la fila `min(carros, filas)` de `Config.Carts`, con los
  carros de `RebirthRules.cartsFor` (D74). Estados: `out` (enganchado; por defecto al entrar),
  `parked` (en su sitio de la parcela) y `broken`. Sacar y aparcar solo en la parcela propia y sin
  carga.
- **Regla:** con el carro fuera, la carga admite sus huecos y su peso cuenta la mitad
  (`WeightFactor` 0,5); aparcado o roto, se lleva en brazos (`ArmSlots`). `Suspension` reduce los
  tropiezos solo con el carro fuera.
- **Regla:** la jaula es una función del tiempo, como la barra `Sleep`: `{ value, at, rate }`, con
  `rate` igual a la suma del `cageDamage` de las bestias despiertas del carro. Mientras haya una
  despierta, las demás barras bajan ×1,5. Una despierta sigue en el carro y no se entrega; `Calm`
  sobre la más baja la deja dormida a 35. La jaula vuelve a su máximo en la zona de entrega propia.
- **Regla:** jaula a 0: el carro se rompe, toda la carga queda suelta (las despiertas, corriendo) y
  el viaje termina perdido. El roto reaparece 20 s después de que su dueño llegue a su parcela, o al
  momento pagando `RepairPrice` (`Wallet`, motivo `repair`). Reaparece enganchado si su dueño está
  en la parcela y aparcado si no.
- **Nota (2026-12-22, provisional, tomada de noche sin el usuario):** los cinco carros pesan lo mismo,
  21 (`Config.Carts.BodyMass`), que es lo que pesaba el primero. Con la densidad de la prueba D40 el
  peso crecía con el tamaño: el quinto pesaba 62 y no se movía, y el segundo y el tercero iban
  lentos. Lo que frena al jugador es el peso de la carga, no el del carro.
- **Nota (2026-12-22, provisional, tomada de noche sin el usuario):** el carro aparece detrás de su dueño o, si ahí
  hay algo sólido, al lado libre más cercano, siempre por la misma regla (`Rules/CartRoom`). Detrás de donde se
  reaparece está la caminadora, y un carro dentro de ella no dejaba andar a su dueño (R001-T070).
- **Camino de reserva:** si el enganche físico salta con teletransportes o varios jugadores, un
  cuerpo anclado que el servidor coloca por la estela del jugador, en `Carts/Rig.luau`.
- **Coste si es un error:** el carro es un servicio y un módulo de montaje; cambiar el enganche no
  toca `Trip` ni las reglas.

## D78 · Tres biomas en línea, barreras por jugador y precios

Decisión de constructor del plan del sprint 5 ([plan-s5.md](plan-s5.md#mundo-y-biomas-configworld-configbiomes-configbiomeprices-d78)).
Aplica D02, D11 y D28.

- **Regla:** los biomas van uno tras otro en el orden de `Config.World.BiomeOrder` (`Meadow`,
  `Swamp`, `Canyon`), 400 studs cada uno. Un bioma que no está en `Config.Biomes` no existe para
  nadie: así se recorta `Canyon`.
- **Regla:** cada bioma tras el primero tiene una barrera al borde cercano. Es una pared en un grupo
  de colisión propio (`GateSwamp`, `GateCanyon`) que choca solo con el grupo de personaje de quien no
  lo abrió (`Characters`, `CharactersSwamp`, `CharactersSwampCanyon`, uno por cada prefijo de los
  biomas abiertos). Los grupos de personaje no chocan entre sí, y los carros no chocan con ninguno
  ni con las barreras. Abrir un bioma cambia el grupo del personaje en el acto.
- **Regla:** precios de partida 40.000 (`Swamp`) y 750.000 (`Canyon`, que exige `Swamp`), en
  `Config.BiomePrices`, puestos para que el jugador simulado abra `Swamp` tras el primer
  renacimiento y `Canyon` tras el tercero. `BuyBiome` rechaza con `not_available`, `already_open`,
  `needs_previous` y `no_coins`, en ese orden, y cobra con `Wallet` (motivo `biome`).
- **Regla:** capturar una bestia de un bioma no abierto se rechaza con `locked`. Un perfil no puede
  tener `Canyon` sin `Swamp`.
- **Camino de reserva:** si los grupos de colisión por jugador fallan con Server Authority, el
  servidor devuelve con `Movement.teleport` a quien cruza una barrera cerrada.
- **Coste si es un error:** precios en `Config`; la barrera es un grupo de colisión y un montaje.

## D79 · Perfil versión 4

Decisión de constructor del plan del sprint 5 ([plan-s5.md](plan-s5.md#perfil-versión-4-y-su-migración)).
Aplica D24 y D74; precisa la ficha de R001-T065 («el estado del carro no se guarda»).

- **Regla:** la versión 4 añade `biomes` (los biomas comprados, sin `Meadow`, sin repetir) y
  `cartBroken`. La migración 3 → 4 pone `{}` y `false` solo si faltan. Lo aparcado no se guarda: al
  entrar, el carro sale enganchado.
- **Regla:** el carro roto **sí** se guarda, para que salir y volver no sea una reparación gratis.
- **Regla:** un nombre de bioma conocido pero ausente de `Config.Biomes` (un `Canyon` recortado)
  vale en el perfil y no abre nada.
- **Regla:** ensayo en staging encadenado con D64 y D74 (`trials/D79-migracion-perfil-v4.md`):
  ninguna build con R001-T059 se publica en staging antes de su paso 1, y después ninguna sin él. Lo
  preferido es hacer D74 con una build del sprint 4 antes; si no, D79 lleva el perfil de 1 o 2 a 4 en
  una carga y su paso 1 cuenta para los ensayos anteriores.
- **Coste si es un error:** el perfil cambia de versión y una vuelta atrás exige otra migración.

## D80 · Obstáculos de Swamp y Canyon

Decisión de constructor del plan del sprint 5 ([plan-s5.md](plan-s5.md#obstáculos-configbiomes-configtrip-d80)).
Aplica D57 y la spec («Biomas y obstáculos»). Recoge el aplazado del sprint 3 «`Hazards` cuenta un
empujón ≤ 25 studs».

- **Regla:** cada bioma conserva los obstáculos de los anteriores (`Swamp` y `Canyon` tienen 4 filas
  de baches). Barro: charcos que quitan `MudSlow` (40 %) del ritmo a cualquiera, con o sin carga, sin
  bajar el `Sleep`. Rocas: piezas sólidas; un paso que entra en su huella ampliada `RockMargin`
  cuenta un tropiezo `rock`, una vez por segundo y roca. Bestias salvajes: patrullan un tramo como
  función del tiempo (el servidor no las mueve; el cliente las dibuja) y embisten (`ram`) a quien
  lleva carga a `RamReach` studs, cada `RamCooldownSeconds` por jugador.
- **Regla:** `Hazards` cuenta un paso solo si cabe en un fotograma:
  `BaseWalkSpeed × MaxFactor × dt + StepSlackStuds`. Sustituye a `MaxStepStuds`.
- **Coste si es un error:** números en `Config`; las bestias salvajes no tienen `Humanoid` ni física.

## D81 · Especies de Swamp y Canyon, y la Legendary

Decisión de constructor del plan del sprint 5 ([plan-s5.md](plan-s5.md#las-ocho-especies-nuevas-y-las-tres-legendary)).
Aplica D54.

- **Regla:** ocho especies y tres `Legendary` de partida con los números de la tabla de plan-s5.md.
  Dentro de cada bioma, cada rareza tiene más de los cuatro números que la anterior; cada especie de
  un bioma vale y pesa más que la `Epic` del anterior. Las especies de `Canyon` bajan su barra más
  despacio que la `Epic` de `Meadow` porque están más lejos.
- **Regla:** las `Legendary` viven en `Config.Legendary`, que `BeastRegistry` lee después de
  `Config.Beasts`. Una viva a la vez: cada 600 a 900 s aparece una en un bioma al azar de los que
  existen, en la banda 0,85–0,97, con su mutación tirada, y se avisa a todo el servidor (clave
  `legendary`). Si sigue dormida cuando toca la siguiente, desaparece (`Vanished`); llevada o suelta,
  sigue su camino.
- **Coste si es un error:** números y nombres en `Config`; esperan el visto bueno del usuario.

## D82 · Ritmo con biomas y carros

Decisión de constructor del plan del sprint 5 ([plan-s5.md](plan-s5.md#ritmo-esperado-d82)).
Cambia D65 (precios de `Cage` y `Suspension`) y D73 (renacimiento 9). Recoge el aplazado de
R001-T056 sobre el margen del ritmo.

- **Regla:** la simulación amplía la política de D73: renace si puede; si no, compra el bioma
  siguiente si le llega; después la mejora más barata; con el corral lleno caza lo que más da y
  vende lo peor; con carro trae tantas bestias como caben mientras la primera llega dormida, con el
  peso a la mitad.
- **Regla:** metas: `Swamp` se compra entre el 1.er y el 2.º renacimiento; `Canyon`, entre el 3.º y
  el 4.º; las ventanas de los renacimientos 1 y 2 se cumplen desde las parcelas 1, 4 y 8; cada
  renacimiento tarda más que el anterior (del 1 al 10 con `Canyon`, del 1 al 6 sin él).
- **Regla:** las ventanas se miden con el jugador de D73 (30 s de caminadora por viaje). Con 15 s el
  2.º renacimiento cae fuera (2.864 s): se anota en `docs/balance.md` y queda como pregunta al
  equipo.
- **Regla:** `Cage` 2.000, 6.000, 18.000, 54.000 y 162.000; `Suspension` 1.500, 4.500, 13.500, 40.500
  y 121.500 (2,5 veces D65), y el renacimiento 9 pide 600.000 de `Speed` (antes 550.000, que lo
  hacía más corto que el 8.º).
- **Coste si es un error:** números en `Config`; las pruebas de `tests/balance/` dicen al momento si
  una meta se rompe.

## D83 · Las bestias pasan a la spec 002 y su trabajo aquí queda en pausa

Decisión del usuario del 2026-12-13, al aprobar la
[spec 002](../002-generador-de-criaturas/spec.md). Modifica D17 para las bestias.

- **Regla:** el aspecto de las bestias deja de ser «bloques con neón, cómico, de 9 a 14 años»: es
  vóxel de tacos, nada infantil, y lo produce el generador de la spec 002. La interfaz no cambia.
- **Regla:** el trabajo de bestias de esta spec queda en pausa hasta que el generador entregue las
  cuatro de `Meadow`; entonces se vuelve a planificar el lanzamiento. Lo del sprint 5 que no
  depende del aspecto puede seguir. Al pausar, `main` estaba en `a3470f8`, R001-T105 tenía un
  commit sin revisar en su rama y R001-T064 cambios sin commit en su carpeta.
- **Regla:** R001-T069 (aspecto de las once especies nuevas) se sustituye por los hitos de la
  spec 002.
- **Pendiente en esta spec,** como reglas nuevas del juego que nacen en la 002: el tamaño como
  rasgo de la bestia (pequeña, normal y grande; la grande pesa más y paga más), el paseo de las
  bestias despiertas por el corral, el ajuste «Beast effects» (Auto, High, Low) y quitar el «Zzz».
- **Coste si es un error:** el lanzamiento previsto para el 2027-01-01 se retrasa lo que tarde el
  generador.

## D84 · Una bestia que escapa se levanta, se gira y huye de quien la perdió

El usuario pidió el 2026-12-21 arreglar la huida: avanzaba a saltos, no se giraba y aparecía dentro
del jugador. Las reglas concretas son del constructor.

- **Causas:** el servidor mueve a las sueltas cada 0,2 s y el cliente copiaba esa posición tal cual;
  las colocaba sin orientación; y las soltaba en el punto exacto del jugador, con un cuerpo que
  volvía a chocar y un rumbo al azar que podía devolverlas a través de él. Además corrían desde el
  mismo instante en que empezaban a levantarse.
- **Regla:** la que escapa despierta cae a 5 studs de quien la perdió, en diagonal hacia delante,
  mirando hacia donde él mira; tarda 1 s en levantarse y corre en esa diagonal, con hasta 45° a cada
  lado. Así quien sigue andando no la atraviesa. El lado se alterna, y dos despiertas de un carro
  roto caen separadas. Los tres valores están en `Config/Trip`. La que cae dormida se queda donde
  cayó, como antes.
- **Regla (rocas de `Canyon`, 2026-12-22):** si en esa diagonal hay una roca, cae al lado de quien la
  perdió o en diagonal detrás, y si tampoco cabe, en el otro lado. Al correr rebota en las rocas como
  en los bordes del mapa. Solo entre rocas donde no cabe su cuerpo sale en línea recta.
- **Regla:** una bestia suelta no choca con nadie. Se puede alcanzar y capturar igual.
- **Regla:** el servidor sigue moviéndolas cada 0,2 s; el cliente desliza y gira el dibujo de un
  punto al siguiente en 0,25 s, así que va unos 3 studs por detrás. La marca `!` cuelga del dibujo.
- **Coste si es un error:** durante ese segundo quieta es más fácil de capturar para los demás; se
  corrige con `LooseRiseSeconds`, que no puede bajar de lo que dura el gesto de levantarse.

## D85 · La tienda trabaja por claves, y lo que no tiene identificador dice «Coming soon»

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor del plan del
sprint 6 ([plan-s6.md](plan-s6.md#tienda-configshop)). Aplica D15 y D25; cambia la ficha de R001-T074.

- **Regla:** el código nombra cada pase y producto por su clave (`SpeedX2`, `DoubleCoins`); solo
  `Infra/Marketplace.luau` sabe su identificador de Roblox. Un `Id` a 0 quiere decir que no está a la
  venta: el servidor arranca, el panel dice `Coming soon` y no hay botón que pulsar.
- **Regla:** el cliente pide (`BuyProduct`, `BuyPass`, `SecondChanceRequest`); el servidor comprueba
  si puede comprarse y abre él el aviso de Roblox. Un aviso a la vez por jugador.
- **Motivo:** los pases reales no se pueden crear sin el usuario, y un botón que falla es peor que uno
  que no está. Que producción no salga con identificadores a 0 lo comprueba R001-T086.
- **Coste si es un error:** exigir los identificadores es una comprobación en `Config/ValidateShop`.

## D86 · Un recibo se entrega una vez y se confirma solo cuando quedó guardado

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor. Precisa la regla 7
de «Datos y compras» de la guía.

- **Regla:** si el perfil está cargando, el recibo espera. Roblox no repite un recibo por tiempo: solo
  con otra compra o al volver a entrar, así que un `NotProcessedYet` inmediato dejaría al jugador sin
  lo que pagó. Con el jugador ausente o la carga fallida, `NotProcessedYet`.
- **Regla:** un recibo pagado da siempre algo visible, exactamente una vez, o queda sin confirmar para
  que Roblox lo vuelva a entregar; nunca acaba en «nada para siempre». Roblox no reembolsa lo que queda
  sin confirmar (documentación de `MarketplaceService`, 2026-12-22).
- **Regla:** entregar y anotar el `PurchaseId` van juntos, sin esperas. Se responde `PurchaseGranted`
  cuando los datos que el almacén dice haber guardado contienen ese identificador
  (`Persistence.saveConfirmed`). Un recibo ya anotado no entrega nada: solo confirma.
- **Regla:** nada pagado se pierde. `Calm Refill` con las cargas llenas e `Instant Repair` sin carro
  roto pagan monedas y se lo dicen al jugador, igual que un escalón de `Speed` que ya se tiene. Cuántas, lo
  dice D142: las que compra su precio.
  Uno cuyo anterior falta queda sin confirmar, el jugador lee que espera, y se entrega solo en cuanto
  tenga el anterior.
- **Regla:** un producto pagado no se vuelve a ofrecer hasta que su recibo se procesa (60 s como máximo).
  La fila de un producto no se quita de `Config.Shop` mientras exista en Roblox.
- **Regla:** `ProcessReceipt` queda puesto en la primera línea útil de `Main`, antes de todo lo que puede
  lanzar (`Infra/ReceiptDesk`, que no requiere nada), y responde que no hasta que `Shop` atiende. Sin él,
  Roblox da por cerrados los recibos por su cuenta y no vuelven (documentación, 2026-12-22): un arranque
  cortado por un `Config` roto perdería compras pagadas. Lo vigila `tools/arch`.
- **Coste si es un error:** cada regla es una rama de `Shop/Receipts` o `Shop/Grants`.

## D87 · Los pases se leen vivos y también cuentan para la ausencia

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor. Aplica la regla 8
de la guía; cambia «exigen `Owned`» de la ficha de R001-T076.

- **Regla:** vale `Active` de `GetPassOwnershipAsync`, que incluye a quien está en una prueba gratuita:
  Roblox pide darle lo mismo que a un comprador, y aquí ningún beneficio de un pase se guarda. Se lee
  al entrar, al cerrarse su aviso y cada 60 s; si una lectura falla, sigue lo último que se supo.
- **Regla (corregida dos veces tras la revisión de R001-T076):** solo una lectura de Roblox da un pase o lo quita.
  El cierre del aviso es una pista: lo manda el cliente, y uno modificado puede decir que compró. Al
  principio ese cierre daba el pase 5 min; después lo prestaba 60 s una vez por visita, pero entrar otra vez
  renovaba el préstamo, y un script que abre, finge el cierre y vuelve a entrar tenía todos los pases gratis. Ya
  no hay préstamo.
- **Regla:** el cierre con `true` del aviso que abrió la tienda deja el pase **pendiente**: se lee en el acto y
  cada 2 s durante 60 s, hasta que Roblox diga que sí; una sola serie de lecturas por jugador, aunque haya
  varios pendientes, y cada 10 s si fallan. Mientras, el servidor lo publica en `shop.pending`, nunca como propio, y
  no abre otro aviso de ese pase. Pasados los 60 s siguen las lecturas de siempre, cada 60 s.
- **Regla (R001-T082):** el servidor publica en `shop.unread` los pases a la venta que Roblox aún no ha leído ni una
  vez. El panel no les pone precio (`Loading…`): el jugador puede tenerlos ya. Por lo mismo, `BuyPass` responde
  `not_ready` y no abre aviso.
- **Regla (R001-T082):** una lectura que no contesta en 30 s cuenta como fallida y se repite como las demás. Lo que
  diga después solo cuenta si es que sí, y si ninguna lectura más nueva ha contestado ya: un sí viejo no pisa un
  no más reciente.
- **Regla:** un pase comprado o probado desde el botón de la tienda de Roblox cierra sin aviso nuestro: vale una
  lectura, como mucho una cada 5 s por jugador, y nada más.
- **Sin comprobar:** dependemos de que Roblox confirme pronto. La documentación dice que la caché de
  `UserOwnsGamePassAsync` se pone al día al dispararse ese evento y que `Active` coincide con ella; de
  `GetPassOwnershipAsync` no dice nada propio, ni su límite de peticiones. **La primera compra real de un pase en
  staging se cronometra:** segundos entre el cierre del aviso y el beneficio. Si pasa de unos segundos, hay
  que revisar esta regla antes de vender pases.
- **Regla:** los factores se multiplican: `2x Coins` × `VIP` (×2,2), y escalera × `VIP` en la
  caminadora. `Auto Collect` cobra cada 3 s.
- **Regla:** si un pase se lee después de abrir el corral, lo producido en la ausencia se completa al
  saberlo, solo por la diferencia con lo que ya se pagó y sin esperar a los demás pases. Cuentan los que el
  jugador ya tenía al entrar, según su primera lectura: uno comprado después no dobla la ausencia. Si sale
  antes de que se lean todos, lo que falte se pierde y se cuenta en el registro (`absence_incomplete`).
- **Coste si es un error:** pasar a `Owned` es una palabra en `Infra/Marketplace.luau`.

## D88 · Precios de partida en Robux y paquetes que crecen con el corral

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor. La spec no da
cifras: las propone el constructor y las aprueba el usuario (R001-T072).

- **Regla:** `Speed` x2 99, x4 249, x8 599 y x16 1.299; `2x Coins` 299, `Auto Collect` 149, `VIP` 199;
  monedas 49, 199 y 499; `Calm Refill` 19, `Instant Repair` 29 y `Second Chance` 39.
- **Regla:** un paquete da los segundos de producción del corral de quien compra (5 min, 30 min y 2 h), con
  mínimos de 1.000, 8.000 y 40.000, y sin pasar del tope de D105 (10 %, 40 % y 100 % del siguiente
  renacimiento). El tope se construye a la vez, en R001-T073 y R001-T075. El panel enseña la cantidad exacta
  antes de comprar, y el jugador recibe esa o más mientras siga en la sesión; si el recibo llega en otra, lo que
  valga el paquete en ese momento. Lo que se paga cuando un producto ya no sirve de nada (2 min de producción,
  mínimo 400) nunca pasa del paquete pequeño. No hay azar.
- **Motivo:** la producción crece miles de veces entre el primer renacimiento y el décimo; una cantidad
  fija sería un regalo al principio y nada al final.
- **Coste si es un error:** números en `Config.Shop`; hacer fijos los paquetes es una línea de
  `ShopRules.packCoins`.

## D89 · La ventana de escape se abre solo si hay forma de salvar la bestia

> Cambiada por D144: el primero es gratis y la ventana dura 10 s.

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor. Sustituye a D32 y
precisa «Escape» de la spec.

- **Regla:** se abre como dice la spec, pero solo si `Second Chance` está a la venta. Con uno guardado
  no hay ventana: se aplica en el acto. Sin nada de eso, el escape es inmediato, como en D32.
- **Regla:** los 30 s se cuentan desde que se abrió. Si el jugador cierra el aviso sin comprar, la carga
  queda suelta en ese momento.
- **Regla:** mientras está abierta no hay tropiezos, `Calm`, entrega ni capturas con esa carga, y la
  jaula de un carro no se rompe ni se rellena. Si el servidor cancela el viaje, la jaula queda a 50: el
  carro sigue entero, como pide la spec.
- **Regla:** salvar sube a 50 las barras que estén por debajo; una bestia del carro dormida a 80 se
  queda en 80. La spec dice «`Sleep` a 50», que en brazos es lo mismo. Lo salvado ya no despierta en ese
  viaje (D114).
- **Regla:** sin compra, la carga queda suelta donde se abrió la ventana (D114), y un carro que vuelve
  reparado mientras está abierta no la salva.
- **Coste si es un error:** condiciones de `Trip/Escape.luau`, cada una con su prueba.

## D90 · El tutorial lo mueve el servidor con lo que ve

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor. Aplica D09 y D27;
quita la acción `TutorialAdvance` de la ficha de R001-T073.

- **Regla:** seis hechos que el servidor ya conoce: cargar, entregar, cobrar, llegar a 150 de `Speed`
  (30 s de caminadora), entregar una `Rare` o mejor y comprar una mejora. El cliente no dice que
  terminó un paso (invariante 1). Lo que el jugador ya hizo no se le vuelve a pedir.
- **Regla:** el paso 5 señala la `Snorehorn`, que con 150 de `Speed` llega dormida. Enseña `Calm` y no
  lo exige. Mientras no se entrega la primera, una `Common` cargada no baja de 15.
- **Regla:** empieza cuando el jugador ve el juego (`Player.Presence`), no bloquea nada, y un perfil que
  ya jugó antes de la versión 5 lo tiene por hecho.
- **Coste si es un error:** hechos y textos en una tabla; exigir `Calm` es un hecho más.

## D91 · Qué se mide y cómo no pasarse del límite

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor.

- **Regla:** embudo de entrada de siete marcas: `Start` y los seis pasos, para ver cuántos no llegan ni
  a la primera captura. Cada cambio de `Wallet` es un evento de economía, salvo los de `DevTools`; los
  cobros se juntan cada 60 s. Eventos propios: `TripEnd`, `Breakout` y `Rebirth`.
- **Motivo:** Roblox admite 120 + 20 por jugador llamadas por minuto, y la placa cobra dos veces por
  segundo.
- **Regla:** ningún evento lleva nombre ni identificador del jugador en sus campos. En Studio van al
  registro local.
- **Coste si es un error:** una tabla en `Rules/AnalyticsMap`.

## D92 · Perfil versión 5

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor. Aplica D24 y D79.

- **Regla:** añade `speedStep` (0 a 4), `secondChances`, `tutorialStep` (pasos cumplidos, 0 a 6) y
  `purchaseIds` (los 300 últimos). La migración 4 → 5 pone cada uno solo si falta, y da por hecho el
  tutorial a quien tenga bestias, monedas (en el saldo o en el corral), mejoras, `Speed`,
  renacimientos, algún bioma comprado o una `Energy Drink` tomada. Renacer conserva los cuatro.
- **Regla:** ensayo en staging encadenado con D64, D74 y D79 (`trials/D92-migracion-perfil-v5.md`):
  ninguna build con R001-T073 se publica allí antes de su paso 1, y después ninguna sin él.
- **Coste si es un error:** el perfil cambia de versión y una vuelta atrás exige otra migración.

## D93 · Las compras se prueban con un mercado simulado

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor.

- **Regla:** donde existe `DevTools` (Studio y el universo de pruebas), lo que tiene `Id` 0 se vende de
  mentira: el recibo falso recorre el mismo camino que uno real. Un atajo elige si la compra se hace,
  se cancela, llega tarde, llega dos veces o llega detrás del recibo del escalón siguiente. Lo que tiene `Id` va siempre al mercado real.
- **Motivo:** permite ver E10, E17 y E18 sin crear productos ni gastar.
- **Coste si es un error:** una línea en `Main.server.luau`; en cualquier otro universo no se crea.

## D94 · Reparto del sprint 6

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor.

- **Regla:** ninguna tarea de código espera a los precios, los productos reales ni las subidas
  (R001-T072, R001-T074 y R001-T083, del usuario). R001-T081 va antes que los recibos, que necesitan
  saber si un guardado terminó. Dos tareas nuevas: R001-T108 (botón `Second Chance`, flecha e
  indicaciones, que salen de R001-T082) y R001-T109 (compras de prueba).
- **Regla:** ninguna tarea necesita otra integrada que no esté en sus dependencias. R001-T076 espera a
  R001-T109; R001-T077, a R001-T079, y prueba la protección de la primera `Common` con el `Trip` real. Los
  recorridos con todo junto son del cierre.
- **Regla:** el cierre anota como pendientes la compra real, el ensayo, el panel de analítica y el
  teléfono; no los da por hechos.
- **Coste si es un error:** ninguno en el código; es orden de trabajo.

## D95 · La colección anota lo entregado y paga una vez por bioma

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor.

- **Regla:** se anota cada especie y cada mutación que el jugador entrega, también la que vende en la puerta.
  Las bestias que ya tenía en el corral cuentan, y se repasan **cada vez que entra**: ninguna nota se pierde. El
  tamaño no se anota.
- **Regla:** con las cuatro especies de un bioma el jugador pide su premio, una vez en la vida: 5.000 en
  `Meadow`, 40.000 en `Swamp` y 400.000 en `Canyon`. No llega solo: hay que tocar el botón, y se da por cobrado
  solo cuando las monedas están en el saldo.
- **Motivo:** entregar es el hecho que cuesta; capturar premiaría perderla. Los premios son el 25, el 8 y el 10
  % del renacimiento en el que se completa cada bioma (1.º, 3.º y 5.º): se notan y no lo saltan. Pedirlo lleva
  al panel.
- **Coste si es un error:** tres números en `Config.Collection`; anotar al capturar es cambiar una señal.

## D96 · Tres tamaños: la grande pesa y paga más

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor. El usuario
pidió los tres tamaños y que la grande pese y pague más; D16, D47 y D98 de la spec 002 dejaron los números
a esta spec.

- **Regla:** al nacer, 15 % `Small` y 10 % `Large`. Peso × 0,8 y × 1,25; monedas × 0,8 y × 1,5. Una
  `Legendary` siempre es normal. El tamaño va con la bestia en `size`, en el atributo `Size` y en el perfil; sin
  valor es normal.
- **Regla:** el tamaño se tira con un generador propio, para que las semillas de siempre den lo mismo.
- **Regla:** el tutorial no señala una grande si hay otra: con los 150 de `Speed` del paso 5 (D90) una
  `Snorehorn` normal llega dormida y una grande pide 215.
- **Regla:** el dibujo a 0,8 y 1,25 y los nombres `CreatureView.Sizes`, `SizeAttribute` y `playDrawing` son los
  de D98 y D99 de la 002. Se hacen aquí (R001-T114, T111 y T120); a R002-T022 le queda la vista previa y a
  R002-T026 el ensayo P3.
- **Motivo:** la grande cansa más de lo que ocupa y compensa llevarla; la media de monedas sube solo un 2 %, y
  una `Common` grande sigue llegando dormida con `Speed` 0 (E02).
- **Coste si es un error:** seis números en `Config.Sizes`; quitarlos es poner las dos probabilidades a 0.

## D97 · Perfil versión 6

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor.

- **Regla:** gana `collection`, `collectionClaimed`, `settings` y `size` opcional en cada bestia, en una sola
  migración de la 5 a la 6. Una especie anotada que ya no existe se ignora.
- **Regla:** lo que venga roto en esos cuatro campos se repara antes de comprobar el perfil y se cuenta; nunca
  impide entrar. Se quita solo la parte rota: un ajuste vuelve al de fábrica, una nota rota desaparece y el
  corral la repone, y una bestia de tamaño desconocido queda normal. Monedas, bestias y compras siguen siendo
  estrictas.
- **Motivo:** una migración en vez de tres. Lo que no afecta a monedas ni a bestias no puede dejar a nadie
  fuera.
- **Regla:** ensayo encadenado con D92, D79, D74 y D64 antes de publicar en staging.
- **Coste si es un error:** volver a la versión 5 exige otra migración.

## D98 · Ajustes guardados y `Beast effects` que solo baja

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor. `Auto`, `High` y
`Low` son de D29 de la spec 002.

- **Regla:** tres ajustes: `Sound`, `Music` y `Beast effects`. Valen al instante y se guardan en el perfil. La
  música espera a los ajustes, o 5 s. El primer cambio se manda en el acto y cerrar el panel manda lo que falte:
  salir enseguida no lo pierde.
- **Regla (enmienda del 2026-12-22, revisión de R001-T087):** cada petición lleva solo lo que el jugador cambió,
  al menos un ajuste, y el servidor lo junta con lo guardado. Antes iban los tres siempre: un toque en `Sound`
  antes de que llegaran los ajustes habría guardado los de fábrica sobre lo que el niño eligió.
- **Regla:** `Low` quita partículas, confeti, destellos y el halo de las piezas que brillan, y anima menos
  bestias, como dice D29 de la 002.
- **Regla:** `Auto` empieza en `Low` si la calidad guardada del aparato es de 1 a 3, y si no en `High`. Baja a
  `Low` tras 5 s seguidos por debajo de 28 fotogramas por segundo, sin contar los 15 primeros ni un tirón
  suelto, y no vuelve a subir hasta la próxima sesión. Lo medido con la ventana sin foco desde el arranque no cuenta: si lo
  primero que dice Roblox del foco es que ha llegado, `Auto` empieza otra vez (R001-T097).
- **Motivo:** Roblox no dice a un script el nivel automático en curso, así que se mide. Subir y bajar solo se
  vería como un fallo.
- **Coste si es un error:** cinco números en `Config.Effects`.

## D99 · El corral está vivo y no gasta red

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor. Que las bestias
paseen despiertas lo pidió el usuario (D39 y D99 de la spec 002).

- **Regla:** cada bestia anda a 2,5 studs por segundo hasta un punto del corral y descansa, en tramos de 14 s.
  El tramo sale de la parcela, el hueco y el reloj del servidor: todos ven lo mismo sin un solo mensaje. Al
  vender una, las que cambian de hueco andan hasta su sitio nuevo: nunca saltan, aunque durante ese tramo dos
  jugadores las vean en sitios algo distintos.
- **Regla:** no chocan entre sí. De lejos se mueven cuatro veces por segundo; en `Low`, los corrales ajenos se
  quedan quietos.
- **Motivo:** moverlas en el servidor serían hasta 240 piezas replicadas para un adorno.
- **Coste si es un error:** dos bestias pueden cruzarse por dentro; separarlas es una regla más en
  `PenWalkRules`.

Precisada al construirla (R001-T112), también provisional:

- **Regla:** los puntos de descanso son una rejilla de 35 que las bestias de una parcela recorren por turno, y cada una
  sale 0,4 s después de la que ocupa su destino. Así dos centros en reposo quedan siempre a 2 studs o más. Con
  puntos al azar, de 30 bestias había unas diez parejas descansando una dentro de otra.
- **Regla:** media vuelta tarda 1,2 s, no 0,3, y una bestia avanza solo en la medida en que ya mira a donde va:
  no se desliza de lado ni gira de golpe.
- **Regla:** al vender una, las que cambian de hueco acaban antes el tramo que llevaban. Si no, medio corral se
  daría la vuelta a la vez. Después se quedan quietas más o menos un tramo, unos 14 s: ya están donde acaba el
  siguiente de su hueco nuevo.
- **Regla:** entre 30 y 60 studs, un corral se mueve un fotograma sí y otro no.
- **Sabido:** las bestias mayores que ese hueco, sobre todo las `Epic` de bloques, siguen tocándose en un corral de 30: no
  caben en 26 × 18 studs.

## D100 · La bestia se lleva abrazada

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor.

- **Regla:** va de lado contra el pecho, apoyada en los antebrazos, y las dos manos la tocan.
- **Regla:** los brazos los mueve `IKControl`. Si no sirve con el avatar, se giran los hombros por código; si
  tampoco, la bestia va pegada al pecho sin mover los brazos. No se sube ninguna animación.
- **Motivo:** hoy flota a 3 studs. De lado ocupa menos hacia delante y deja ver el camino.
- **Coste si es un error:** seis números en `BeastLook.Hold`; una animación subida la sustituiría entera.

## D101 · Sin `Zzz`, y la baliza es un contorno

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor. Quitar el
`Zzz` lo pidió el usuario.

- **Regla:** ninguna bestia lleva letras. Se sabe que duerme porque respira y hace una burbuja, también las de
  bloques.
- **Regla:** la bestia suelta que se puede coger se marca con contorno, flecha y texto, sin teñirla.
- **Motivo:** el relleno amarillo escondía la mutación y la rareza justo al decidir si vale la pena.
- **Coste si es un error:** un número (`FillTransparency`).

## D102 · Sonido en dos grupos y sin subir nada

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor.

- **Regla:** un volumen para la música y otro para los efectos. Ronca una sola bestia, la más cercana.
- **Regla:** solo entra audio publicado por Roblox o por sus socios con licencia, o el que el juego ya usa. Lo que
  no se encuentre calla y queda listado.
- **Motivo:** el usuario no autorizó subir sonidos, y un audio de un particular puede desaparecer o reclamarse.
- **Coste si es un error:** cambiar un id en `UI/Assets.luau`.

## D103 · Teclas de la interfaz y menú `More` en el teléfono

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor.

- **Regla:** `X` y `ButtonB` cierran el panel; `DPadUp` entra al menú con mando; `1` a `7` abren y cierran los
  paneles. Las acciones de siempre no cambian. Cada botón enseña la tecla del aparato en uso.
- **Regla:** las acciones de interfaz las crea el cliente; las del juego siguen siendo del servidor (D61).
- **Regla:** con mando el foco entra en el panel al abrirse y se suelta al cerrarse, para poder saltar.
- **Regla:** en el teléfono quedan fuera `Pen`, `Upgrades` y `Rebirth`, y una cuarta ficha, `More`, guarda
  `Biomes`, `Index` y `Settings`. La tienda sigue donde la puso el sprint 6. En tableta y PC no hay `More`: todo
  está a la vista. Las cifras abren cada panel sin pasar por él.
- **Motivo:** `Escape` y `Tab` son de Roblox; `X` coincide con el dibujo del botón de cerrar. En el teléfono
  solo caben cuatro fichas sin tocar el carro ni la palanca; vender, mejorar y renacer son el bucle, y el bioma
  se compra una vez y también en su barrera.
- **Coste si es un error:** una tabla en `Config/Input` y otra, de qué va fuera, en `PanelButtons`.

## D104 · Studio en PC con un quinto del presupuesto del teléfono

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor.

- **Regla:** sin teléfono, cada sistema propio debe caber en 0,3 ms en el PC (1,5 ms en el teléfono) y ningún
  fotograma pasar de 33 ms. E11 queda PARCIAL hasta medirlo en un teléfono.
- **Motivo:** la proporción es una estimación prudente, no una medida. Un tope más duro avisa antes.
- **Coste si es un error:** se corrige con la primera medida real.

## D105 · Un paquete de monedas no salta el siguiente renacimiento

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor. Cambia una
parte de D88.

- **Regla:** los paquetes siguen dando 5 min, 30 min y 2 h de producción, pero no más del 10 %, el 40 % y el 100
  % de lo que cuesta el siguiente renacimiento. Los mínimos bajan a lo que quepa: a un jugador nuevo, 1.000,
  8.000 y 20.000. Con los diez hechos no hay tope.
- **Regla:** lo que se paga por un producto que ya no sirve de nada nunca pasa del paquete pequeño, y un escalón
  de `Speed` repetido paga un paquete con su mismo tope. Si no, comprar lo que no toca saldría mejor que comprar
  monedas. Cuánto paga cada uno lo dice ahora D142.
- **Regla:** se construye en el sprint 6 (R001-T073 y R001-T075), una sola vez; R001-T089 solo ajusta los
  números.
- **Motivo:** la ficha de R001-T089 lo pide. Con D88 sola, 2 h de corral en el segundo renacimiento pasan del
  millón y ese renacimiento cuesta 150.000: las monedas de más se perderían al renacer.
- **Regla:** el panel enseña la cantidad exacta antes de comprar, y el jugador recibe esa o más.
- **Coste si es un error:** tres números en `Config.Shop`. Afecta al valor de los precios que el usuario aún no
  aprobó (R001-T072).

## D106 · Cada pantalla, en tres tamaños y con sus cinco estados

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor.

- **Regla:** toda pantalla se mira en 667 × 375, 1024 × 768 y 1920 × 1080, en horizontal, vacía, cargando,
  bloqueada, sin dinero y con error, contra doce criterios escritos. Solo se arregla lo que falla uno.
- **Regla:** una prueba monta esos estados y falla si un botón se sale de la pantalla o de su ventana, tapa a
  otro o la palanca, mide menos de 44 px o un texto no cabe. Mide px reales, tras la escala, en la pantalla que
  queda bajo la barra de Roblox (59 px): en el teléfono, 316 px de alto y no 375.
- **Regla:** un panel que no cabe se desplaza o se pliega; el botón por el que se abre está siempre a la vista.
- **Regla:** la tarea que toca una pantalla deja verdes sus pruebas; ninguna empieza con la puerta en rojo.
- **Regla:** los textos del jugador viven en `Config/Copy/`.
- **Motivo:** los solapes de esta noche se vieron tarde y a ojo.
- **Coste si es un error:** ninguno en el juego; son pruebas y textos movidos.

## D107 · Reparto del sprint 7

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor.

- **Regla:** trece tareas nuevas: R001-T110 (ajustes), T111 (tamaños), T112 (corral vivo), T113 (brazos), T114
  (dibujo de bestias), T115 (sesión, guardado y atajos), T116 (repaso del HUD), T117 (efectos y luz), T118
  (herramientas, hecha), T119 (pruebas de pantalla y `More`), T120 (tamaños en la interfaz), T121 (defectos del
  viaje) y T122 (repaso de los otros paneles). T119 a T122 salen de partir T087, T111, T115 y T095.
- **Regla:** T114, cuando se integre R001-T069, y detrás T113 van antes que los contratos del sprint 6
  (R001-T073).
- **Regla:** R001-T086, R001-T096 y R001-T098 son del usuario; su lista está en plan-s7.md. Ninguna otra tarea
  las espera.
- **Regla:** si falta tiempo sale primero la colección (D28), luego T117 y el paseo de los corrales ajenos.
- **Coste si es un error:** ninguno en el código; es orden de trabajo.

## D108 · El ritmo del 10.º renacimiento se mide con el jugador mediano

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor de R001-T107. Precisa D82.
**Sustituida por D117.**

- **Regla:** del 1.º al 9.º, cada renacimiento tarda más que el anterior con cualquiera de las semillas 1 a 9.
  El 10.º se compara con el 9.º por la mediana de esas nueve partidas.
- **Regla:** los números quedan como los puso D82: `Swamp` 40.000, `Canyon` 750.000, `Cage` y `Suspension` a 2,5
  veces D65 y el renacimiento 9 con 600.000 de `Speed`.
- **Motivo:** el modelo de D82 no tira mutaciones y la simulación sí. Con un corral muy mutado los 320 millones
  de monedas del 10.º llegan antes: en 2 de 25 semillas (la 1 y la 19) tarda menos que el 9.º (4.620 s frente a
  5.240 s con la 1). Ningún número que R001-T107 puede cambiar lo arregla: el 9.º tendría que durar más que el
  8.º (5.076 s) y menos que el 10.º (4.620 s).
- **Queda para R001-T089:** subir el `Speed` del 10.º. Probado con 1.000.000: las dos semillas siguen fallando
  por unos 110 s, así que hace falta algo más.
- **Coste si es un error:** una prueba. Mientras tanto, un jugador con mucha suerte hace el último renacimiento
  algo más rápido que el penúltimo.

## D109 · En el tutorial, la primera `Snorehorn` tampoco se pierde

Provisional, tomada de noche el 2026-12-22 sin el usuario. Corrige D90, que contaba con que la `Snorehorn` llegara
dormida con 150 de `Speed` y no contó los baches: andando recto y sin `Calm` llega entre el 5 y el 8 % de las veces.

- **Regla:** mientras el jugador está en el paso 5, la barra de la `Rare` que carga no baja de 15, como la de la
  primera `Common` en el paso 2. `Calm` se sigue enseñando y sigue ayudando.
- **Regla:** durante el tutorial no se ofrece un `Second Chance` de pago: nadie paga por aprender a jugar.
- **Regla:** en el paso 4, con una bestia en brazos, la meta es llevarla a casa antes que entrenar.
- **Coste si es un error:** una condición por regla. Si el paso 5 resulta demasiado fácil, se quita la primera.

## D110 · Cómo se ven las bestias despiertas, su brillo y las que duermen en bloques

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor de R001-T114. Precisa D101.

- **Regla:** la bestia suelta se marca con un contorno blanco, sin relleno, y su «!» del mismo color. El relleno
  dorado tapaba la especie, y el oro ya dice `Legendary` y `Golden`.
- **Regla:** lo que brilla en una criatura se dibuja como mucho a 0,7 (`CreatureView.GlowMax`), diga lo que diga
  su ficha: por encima se quema a un color plano. A 0,55 dejaba de brillar.
- **Regla:** las bestias de bloques respiran como las criaturas (D122 de la spec 002): crece solo el bloque del
  cuerpo, apoyado en su base, un 2,5 % de alto y un 1,5 % de ancho en 4 s. La burbuja crece los últimos 3 s.
- **Coste si es un error:** unos números en `Config/BeastLook` y `Config/CreatureView`.

## D111 · Cómo se abraza a una bestia

Provisional, tomada de noche el 2026-12-22 sin el usuario. Completa D100 con lo que se midió en Studio (R001-T113).

- **Regla:** un avatar R15 mueve los brazos con dos `IKControl` sin suavizado y sin guía de codo, porque las dos cosas
  hacían resbalar las manos; uno R6 gira los hombros; uno sin brazos lleva la bestia pegada al pecho.
- **Regla:** en brazos una bestia ocupa como mucho 4,2 × 2,8 × 6,5 studs. Una `Epic` normal y una `Large` se ven casi del
  mismo tamaño ahí; en el suelo y en el corral, no.
- **Sabido:** de frente, una `Large` tapa los brazos y casi toda la cara de un avatar delgado. Inquieta en brazos, una
  bestia con modelo propio casi no se mueve (D122 de la 002).
- **Coste si es un error:** números en `Config/BeastLook` y `Rules/HoldRules`.

## D112 · El carro atraviesa a las bestias dormidas y vender con el corral lleno pide dos pulsaciones

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor de R001-T070, al jugar el
sprint 5. Precisa D77 y D66.

- **Regla:** el carro y su carga pasan a través de las bestias dormidas (`BeastGroup`, en `Config/World`). Un
  jugador a pie las sigue rodeando.
- **Regla:** en el aviso de corral lleno, vender pide una segunda pulsación en cualquier fila, también en la de la
  bestia que llega, igual que en `My Pen`. Cerrar el aviso olvida la venta a medias.
- **Regla:** en los dos paneles y en `Rebirth`, una segunda pulsación antes de 0,3 s no cuenta: es un doble toque.
- **Motivo:** el carro se quedaba trabado contra una bestia dormida que el jugador ya había rodeado, y un solo toque
  en la fila equivocada vendía una bestia sin vuelta atrás.
- **Coste si es un error:** una línea en los grupos de colisión, y volver a una pulsación en `FullPenPrompt`.

## D113 · Cómo se ofrece el `Second Chance` y dónde guía el tutorial

Provisional, tomada de noche el 2026-12-22 sin el usuario. Decisión de constructor de R001-T108. Precisa D89 y D90.

- **Regla:** la ventana lleva una `X` tan alta como el botón de compra. Cierra la oferta en ese cliente; el servidor
  espera hasta `endsAt`. Decir que no cuesta lo mismo que decir que sí.
- **Regla:** al empezar una ventana se cierra el panel que esté abierto, una vez: tapaba la oferta y la bestia se perdía
  sin que el jugador lo viera. Durante 0,4 s el botón no hace caso, por si el dedo iba a otro sitio.
- **Regla:** con teclado y mando se pide con `R` y `ButtonR1`. El foco no va solo al botón, porque `ButtonA` es saltar.
- **Regla:** en teléfono la frase del tutorial va abajo en el centro. Arriba tapaba la flecha.
- **Regla:** quien va a por la `Rare` del paso 5 sin usos de `Calm` pasa antes por casa: `Out of Calm! Go home to refill
  it.` y la flecha a la entrega. La meta del servidor no cambia.
- **Coste si es un error:** cada regla es una condición o un número del cliente. El atajo de `Add a rebirth` pasó de
  `ButtonR1` a `ButtonR3`.

## D114 · Lo que salva un Second Chance aguanta hasta el final del viaje

Provisional, tomada de noche el 2026-12-22 sin el usuario. Sale de jugar R001-T077 y de su revisión. Precisa
D89 y extiende D90.

- **Regla:** la barra de cada bestia que iba en la carga al salvarla no baja de 15 (`ProtectedSleep`), como en el
  paso 5 del tutorial. Vale igual para un `Second Chance` guardado que se gasta solo.
- **Regla:** solo esas bestias. Una cargada después baja como siempre, y si despierta y rompe el carro se
  pierden todas: una compra no hace segura una ronda de capturas sin fin.
- **Regla:** lo salvado aún se pierde al morir, al salir o si el carro se rompe.
- **Regla:** una carga que nadie pagó queda suelta donde se abrió la ventana, también si el jugador muere o sale
  con ella abierta. Si ese sitio está fuera del mapa, donde esté el jugador.
- **Motivo:** a 50, una `Thundernap` duraba unos 17 s: comprada lejos de casa volvía a despertar y se perdía, ya
  sin otra ventana. Y dos amigos podían llevarla a casa por turnos de 30 s sin pagar.
- **Coste si es un error:** una línea de `Escape.save` y otra de `Escape.open`, con sus pruebas.

## D115 · El proyecto fija la luz y la versión del chat

Provisional, tomada de noche el 2026-12-22 sin el usuario. Sale de R001-T078 y R001-T117. Los dos valores viven en
`default.project.json`.

- **Regla:** `Lighting` lleva `Technology = Voxel`, aunque Roblox la da por superada, junto a `LightingStyle = Soft`; y la hora va
  en `TimeOfDay`, porque `ClockTime` no se guarda.
- **Motivo:** sin `Technology`, Studio cambia `Brightness` de 2,1 a 3,13 al abrir el lugar, y ninguna prueba lo nota.
- **Regla:** `TextChatService.ChatVersion = TextChatService`.
- **Motivo:** un lugar construido con Rojo sale con el chat antiguo: sin ventana de chat ni etiqueta `[VIP]`.
- **Coste si es un error:** son líneas de un archivo. Al quitarlas hay que mirar la luz de los tres biomas y el chat en Studio.

## D116 · La limpieza de cada sesión no se corta por un fallo

Provisional, 2026-12-22. Sale de R001-T115.

- **Regla:** el trove de cada sesión, y los que cuelgan de él, sustituyen el método privado `_cleanupObject` de Trove: cada
  limpieza corre protegida, el fallo se registra y las demás siguen.
- **Motivo:** si un servicio fallaba al irse un jugador, lo que venía detrás no se limpiaba, y ahí está cerrar su guardado.
- **Coste si es un error:** se deshace en `newTrove`. Trove está fijado en 1.8.0; al actualizarlo hay que correr la puerta
  entera, y `SessionCleanup.spec` se pone en rojo si el método desaparece.

## D117 · Balance final: el 10.º renacimiento y el carro lleno desde Canyon

Provisional, 2026-12-22. Decisión de constructor de R001-T089. Sustituye a D108 y precisa D82. Cifras en
[balance.md](../../docs/balance.md#balance-final-r001-t089).

- **Regla:** el 10.º renacimiento pide 1.250.000 de `Speed` (antes 850.000). Cada uno de los diez tarda más que el anterior en
  las 100 partidas simuladas, sin medianas.
- **Motivo:** con tamaños y colección, en 55 de 100 partidas simuladas el 10.º era más corto que el 9.º. Con 1.200.000 aún
  fallaba una; con 1.250.000, ninguna, y sobran 230 s.
- **Lo que cuesta al jugador:** el 10.º pasa de 5.589 a 6.395 s de mediana en las mismas 100 partidas, unos 13 min más. El 98 % de ese
  tiempo es caminadora; en el 9.º, de 5.631 s, el 79 %. Con 850.000 el 10.º ya era un 97 %.
- **Coste si es un error:** un número en `Config.Rebirth` y dos en `LateProgression.spec`. Una vez publicado, bajarlo no perjudica
  a nadie; subirlo, sí.
- **Regla:** el carro lleno de quien acaba de comprar `Canyon` llega a casa al menos 3 de cada 4 veces, también con mejoras por
  menos del 3 % de lo que pagó; sin ninguna, como mucho 1 de cada 4 de media. Y paga más por minuto que uno lleno de `Swamp`.
- **Regla:** al jugador con todas las mejoras que nunca usa `Calm` le llegan dormidas menos de la mitad de las bestias de esos
  viajes. El tope se puso después de medir (27 % de media en los mapas de la prueba): vigila que `Calm` haga falta, no es una meta
  de diseño.
- **Regla:** con los carros 2 a 4 llega a casa, desde que hay bastantes `Easy`, una carga de `Common` con un hueco libre. El carro 5
  no se prueba.
- **Abierto, para R001-T120:** llenar los carros 3 y 5 de lo mejor que sale `Easy` los rompe a menudo un rato tras cada renacimiento.
  Llegan el 22 % de los carros 3 con 7.200 de `Speed`, el 9 % con 12.600 y ningún carro 5 con 18.000. La marca mira cada bestia sola,
  y tampoco cuenta su tamaño. El defecto del carro lleno queda cerrado solo para quien acaba de comprar `Canyon` con el carro 1.
- **Motivo:** se cumple con los números de hoy, tamaños incluidos. Con el carro 1, lo que casi nunca llegaba en R001-T070 era un
  robot sin mejoras y con dos `Calm`.
- **Coste si es un error:** solo pruebas (`Hauls.spec`). Si al jugar se pierden demasiados carros, lo primero es bajar el
  `cageDamage` de `Canyon`: cuatro números que no tocan el ritmo.

## D118 · Andando también se baja de la caminadora

Provisional, 2026-12-22. Decisión de constructor de R001-T121. Precisa D71.

- **Regla:** quien entrena se baja al empujar para andar 0,25 s seguidos, y cobra hasta ese momento. Saltar y `Stop` siguen
  igual.
- **Motivo:** andando no pasaba nada, y al jugar el sprint 6 el robot no sabía que había que pulsar `Stop`.
- **Regla:** un toque más corto no baja, y el empuje con el que se llegó no cuenta hasta soltarlo.
- **Motivo:** quien se sube andando se bajaría al instante.
- **Límite:** un empuje flojo cuenta como uno fuerte: el motor dio 1 también con 0,6. Se jugó con teclado; con el dedo y con
  mando, no.
- **Coste si es un error:** dos números en `Config/Treadmill`. Para quitarlo del todo, la llamada a `Training.watch`.

## D119 · El panel de colección sale de `Config`

Provisional, 2026-12-22. Decisión de constructor de R001-T094.

- **Regla:** las pestañas son los biomas de `Config`, en el orden de `BiomeOrder`, y al final `Legendary`. Nada del panel cuenta
  tres. Un bioma nuevo entra con sus bestias, su premio y, si lo tiene, su icono; sin icono sale su nombre o su inicial.
- **Regla:** en el teléfono las pestañas van en columna. Con más de cuatro pasan a dos columnas de iconos de 56 px, con el nombre
  de la elegida debajo. Entre lo que se toca quedan 8 px reales, también entre cinco tarjetas.
- **Motivo:** cinco biomas y `Legendary` no caben con nombre en 667 × 375 sin bajar de 44 px o tapar las tarjetas.
- **Regla:** en un bioma cerrado el botón dice `Go to Biomes` y lleva allí, en vez de `Catch 4 more`.
- **Motivo:** ahí no se puede cazar: lo que falta es abrirlo.
- **Regla:** al abrirse, el panel enseña el primer bioma con premio sin cobrar. Si la colección llega con el panel ya abierto,
  salta a él, salvo que el jugador haya elegido pestaña.
- **Regla:** la bestia se dibuja con sus colores normales aunque solo se haya entregado mutada; las gemas dicen qué mutaciones van.
- **Coste si es un error:** solo cliente (`CollectionTabs`, `CollectionOffers`, `ThemeCollection`), sin tocar perfiles ni red.

## D120 · Los ajustes se guardan con el perfil, sin pedir un guardado propio

Provisional, 2026-12-22. Decisión de constructor de R001-T110. Precisa D98.

- **Regla:** cambiar un ajuste lo deja en el perfil del servidor, y se guarda en el siguiente guardado: el de salir, el
  periódico o el que pida otra cosa. No pide uno.
- **Motivo:** los guardados se agrupan (D75). Tocar un interruptor retrasaría el de unas monedas o una bestia.
- **Límite:** si el servidor se cae antes de ese guardado, se pierde el cambio de ajuste y nada más.
- **Regla:** en `Low`, el destello de la placa del corral conserva la forma y pierde el brillo y las chispas.
- **Regla:** lo que se toca antes de que lleguen los ajustes guardados se aplica al momento y manda sobre lo guardado, solo en el
  ajuste tocado. Si el servidor lo rechaza por no estar listo, se reenvía cuando llegan.
- **Regla:** en `Low`, la luz con la que se va la puerta de un bioma recién comprado tampoco brilla ni suelta chispas.
- **Regla:** `Auto` no mide mientras la ventana está sin foco ni durante el primer segundo al volver: en PC puede ir más lenta a
  propósito, y `Auto` no vuelve a subir.
- **Precisión de D98:** la media pesa más los fotogramas largos. Un juego que va a tirones baja a `Low` aunque pase de 28 fotogramas
  por segundo: si alternan 10 y 50 ms, baja a 33.
- **Coste si es un error:** pedir el guardado es una línea en `Services/Settings`; los destellos, `PlateFlash.setDetail` y
  `GateView.setDetail`; el foco, `SettingsControls.measure`.

## D122 · El tamaño se lee sin comparar

Provisional, 2026-12-22. Decisión de constructor de R001-T120. Precisa D96 en la interfaz.

- **Regla:** el nombre lleva el tamaño delante (`Big Golden Snorehorn`, `Tiny Snorehorn`) y la tarjeta del corral y la fila del
  corral lleno, una pegatina: `BIG` naranja y `TINY` turquesa. La normal no lleva nada.
- **Motivo:** cada talla tiene su color y su palabra: se distingue sin leer el nombre, y también quien no distingue los colores.
- **Regla:** la tarjeta del corral pasa de 120 a 144 px de ancho.
- **Motivo:** `Tiny Crystal Meadow Snoozer` quedaba a 11 px en un teléfono. Con la barra de desplazamiento nunca cupieron tres por fila,
  así que no se pierde ninguna.
- **Regla:** lo que da una bestia lleva un decimal por debajo de 10 (`0.8/s`, `6.4/s`), y `8/s` si es entero.
- **Motivo:** una `Small` de la `Snoozer` decía `0/s`.
- **Regla:** con `Beast effects` en `Low`, las quietas de un corral ajeno se reparten por todo el corral en vez de llenarlo por filas.
- **Motivo:** se dibujaban una encima de otra, y tras una venta dos quedaban en el mismo punto. Hasta 12 grandes del tamaño de
  `Snorehorn` caben sin tocarse. Con el corral lleno se siguen pisando, como cuando pasean.
- **Coste si es un error:** textos en `Copy/Sizes`, colores en `Palette`, una medida en `Theme` y `PenWalkRules.clearSpot`. Nada se
  guarda.

## D123 · En brazos y en el carro, el hueco es el de una grande

Provisional, 2026-12-22. Decisión de constructor de R001-T120.

- **Regla:** cada bestia que no cabe en su hueco se dibuja a la escala con la que cabría la más grande de su especie. La grande llena el
  hueco, la normal ocupa el 80 % de eso y la pequeña, el 64 %. Una `Legendary`, que nunca es grande, lo llena entero.
- **Motivo:** cada una se ajustaba por su cuenta y las tres se veían iguales.
- **Lo que cuesta al jugador:** en brazos y en el carro, la normal que no cabe se ve un 20 % menor que antes. La grande no crece: la
  cámara y los asientos quedan como estaban.
- **Descartado:** agrandar el hueco de las grandes. En brazos taparía la cámara, y en el carro pisaría a la de al lado.
- **Coste si es un error:** una función, `HoldRules.share`, y sus pruebas.

## D124 · La marca cuenta la carga

Provisional, 2026-12-22. Decisión de constructor de R001-T120. Cierra lo que D117 dejó abierto. Cifras en
[balance.md](../../docs/balance.md#la-marca-cuenta-la-carga-r001-t120).

- **Regla:** la marca sobre una bestia dice cómo acabaría el viaje a casa **con ella y con lo que el jugador ya lleva**.
  - `Easy` promete que **el carro llega**. La estimación dice que ninguna despierta; en el viaje real alguna puede despertar, y la jaula
    aguanta.
  - `Risky` avisa de que **puede romperse**: la estimación dice que alguna despierta y que la jaula aguanta, sin margen para una embestida;
    o que, sola, solo llega con los `Calm` que quedan (AY-D01, spec 012).
  - `Too heavy`: no llega.
- **Regla:** recorre el camino con las reglas del servidor: el peso con su tamaño, el `Speed`, la barra de cada una ahora, las demás
  bajando 1,5 veces más rápido con una despierta (`CartRules.drainFactor`), el freno de una inquieta desde que baja de 30, los `Calm`
  que quedan, `Soft Grip`, `Suspension`, la jaula y los baches que tocan de media. No cuenta embestidas, barro ni `Sprint`.
- **Regla:** sin carga, dice lo mismo que antes, pero con el peso del tamaño: `Easy` es llegar por encima de 30 **sin usar ningún
  `Calm`**. Con carga se cuentan los `Calm`, y nunca dice algo mejor que sin ella.
  Desde AY-D01 (spec 012), la que sola no llega así pero sí con los `Calm` que quedan dice `Risky`, y no `Too heavy`.
- **Motivo de las dos varas:** la primera bestia es la del tutorial y la que fija el ritmo (D73, D117), y contar ahí los `Calm` cambiaría
  los dos. Con carga, no contarlos dejaría el carro medio vacío.
- **Regla:** a quien no tiene hueco, en los brazos o en el carro, no le sale ninguna marca.
- **Motivo:** con el carro 3 y 12.600 de `Speed`, cuatro `Easy` rompían el carro el 91 % de los viajes, y con el 5 y 18.000,
  siempre. Siguiendo `Easy` llega del 93 al 100 %, con cualquier mejora; cargando también las
  `Risky`, del 40 al 100 % con todas las mejoras y bastante menos con pocas: eso no lo vigila ninguna prueba.
- **Descartado:** que `Easy` exija que ninguna se inquiete (el carro 5 vuelve con dos bestias menos y suma un 13 % menos) y que deje gastar
  parte de la jaula (el carro 3 se rompe hasta 1 de cada 3 veces sin sumar más).
- **Lo que cuesta al jugador:** la marca cambia al cargar. Una bestia que decía `Easy` puede decir `Too heavy` tras coger otra, y a
  menudo conviene volver con un hueco libre. Donde antes ya se llegaba siempre, seguirla da hasta un 13 % menos de monedas por minuto.
- **Regla:** en teléfono la marca mide 102 × 29 px. De dos que se taparían, solo sale la de la bestia más cercana al jugador, y
  no cambia hasta que la otra está 2 studs más cerca.
- **Regla (R001-T097):** la marca flota hacia arriba en el mundo, no en la pantalla, que es donde se calcula si dos se tapan; la cuenta
  incluye su borde. Al cambiar la carga se mira otra vez en el fotograma siguiente, porque las barras de arriba bajan al instante.
- **Coste asumido:** con la cámara casi vertical, la marca queda pegada a su bestia y puede taparla en parte; antes flotaba más arriba.
- **Coste si es un error:** `HaulRules.mark` se llama desde un solo sitio, `WeightIndicator`. Ni números de `Config` ni datos guardados.

## D121 · El foco entra, vuelve y se suelta; `Menu` también en el teclado

Provisional, 2026-12-23. Decisión de constructor de R001-T092. Precisa D103.

- **Regla:** `Menu` tiene tecla en el teclado: `BackSlash`, la que Roblox usa para eso. Lleva el foco al menú y, pulsada
  otra vez, lo suelta. Con mando no lo suelta: mientras hay foco, `DPadUp` sube por el menú y sale `ButtonB`. Su pista sale en los botones sin tecla propia: carro, reparar, bebida y, con mando, el de la
  barrera. La letra pintada es la del teclado del jugador (`}` en uno español).
- **Motivo:** con solo el teclado no se llegaba a esos botones: la tecla de Roblox no hacía nada fuera de un panel.
- **Regla:** `Back` cierra el panel y, sin panel, suelta el foco del menú. Sin foco ni panel no hace nada ni se come la tecla.
- **Motivo:** con un botón elegido, `ButtonA` lo pulsa en vez de saltar; tiene que haber una salida.
- **Regla:** abrir un panel con su número también pone el foco dentro, para seguir con las flechas. Mover el ratón lo quita.
- **Regla:** al cerrar un panel el foco vuelve a su botón solo si el jugador sigue con teclado o mando; con ratón o dedo, no.
- **Regla:** Roblox no elige botón por su cuenta (`AutoSelectGuiEnabled` apagado): con `Select` caía en uno cualquiera.
- **Regla:** `Input` no cuenta las pulsaciones que el motor repite al resimular (`IsResimulating`).
- **Motivo:** con 200 ms de ping, 19 toques contaban 36: `E` subía y bajaba de la caminadora, y `Q` cancelaba el `Calm`.
- **Regla:** dentro de una lista el foco pasa por los botones apagados, y nunca por la `X` mientras haya otro control.
- **Motivo:** un botón apagado cortaba la lista en dos; y desde la última bestia, ir a la derecha caía en la `X` y la
  siguiente pulsación cerraba el panel en vez de vender.
- **Regla:** junto a la caminadora, sin bestia al alcance ni panel abierto, la tecla de `Capture` entrena y para.
- **Motivo:** es la acción del sitio, como en una bestia; otra tecla sería una más que aprender.
- **Regla:** el candado de `Capture` pasa a la esquina derecha: la izquierda es de la pista.
- **Coste si es un error:** la tecla, una línea de `Config/Input`; la caminadora, `followKey` en `TreadmillPrompt`; el foco,
  `UI/Focus` y `Motion/Windows`. Ningún dato guardado.

## D125 · Un salto que ningún paso explica no entrega ni repara la jaula

Provisional, 2026-12-23. Decisión de constructor de R001-T093. Precisa D57.

- **Problema:** `Trip`, `Carts` y el vigía de `Movement` miran la posición cada uno en su bucle. Si `Trip` miraba primero, una
  posición imposible dentro de la zona de entrega ya había entregado la bestia cuando el vigía devolvía al jugador atrás. En las
  pruebas ese era el orden siempre; en el motor, el orden entre conexiones de una misma señal no está documentado.
- **Regla:** la zona de entrega solo cuenta para quien ha llegado andando. `Movement.hasWalked(session)` aplica la misma medida que el
  vigía (48 studs/s más 10 studs desde la última comprobación) y no cambia nada: preguntar no da margen ni avisos.
- **Regla:** lo preguntan el bucle de `Trip` (entregar, parar las barras y recargar `Calm`) y `Carts` (rellenar la jaula). La placa del
  corral no: quien no lleva carga no se vigila (D57), y en su placa solo cobra lo suyo.
- **Regla para las pruebas:** quien lleva a un jugador con carga a su zona usa `Movement.teleport`, no `PivotTo`.
- **Coste si es un error:** a quien el servidor empuje de golpe dentro de su zona con carga no se le entrega: el vigía lo devuelve
  adonde estaba y le suma un aviso, y con tres en 10 s pierde el viaje (D57). Antes podía librarse si `Trip` miraba primero. Quitarlo
  son dos condiciones, una en cada servicio.

## D126 · Ventanas opacas que crecen, y botones que explican

Provisional, 2026-12-23. Decisión de constructor de R001-T095. Precisa D106.

- **Regla:** el cuerpo de toda ventana es opaco, azul noche con su textura, y nada del HUD se lee a través.
- **Motivo:** con cristal, los botones de detrás se mezclaban con el texto.
- **Regla:** la ventana crece en pantallas mayores que la de referencia, hasta el doble: a 1920 × 1080 ocupa la mitad del ancho y no un
  tercio. En teléfono y tableta no cambia.
- **Regla:** la letra crece con su ventana y con el HUD. En pantallas pequeñas no encoge por debajo de su tamaño.
- **Motivo:** el motor agranda la caja y no el tope de la letra: a 1920 × 1080 un texto de 18 px seguía en 18 dentro de una ventana ×1,65.
- **Regla:** un precio es la moneda y el número, sin «Buy». Si falta dinero va en rojo, con `Need 700 more` debajo, y el botón se puede
  pulsar: lo explica en un aviso y no pide nada al servidor. Solo está apagado lo que espera respuesta, lo que no se puede comprar
  todavía (candado y qué lo abre) y lo que está al máximo.
- **Motivo:** un botón gris que no responde no dice qué hacer.
- **Regla:** en los paneles, una cantidad desde 10.000 se acorta (`12.5K`, `3.2M`). Lo que el jugador tiene se redondea hacia abajo y lo
  que le falta, hacia arriba. Los contadores del HUD siguen con todas las cifras.
- **Regla:** mientras no llega el estado hay tarjetas grises y `Loading…`, nunca un 0; a los 10 s, `Still loading. Hang tight!`.
- **Regla:** cada mejora dice lo que da ahora y con el nivel siguiente (`15 → 20 pen spaces`). El renacer pone lo que se pierde y lo que
  se queda en dos columnas, y dice lo que lo impide, también llevar una bestia.
- **Regla:** la pista de tecla no sale en un botón que ya dice esa letra: con teclado, la `X` de cerrar va sola; con mando lleva su `B`.
- **Motivo:** una `X` sobre otra `X` se leía como dos botones de cerrar.
- **Regla:** comprar, vender, renacer y las demás peticiones de la economía y del progreso esperan 8 s como mucho, como el carro (D127).
  Después el botón vuelve, y una respuesta tardía no dice nada. Volver a pulsar por lo mismo (el mismo nivel, la misma bestia, el mismo
  renacer) repite el `opId`, así que el servidor lo hace una vez.
- **Motivo:** un mensaje perdido dejaba el botón apagado hasta salir del juego, y reintentar con otro `opId` podía comprar dos niveles.
- **Regla:** si el servidor rechaza una repetición, sale una vez más con otro `opId`: puede ser el rechazo de antes de tener las monedas.
  No, si pudo quedar a medias (`server_error`, `in_progress`, `rate_limited`, `not_ready`) ni pasados los 8 s.
- **Regla (R001-T097):** la venta cuenta también cuántas veces se ha ido una bestia: el corral se achica o, solo para el aviso de corral
  lleno, la que esperaba sitio deja de esperar. Una venta desde `Pen` no cuenta eso último: esa bestia no estaba en el corral. Que llegue
  otra no cuenta: la primera venta puede seguir en camino, y contarla vendería las dos.
- **Coste asumido:** si la primera llegó y el corral aún no se ha actualizado, volver a pulsar no vende otra. Lo mismo si una venta y una
  entrega llegan en el mismo mensaje y una bestia igual ocupa el sitio: la primera pulsación no hace nada, la siguiente sí.
- **Regla:** el corral vacío ofrece `Let's go!`: cierra el panel y la flecha del tutorial lleva 30 s a la bestia dormida más cercana de un bioma
  abierto; si no se ve ninguna, a la entrada del primero. Se va antes si el jugador coge una bestia o entrena. Durante el tutorial manda su flecha.
- **Coste si es un error:** la flecha, `leadToBeast` en `TutorialView`; la espera, `AnswerSeconds` en `Infra/Requests`; la letra, `followScale` en `Layers/Text`; la pista, `says` en `KeyHint`; el fondo, `WindowBody` en `Palette`; el crecimiento, `MaxGrowth = 1` en `Theme`; las cifras cortas, una llamada
  a `Format` por texto; el botón rojo, `LOOKS` y `buy.setDisabled` en `UpgradeRow`. Ningún dato guardado.

## D127 · Las barras mandan; lo demás se aparta o espera

Provisional, 2026-12-23. Decisión de constructor de R001-T116. Precisa D89 (la oferta de `Second Chance`) y D106.

- **Regla:** arriba en el centro mandan las barras `Sleep` y la de la jaula. Los avisos salen debajo de todo lo que cuelga de ahí,
  no encima. En un teléfono caben menos: los que acaban por encima del botón `Calm`, y dos como mucho en los más bajos. Si no cabe
  ninguno (dos bestias o más, con el carro), queda solo el último, a la izquierda de `Calm` y debajo de los botones.
- **Motivo:** tres avisos tapaban las barras, el carro roto y su cuenta atrás, que es justo lo que el jugador tiene que mirar.
- **Regla:** en un teléfono, la oferta de `Second Chance` va abajo en el centro, entre los dos pulgares. En tableta y PC sigue arriba,
  debajo de las barras. La frase del tutorial y el aviso de `Legendary` ya se apartan mientras está abierta.
- **Motivo:** con seis bestias, arriba no queda sitio: tapaba barras o caía sobre el personaje.
- **Regla:** el aviso de `Legendary` solo sale si la bestia aparece mientras el jugador ya está dentro, y se quita mientras haya un panel
  abierto. Vuelve al cerrarlo si aún no han pasado sus segundos.
- **Motivo:** a quien entraba le decía que «apareció» una que llevaba minutos, y tapaba el borde del panel. El de biomas ya la
  enseña con su sitio.
- **Regla:** lo que flota en el mundo (las marcas de peso y los rótulos de la parcela) no se enseña si queda debajo de un botón, un
  contador o una barra.
- **Regla:** dos avisos iguales son uno, que empieza de nuevo su tiempo.
- **Regla:** el punto rojo de `Index` por una bestia nueva se va al abrir el panel; el de un premio sin cobrar sigue hasta cobrarlo.
- **Regla:** todo rechazo de `Capture` o de `Calm` que el jugador puede remediar se dice. Callan los que pasan solos (demasiadas
  pulsaciones, servidor cargando, un `Calm` que ya está en marcha) y todos los de un jugador que acaba de morir. No se pide otro
  `Calm` mientras uno espera respuesta, 8 s como mucho. Una captura sin respuesta también suelta el botón a los 8 s; si el
  servidor sí dio la bestia, su estado la pone en brazos.
- **Regla:** si el servidor no contesta a una acción del carro en 8 s, los botones vuelven, y un rechazo que llegue después no
  dice nada, se haya pulsado otra cosa o no. Lo que el servidor sí hizo se ve igual, porque el carro llega por su cuenta.
- **Motivo:** sin tope, un mensaje perdido dejaba el carro bloqueado hasta salir del juego. El servidor sigue decidiendo: repetir la
  petición no cobra ni repara dos veces, porque la segunda se mira contra el estado que dejó la primera.
- **Coste si es un error:** cada regla está en un sitio: `TopToasts`, `SecondChanceButton`, `Announcement`, `HudPieces`, `Toast` y
  `CartControls`. Ningún dato guardado ni nada del servidor.

## D128 · Cada bestia conserva su hueco, y de lejos se mueve a medio ritmo

Provisional, 2026-12-23. Decisión de constructor de R001-T090. Precisa D99 y D104.

- **Regla:** una bestia del corral se queda con su hueco mientras siga en él (`PenSpotRules`). Vender una vacía un hueco y no toca
  los demás; la siguiente que llega ocupa el primero libre.
- **Motivo:** antes, al vender una se corrían todas las de detrás: el servidor cambiaba hasta 29 piezas y el corral se paraba unos
  10 s. Ya no hace falta la regla de D99 de acabar antes el tramo que llevaban.
- **Regla:** a más de 30 studs de la cámara, una criatura se anima un fotograma sí y otro no, la mitad en cada uno. La que cambia
  de sitio se mueve siempre en ese mismo fotograma, así que sus piezas no se separan.
- **Regla:** entre 30 y 60 studs, un corral avanza uno de cada tres fotogramas, no uno de cada dos (D99): 0,13 studs por paso.
- **Regla:** las posturas se calculan una vez por criatura y clip, en pasos de 1/60 s, y las comparten todas las de esa especie.
- **Regla:** cuando hay más criaturas que el tope (40, o 12 en `Low`), se animan primero las que andan, después
  las que cambian de postura y luego las más cercanas. La que se queda sin turno pasa de golpe a la postura de lo que hace: nunca se queda
  parada a media zancada.
- **Motivo:** una bestia quieta sin animar apenas se nota; una que se desliza con las patas quietas, sí.
- **Regla:** la moneda de arriba de una pila a más de 60 studs no gira.
- **Lo que cuesta al jugador:** en un corral con huecos, las bestias no están juntas al principio. No se nota: pasean por todo el
  corral.
- **Coste si es un error:** `EveryFrameStuds` en `Config/CreatureView`, un número; el orden, `goingFirst` en `CreatureLevels`; el ritmo
  del corral, `NearSeconds` en `Config/PenWalk`; los huecos, `PenSpotRules` y su llamada en `PenShow`. Ningún dato guardado.

## D129 · La tienda, la colección y los ajustes dicen en qué están

Provisional, 2026-12-23. Decisión de constructor de R001-T122. Aplica D126 a tres paneles más y precisa D75, D85 y D95.

- **Regla:** mientras no llega la tienda hay tarjetas grises, como en el corral. Si todavía no se vende nada, la primera cinta dice
  `Opening soon!` y cada botón, `Coming soon`.
- **Motivo:** doce botones con `Loading…` y unas monedas calculadas sin datos parecían una tienda rota.
- **Regla:** lo que ya se tiene (`Owned`, `Active`) va en gris con la marca, como una mejora al máximo. El verde apagado parecía una
  compra que no funciona.
- **Regla:** `Instant Repair` sin carro tiene candado y dice `Needs a cart`. El servidor lo sigue rechazando.
- **Regla:** un pase que empieza a funcionar con el jugador dentro lo dice (`VIP is on!`), también si lo compró fuera de esta tienda. Los
  que ya traía no se anuncian. Lo que se gasta al momento dice lo que hizo: `Your cart is good as new!`, `Your Calm is full!`.
- **Regla:** los paquetes de monedas conservan la cifra entera, por D88: es lo que se paga. El premio de la colección y lo que gana una
  bestia se acortan desde 10.000.
- **Regla:** en la colección, `Catch 4 more` se puede pulsar y cierra el panel. No pone la flecha de `Let's go!`: la bestia
  más cercana puede ser de otro bioma, o una que ya tiene. `Claim` lleva la moneda y `Go to Biomes`, el candado.
- **Motivo:** el botón gris no decía qué hacer.
- **Regla:** ningún texto cuenta las especies de memoria: `You found all 4!` sale de cuántas tiene el bioma.
- **Regla:** con `Auto`, si el juego bajó solo a `Low`, el ajuste lo dice.
- **Regla:** dos toques en 0,3 s son uno en toda la tienda, no en cada fila.
- **Motivo:** jugado con teclado, el segundo `Enter` caía en la fila siguiente y pedía otra compra. Hoy el botón que espera conserva el
  foco, pero un doble toque puede caer en la fila de al lado.
- **Regla:** sin respuesta en 8 s, `Claim` y los botones de la tienda vuelven, con la pieza común (`Infra/Requests`). Repetir un premio es
  la misma petición para el servidor, que lo paga una vez; repetir una compra pide otra ventana de Roblox, que siempre pregunta.
- **Regla:** un rechazo que llega tarde no dice nada. Un premio pagado sí, una sola vez, y lo comprado también: llega por su propio aviso.
- **Motivo:** lo que se cobró no se puede dar por fallido.
- **Regla:** un ajuste sin respuesta en 8 s se vuelve a enviar, con el valor de ese momento: tres envíos en total. Si queda
  algo sin enviar cuando el servidor vuelve a contestar bien, sale a los 2 s (R001-T097).
- **Motivo:** se quedaba sin guardar, y al volver a entrar aparecía el de antes.
- **Regla:** si el almacén no pudo escribir un perfil, la acción que pidió el guardado sigue hecha, el fallo se cuenta una vez
  (`save_failed`) y se guarda otra vez a los 6 s de saberlo (`SaveGapSeconds`), uno solo por muchos que fallen.
- **Motivo:** ProfileStore no lanza nada: lo dice en `OnError` y no repite un guardado normal hasta su autoguardado, a hasta 300 s. Lo
  cobrado se perdía si el servidor caía antes, contra D75.
- **Regla:** mientras `saveConfirmed` espera, los que fallan los repite él (D86) y no el bucle. Si termina sin confirmar, el guardado queda
  pendiente y se hace, pero la compra solo se confirma cuando Roblox la vuelve a entregar.
- **Coste si es un error:** los textos, `Copy/Panels` y `Copy/Collection`; el aviso del pase, `followPasses` en `ShopPanel`; el botón de la
  colección, `LOOKS` en `CollectionFooter`; el guardado, `onStoreError` en `Persistence`. Ningún dato guardado cambia de forma.

## D136 · Tres rarezas del viaje que se quedan

**Provisional**, de R001-T097 (2026-12-23). La revisión de los aplazados encontró tres comportamientos raros y se dejan como están.

- **Regla:** quien muere en el barro puede andar lento hasta 0,2 s tras reaparecer, hasta la siguiente mirada de `Movement`.
- **Regla:** el barro frena al que está sobre él, también si lo salta. Es una zona del suelo, como dice D80.
- **Regla:** una bestia suelta sin salida se queda en su sitio, girando, hasta que se acaban sus 10 s. Si las seis caídas están tapadas por
  rocas, cae donde se perdió y sale en línea recta hasta quedar libre. En Canyon pasa en menos de 2 de cada 100 choques (`LooseRules.spec`).
- **Motivo:** ninguna quita ni regala nada, casi no se ven, y arreglarlas pide mirar el barro cada fotograma o buscar caminos entre rocas.
- **Coste si es un error:** el barro, `adopt` en `Movement` y `inMud` en `Hazards`; la bestia, los dos `return from` de `LooseRules`, ya con prueba.

## D139 · La escalera de `Speed` llega a x256, y los precios en Robux

Decidida por el usuario el 2026-12-23: «Los escalones de speed son muy altos, el primero puede ser de 5, el segundo de 9…», «hasta 256
mejor» y «Sí, con tabla». Amplía D15 y sustituye los precios de D88.

- **Regla:** ocho escalones, cada uno con el anterior ya comprado: x2 5, x4 9, x8 24, x16 39, x32 79, x64 129, x128 199 y x256 299 Robux
  (783 en total). El `Vault of Coins` baja de 499 a 399. Los demás precios son los de D88, aprobados.
- **Regla:** la tienda enseña una sola fila de `Speed`, la del siguiente escalón, y dice a cuánto entrena ya el jugador.
- **Regla:** cambia D86: un escalón que ya se tiene nunca compensa con un paquete que vale más de lo que costó. Cuánto paga lo dice D142.
- **Motivo:** Steal An Egg, el más jugado del género ese día, vende la misma escalera desde 3 Robux (guía copiada de su wiki, sin comprobar
  dentro del juego). Con los precios nuevos, D86 habría dado un `Vault` por 39 Robux.
- **Regla (del constructor, R001-T123):** la fila enseña los ocho escalones en una tira: encendidos los que se tienen, con borde el que se vende. Con todos
  dice `MAX`. Si un escalón posterior está pagado y espera, la fila lo dice (`x4 is paid! Get this first.`) además del aviso.
- **Regla (del constructor, R001-T123):** el número del contador de `Speed` no da el salto de cada cambio mientras se entrena: cambia en cada fotograma y se
  quedaba un 10 % más grande que su sitio.
- **Lo que se sabe y se acepta:** desde x16 frenan las monedas, no `Speed`. Simulado con dos partidas por escalón, minutos hasta el 10.º
  renacimiento: sin comprar 606, x2 387, x4 287, x8 247, x16 234, x32 226, x64 210, x128 208, x256 210. Los dos últimos se notan
  en la tabla de líderes (D140), no en el ritmo.
  Son cuentas del juego de tres etapas: con las cinco del mapa nuevo (D141) hay que repetirlas.
- **Al publicar esta versión:** reiniciar los servidores. Uno con la versión anterior no carga un perfil con más de 4 escalones: saca al
  jugador con el mensaje de carga fallida, sin tocar sus datos.
- **Coste si es un error:** quitar escalones ya vendidos no se puede sin compensar a quien los compró. Los precios se cambian en Roblox.

## D140 · Tabla de líderes de `Speed`, la de Roblox

Pedida por el usuario el 2026-12-23 («Sí, con tabla»); saca las clasificaciones de los no objetivos de la spec. La forma es del constructor.

- **Regla:** se usa la lista de jugadores de Roblox: `Here` con `leaderstats`, y `Global` y `Friends` leídas de un `OrderedDataStore`. No
  se construye ni tablero en el mapa ni pantalla propia.
- **Regla:** `Global` y `Friends` ordenan por la **mejor marca**: el `Speed` más alto que ha tenido el jugador. Renacer pone su `Speed` a
  cero, y no puede bajarlo de la tabla. La marca solo sube.
- **Regla:** la escribe el servidor, una entrada por jugador con su `UserId` en la clave: al entrar, cada 120 s si subió y al salir. Un
  fallo del almacén se cuenta y no cambia nada para el jugador.
- **Regla (R001-T124, provisional):** la lista empieza abierta en PC y en tabletas grandes, arriba a la derecha, y ningún script puede
  saberlo. En PC las monedas y el `Speed` van debajo de ella, con sitio para ocho jugadores, y la bebida a su izquierda. Donde no caben
  debajo (pantalla táctil o ventana baja) se quedan en la esquina y el juego pliega la lista una vez, al empezar, cada vez que la ventana
  baja de ese alto o cada vez que el jugador pasa del ratón al dedo; el jugador la abre cuando quiera.
- **Regla (R001-T124, provisional):** la lista recibe el `Speed` cada 3 s, y en el acto al renacer. Ningún cierre de servidor espera al
  almacén: lo que no llegue a escribirse está en el perfil y va a la tabla en la siguiente entrada. Al renacer, la marca que aún no
  estaba en la tabla se escribe en el acto, porque deja de estar en el perfil: solo se pierde si el servidor se va sin que ninguna de sus
  escrituras llegue.
- **Regla (R001-T124, provisional):** Studio no usa el almacén, ni con acceso a la API: sus atajos dan un `Speed` inventado, y la tabla de
  pruebas la leen todos. En Studio solo se ve `Here`; `BestSpeed` se prueba en la experiencia de pruebas publicada.
- **Motivo:** es lo que Roblox recomienda desde este mes en lugar de tableros propios
  (create.roblox.com/docs/players/leaderboards, leída el 2026-12-23), y no choca con el mapa.
- **Lo que hace una persona:** con el juego publicado, registrar el almacén y activar la tabla en Creator Hub. Hasta entonces solo se ve `Here`.
- **Coste si es un error:** un módulo que solo escucha; quitarlo no toca perfiles. Las marcas guardadas se quedan en su almacén.

## D141 · El juego sale con el mapa nuevo

Decidida por el usuario el 2026-12-23: a «¿Sale el juego con el mapa nuevo?», «Sí, el nuevo».

- **Regla:** se lanza con el mapa vóxel de la spec 003: base, `Meadow`, `Swamp`, `Canyon`, `Frost` y `Volcano`. La rama del lanzamiento
  pasa a ser `r003-union`; `noche-2026-12-22` solo le aporta lo que falte.
- **Lo que obliga a repetir:** E01, E02, E11 y los viajes con carro, porque su evidencia es del mapa anterior, y las cuentas de ritmo de
  `docs/balance.md` donde cuenten las tres etapas de antes.
- **Zonas:** el usuario aprobó las seis el 2026-12-23 («Sí, las seis»), sobre las láminas de concepto y juego.
- **Lo que sigue pendiente:** medir en un teléfono real y el permiso del usuario para llevar la rama a `main`.
- **Coste si es un error:** el mapa anterior sigue entero en `noche-2026-12-22`.

## D142 · Lo que no sirve paga monedas según su precio

Decisión de constructor, 2026-12-23, dentro de lo que el usuario aprobó en D139 (compensar como mucho con la `Bag`). Cambia D86, D105 y D139.

- **Regla:** un producto pagado que no tiene nada que hacer (un escalón que ya se tiene, `Calm Refill` con todo lleno, `Instant Repair` sin
  carro roto) paga la parte de una `Bag of Coins` que compra su precio, y una entera como mucho. Siempre paga algo.
- **Motivo:** el servidor rechaza pedir esos productos, pero un cliente modificado puede abrir su aviso con `PromptProductPurchase`, y el
  recibo se entrega igual. Antes pagaban 2 min de producción con el tope de una `Bag`, y hasta el 7.º renacimiento llegaban a ese tope
  (`docs/balance.md`): un x2 repetido daba por 5 Robux lo que la `Bag` por 49, las veces que se quisiera. Lo encontró la
  revisión de la sesión del mapa. Que un aviso abierto así llegue a cobrar no se ha probado; con esta regla da igual.
- **De qué depende:** de `PlannedRobux`. Si se cambia un precio en Roblox, se cambia también en `Config.Shop`. Con precios regionales o pruebas
  de precio (`Managed Pricing`), el jugador paga otra cifra y la proporción se rompe. En los productos se activan a mano, y no se activan sin
  revisar antes esta regla (create.roblox.com/docs/production/monetization/regional-pricing, leída el 2026-12-23).
- **Coste si es un error:** una función, `ShopRules.unusedCoins`.

## D143 · El juego se llama «Carry a Sleeping Beast»

Decidida por el usuario el 2026-12-24: «Carry a Sleeping Beast. El nombre nuevo en el título del tráiler, la página y los rótulos; no se publica nada».

- **Regla:** es el nombre que lee el jugador: la página, el tráiler y `Config/Game.Title`. En español, `Carga una bestia dormida`; en portugués,
  `Carregue uma fera dormindo`. La carpeta, el repositorio y los proyectos de Rojo y de Linear conservan el nombre anterior, que es interno.
- **Motivo:** hay un juego de PC anunciado que se llama igual que el nuestro, *Don't Wake the Beast*, de Artificial Disasters (Steam 3258580, sin fecha de
  salida el 2026-12-24), y en Roblox el nombre se perdía entre 35 «Don't Wake…» (recuento del orquestador; la línea de la página vio al menos quince en los
  40 primeros resultados).
- **Pendiente antes de publicar:** mirar los registros de marcas. Nadie lo ha hecho para ninguno de los dos nombres.
- **Lo que hace una persona:** cambiar el nombre de la experiencia en Roblox al publicar. Hasta entonces, nada cambia allí.
- **Coste si es un error:** una constante, su prueba y los textos de `docs/pagina.md`. Con el juego publicado, además, volver a darse a conocer.

## D144 · El primer `Second Chance` es gratis, y la oferta no mete prisa

La decidió el orquestador el 2026-12-25, con la autonomía que le dio el usuario ese día, y se lo contó. Sale de la ficha H32 (línea AP, spec 012).
Cambia D89, los 5 s de «Escape» en la spec y el escenario E18.

- **Regla:** cada jugador nuevo empieza con un `Second Chance` guardado. Salva solo, sin ventana, a la primera bestia `Rare` o mejor, o mutada, que se
  le despierte pasado el tutorial, y se lo dice: `Saved! First one's free.`. Quien ya había jugado no recibe nada.
- **Regla:** se gasta antes que cualquier otro guardado, y vale aunque la tienda no exista todavía.
- **Regla:** la ventana de pago dura 10 s en vez de 5. Una barra que se vacía dice que se acaba; no hay número que cuente ni botón que lata. La `X`
  sigue igual de alta que el botón de comprar, y deja la bestia suelta en el acto: antes el servidor esperaba al final del tiempo (cambia D113).
- **Motivo:** la oferta sale justo cuando un niño pierde algo que quería. Que antes la haya visto funcionar gratis, y que no le corra el reloj, es lo
  que separa ofrecer de apretar.
- **Lo que cuesta:** se vende uno menos por jugador, y un viaje con la oferta sin contestar está en pausa 5 s más.
- **Coste si es un error:** dos números de `Config/Trip`. Con `FreeSecondChances = 0` los nuevos no reciben ninguno y quien lo tenga lo conserva;
  `EscapeWindowSeconds` es la duración.
