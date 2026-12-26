# 012 · AS La fiesta de la hora fija: `Golden Hour`

## Qué verá el jugador

Los sábados, de 19:00 a 20:00 UTC, todos los servidores están a la vez en la `Golden Hour`. Las doce noches de esa hora traen sorpresa: la que iba a ser
normal es una `Golden Moon` y la que iba a ser un `LONG NAP!` lo sigue siendo. Y durante la hora entera nacen **cinco veces** más bestias mutadas: una de cada tres.
En el primer minuto también cambian las que ya dormían, una a una y con su destello, hasta que en cada bioma hay al menos una de cada tres.

| Momento | Qué pasa |
|---|---|
| Desde 24 h antes | Un cartel en la plaza, `Golden Hour · Saturday, 2 PM · 5h 12m`, con el día y la hora de quien lo lee. En la última hora, `Starts in 42:10` |
| Empieza | Cae la noche, dorada. `GOLDEN HOUR! Way more mutated beasts!`. Suben farolillos al cielo |
| Primer minuto | Cada 2 s cambia una bestia dormida, cada vez en otro bioma. Una `Golden` destella; una `Crystal` o una `Shadow` llega con su golpe y su aviso de siempre |
| Dura | De día hay luz de atardecer en todo el mapa y farolillos flotando. El cartel dice `Ends in 42:10`. Quien entra lo lee una vez |
| Acaba | Cae una noche como las de siempre, se van la luz y los farolillos: `Golden Hour over! Back Saturday, 2 PM!`, con su día y su hora |

**La hora, 19:00 UTC:** es la que deja a más niños despiertos a los dos lados. Los Ángeles 11:00, Ciudad de México 13:00, Bogotá y Nueva York 14:00, São Paulo
16:00, Londres 19:00 y Madrid 20:00 (en verano, una hora más tarde en Estados Unidos y Europa). Una hora antes es la mañana en la costa oeste; una después, las
22:00 del verano en Madrid. Empieza justo con una noche, así que caben doce enteras.

**Nada que comprar y nada que se pierda:** no hay bestia, objeto ni premio que solo salga ahí. Son más `Golden Moon`, que salen todos los días, y vuelve a la semana.

**Interruptor:** `golden_hour_enabled`, **`false` de fábrica**. Sin él no hay cartel, luz ni noches distintas. Lo enciende el usuario.

## Criterios

1. Dos servidores empiezan y acaban en el mismo segundo. Cambiar la hora del dispositivo no la adelanta.
2. Ninguna noche de la hora es normal, y ninguna cambia de duración: el Gigante, la estrella, Sam y la `Legendary` llegan cuando iban a llegar.
3. Apagada, todo es como hoy. Encenderla o apagarla a mitad se nota sin salir del juego.
4. Jugarla entera no adelanta los renacimientos, de media, más de un 10 % de lo que faltaba. Ninguna partida pasa del 20 %.
5. Quien está en el tutorial no lee nada de ella: ni aviso ni cartel. La luz y los farolillos sí los ve.
6. Con `Beast effects` en `Low` quedan la luz, el cartel y el texto. Con menos movimiento, los farolillos están quietos.
7. Al minuto de empezar, o de encenderla a mitad, cada bioma tiene 4 mutadas de sus 11. No cambia ninguna a menos de 50 studs de un jugador, ni la que alguien
   captura, la de una estrella, la primera de un jugador nuevo, una perdida ni una `Legendary`.

## Decisiones

- **AS-D01 · Solo cambia las noches normales.** Una `LONG NAP!` dura 20 s más: ponerla o quitarla movería el amanecer, y con él al Gigante, la estrella y la
  `Legendary`. Deshacerla: `NightRules.kindOf`.
- **AS-D02 · Se llama `Golden Hour`:** dura una hora, la luz es dorada y la gente ya conoce la `Golden Moon`.
- **AS-D03 · La cuenta atrás está en la plaza, no en la pantalla.** El reloj de la noche ya ocupa su sitio, y en el teléfono no cabe otro.
- **AS-D04 · El servidor dice si está encendida (`goldenHour`); la hora la calcula cada uno** con el reloj de los servidores, como la noche.
- **AS-D05 · Cinco veces más mutadas durante toda la hora,** no las tres de una `Golden Moon`. Con tres, la hora solo doblaba lo de un día cualquiera y apenas se notaba;
  sobra margen en el ritmo. Deshacerla: `Factor` en `Config/GoldenHour`.
- **AS-D06 · Dice el día y la hora de quien lo lee** (antes, «next week»: una hora concreta se recuerda mejor). Los pone el reloj de su dispositivo, con el cambio de hora que toque **ese** día,
  no el de hoy. Desde América hasta Pakistán, sin incluirlo, es sábado; de ahí al este, domingo. No hay más días posibles, así que cada uno tiene su frase entera y se traduce sin piezas sueltas. En
  portugués, de Brasil o de Portugal, `16h`; en España, `16:00`; en inglés y en el resto del español, `4 PM`. El país lo da el idioma del dispositivo: Roblox llama `es-es` a todo el español,
  también en Bogotá. Si alguien mueve la hora a otro día, vuelve a decir «next week». Está en `UI/HourWhen`.
- **AS-D07 · Encenderla o apagarla en plena noche cambia el color de esa noche de golpe.** Solo pasa cuando alguien toca el interruptor.
- **AS-D08 · Cambian las que ya duermen; la frase se queda.** `Way more mutated beasts!` es lo que hace salir a buscarlas, y decir «van a nacer más» sería pedir que
  esperen. Renovar antes las lejanas se descartó: quien va hacia una la vería desaparecer. Deshacerla: quitar `Services/Wonders/HourTurns`.
- **AS-D09 · Hasta un número por bioma, no a suerte.** Con suerte, uno de cada diez biomas se quedaría con una o ninguna. Son 4 de 11, el tercio que ya
  nacía durante la hora.
- **AS-D10 · Solo el primer minuto.** Después salen las que nacen. Reponerlas sin parar daría a uno solo todas las que quisiera.

## El efecto

**Efecto:** La `Golden Hour` está aquí
**El jugador siente / hace después:** «¡hoy es distinto!» / sale a buscar bestias mutadas
**Cada cuánto pasa en un servidor de 8:** una hora a la semana   **Peldaño:** 1 mientras dura (reposo); el golpe es la noche dorada, que ya existe
**Se ve desde:** todo el mapa; el cielo entero, y un farolillo de 4 studs a 110, unos 10 px
**Cómo se entera quien está lejos:** la hora sale del reloj; los farolillos van alrededor de cada jugador
**Silueta en gris:** cajitas claras con tapa oscura, repartidas por el cielo
**Claro / cuerpo / oscuro:** luz crema / naranja dorado / tapa marrón

| t (s) | Fase | Capa | Con qué | Números |
|---|---|---|---|---|
| −15 a 0 | Anticipación | La de toda noche | `Dusk` | sin cambios |
| 0 | Golpe | Noche dorada | `GoldenNight` | sin cambios |
| 0 a 6 | Entrada | Farolillos | 16, de dos bloques, sin luz propia | suben 30 studs, frenando, y se funden |
| 0 a 3.600 | Reposo | Farolillos | se mecen y derivan | ±2,5 studs cada 9 s, 1,2 studs/s |
| 0 a 3.600 | Reposo | Luz de atardecer | `AmbienceView.setLayer("hour")` | por encima del clima y por debajo de la noche; el cielo de `Volcano`, de melocotón a violeta, en todo el mapa |
| 3.600 a 3.606 | Salida | Todo | se funde, los farolillos siguen subiendo | 6 s, 30 studs |

**Texto:** los tres de arriba, en `Copy.GoldenHour`   **Momento para el sonido:** `NightControls.PhaseChanged` con la primera noche; sin sonido puesto
**En `Low`:** luz, cartel y texto   **Con menos movimiento:** lo mismo, y los farolillos quietos, que se funden sin subir
**Coste en el peor fotograma:** 32 piezas movidas de una vez, ninguna partícula, ninguna luz

## Comprobado (2026-12-25)

**Cuánto adelanta a quien la juega entera.** 20 partidas simuladas de quien está solo en el servidor, juega la hora completa y coge siempre la bestia que más da de todas las que ve, contra
las mismas partidas sin ella. Es la parte que se ahorra de lo que faltaba para cada uno de sus tres renacimientos siguientes, y entre paréntesis la fiesta sin las que cambian al empezar:

| Empieza la hora | Siguiente | El segundo | El tercero | La partida que más |
|---|---|---|---|---|
| Al entrar un jugador nuevo | 3,3 % (2,5) | 5,5 % (2,6) | 4,7 % (2,0) | 11,6 % |
| A los 15 min | 2,6 % (1,1) | 3,9 % (1,5) | 3,2 % (1,1) | 9,9 % |
| A los 40 min | 3,9 % (1,5) | 3,5 % (1,0) | 2,9 % (0,8) | 7,1 % |

El tope pedido era un 10 % de media. Lo vigila `tests/balance/GoldenHour.spec`. La cuenta es nueva: antes el jugador miraba solo la mejor especie y las mutaciones se sorteaban otra vez en cada
viaje; ahora el mapa recuerda qué duerme en él (`SightSim`) y las que cambian salen de la misma regla que usa el servidor. A los 40 min,
11 de las 20 estaban a menos de 5 minutos del siguiente: ahí un porcentaje no dice nada, y lo más que se adelantó fueron 5 segundos.

**La partida que más, 11,6 %, no es un caso suelto.** El 10 % es el tope de la media; de una sola partida, el criterio es un 20 %. Con 200 partidas por caso (con otro azar que el de Roblox) pasa del 10 % entre
un 1 y un 5 % de las que empiezan la hora en sus primeros 15 minutos, y ninguna de las que la empiezan a los 40; la que más, un 16,4 %. Siempre es por una `Shadow` o varias `Crystal` al principio. Se probó a recortarlo:

| Prueba | Partidas que pasan del 10 %, de 998 | La que más |
|---|---|---|
| Como está | 24 | 16,4 % |
| 3 de 11 en vez de 4 | 14 | 14,8 % |
| Que las dormidas solo cambien a `Golden` | 13 | 16,4 % |
| Que no cambie ninguna | 2 | 12,0 % |

Ningún número lo quita, porque también lo hace la suerte de las que nacen. Y es la de siempre: un día cualquiera el primer renacimiento llega entre los 716 y los 931 s; con la hora, entre los 683 y los 906.
Se queda como está.

**Jugada en Studio,** con el reloj de la fiesta movido en una copia: la víspera, el comienzo, el día en la plaza, `Meadow`, `Swamp` y `Frost`, entrar a mitad y el final. Lámina:
`D:\desa-studio-trabajo\autonomo\galeria\as-golden-hour.jpg`. Lo que se cambió al verla:
- El cartel, más del doble de grande y con lo que trae: `5x mutants`.
- El cielo. Una neblina dorada sobre el azul quedaba de un verde sucio; ahora es el de `Volcano`.
- El aviso a quien entra salía detrás de la portada de carga. Espera a que se vaya, y la luz ya está puesta.

**Coste:** 0,07 ms por fotograma en este PC, los 16 farolillos. Un servidor que se abre durante la hora nació con 17 mutadas de 62.

**El primer minuto, en Studio:** antes de la hora, 5 mutadas de 55, una de ellas de la estrella; una noche normal no cambió ninguna. La primera cambió en el segundo 4 y la última en el 34: 20
mutadas, 4 en cada bioma, ninguna a menos de 83 studs del jugador. Lámina: `D:\desa-studio-trabajo\autonomo\galeria\as-primer-minuto.jpg`.

**Cuándo vuelve:** la frase más larga que puede salir, `Acabó la Hora Dorada. ¡Vuelve el domingo, 12:30 AM!`, cabe en el aviso de un teléfono simulado de 667 × 375, en tres renglones, como la del
comienzo; a 568 × 320, menos que cualquier teléfono de la lista de Studio, también entera, en cinco renglones de letra pequeña. El motor de Roblox encuentra las cuatro frases nuevas en la tabla de traducciones. Lámina: `D:\desa-studio-trabajo\autonomo\galeria\as-cuando-vuelve.jpg`.

**El cambio de hora de una fecha futura** lo aplica el cliente de Roblox: en Studio, con el huso de Nueva York, las 19:00 UTC del 9 de enero de 2027 son las 14:00 y las del 10 de julio, las 15:00.
Falta verlo en un teléfono.

**Una revisión con contexto limpio** encontró diez puntos: nueve corregidos y uno aceptado (AS-D07). Otra, del primer minuto, encontró cinco: todos corregidos.

## Lo que se queda así

- **La primera captura de la hora no se mide:** no hay evento de analítica.

## Sin comprobar

- Un teléfono de verdad, ni el cartel desde uno. Dos servidores publicados a la vez.
- El interruptor publicado en **Configs**: solo probado con el doble de las pruebas.
