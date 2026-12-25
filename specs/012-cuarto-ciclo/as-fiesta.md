# 012 · AS La fiesta de la hora fija: `Golden Hour`

## Qué verá el jugador

Los sábados, de 19:00 a 20:00 UTC, todos los servidores están a la vez en la `Golden Hour`. Las doce noches de esa hora traen sorpresa: la que iba a ser
normal es una `Golden Moon` y la que iba a ser un `LONG NAP!` lo sigue siendo. Y durante la hora entera nacen **cinco veces** más bestias mutadas: una de cada tres.

| Momento | Qué pasa |
|---|---|
| Desde 24 h antes | Un cartel en la plaza, `Golden Hour · Starts in 5h 12m`. En la última hora, `42:10` |
| Empieza | Cae la noche, dorada. `GOLDEN HOUR! Way more mutated beasts!`. Suben farolillos al cielo |
| Dura | De día hay luz de atardecer en todo el mapa y farolillos flotando. El cartel dice `Ends in 42:10`. Quien entra lo lee una vez |
| Acaba | Cae una noche como las de siempre, se van la luz y los farolillos: `Golden Hour is over. Back next week!` |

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

## Decisiones

- **AS-D01 · Solo cambia las noches normales.** Una `LONG NAP!` dura 20 s más: ponerla o quitarla movería el amanecer, y con él al Gigante, la estrella y la
  `Legendary`. Deshacerla: `NightRules.kindOf`.
- **AS-D02 · Se llama `Golden Hour`:** dura una hora, la luz es dorada y la gente ya conoce la `Golden Moon`.
- **AS-D03 · La cuenta atrás está en la plaza, no en la pantalla.** El reloj de la noche ya ocupa su sitio, y en el teléfono no cabe otro.
- **AS-D04 · El servidor dice si está encendida (`goldenHour`); la hora la calcula cada uno** con el reloj de los servidores, como la noche.
- **AS-D05 · Cinco veces más mutadas durante toda la hora,** no las tres de una `Golden Moon`. Con tres, la hora solo doblaba lo de un día cualquiera y apenas se notaba;
  sobra margen en el ritmo. Deshacerla: `Factor` en `Config/GoldenHour`.
- **AS-D06 · Dice «next week», no «Saturday»:** a las 19:00 UTC ya es domingo en media Asia y en Australia.
- **AS-D07 · Encenderla o apagarla en plena noche cambia el color de esa noche de golpe.** Solo pasa cuando alguien toca el interruptor.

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

**Cuánto adelanta a quien la juega entera.** 20 partidas simuladas de quien juega la hora completa y coge siempre la mejor mutada a la vista, contra las mismas partidas sin ella.
Es la parte que se ahorra de lo que faltaba para cada uno de sus tres renacimientos siguientes:

| Empieza la hora | Siguiente | El segundo | El tercero |
|---|---|---|---|
| Al entrar un jugador nuevo | −0,6 % (dos partidas, 15 y 16 %; siete tardan un 6 o 7 % más) | 3,9 % | 3,3 % |
| A los 15 min | 1,3 % | 4,0 % | 3,1 % |
| A los 40 min | 2,2 % | 3,1 % | 3,1 % |

El tope pedido era un 10 %. Lo vigila `tests/balance/GoldenHour.spec`.

**Jugada en Studio,** con el reloj de la fiesta movido en una copia: la víspera, el comienzo, el día en la plaza, `Meadow`, `Swamp` y `Frost`, entrar a mitad y el final. Lámina:
`D:\desa-studio-trabajo\autonomo\galeria\as-golden-hour.jpg`. Lo que se cambió al verla:
- El cartel, más del doble de grande y con lo que trae: `5x mutants`.
- El cielo. Una neblina dorada sobre el azul quedaba de un verde sucio; ahora es el de `Volcano`.
- El aviso a quien entra salía detrás de la portada de carga. Espera a que se vaya, y la luz ya está puesta.

**Coste:** 0,07 ms por fotograma en este PC, los 16 farolillos. Un servidor que se abre durante la hora nació con 17 mutadas de 62.

**Una revisión con contexto limpio** encontró diez puntos: nueve corregidos y uno aceptado (AS-D07).

## Lo que se queda así

- **En un servidor que ya estaba abierto, las mutadas llegan según se capturan bestias.** Las que ya dormían no cambian. Con poca gente, los primeros minutos se ven como siempre.
- **La primera captura de la hora no se mide:** no hay evento de analítica.

## Sin comprobar

- Un teléfono de verdad, ni el cartel desde uno. Dos servidores publicados a la vez.
- El interruptor publicado en **Configs**: solo probado con el doble de las pruebas.
