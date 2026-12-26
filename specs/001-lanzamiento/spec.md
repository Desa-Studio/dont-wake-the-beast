# 001 · Lanzamiento de Don't Wake the Beast!

| Campo | Valor |
|---|---|
| Version | 2 |
| Date | 2026-12-11 |
| Status | Aprobada por el usuario el 2026-12-11 |
| Fuente | Conversación y entrevista con el usuario del 2026-12-11 (44 preguntas en siete rondas) y la idea de un compañero del equipo del 2026-12-10 |
| Norma técnica | [Guía de ingeniería](../../docs/guia-de-ingenieria.md) |
| Decisiones | [decisions.md](decisions.md) (D01–D35, D42 y D44; D36–D41 y D43 reservadas para las pruebas del sprint 1) |
| Tareas | [plan.md](plan.md), [tasks.json](tasks.json) (autoritativo) y [tasks.md](tasks.md): 98 tareas en siete sprints |
| Evidencia | `acceptance-evidence.md`, se crea al cerrar cada sprint |

Los textos que ve el jugador van en inglés de EE. UU. Los nombres en inglés de esta spec
(`Sleep`, `Calm`, `Sprint`, `Speed`) son los que aparecen en pantalla. Todo número de esta spec es
un valor inicial que vive en `Config` y que el balance puede cambiar; las reglas no cambian con él.

## Problema y resultado

El estudio abandonó su primer juego y necesita uno que pueda lanzar en tres semanas con tres
personas. Los juegos de entrenar un número y coleccionar criaturas que producen monedas ya existen
en Roblox.

Resultado: un juego de ese género donde traer cada criatura a casa es un riesgo. El jugador
captura una bestia dormida y la lleva a su corral antes de que despierte. Entrena su velocidad en
una caminadora para poder con bestias más pesadas y más valiosas, renace para entrenar más rápido,
y con los renacimientos gana carros que le dejan traer varias a la vez dentro de una jaula.

Éxito, según el usuario: al menos 1.000 jugadores simultáneos cada día y buenos ingresos en Robux.

## Decisiones del usuario

Tomadas con sus palabras el 2026-12-11; el detalle está en `decisions.md`.

- **D01:** juego nuevo, tres personas, lanzamiento en tres semanas (alrededor del 2027-01-01).
- **D02:** los carros se tiran a pie.
- **D03:** otro jugador solo puede atrapar lo que se te escapa.
- **D04:** repositorio desde cero.
- **D05:** plan por sprints, uno por funcionalidad, con tareas de planificar, construir y probar.
- **D06:** la guía de ingeniería es la base técnica.
- **D07:** los tres desarrollan con asistencia de IA, con un kit definido antes de empezar.
- **D08:** el juego se publica bajo el grupo del estudio; el equipo trabaja todos los días.
- **D09:** se empieza cargando la bestia en brazos; los carros llegan después.
- **D10:** el `Speed` se entrena en una caminadora propia, frente al corral, que mejora al renacer.
- **D11:** diez renacimientos y cinco carros, uno cada dos renacimientos.
- **D12:** corrales en fila, uno junto a otro, con un cartel que identifica al dueño.
- **D13:** los biomas van uno a continuación del otro.
- **D14:** las monedas se cobran a mano y se dibuja un número limitado de ellas.
- **D15 y D139:** el multiplicador de `Speed` es una escalera (x2 a x256, ocho escalones); el de monedas es solo x2.
- **D16:** el juego se llama Don't Wake the Beast!

El resto de las reglas de esta spec son propuestas del agente que el usuario aprobó en la
entrevista (D17–D30).

## Enfoques considerados (cómo se construye)

1. **Repositorio nuevo con la guía de ingeniería y el viaje a pie como primera funcionalidad
   jugable (elegido).** Arranca con modo estricto y puerta de calidad desde la primera tarea. El
   viaje se juega al final del sprint 2 (día 6), y ahí se sabe si divierte.
2. **Clonar el juego anterior y transformarlo.** Arrastra un tycoon de cuadrícula sin modo
   estricto y con una interfaz inestable.
3. **Repositorio nuevo copiando las bases del anterior.** Lo aprovechable eran unas 230 líneas de
   validación; el guardado nunca corrió en producción.

El usuario eligió el primero (D04, D06).

## Objetivos

1. Un jugador solo entrega su primera bestia en los dos primeros minutos.
2. El viaje exige decisiones: qué bestia intentar, correr o ir despacio, cuándo gastar `Calm`.
3. Perder una bestia duele pero deja ganas de volver a salir.
4. Entrenar y capturar se alimentan: más `Speed` permite bestias mejores, y estas dan las monedas
   que piden los renacimientos.
5. El primer carro llega dentro de la primera hora, hacia el minuto 40.
6. El juego gana Robux desde el primer día sin vender resultados al azar.
7. El código cumple la guía de ingeniería y cada sprint termina con la puerta de calidad en verde.

## No objetivos

- Vehículos motorizados, intercambio entre jugadores, recompensas diarias,
  eventos de temporada y más de tres biomas.
- Combate o minijuego de captura.
- Cosméticos comprables (pieles de carro, decoración del corral, estelas).
- Venta directa de renacimientos.
- Texto libre escrito por jugadores, suscripciones y grupos formales.

## Anti-objetivos (fallaría aunque funcione)

- Que un jugador pueda arruinar el viaje o el entrenamiento de otro.
- Que jugar solo sea claramente peor que jugar acompañado.
- Que un jugador pierda progreso guardado, o que una compra se cobre sin entregarse.
- Que algo comprable con Robux o con monedas tenga un resultado al azar.
- Que la interfaz se vea plana: cada elemento lleva textura, estados de pulsación y foco, animación
  y efectos.
- Que el alcance de un sprint cambie a mitad sin sacar algo del mismo tamaño.

## Identidad (D17)

- **Quién es el jugador:** el dueño de un corral de bestias raras, que sale a buscarlas dormidas.
- **Público:** de 9 a 14 años, en teléfono, en sesiones de 10 a 20 minutos.
- **Tono:** cómico y luminoso. Las bestias roncan, despiertan con rabietas exageradas y la tensión
  sale de la barra.
- **Estilo visual:** construcciones de bloques con acentos de neón, generadas desde código.
- **Control:** cámara y movimiento normales de Roblox, con tres botones propios: `Sprint`, `Calm`
  y `Capture`.

## Reglas del juego

### Bucle

Capturar → llevar al corral → cobrar monedas → entrenar `Speed` → capturar algo más pesado →
renacer → conseguir un carro → llegar más lejos.

### Captura

- Las bestias duermen repartidas por los biomas. Las más valiosas están más lejos.
- Cada bestia dormida muestra un indicador según el `Speed` del jugador que la mira: llega bien,
  va justo o pesa demasiado. El jugador puede intentarlo en los tres casos.
- Si el jugador llega a menos de 12 studs usando `Sprint`, la bestia lo nota y ese jugador no
  puede capturarla durante 10 s. Para los demás jugadores no cambia nada.
- A menos de 8 studs, con los brazos libres o un hueco en el carro, mantiene pulsado `Capture`
  2 s. La bestia queda cargada con `Sleep` a 100 y su mutación, si la tiene, visible.
- Una captura en curso no la interrumpe otro jugador. Si dos mantienen pulsado sobre la misma
  bestia, la consigue el primero que termina.
- Una bestia capturada reaparece en su bioma pasados 45 s, en otro punto. En `Meadow` esa espera se
  reparte entre quienes cazan ahí (spec 009, N-D01).

### `Speed` y peso (D19)

- `Speed` es un número que crece hasta los miles. La velocidad real del personaje sube con él y
  tiene un tope cercano al triple de la normal.
- Cada especie tiene un peso, mayor cuanto más rara. El peso de lo que el jugador lleva lo frena,
  hasta un mínimo del 35 % de su velocidad.
- En un carro, el peso de todas las bestias se suma y cuenta la mitad.
- Una bestia `Common` de `Meadow` frena a un jugador nuevo un 10 % como mucho.

### Viaje (D18)

- Cada bestia cargada tiene su barra `Sleep`, de 0 a 100. Baja sola con el tiempo, a un ritmo que
  depende de la especie, y pierde un trozo con cada tropiezo.
- **Tropiezos:** bache −8, choque con roca −12, embestida de bestia salvaje −20, salto −5. El
  barro no quita `Sleep`; frena al jugador un 40 %.
- **`Sprint`** (mantener pulsado): velocidad ×1,4 y los tropiezos quitan el doble.
- **`Calm`:** suma 35 a la barra de la bestia que antes despierta, si a alguna le quedan 10 s o menos; si no, a la más baja (spec 012, BH). El jugador se queda quieto 2 s; si se mueve, se cancela
  y no gasta la carga. Empieza con 2 cargas, que se rellenan gratis al llegar al corral.
- La barra es una función del tiempo, calculada por el servidor con su reloj.
- Un **viaje** empieza al cargar una bestia con la carga vacía y termina cuando la carga vuelve a
  quedar vacía, por entrega o por pérdida.

### Despertar

| Estado | Condición | En brazos | En un carro |
|---|---|---|---|
| Dormida | `Sleep` > 30 | Sin efecto | Sin efecto |
| Inquieta | `Sleep` ≤ 30 | El jugador va un 15 % más lento y la bestia se retuerce a la vista | Igual, y el carro tiembla a la vista |
| Despierta | `Sleep` = 0 | Se escapa | La jaula pierde vida cada segundo según la especie y las demás bestias bajan su barra un 50 % más rápido; `Calm` la devuelve a dormida con `Sleep` a 35 |
| Escape | En brazos, `Sleep` = 0; en carro, vida de la jaula = 0 | Ver «Escape» | Ver «Escape» |

### Escape

1. Si ninguna bestia de la carga es `Rare` o superior ni tiene mutación, o el jugador ya usó
   `Second Chance` en este viaje, la carga queda suelta al instante.
2. En otro caso se abre una ventana de 10 s (D144): la carga sigue con el jugador, las barras se detienen
   y aparece el botón `Second Chance`. Si lo pulsa, la ventana dura hasta que la compra se
   resuelve, con un máximo de 30 s.
3. Con la compra confirmada dentro de la ventana, la carga vuelve a estar dormida con `Sleep` a
   50 y, si hay carro, la jaula queda con 50 de vida. Hasta el final del viaje, la barra de esas
   bestias no baja de 15 (D114).
4. Al cerrarse la ventana sin compra, la carga queda suelta donde se abrió la ventana (D114).
5. Un recibo que llega con la ventana ya cerrada se guarda en el perfil como un `Second Chance`.
   Se aplica solo, sin ventana, en el siguiente escape con una bestia `Rare` o superior o con
   mutación, y cuenta como el uso de ese viaje.
6. Cada jugador nuevo empieza con un `Second Chance` guardado, que es gratis (D144).

Al quedar suelta la carga de un carro, el carro se rompe y desaparece. Reaparece en el corral 20 s
después de que su dueño llegue, o al momento pagando monedas allí. `Instant Repair` lo hace
reaparecer junto al jugador, esté donde esté.

### Bestias sueltas (D03, D23)

- Una bestia suelta dura 10 s, o 30 s si es `Legendary` (spec 007, J1), y después desaparece. Si
  estaba despierta, cae a un lado del camino de quien la perdió, se levanta en 1 s y huye de él por la
  zona, mirando hacia donde corre; si no, se queda donde cayó. Una bestia suelta no choca con nadie
  (D84).
- Cualquier jugador a menos de 8 studs, con los brazos libres o un hueco en un carro entero, la
  captura manteniendo pulsado 1,5 s. La que huía despierta queda cargada con `Sleep` a 50. La que quedó
  dormida guarda el que tenía, entre 20 y 50 (spec 007, J2-D13).
- Quien perdió la bestia no puede capturarla.
- El servidor concede la captura al primero cuya petición sea válida.

### Ayuda entre jugadores (D23)

- Un jugador puede gastar una de sus cargas de `Calm` sobre la carga de otro que esté a menos de
  8 studs.
- Ninguna acción de un jugador baja el `Sleep` ni la vida de la jaula de otro.

### Desconexión

Si un jugador se desconecta con carga, queda suelta en ese punto. Las bestias de su corral están
en su perfil y no se ven afectadas.

### Viaje cancelado

Si el servidor cancela un viaje por movimiento imposible (guía de ingeniería, «Red y autoridad»,
regla 10), la carga desaparece y el carro queda entero. Esas bestias reaparecen por la regla
normal de la captura.

### Corral y monedas (D12, D14, D20)

- Al entrar el jugador con carga en la zona de entrega de su corral, las barras se detienen y cada
  bestia dormida o inquieta pasa al corral. Una bestia despierta se entrega después de calmarla.
- Cada bestia del corral produce monedas por segundo según su especie y su mutación.
- Las monedas se acumulan sobre el corral. El jugador las cobra pasando por una placa; el saldo
  sube en ese momento.
- Sobre el corral se dibujan 20 monedas como máximo, que crecen de tamaño con el valor acumulado.
  Un rótulo muestra el total.
- Con el jugador conectado, las monedas sin cobrar se acumulan sin tope. Sin conexión, el corral
  acumula hasta 2 h de producción, con el tope de [AW](../012-cuarto-ciclo/aw-ausencia.md): la mitad del
  siguiente renacimiento o 3 minutos de corral, lo que sea más.
- El corral admite 10 bestias y se amplía hasta 30. Con el corral lleno, la entrega pide elegir
  una bestia para vender, que puede ser la que llega. Vender da el equivalente a 60 s de su
  producción.

### Qué se compra con monedas (D20)

| Objeto | Tipo | Efecto |
|---|---|---|
| `Pen` | Cuatro niveles | +5 de capacidad del corral |
| `Feeder` | Cinco niveles | +10 % de producción del corral |
| `Calm Kit` | Tres niveles | +1 carga de `Calm`, hasta 5 |
| `Soft Grip` | Cinco niveles | La barra `Sleep` baja un 5 % más despacio |
| `Cage` | Cinco niveles, con carro | +25 de vida de la jaula |
| `Suspension` | Cinco niveles, con carro | Los tropiezos quitan un 10 % menos |
| Acceso a `Swamp` y a `Canyon` | Permanente | Abre el bioma |
| `Energy Drink` | Consumible | Duplica el `Speed` ganado en la caminadora durante 5 min |
| Reparación al instante | Consumible | El carro roto reaparece en el corral sin esperar |

Nada de lo que se compra con monedas tiene un resultado al azar.

### Caminadora (D10)

- Cada jugador tiene una caminadora frente a su corral. Solo él la usa.
- Al subirse, el personaje corre en el sitio y gana `Speed` cada segundo, sin pulsar nada.
- El `Speed` por segundo depende del nivel de la caminadora, que es el número de renacimientos
  del jugador, y de los multiplicadores de la tienda y de `Energy Drink`.
- La caminadora cambia de aspecto con cada nivel, once en total.
- Con carga en brazos o en el carro no se puede entrenar.
- El juego permite dejar al personaje entrenando sin atender y no hace nada para evitar la
  desconexión por inactividad de Roblox.

### Renacimiento (D11, D21)

- Renacer pide un mínimo de `Speed` y un pago en monedas, los dos crecientes.
- **Reinicia:** `Speed`, saldo de monedas (también las compradas con Robux), monedas sin cobrar y
  las mejoras compradas con monedas, salvo `Pen`. El panel lo avisa antes de confirmar.
- **Conserva:** bestias del corral, capacidad del corral, colección, carros, biomas abiertos,
  pases, escalón de `Speed`, `Second Chance` guardados y paso del tutorial.
- **Da:** un nivel más de caminadora y, en los renacimientos 2, 4, 6, 8 y 10, un carro.
- Ritmo para un jugador nuevo y activo: primer renacimiento hacia el minuto 15, segundo hacia el
  40; cada uno de los siguientes tarda más que el anterior.
- Hay diez renacimientos.

### Carros (D02, D22)

| Renacimiento | Huecos | Vida de la jaula |
|---|---|---|
| 2 | 2 | 100 |
| 4 | 3 | 150 |
| 6 | 4 | 200 |
| 8 | 5 | 250 |
| 10 | 6 | 300 |

- El jugador tira del carro a pie, con los controles normales. Cada carro tiene un aspecto propio.
- Quien tiene carro lo lleva al salir del corral y carga las bestias en él. Con el carro fuera,
  la capacidad es la de sus huecos y los brazos no cargan. Puede dejarlo aparcado en el corral
  para salir con los brazos libres.
- El jugador usa siempre su carro más avanzado.

### Biomas y obstáculos (D13, D24)

| Bioma | Se abre con | Obstáculo nuevo |
|---|---|---|
| `Meadow` | Gratis | Baches |
| `Swamp` | Monedas | Barro |
| `Canyon` | Monedas | Rocas que bloquean el paso y bestias salvajes que embisten |

- Los biomas van en línea desde la plaza: `Meadow`, después `Swamp`, después `Canyon`. Volver de
  uno obliga a cruzar los anteriores.
- El paso de un bioma al siguiente es una barrera que se abre para quien lo compró.
- Cada bioma conserva los obstáculos de los anteriores.
- Los obstáculos se colocan desde una semilla al arrancar el servidor.
- Las bestias salvajes patrullan un tramo fijo y embisten a quien entra en él con carga.
- Los precios apuntan a que `Swamp` llegue tras el primer renacimiento y `Canyon` tras el tercero.

### Bestias y mutaciones

- Doce especies originales, cuatro por bioma, en cuatro rarezas: `Common`, `Uncommon`, `Rare` y
  `Epic`. A más rareza: más monedas por segundo, más peso, barra que baja más rápido y más daño a
  la jaula.
- Una especie `Legendary` por bioma. Aparece una cada 10 a 15 min en un bioma al azar, con un aviso
  a todo el servidor. Su peso pide varios renacimientos.
- Al aparecer, cada bestia tira su mutación: `Golden` (5 %, monedas ×2), `Crystal` (1 %, ×4) y
  `Shadow` (0,2 %, ×8).
- Las mutaciones salen solo jugando. Ninguna compra cambia esas probabilidades.
- Una bestia que escapa se pierde entera, con su mutación.

### Colección

Un panel muestra cada especie y cada mutación conseguidas, con su probabilidad. Completar las
cuatro especies de un bioma da una recompensa de monedas, una sola vez. La colección está completa
con las doce especies; las `Legendary` y las mutaciones se muestran, pero no cuentan.

### Tienda de Robux (D15, D25)

| Tipo | Producto | Efecto |
|---|---|---|
| Escalera | `Speed` x2, x4, x8, x16, x32, x64, x128 y x256 (D139) | Multiplica el `Speed` ganado en la caminadora. Cada escalón se compra con el anterior ya comprado; vale el más alto |
| Pase | `2x Coins` | Duplica la producción del corral |
| Pase | `Auto Collect` | Las monedas pasan al saldo sin pisar la placa |
| Pase | `VIP` | Etiqueta en el chat, +10 % de `Speed` ganado y +10 % de producción |
| Producto | Paquetes de monedas (tres tamaños) | Monedas al momento |
| Producto | `Calm Refill` | Rellena las cargas de `Calm` a mitad de viaje |
| Producto | `Instant Repair` | El carro roto reaparece al momento junto al jugador |
| Producto | `Second Chance` | Ver «Escape» |

`2x Coins`, `Auto Collect` y `VIP` son pases. Los escalones de `Speed` son productos cuyo nivel
se guarda en el perfil, para que cada uno exija el anterior. Los precios los propone el
constructor y los aprueba el usuario.

### Tabla de líderes (D140)

La lista de jugadores de Roblox ordena por `Speed`: en el servidor, entre amigos y en todo el juego. Las dos últimas usan la mejor
marca de cada jugador, que solo sube.

### Primera sesión y tutorial (D09, D27)

Seis pasos, cada uno con su evento de embudo. No hay pantalla de inicio ni elecciones previas.

1. El jugador aparece junto a su corral; una flecha señala una bestia `Common` dormida cercana.
2. La captura y la lleva en brazos al corral, viendo bajar la barra. Esta bestia no puede escapar.
3. El corral empieza a producir; cobra sus primeras monedas y una flecha lo lleva a su caminadora.
4. Entrena medio minuto. El juego le señala una bestia más rara, que antes pesaba demasiado.
5. La trae usando `Calm` por primera vez.
6. Compra su primera mejora.

### Volver otro día (D26)

El jugador encuentra sobre su corral las monedas producidas en su ausencia, hasta 2 h y con el
mismo tope. El `Speed`
no crece sin conexión.

### El final (D30)

Décimo renacimiento, quinto carro y colección completa.

### Guardado

El perfil guarda: `Speed`, renacimientos, monedas, monedas sin cobrar e instante de la última
liquidación, bestias del corral (especie, mutación), niveles de mejora, biomas abiertos, colección,
paso del tutorial, escalón de `Speed` comprado, `Second Chance` guardados e identificadores de
compras ya entregadas. La carga en brazos o en el carro no se guarda.

## Equipo y forma de trabajo (D07, D08)

- Tres desarrolladores, cada uno con asistencia de IA. Las tareas se reparten en hasta tres
  líneas paralelas que no tocan los mismos archivos.
- El kit de trabajo con IA se define en el sprint 1, antes de escribir código del juego: las
  instrucciones del repositorio para agentes, que apuntan a la guía de ingeniería, y las skills,
  los MCP y las herramientas comunes a los tres.
- Los 21 días hasta el 1 de enero son laborables.
- El usuario crea el universo de pruebas y la clave de Open Cloud. El teléfono Android de
  referencia está por definir y hace falta antes de cerrar el sprint 1.

## Mundo y servidor (D12, D13, D24)

```
 [corral + caminadora] x8  →  plaza  →  Meadow  →  Swamp  →  Canyon
```

- Servidores de 8 jugadores.
- Los ocho corrales van en fila, uno junto a otro. Cada uno tiene su caminadora enfrente y un
  cartel con el nombre del dueño, sus renacimientos y su producción.
- Cualquiera puede acercarse a ver las bestias de otro corral. Nadie puede llevarse nada.
- Los jugadores no chocan entre sí ni con los carros de otros.
- El mundo, las bestias y la interfaz se generan desde código y configuración.
- Móvil es la plataforma principal; también se juega con teclado y con mando.
- El juego se escribe en inglés, con la traducción automática de Roblox activada para español y
  portugués.

## Interfaz

```
 💤 Sleep ████████░░░░ 62%     ⚡ 1,240   🪙 3,500
        (camino con baches y rocas)
 [Sprint]                [Calm x2] [Capture]
```

- Con carro, una barra `Sleep` por hueco y una barra de vida de la jaula.
- Paneles: mejoras, corral, renacimiento, biomas, colección y tienda.
- El sprint 1 construye las piezas base de la interfaz ya con textura, estados y animación. Cada
  sprint monta sus pantallas con ellas y el sprint 7 hace el repaso final.
- Texturas, iconos, miniaturas y sonidos se producen con las herramientas de IA del kit de
  trabajo. Lo que pasa por la moderación de Roblox se sube antes de cerrar el sprint 6.
- Al cierre de cada sprint el usuario recibe capturas PNG de las pantallas nuevas, enviadas como
  archivo. Sus correcciones entran como tareas del sprint siguiente y no bloquean el cierre.

## Invariantes

1. El servidor decide capturas, barras, daño, escapes, entregas, `Speed`, monedas y compras.
2. Una bestia existe en un solo sitio: el mundo, una carga o un corral.
3. Las monedas cambian en un único punto del código y su saldo es siempre cero o mayor.
4. Ninguna acción de un jugador perjudica el viaje ni el entrenamiento de otro.
5. Un jugador juega con su perfil cargado o no entra.
6. Una compra se entrega una sola vez, aunque el recibo llegue repetido.
7. Nada comprable con Robux o con monedas tiene un resultado al azar.
8. Con la misma semilla y los mismos tiempos, las reglas dan el mismo resultado.

## Escenarios de aceptación

- **E01:** un jugador nuevo sigue el tutorial y entrega su primera bestia en menos de 2 min.
- **E02:** un jugador nuevo que camina sin tropiezos desde `Meadow` con una `Common` llega con ella
  dormida.
- **E03:** un jugador que usa `Sprint` por un tramo con baches llega con la bestia inquieta o la
  pierde.
- **E04:** con la barra en 20, `Calm` la sube a 55 y gasta una carga; si el jugador se mueve antes
  de 2 s, la carga no se gasta.
- **E05:** una bestia `Common` llega a `Sleep` 0 en brazos y queda suelta 10 s; otro jugador con
  los brazos libres la captura, la entrega en su corral y deja de existir para el primero.
- **E06:** dos jugadores piden capturar la misma bestia suelta a la vez; uno la recibe y el otro
  ve un aviso, sin duplicado.
- **E07:** un jugador se desconecta a mitad de viaje; su carga queda suelta y las bestias de su
  corral siguen ahí al volver.
- **E08:** un jugador con 3 bestias en el corral se desconecta 10 min y, al volver, encuentra sobre
  el corral las monedas de esos 10 min, que suben a su saldo al pisar la placa.
- **E09:** un cliente modificado que pide entregar desde lejos, capturar con los brazos ocupados o
  entrenar en la caminadora de otro recibe un rechazo y su estado no cambia.
- **E10:** el mismo recibo de `Instant Repair` procesado dos veces entrega una reparación.
- **E11:** en un Android de gama baja, con 8 jugadores, el juego se mantiene en 30 fotogramas por
  segundo o más durante un viaje de vuelta desde `Canyon`.
- **E12:** un jugador abre `Swamp`, sale, vuelve a entrar en otro servidor y lo conserva.
- **E13:** una bestia marcada como «pesa demasiado» pasa a «va justo» o «llega bien» después de
  que el jugador entrene en su caminadora.
- **E14:** al renacer, el jugador queda con `Speed` 0, sin monedas y sin mejoras salvo `Pen`;
  conserva bestias, colección, carros y biomas, y su caminadora sube un nivel.
- **E15:** en el segundo renacimiento el jugador recibe un carro de dos huecos, trae dos bestias a
  la vez y, cuando una despierta, la jaula pierde vida hasta que usa `Calm`.
- **E16:** con 10.000 monedas acumuladas, el corral dibuja 20 monedas como máximo y el rótulo
  marca 10.000; al pisar la placa el saldo sube exactamente 10.000.
- **E17:** el escalón x4 de `Speed` no se puede comprar sin el x2; con x2 y x4 comprados, el
  entrenamiento se multiplica por 4.
- **E18:** la primera bestia `Rare` que se le despierta a un jugador nuevo se salva sola y gratis (D144). Al
  perder la siguiente, el jugador ve el botón `Second Chance`; al comprarlo, la
  bestia vuelve a sus brazos con `Sleep` a 50 y nadie más pudo capturarla entretanto.

## Sprints (D28)

Siete sprints de tres días. Cada uno entrega una funcionalidad jugable o comprobable.

| Sprint | Funcionalidad | Al terminar se puede |
|---|---|---|
| 1 | Cimientos y carga en brazos | Capturar una bestia y llevarla al corral en un mapa gris, en un teléfono, con el kit de trabajo con IA definido, la puerta de calidad en marcha y las pruebas técnicas de la guía resueltas |
| 2 | El viaje a pie | Jugar el viaje completo en `Meadow`: barra, peso con un `Speed` fijado por configuración, baches, `Sprint`, `Calm` y bestias sueltas |
| 3 | Corral y monedas | Cobrar monedas, comprar mejoras y conservar el progreso entre sesiones |
| 4 | Caminadora y renacimientos | Entrenar `Speed` y renacer |
| 5 | Carros y biomas | Tirar de un carro y jugar los tres biomas, con barro, rocas y bestias salvajes |
| 6 | Tienda y tutorial | Comprar con Robux, completar el tutorial y ver los embudos en la analítica |
| 7 | Acabado y lanzamiento | Jugar con la interfaz y el sonido terminados, la colección y el rendimiento medido; publicar |

**Fecha fija, alcance variable.** Si el tiempo no alcanza, sale alcance en este orden y la fecha se
mantiene: bestia `Legendary`, colección, pase `VIP`, bioma `Canyon`, y los carros cuarto y quinto
junto con los renacimientos 7 a 10.

**Control del viaje al cerrar el sprint 2.** Los tres miembros del equipo juegan cinco viajes cada
uno en un teléfono. Pasa si los tres quieren hacer otro viaje y cada uno vivió al menos un momento
de «casi la pierdo». Si no pasa, se dedica como máximo un día a ajustar números y reglas del viaje,
y ese día sale del alcance según el orden anterior. Si tras ese día sigue sin pasar, el equipo
decide en ese momento si cambia la regla del viaje; el plan no sigue por inercia.

**Prueba de Server Authority.** Se hace en el sprint 1, con el personaje cargando una bestia y con
un carro de prueba, porque el modo elegido condiciona el movimiento desde el principio.

**Publicar** (sprint 7) incluye: icono, miniaturas, descripción, cuestionario de madurez y apertura
al público. Antes se repite la búsqueda del nombre dentro de Roblox. La promoción de pago queda
fuera de esta spec.

## Review focus (lo que más probablemente rompe esta spec)

- La transferencia de una bestia suelta entre dos jugadores (E05, E06).
- La ventana de escape frente a una compra que tarda (E18).
- El reinicio del renacimiento: qué se borra y qué queda (E14).
- El cálculo de la barra cuando cambian a la vez el ritmo y los tropiezos.
- La relación entre `Speed`, peso y velocidad real, y su indicador (E13).
- El orden entre entregar una compra, guardarla y confirmarla (E10).
- La liquidación de monedas sin cobrar al volver tras una desconexión (E08).
- La física del carro en móvil con el modo de autoridad elegido.

## Riesgos conocidos

- **El viaje puede no divertir.** Se comprueba al cerrar el sprint 2, con margen para ajustar.
- **El primer minuto se parece a un juego existente** donde también se recogen criaturas dormidas
  a pie. La barra `Sleep` y el peso tienen que notarse desde el primer viaje.
- **Server Authority no tiene un ejemplo publicado de carro tirado a pie.** La guía define la
  prueba y el camino de reserva.
- **Siete funcionalidades en 21 días naturales es justo.** El orden de recorte está en «Sprints».
- **El juego es de un grupo y la publicación por API pide una clave de usuario.** La guía añade
  una prueba en el sprint 1 para confirmarlo con el universo de pruebas.
- **El teléfono de referencia está por definir.** Sin él no se cierran la prueba de Server
  Authority ni E11.
- **Existe un juego llamado «Don't Wake the Beast» en otra plataforma.** No se encontró ninguno
  con ese nombre en Roblox; la búsqueda se repite antes de publicar.

## Lo que queda al constructor

- Los valores de balance: producción, peso, ritmo de barra y daño por especie; `Speed` por segundo
  por nivel de caminadora; requisitos de cada renacimiento; precios de mejoras y de biomas. Metas:
  primera mejora antes de 3 min, primer renacimiento hacia el minuto 15, segundo hacia el 40,
  `Swamp` tras el primero y `Canyon` tras el tercero.
- La curva que convierte `Speed` y peso en velocidad real, dentro de los límites de «`Speed` y
  peso», y los umbrales del indicador de tres estados.
- Nombres, aspecto y sonidos de las doce especies, las tres `Legendary`, los cinco carros y los
  once niveles de caminadora.
- Distribución de la fila de corrales, la plaza y los biomas.
- El modo de física, según la prueba del sprint 1.
- Precios en Robux, como propuesta para el usuario.
- La estructura de servicios y módulos, dentro de la guía de ingeniería.
