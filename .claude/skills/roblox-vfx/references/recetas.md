# Recetas con números

Seis efectos que el juego necesita. Los números son de partida: salen de nuestro código, de la
documentación de Roblox y de cuentas de píxeles en un teléfono. Lo que ya se vio en el
laboratorio lleva **visto**; el resto se confirma con la secuencia de fotogramas antes de darlo
por bueno.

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
mismo tono (lo que recorta la forma contra un suelo claro). El cuerpo es el acento de la mutación
en `Config/BeastLook.Mutations`.

| | Claro | Cuerpo | Oscuro | Silueta propia |
|---|---|---|---|---|
| `Golden` | 255, 244, 190 | 255, 200, 40 | 150, 84, 10 | Destellos sueltos que parpadean |
| `Crystal` | 232, 252, 255 | 120, 230, 255 | 24, 92, 150 | Columna recta y esquirlas con punta |
| `Shadow` | 206, 160, 255 | 90, 40, 140 | 26, 10, 48 | Humo que sube y un rayo quebrado |

La silueta propia es lo que las distingue para quien no separa bien los colores. El cuerpo de
`Shadow` es casi negro: de noche solo se ve por su borde claro, así que el borde nunca falta.

## 1 · Columna de luz

Para «algo raro está **aquí**» visto desde lejos. La figura `Column` de `Figures` dura lo que su
estallido; la que se queda hasta la captura es un módulo con su propia reserva
([codigo.md](codigo.md#efectos-que-se-quedan)).

| `t` | Capa | Qué hace |
|---|---|---|
| −0,35 a 0 | Hilo | Cilindro claro de 0,5 studs que baja del cielo al suelo, acelerando |
| 0 a 0,12 | Cuerpo | Se abre de 0,5 a 1,5 veces su ancho, frenando |
| 0,12 a 0,7 | Cuerpo | Se asienta en su ancho |
| 0 a 0,6 | Anillo | El de la receta 3, radio 14 |
| 0 a 0,8 | Esquirlas | 14 partículas de una vez, 18 studs/s, `Drag` 3, caen con −30 |
| 0,7 en adelante | Reposo | Respira: la transparencia va ±0,05 cada 4 s. Sin parpadeos |
| salida, 0,35 s | Cuerpo | Se estrecha hasta un hilo, acelerando, y se va |

- **Dos cilindros:** corazón claro al 35 % del ancho, transparencia 0,35; cuerpo, transparencia
  0,75. Neon, sin sombra. Alto, 140 studs: tiene que asomar por encima de árboles y gigantes.
- **Ancho según la distancia a la cámara:** `math.clamp(distancia * 0.03, 4, 18)`. Son unos 8 px
  en un teléfono hasta los 600 studs. Con los 6 studs de `Column` quedan 3 px a esa distancia: no
  se ve. Se recalcula cuatro veces por segundo, no en cada fotograma.
- **A menos de 25 studs** el cuerpo sube a 0,9 de transparencia: nadie debe jugar dentro de una
  niebla azul ni perder de vista a la bestia.
- **`Low`:** un solo cilindro, `SmoothPlastic`, transparencia 0,6, el color claro (sin brillo, el
  saturado se ve sucio a la sombra). Sin esquirlas ni respiración.
- **Coste:** 2 piezas, 1 adorno, 14 partículas durante 0,8 s, 0 luces.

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
- **Nada de repetirlo:** un segundo rayo seguido convierte el momento en tormenta y roza el tope
  de destellos.
- **`Low`:** tronco sin halo ni ramas, en `SmoothPlastic` claro, sin destello ni humo. Quedan el
  anillo, la columna y el cartel.
- **Coste:** 22 piezas durante 0,4 s, 2 adornos, 10 partículas, 1 luz opcional (`Range` 40, sin
  sombras, 0,3 s).

## 3 · Anillo por el suelo

La onda de un golpe. Es un `CylinderHandleAdornment` como el aro de `Figures.Ring`: no le afecta
la luz del bioma, así que conserva su color en todos.

| | Pequeño (columna, estrella) | Grande (`Shadow`) |
|---|---|---|
| Radio | 1 → 14 studs, frenando | 2 → 40 studs, frenando |
| Dura | 0,6 s | 1,05 s |
| Banda | 1,4 → 0,2 studs | 3 → 0,4 studs |
| Transparencia | `x^2`, hasta 1 | `x^2`, hasta 1 |
| Alto sobre el suelo | 0,2 studs | 0,3 studs |

- **Nunca aparece a su tamaño final:** crece y se apaga a la vez. Un aro que sale ya grande parece
  una pegatina.
- **Un segundo aro, si lo hay, es distinto:** sale 0,12 s después, llega al 60 % del radio y con la
  banda a la mitad, en el color oscuro. Sobre nieve o arena, ese oscuro es el que se ve.
- El aro es plano: en una cuesta se corta con el suelo. Mira el sitio antes de pasar de radio 14.
- **`Low`:** igual, sin el segundo aro.
- **Coste:** 1 o 2 adornos.

## 4 · Estrella fugaz

Seis segundos para que todo el servidor mire arriba, vea hacia dónde va y eche a correr.

| `t` | Capa | Qué hace |
|---|---|---|
| −6 a 0 | Estrella | Cruza el cielo y cae. Avanza `x^1.6`: lenta al principio, que es cuando se la busca |
| −6 a 0 | Estela | La posición de hace 0,9 s, unida a la de ahora |
| −1,2 a 0 | Suelo | Anillo que se cierra de 16 a 3 studs donde va a caer |
| 0 a 0,10 | Golpe | Bola clara de 2 a 9 studs, frenando, encima de la bestia |
| 0,10 | Bestia | Cambia a su mutación **detrás** de la bola: el cambio no se ve, se descubre |
| 0 a 0,6 | Anillo | Receta 3, radio 14, con el color de la mutación que tocó |
| 0,05 a 1 | Chispas | 24 partículas en semiesfera, `Drag` 3 |
| 0,2 a 1,5 | Columna | Receta 1; se queda en `Crystal` y `Shadow`, y se cierra en `Golden` |

- **Recorrido:** desde 500 studs a un lado y 320 de alto. Una curva suave de tres puntos, igual
  para todos los clientes: el servidor manda origen, destino y hora del golpe.
- **Estela con un `Beam`, no con un `Trail`:** los dos extremos se calculan con el tiempo, así que
  no quedan saltos cuando un teléfono pierde fotogramas. `Width0` 5, `Width1` 0, `FaceCamera`,
  `LightEmission` 1, `Segments` 10. Sin textura es una cinta lisa, y aquí sirve.
- **Que se vea a cualquier distancia:** en la calidad más baja, Roblox garantiza solo 500 studs de
  dibujo. Si la estrella está más lejos de 400, se pone a 400 en la misma dirección y con el
  tamaño por `400 / distancia`. En pantalla es igual, y siempre se dibuja.
- **Tamaño mínimo:** 6 studs de bola a 400 studs son 4 px en un teléfono. No bajes de ahí.
- **`Low`:** bola y estela, sin chispas. El golpe es el anillo y la columna.
- **Coste:** 1 pieza, 1 `Beam`, 24 partículas, 2 adornos. Un solo destello de pantalla, y solo
  para quien esté a menos de 80 studs.

## 5 · Aura de mutación

Está siempre encendida, así que las reglas cambian: pocas partículas, nada que tape a la bestia y
se duerme de lejos.

| | `Golden` | `Crystal` | `Shadow` |
|---|---|---|---|
| Qué es | Destellos que se abren y se cierran sobre el lomo | Esquirlas que centellean alrededor | Humo que sube de debajo, y chispas claras |
| `Rate` | 3 | 4 | 4 humo + 2 chispas |
| `Lifetime` | 0,5 a 0,8 | 0,4 a 0,6 | 1 a 1,4 / 0,5 |
| `Size` | 0 → 1,2 → 0 | 0 → 0,9 → 0 | 1 → 2,4 / 0 → 0,6 → 0 |
| `Speed` | 0,5 | 1 | 1,5 / 3 |
| `LightEmission` | 0,8 | 0,8 | 0 / 1 |
| Vivas a la vez | 2 | 2 | 6 |

- **Dónde nacen:** en el volumen de la bestia, con el emisor en una pieza del tamaño de su cuerpo.
  Desde un punto parece una fuente.
- **Dormir:** se apaga a más de 120 studs (`PenViewDistance`) y vuelve a menos de 100. Con un solo
  límite parpadea cuando el jugador se queda justo en él.
- **Tope:** 6 auras encendidas por corral y 12 a la vista, las más raras primero y luego las más
  cercanas. El resto conserva el color de su modelo, que ya las distingue.
- **Al soñar no se le añade ritmo rápido:** está dormida. Los destellos van despacio.
- **Estallido al capturarla:** 18 partículas de su color, 0,6 s, y un anillo de radio 7. Se juega con
  `Bursts.play(nombre, lugar, color)`.
- **Estela en brazos o en carro:** un `Trail` de 0,35 s, `WidthScale` de 1 a 0, transparencia 0,5.
  `Clear()` antes de encenderlo: sin eso traza una raya desde donde se apagó.
- **`Low`:** nada de partículas. Queda el color del modelo.
- **Coste:** de 2 a 6 partículas vivas por bestia y 1 o 2 emisores.

## 6 · Entrada y salida de la noche

La noche es luz, así que pasa por el único dueño de la luz, `AmbienceView`: una fila más de
`Config/Ambience` y `AmbienceRules.between`. Un segundo `ColorCorrectionEffect` se pelearía con el
primero al cruzar un portón.

| Momento | Dura | Qué se ve |
|---|---|---|
| Aviso | 15 s | El cielo va al violeta un 35 % del camino. Luciérnagas: 10/s alrededor de la cámara |
| Cae | 3 s | La sombra corre de la plaza al fondo. Detrás se encienden las estrellas |
| Durante | 20 s | Quieta. Las bestias dormidas brillan suave y laten con su respiración |
| Amanece | 3 s | Una franja cálida cruza el mapa y las bestias nuevas aparecen a su paso |

Números de partida de la noche, en el formato de `Config/Ambience`:

| Campo | Valor | Por qué |
|---|---|---|
| `ClockTime` | el del bioma | Moverla 12 horas en 3 s hace girar todas las sombras del mapa |
| `Brightness` | 0,9 | Sigue habiendo una luz que da forma |
| `Ambient` / `OutdoorAmbient` | (0,30, 0,30, 0,46) / (0,28, 0,29, 0,48) | Sombra azul, nunca negra |
| `Air` / `Decay` | 74, 68, 124 / 48, 44, 98 | El horizonte también es noche |
| `Tint` | 210, 208, 255 | Une los cinco biomas |
| `Saturation` | 0 | Los colores raros siguen siendo raros |

- **La sombra que corre:** el mapa mide unos 2.060 studs de la plaza al fondo; en 3 s son 690
  studs/s. Cada cliente empieza su cambio cuando la franja llega a su `Z`, y tarda 1 s. La franja
  es un `Beam` tumbado de 200 studs de ancho y 60 de fondo, transparente por los dos bordes, que
  se ve pasar.
- **Estrellas:** `StageSky` nace con `StarCount = 0`. Con `ClockTime` de día no se ven: hay que
  cambiar las caras del cielo por una noche pintada, en el momento en que pasa la franja.
- **Bestias que brillan:** un emisor por bestia, 1 partícula viva, redonda, de 6 studs,
  `LightEmission` 1 y transparencia 0,75; las 12 más cercanas. Sin luces: veinte `PointLight` no
  caben en un teléfono.
- **El amanecer con bestias nuevas:** aparecen al pasar la franja, no todas en el mismo
  fotograma. La reserva de `Bursts` es de cuatro por nombre: con veinte estallidos se verían
  cuatro. El efecto es **uno**, la franja; solo las mutadas tienen el suyo, 0,5 s después.
- **Se tiene que poder jugar:** pasa la captura a grises. El camino, los obstáculos y las bestias
  se distinguen sin color; si no, sube `Ambient` antes que nada.
- **Menos movimiento o `Low`:** sin franja ni luciérnagas. El cambio de luz, el contador y el texto.
- **Coste:** 1 `Beam`, 10 a 15 luciérnagas y 12 partículas vivas, 0 luces.
