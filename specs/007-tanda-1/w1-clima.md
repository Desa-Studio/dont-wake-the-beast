# 007 · W1 El clima de cada bioma

Lo tercero de la lista que aprobó el usuario el 2026-12-24. Que volver al mismo sitio no sea siempre igual.

## Qué verá el jugador

Cada bioma tiene su tiempo, un minuto cada siete más o menos, y por turnos: mientras en `Canyon` hay tormenta de arena, en los otros
cuatro hace bueno. Entra y sale en cuatro segundos. Solo se ve: no cambia barras, velocidad ni monedas.

| Bioma | Clima | Lo que cae o corre | La luz |
|---|---|---|---|
| `Meadow` | Chubasco con sol | Gotas claras y salpicaduras; a los 14 s sale un arcoíris al fondo | Más cálida |
| `Swamp` | Lluvia | Dos capas de gotas inclinadas y salpicaduras | Gris y baja |
| `Canyon` | Tormenta de arena | Granos a ras de suelo, hojas secas y, lejos, muros de polvo | Naranja |
| `Frost` | Ventisca | Nieve de lado, copos y, lejos, un muro blanco | Blanca y fría |
| `Volcano` | Ceniza | Copos oscuros que caen despacio y brasas que suben | Roja y baja |

## Criterios

**T1 · Reglas**
1. Cada bioma tiene su clima 60 s cada 6 o 7 minutos; solo pasa más tiempo cuando el Gigante le quita el turno.
2. Nunca hay clima en dos biomas a la vez, ni en un vecino justo después.
3. Nunca de noche, desde su aviso hasta que termina de amanecer, ni mientras el Gigante está despierto.
4. Entra y sale en 4 s, sin saltos. Todos los servidores y jugadores ven el mismo.

**T2 a T4 · Cómo se ve**
1. Cae alrededor de la cámara y nunca pasa de 120 partículas vivas; el aire del bioma se para mientras tanto.
2. Pasada a grises, a menos de 60 studs se distinguen los baches, las bestias y el camino, en PC y en 667 × 375.
3. Con una bestia encima queda la mitad, y el cambio tarda un par de segundos.
4. Cruzar un portón entre sol y clima tarda 2 s: ni la luz ni el cielo saltan.
5. Con menos movimiento pedido en Roblox queda solo la luz.

**T5 · Coste**
1. `WeatherView` se queda por debajo de 0,1 ms de media.
2. En `Low` quedan la luz y unas pocas gotas: una capa, a la cuarta parte.

## Ficha del efecto

**El jugador siente / hace después:** «aquí hoy es distinto» / sigue jugando igual.
**Cada cuánto:** un minuto de cada siete en cada bioma. **Peldaño:** 1, pero largo: nada en él llama la atención.
**Se ve desde:** dentro del bioma. **Quien está lejos** no se entera.
**Silueta en gris:** rayas que caen (lluvia), rayas de lado (arena y nieve), copos sueltos (ceniza).
**Texto:** ninguno. **Momento para el sonido:** `Moments.WeatherTurned`, con el nombre del clima, o `nil` al acabar.

| t (s) | Fase | Qué pasa |
|---|---|---|
| 0 a 4 | Entrada | Suben a la vez la luz y la cantidad |
| 4 a 56 | Durante | Quieto. En `Meadow`, el arcoíris sale entre los 14 y los 17 s |
| 56 a 60 | Salida | Bajan a la vez |

## Decisiones

- **W1-D01 · Cuatro turnos de 60 s entre noche y noche,** del segundo 44 al 284 de cada cinco minutos. Caben justos entre el final del
  amanecer de un `Long Nap` y el aviso de la noche siguiente. Como hay cuatro turnos y cinco biomas, cada noche los corre uno. Deshacerla: números
  de `Config/Weather`.
- **W1-D02 · El orden es `Meadow`, `Canyon`, `Volcano`, `Swamp`, `Frost`:** así dos turnos seguidos nunca tocan a dos vecinos.
- **W1-D03 · El turno que pisa al Gigante se pierde,** no se mueve. Cada sexta noche hay un solo clima en vez de cuatro, y cada vez le toca a un
  bioma distinto. Moverlo descuadraría el horario fijo.
- **W1-D04 · El cielo y la hora del bioma no cambian.** Las caras del cielo son imágenes y no tienen punto medio: cambiarlas daría un salto.
  La capa lo dice con `KeepsSky`, y `AmbienceRules.under` deja la hora y el cielo del bioma en el que se está, también al cruzar un portón.
- **W1-D05 · Lo grande y blando nace lejos.** El polvo y el muro de nieve nacen de 75 a 115 studs por delante de la cámara; cerca solo hay rayas finas.
  El viento cruza siempre la pantalla, mire donde mire: de frente, una raya que pasa junto a la cámara la llena entera (visto).
- **W1-D06 · Sin charcos ni nieve que cuaje.** En un juego en el que hay que esquivar baches y barro, una mancha en el suelo parece un
  peligro. Deshacerla: una capa más.
- **W1-D07 · El reloj es el de `NightControls`,** con el adelanto de los ensayos de la noche dentro: el clima nunca se desajusta de ella.

- **W1-D08 · Todo cae en 34 × 26 studs delante de la cámara.** Repartidas por 70 × 70, las 120 partículas no se veían: media docena de gotas
  en pantalla. Por eso la lluvia usa cuatro emisores iguales (un teléfono saca 100 por segundo de cada uno) y pasa de los tres de la skill.

## Evidencia

Studio, 2026-12-24, en dos turnos, con una copia del juego de reloj movible: el clima se adelantó, no se esperó su turno de verdad. PC
cargado, con otros Studio abiertos. Imágenes en `D:\desa-studio-trabajo\tanda1\capturas\w1\`.

| Criterio | Visto |
|---|---|
| Los cinco entran, duran y salen | En PC, 775 × 683. `Canyon` y `Frost`, además, en un iPhone 7 simulado, 667 × 375 |
| No tapan nada | En gris se distinguen baches, bestias y camino en los cinco; en el teléfono, solo `Canyon` y `Frost` |
| Con una bestia encima, la mitad | Capturada en plena arena: de 100 a 50 por emisor en dos segundos, luz incluida |
| Portón sin salto | De `Frost` a `Volcano` con ventisca, la hora y la luz cambian seguidas en 2,4 s |
| Morir en la tormenta | Todo se apaga en unos 2 s |
| Paso a la noche | El último clima acaba, queda un segundo limpio y empieza el aviso |
| `Low` | La luz y una capa a la cuarta parte, en los cinco |

**Coste de `WeatherView`,** en ms por fotograma, media de 3 s con el clima al máximo:

| `Meadow` | `Swamp` | `Canyon` | `Frost` | `Volcano` | Sin clima |
|---|---|---|---|---|---|
| 0,048 | 0,039 | 0,126 | 0,044 | 0,054 | de 0,022 a 0,061 |

Esa tabla se midió con el PC cargado, a unos 10 fotogramas por segundo: el paso, que va 20 veces por segundo, caía en todos y salía caro. **La que vale
para `Canyon` es la de Q1** ([rendimiento](../../docs/rendimiento.md), 2026-12-24): 0,012 ms de media a 100 fotogramas por segundo y 0,018 a 60, con un
p95 de 0,07. Cabe en los 0,1 ms del criterio. Los otros cuatro no se han repetido. Lo que cuesta dibujarlo sigue sin medir.

**Pruebas:** las del clima, la luz y el aire, en verde en la nube. La puerta completa sobre `c7c52130` dio tres rojos de equilibrio, ajenos al clima.

**Sin comprobar:** un teléfono de verdad, `Meadow`, `Swamp` y `Volcano` en tamaño de teléfono, menos movimiento en Studio (solo tiene prueba) y diez
minutos seguidos en un bioma.
