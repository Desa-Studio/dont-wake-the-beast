# Recetas con números

Seis efectos que el juego necesita. **Los seis están ya en el código** (J1 y J4, el 2026-12-24): si vas a
cambiar uno, el módulo y sus números mandan; estas tablas explican por qué son así y sirven para el
siguiente.

| Receta | Está en | Prototipo |
|---|---|---|
| 1 Columna | `Effects/Pillars` | `Looks/Column`, `Birth` |
| 2 Rayo | `Effects/Omen` | `Looks/Strike` |
| 3 Anillo | `Effects/Rings` | `Looks/Ring` |
| 4 Estrella | `Effects/FallingStar` | `Looks/Star` |
| 5 Aura | `Effects/Auras`, `Gleams`, `Trails` | `Looks/Aura` |
| 6 Noche | `NightView`, `AmbienceView` | solo su luz |

Los prototipos (`vfxlab/lab/Looks/`) se vieron en PC a 40 studs, en `Swamp`, `Frost` y `Meadow`. **Sin
ver:** el cielo que se oscurece, el destello y el temblor del rayo; el estallido al capturar, la estela y
los topes de las auras; y todo, en un teléfono de verdad.

- [Colores](#colores)
- [1 · Columna de luz](#1--columna-de-luz)
- [2 · Rayo que cae](#2--rayo-que-cae)
- [3 · Anillo por el suelo](#3--anillo-por-el-suelo)
- [4 · Estrella fugaz](#4--estrella-fugaz)
- [5 · Aura de mutación](#5--aura-de-mutación)
- [6 · Entrada y salida de la noche](#6--entrada-y-salida-de-la-noche)

En todas, `t` son segundos desde el golpe y los negativos son la anticipación. «Crecer frenando»
es `1 - (1 - x)^3`; «cerrar acelerando», `x^2`.

## Colores

Tres valores por efecto: uno claro y fino (el corazón), uno saturado (el cuerpo) y uno oscuro del
mismo tono (lo que recorta la forma contra un suelo claro). Parten del acento de
`Config/BeastLook.Mutations`, con dos ajustes vistos en pantalla: el oro translúcido sobre cielo azul
sale verdoso, así que va más naranja; y el morado del acento es demasiado oscuro para brillar.

| | Claro | Cuerpo | Oscuro | Silueta propia |
|---|---|---|---|---|
| `Golden` | 255, 244, 190 | 255, 160, 20 | 150, 84, 10 | Destellos sueltos que se abren |
| `Crystal` | 232, 252, 255 | 120, 230, 255 | 24, 92, 150 | Columna recta y esquirlas con punta |
| `Shadow` | 206, 160, 255 | 130, 60, 210 | 26, 10, 48 | Humo que sube y un rayo quebrado |

La silueta propia es lo que las distingue para quien no separa bien los colores. El cuerpo de
`Shadow` es casi negro: de noche solo se ve por su borde claro, así que el borde nunca falta.

## 1 · Columna de luz

Para «algo raro está **aquí**» visto desde lejos. La figura `Column` de `Figures` dura lo que su
estallido; la que se queda hasta la captura es `Pillars`, hecha con cintas `Beam` en vez de cilindros.

| `t` | Capa | Qué hace |
|---|---|---|
| −0,5 a −0,1 | Anillo que se cierra | A los pies, de 13 a 2,5 studs, en el tono oscuro (`Rings.close`) |
| −0,1 a 0 | **Nada** | El vacío: el golpe se nota el doble |
| 0 a 0,12 | Cuerpo | De 0,5 studs a 1,5 veces su ancho de reposo, frenando |
| 0,12 a 0,7 | Cuerpo | Se asienta en su ancho de reposo |
| 0,03 a 0,9 | Anillos | Receta 3, radio 14: el claro y el oscuro |
| 0 a 0,8 | Esquirlas | 14 de una vez, 24 a 38 studs/s, `Drag` 3, caen con −30. Solo a menos de 120 studs |
| 0,7 en adelante | Reposo | Respira: la transparencia va ±0,05 cada 4 s |
| salida, 0,35 s | Cuerpo | Se estrecha hasta un hilo, acelerando, y se va |

- **La anticipación va en el suelo, no en el cielo** (visto). Antes era un hilo que bajaba de 140 studs: a 40 studs
  no asomaba en pantalla hasta 0,05 s antes del golpe, y nadie lo veía. Los aros claros que suben por la
  columna tampoco se ven contra el cielo. Prototipo: `Looks/BirthVoid`.
- **Dos cilindros de Neon:** corazón claro al 24 % del ancho, transparencia 0,35; cuerpo, 0,75. Con
  el corazón al 35 % era un tubo fluorescente. Alto, 140 studs.
- **Ancho de reposo:** `math.max(distancia * 0.03, 4)`, unos 8 px en un teléfono desde cualquier
  sitio. Con los 6 studs fijos de `Column`, a 600 studs quedan 3 px.
- **A más de 400 studs** se dibuja a 400, en la misma dirección y todo por `400 / distancia`: en
  pantalla es igual, y Roblox solo asegura 500 studs de dibujo en la calidad más baja. Esa columna
  acercada sigue a la cámara: su lugar se calcula en cada fotograma. Las demás, cuatro veces por
  segundo.
- **A menos de 25 studs** el cuerpo sube a 0,9 y el corazón a 0,8: la bestia se ve dentro.
- **`Low`:** un solo `CylinderHandleAdornment` del color del cuerpo, transparencia 0,35, y los dos
  anillos. **No una pieza `SmoothPlastic`:** le afecta la luz, y de noche queda un tubo azul marino.
- **Sobre nieve** el cuerpo celeste se pierde contra el suelo y se salva por tres cosas: el corazón
  contra el cielo, el anillo oscuro y la propia bestia. No quites el anillo oscuro.
- **Tope:** 3 en el prototipo; 8 en el juego, donde también las lleva la `Legendary`. Al arrancar el servidor puede haber ya alguna: sale en reposo, sin nacer.
- **Coste:** 2 piezas, 6 adornos durante 0,9 s, 14 partículas, 0 luces.

**Nacer** es esta receta con el anillo de la 3; el aura de la 5 se enciende al asentarse la columna.
El servidor crea a la bestia al momento, así que quien esté al lado la ve 0,6 s antes del golpe. No
la escondas: cuesta más de lo que arregla.

## 2 · Rayo que cae

Para una vez por hora (`Shadow`). Todos los jugadores ven el mismo: el servidor manda semilla,
lugar y la hora del golpe (`Workspace:GetServerTimeNow()`), y cada cliente lo dibuja.

| `t` | Capa | Qué hace |
|---|---|---|
| −3 a −0,8 | Cielo | Oscurece por el camino de la receta 6, a un 60 % de una noche |
| −0,8 a 0 | Suelo | Anillo que se **cierra** de 12 a 2 studs, acelerando: dice dónde va a caer |
| 0 a 0,10 | Rayo entero | Tronco y ramas de golpe. Sin crecer desde arriba: a esta velocidad no se lee |
| 0 | Destello | `Flash.play()`, con su tope. Solo a menos de 250 studs |
| 0,05 | Cámara | `CameraShake` con `Studs` 1,2 cerca y 0 a partir de 250 studs |
| 0,05 a 1,1 | Anillo | Receta 3, radio 40 |
| 0,10 a 0,16 | Rayo | Baja a la mitad y se van las ramas: es la única oscilación |
| 0,16 a 0,26 | Rayo | Vuelve el tronco solo |
| 0,26 a 0,40 | Rayo | Se afina hasta cero |
| 0 a 1,2 | Humo | 10 bocanadas oscuras pegadas al suelo |
| 0,3 en adelante | Columna | Receta 1 en violeta, que se queda |

- **Trazado:** 9 puntos de 150 studs de alto al suelo. Cada uno se aparta hasta 8 studs, con el
  desvío multiplicado por `math.sin(math.pi * i / 8)` para que arranque y acabe en su sitio. Dos
  ramas de 3 tramos salen de los puntos 3 y 5, a la mitad de grosor.
- **Grosor:** 1,8 studs arriba y 1 abajo, con el color claro. Detrás, los 8 tramos del tronco otra
  vez a 2,4 veces de grosor, con el color del cuerpo y transparencia 0,5. Son 22 piezas, hechas una vez.
- **La luz del golpe es el destello.** Si el cielo oscuro se aclara un instante con el rayo, eso también
  es un destello: sube en 0,12 s y no existe en `Low` ni con menos movimiento.
- **El filtro apaga también tu efecto** (visto en el juego). Un `ColorCorrectionEffect` oscurece la pantalla entera,
  con el rayo y la columna dentro: salió un rayo morado y sucio. Oscurece la luz del sitio, con una capa de
  `AmbienceView`: lo que lleva `LightInfluence` 0 se queda claro.
- **Oscurecer con `Brightness` resta;** con `TintColor`, multiplica. Restar 0,3 a un suelo que ya está
  en 0,33 (`Swamp`) lo deja casi negro, por cuentas. Mira el bioma más oscuro.
- **Nada de repetirlo:** un segundo rayo seguido convierte el momento en tormenta y roza el tope
  de destellos.
- **`Low`:** tronco sin halo ni ramas, en `SmoothPlastic` claro, sin destello ni humo. Quedan los
  anillos, la columna y el cartel.
- **Coste:** 22 piezas durante 0,4 s, 7 adornos, 10 partículas, 1 luz opcional (`Range` 40, sin
  sombras, 0,3 s).

## 3 · Anillo por el suelo

La onda de un golpe. **Un círculo perfecto que crece y se desvanece es la marca del efecto barato.**
Este nace pequeño y gordo, llega casi entero enseguida, adelgaza y se **rompe**: tres arcos
desiguales que se sueltan uno detrás de otro.

| Parte de su vida | Qué pasa |
|---|---|
| 0 a 20 % | Del 30 % al 85 % del radio, frenando. Banda en su máximo hasta el 12 % |
| 20 a 100 % | El 15 % que falta. La banda baja al 18 % de su ancho |
| 50 a 76 %, 62 a 88 %, 74 a 100 % | Cada arco se acorta hasta cero, acelerando |

| | Pequeño (columna, estrella) | Grande (`Shadow`) |
|---|---|---|
| Radio | 14 studs | 40 studs |
| Dura | 0,7 s | 1,05 s |
| Banda | 1,7 studs | 4,8 studs |
| Gira | 70° en toda su vida | 70° |
| Alto sobre el suelo | 0,2 studs | 0,2 studs |

- Se hace con tres `CylinderHandleAdornment`: `InnerRadius` da la banda y `Angle`, el arco (38, 33 y
  27 % de la vuelta). No les afecta la luz, así que conservan su color de día, de noche y en `Low`.
- **El segundo, oscuro:** sale 0,12 s después, llega al 75 % del radio y gira al revés. En
  `Frost` es **el que se lee**; el claro casi desaparece.
- **La transparencia no cambia.** Acaba porque ya no queda anillo.
- **La banda, nunca más del 40 % del radio que tiene en ese momento.** Si no, un anillo grande nace como un disco
  macizo (visto en la estrella).
- **El que se cierra** (`Kit.closing`) es la anticipación: dice dónde va a caer algo. Termina justo
  en el fotograma del golpe.
- Un anillo tiene un trabajo: hasta dónde llegó, o cuándo ocurre. Si al taparlo no falta nada, sobra.
- Es plano: en una cuesta se corta con el suelo. Mira el sitio antes de pasar de radio 14.
- **`Low`:** los dos: no brillan, cuestan poco y sobre nieve hace falta el oscuro. La figura `Wave` de `Figures`
  todavía quita el oscuro.
- **Menos movimiento:** nacen a su tamaño, sin girar, y se funden en 0,3 s. Hoy `Wave` crece y gira igual, porque
  dentro de `Effects` menos movimiento llega como `Low`.
- **Coste:** 3 adornos cada uno.

## 4 · Estrella fugaz

Seis segundos para que todo el servidor mire arriba, vea hacia dónde va y eche a correr.

| `t` | Capa | Qué hace |
|---|---|---|
| −6 a 0 | Estrella | Bola clara. Avanza `x^1.6`: lenta al principio, que es cuando se la busca |
| −6 a 0 | Estela | Dos cintas, de donde está a donde estaba hace 1,6 s |
| −1,2 a 0 | Suelo | Anillo que se cierra de 16 a 3 studs donde va a caer |
| 0 a 0,10 | Golpe | Bola clara de 2 a 9 studs, frenando, encima de la bestia; se va en 0,2 s |
| 0,10 | Bestia | Cambia a su mutación **detrás** de la bola: el cambio no se ve, se descubre |
| 0,03 a 0,7 | Anillo | Receta 3, radio 14, con el color de la mutación que tocó |
| 0,03 a 1 | Chispas | 24 partículas en semiesfera, 30 a 55 studs/s, `Drag` 3 |
| 0,2 a 1,5 | Columna | Receta 1; se queda en `Crystal` y `Shadow`, y se cierra en `Golden` |

- **Ideas de los vídeos, sin probar aquí:** una sombra redonda en el suelo que llega antes que la estrella
  ([videos.md](../../../../docs/vfx/videos.md)).
- **Recorrido:** desde unos 500 studs a un lado y 300 de alto. Una curva suave de tres puntos, igual
  para todos los clientes: el servidor manda origen, destino y hora del golpe.
- **Estela con dos `Beam`, no con un `Trail`:** los dos extremos se calculan con el tiempo, así que
  no quedan saltos cuando un teléfono pierde fotogramas. Ancha (`Width0` 18, cuerpo) y fina
  (`Width0` 8, claro), acabadas en punta, `FaceCamera`. **`LightEmission` 0,4, no 1:** sumando, sobre
  un cielo de día la estela dorada es una mancha blanca.
- **Que se vea a cualquier distancia:** más allá de 400 studs se dibuja a 400, como la columna.
- **Tamaño:** 10 studs de bola a 400 studs son 7 px en un teléfono. Con 6 no se la encontraba.
- **`Low`:** bola y estela, sin chispas. El golpe es el anillo y la columna.
- **Coste:** 2 piezas, 2 `Beam`, 24 partículas, 4 adornos. Un solo destello de pantalla, y solo
  para quien esté a menos de 80 studs.

## 5 · Aura de mutación

Está siempre encendida, así que las reglas cambian: pocas partículas, nada que tape a la bestia y
se duerme de lejos.

| | `Golden` | `Crystal` | `Shadow` |
|---|---|---|---|
| Qué es | Destellos que se abren sobre el lomo | Centelleo más rápido y menudo | Humo que sube, y chispas claras |
| Por segundo | 5 | 6 | 6 humo + 3 chispas |
| `Lifetime` | 0,8 a 1,2 | 0,5 a 0,8 | 1,2 a 1,8 / 0,6 a 0,9 |
| `Size` | 0 → 2,6 → 0 | 0 → 2 → 0 | 1,6 → 4 / 0 → 1,4 → 0 |
| `Speed` | 1,2 | 2 | 1,5 a 3 / 2 a 4 |
| `LightEmission` | 0,5 (`Brightness` 2) | 0,5 (`Brightness` 2) | 0 / 1 |
| `ZOffset` | 2,5 | 2,5 | 0,5 / 2,5 |
| Vivas a la vez | 5 | 4 | 9 + 2 |

**Una forma propia a los pies** (visto en PC, de día, de noche y en `Low`). La columna baja del juego se ve a 40
studs, pero es la misma en las tres: solo cambia el color, y en `Low` no queda nada. Debajo va una silueta que se
reconoce en gris:

| `Golden` | `Crystal` | `Shadow` |
|---|---|---|
| Un sol en el suelo, radio 4,9: aro y 12 puntas | 5 esquirlas flotando alrededor, a 4,9 studs, claras arriba y oscuras abajo | Un charco casi negro, radio 5,4, con tres arcos morados sueltos en el borde |

- Todo son `HandleAdornment` (`Cone` y `Cylinder`) colgados de **una sola pieza que gira** a 22° por segundo: una
  escritura por aura y fotograma. No les afecta la luz, así que guardan el color de noche.
- **En `Low` se queda la forma,** quieta, y se van columna y partículas. Con menos movimiento, igual.
- El oro claro tiene el mismo valor que la hierba de `Meadow`: en gris desaparece. El sol va en el tono oscuro con
  un filo claro (este último cambio, sin ver).
- Las medidas son para una bestia de unos 7 studs: escálalas con ella. Lo que cuestan 12 a la vez en un teléfono, sin medir.
- Prototipo: `Looks/Crown`; `Both…` la pone con la columna del juego. Lo que no funcionó: una corona sobre el lomo,
  que de lado es una raya.

- **Nacen en la piel, no dentro:** una caja invisible un poco mayor que el cuerpo,
  `ShapeStyle = Surface`, y `ZOffset` por encima. Con la caja del tamaño del cuerpo y 1,2 studs de
  destello **no se veía nada a 16 studs**: todo quedaba tapado por la bestia.
- **Alcance:** `Golden` se nota a 60 studs de día. Más lejos no llega ninguna; para eso está la
  columna.
- **Dormir:** las del juego no se apagan de lejos; si algún día pesan, a más de 120 studs, y que vuelvan a
  menos de 100: con un solo límite parpadean cuando el jugador se queda justo en él.
- **Tope:** 3 auras por corral y 12 a la vista, las más raras primero y luego las más
  cercanas. El resto conserva el color de su modelo, que ya las distingue.
- **Estallido al capturarla:** `Effects.burst`. De 18 a 36 partículas de su color y un anillo de 12 a 30
  studs, más cuanto más rara.
- **Estela en brazos o en carro:** un `Trail` de 0,45 a 0,7 s según lo rara, `WidthScale` de 1 a 0, transparencia 0,5.
  `Clear()` antes de encenderlo: sin eso traza una raya desde donde se apagó.
- **Coste:** de 4 a 11 partículas vivas por bestia y 1 o 2 emisores.

## 6 · Entrada y salida de la noche

La noche es luz, así que pasa por el único dueño de la luz: `AmbienceView`, que la pone encima de la del
bioma con su capa `"night"`. Un segundo `ColorCorrectionEffect` se pelearía con el primero al cruzar un
portón. En el laboratorio, la misma luz es `"Night"` y `"GoldenNight"`.

| Momento | Dura | Qué se ve |
|---|---|---|
| Aviso | 15 s | El cielo va al violeta un 35 % del camino. Luciérnagas: 10/s alrededor de la cámara |
| Cae | 3 s | La sombra corre de la plaza al fondo. Detrás se encienden las estrellas |
| Durante | 20 s | Quieta. Las bestias dormidas brillan suave y laten con su respiración |
| Amanece | 3 s | Una franja cálida cruza el mapa y las bestias nuevas aparecen a su paso |

**La noche es el cielo, no el suelo.** En los juegos de referencia el suelo conserva cerca del 70 % de
su luz de día y el cielo cae casi a negro ([medido](../../../../docs/vfx/noche-y-eventos.md)). La nuestra se
queda en el 57 % en `Meadow` (166 → 95) y se lee bien: por debajo del 50 % hay que mirarlo dos veces.

Los números están en `Config/Ambience` (`NIGHT` y `GOLDEN_NIGHT`): `Brightness` 2,6 y `Ambient` (0,52, 0,52,
0,78). La primera versión, con 0,9 y 0,30, dejaba la hierba negra y el suelo de `Swamp` en el 35 a 45 % de su
luz de día. Mirada en capturas de `Meadow`, `Swamp` y `Frost`; `Canyon` y `Volcano`, sin ver.

- **Las estrellas del motor miden un píxel** (visto por J1). Las que se leen son partículas en lo alto
  (`NightLooks.Stars`): 9 studs, unas 130 a la vez.
- **La sombra que corre:** el mapa mide unos 2.060 studs de la plaza al fondo; en 3 s son 690
  studs/s. Cada cliente empieza su cambio cuando la franja llega a su `Z`, y tarda 1 s. La franja
  son dos `Beam` (`NightView/Edge`): uno tumbado, de 70 studs de fondo, y un velo de pie de 60 de alto.
- **El cielo se queda de día** si solo cambias la luz: se ven las nubes del bioma, apagadas, sobre un
  mapa oscuro (visto). Hay que cambiar las caras del cielo por una noche pintada, en el momento en que
  pasa la franja. `StageSky` nace con `StarCount = 0`, y con `ClockTime` de día las estrellas no salen.
- **Bestias que brillan:** un emisor por bestia, 1 o 2 partículas vivas de 9 studs, `LightEmission` 1 y
  transparencia 0,6, atadas a su bestia por `id`; las 12 más cercanas. Sin luces: veinte `PointLight` no
  caben en un teléfono.
- **El amanecer con bestias nuevas:** aparecen al pasar la franja, no todas en el mismo
  fotograma. La reserva de `Bursts` es de cuatro por nombre: con veinte estallidos se verían
  cuatro. El efecto es **uno**, la franja; solo las mutadas tienen el suyo, 0,5 s después.
- **Se tiene que poder jugar:** pasa la captura a grises. El camino, los obstáculos y las bestias
  se distinguen sin color; si no, sube `Ambient` antes que nada.
- **Lo que cruza la cámara cuenta como destello.** El velo de la franja tapa la pantalla de cada jugador
  al pasar: 0,4 de opacidad como mucho, el tope de `Flash`.
- **Menos movimiento o `Low`:** sin franja ni luciérnagas. El cambio de luz, el contador y el texto.
- **Coste:** 2 `Beam`, unas 50 luciérnagas y 24 brillos vivos, 0 luces.
