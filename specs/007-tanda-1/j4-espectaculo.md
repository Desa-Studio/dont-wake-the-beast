# J4 · Espectáculo de mutaciones

Cuanto más rara es una bestia, más grande es lo que pasa. Base: H17 y H22 de los hallazgos del 2026-12-24.

## Qué verá el jugador

| Momento | `Golden` | `Crystal` | `Shadow` | `Legendary` |
|---|---|---|---|---|
| Aparece | destellos de cerca (60 studs) | columna azul hielo y una línea para todos | 3 s para todo el servidor: cielo oscuro, rayo, onda, temblor, cartel, y una columna que se queda | haz dorado y el doble de grande dormida |
| La capturan | estallido de su color | estallido mayor | estallido mayor aún | encoge a su tamaño en 0,3 s |
| La llevan | estela corta | estela corta | estela corta | — |
| En el corral | aura | aura | aura | — |

La estrella fugaz: cada 10 minutos, al amanecer, un aviso (`A star is falling on Swamp!`), diez segundos después cae sobre una bestia
dormida y la cambia delante de todos.

## Criterios

1. Nace una `Crystal` o una `Shadow` y todos los clientes saben cuál, dónde y desde cuándo, aunque estén lejos y su modelo no les haya
   llegado. Una `Golden` no lo cuenta a nadie.
2. Quien entra después ve la columna, pero ni el aviso ni la escena.
3. La columna se va en cuanto alguien captura a la bestia o ella desaparece.
4. La estrella se llama al terminar el amanecer de una de cada dos noches (`NightRules`), a la misma hora en todos los servidores; avisa 10 s antes; elige un bioma que alguien tenga
   abierto; nunca cae sobre una `Legendary`, sobre una mutada ni sobre una que alguien esté capturando. Si su bestia deja de valer mientras
   cae, se desvía a la más cercana del mismo bioma. Sin ninguna, no cae.
5. La mutación de la estrella sale con 75 % `Golden`, 22 % `Crystal` y 3 % `Shadow`, y el cliente no la sabe hasta que cae.
6. A quien lleva una bestia, ningún aviso le tapa las barras.
7. Con `Beast effects` en `Low` o con menos movimiento pedido en Roblox quedan la luz y el texto: ni partículas, ni temblor.
8. Ningún destello pasa de la opacidad de `Config/EffectLooks.Flash`.
9. Ni la estrella ni las mutaciones adelantan los renacimientos más de un 5 % en `tests/balance`.
10. Una `Legendary` dormida se dibuja al doble, o a lo que quepa para llegar a ella por su lado estrecho sin meterse en su cuerpo: la
    captura sigue siendo a 8 studs de su centro. En brazos y en carreta mide lo de hoy (D123).
11. En el corral, tres auras como mucho por corral y doce en total: las más raras primero.

## Decisiones

| | Qué | Por qué | Deshacerlo |
|---|---|---|---|
| J4-D01 | El servidor cuenta las bestias raras en la clave de estado `wonders` (especie, tipo, bioma, lugar y hora) y la estrella en `star` | El lugar tiene `StreamingEnabled`: a quien está en la plaza no le llega el modelo de una bestia a 600 studs | Quitar `Services/Wonders` y las dos claves |
| J4-D02 | Una `Legendary` va en `wonders` como `Legendary`, tenga la mutación que tenga | Su haz dorado es lo que se busca; el aviso ya es suyo | Una línea en `Services/Wonders` |
| J4-D03 | Una `Golden` no se cuenta a nadie: los destellos salen del atributo del modelo cercano | Nace cada 2 o 3 minutos; contarla sería ruido | `Wonders.Told.Golden = true` |
| J4-D04 | Más allá de 400 studs, los efectos se dibujan a 400 en la misma dirección y encogidos en proporción | El motor deja de dibujar un `Beam` entre 535 y 650 studs. En pantalla es idéntico | `WonderLooks.FarStuds` |
| J4-D05 | La estrella que se queda sin su bestia se desvía a la más cercana del mismo bioma | Perderla castigaría a todo el servidor por la captura de uno | `Services/Wonders.aim` |
| J4-D06 | El bioma de la estrella se sortea con el peso de quién lo tiene abierto | Con uno solo en `Volcano` y siete en `Meadow`, casi siempre cae donde alguien puede correr | `StarRules.pick` |
| J4-D07 | La mutación no se sabe hasta que cae; el lugar se marca desde el aviso con un hilo dorado | La sorpresa es el premio, y diez segundos no dan para buscar además el sitio | `WonderLooks.Pillars.Star` |
| J4-D08 | Una `Shadow` hecha por la estrella también tiene sus tres segundos | Es igual de rara | Una condición en `Effects.onWonder` |
| J4-D09 | La `Shadow` oscurece con la luz del sitio: una capa `omen` de `AmbienceView`, sobre el Gigante y bajo la noche | Un filtro de pantalla apagaba también el rayo y la columna; la luz del sitio no toca lo que brilla por sí mismo. La capa la aprobó el orquestador por J1 | `Config/OmenLight` y `Effects.darken` |
| J4-D10 | El temblor y el destello de la `Shadow` solo alcanzan 300 studs y se debilitan con la distancia | El cielo y el cartel ya son de todos; sacudir a quien carga una bestia lejos sería un castigo | `WonderLooks.Omen.NearStuds` |
| J4-D11 | Un aviso a la vez y por rareza: `Shadow`, estrella, `Crystal`; lo que espera más de 6 s no se dice | En una `Golden Moon` pueden nacer varias en el mismo amanecer | `rank` en `Hud/WonderNotice` |
| J4-D13 | De noche la `Shadow` no oscurece nada: la noche va por encima | Las dos juntas dejaban la pantalla ciega; de noche la cuentan el rayo, la columna y el cartel | El orden de `AmbienceView.LAYERS` |
| J4-D14 | La luz de la `Shadow` es violeta y nunca negra; el rayo no aclara nada | Se tienen que ver el camino y lo que se lleva; aclarar de golpe es un destello para todo el mapa | `Config/OmenLight` |
| J4-D15 | Una `Legendary` dormida mide entre 1 y 2 veces su tamaño: lo que quepa para tocarla desde 8 studs | El doble justo obligaría a meterse en las más anchas | `Rules/ColossusRules` |
| J4-D19 | La estrella solo se llama si hay alguien que ya terminó el tutorial, y cae en los biomas que esos tienen abiertos | A los 40 s de empezar, sobre la primera bestia de un recién llegado, adelantaba el primer renacimiento a los 689 s. Con otros jugadores delante, uno nuevo aún puede correr a por ella | `Services/Wonders.isForStars` |
| J4-D20 | En pantallas que no son de teléfono, el cartel va debajo del reloj de la noche; en teléfono, cuando va abajo, ocupa menos alto y queda bajo Calm | Al lado del reloj no caben los nombres largos, ni con la ventana estrecha los cortos | `WonderNotice.arrange` y `ThemeWonders` |
| J4-D21 | El destello del rayo es el 40 % de uno normal | Sobre la oscuridad, uno entero cubre de gris el suelo y la columna (V1) | `WonderLooks.Omen.FlashShare` |
| J4-D22 | Una bestia salvaje se mueve en todos los fotogramas hasta 120 studs de la cámara, en uno de cada dos hasta 300 y en ninguno más allá; su cuerpo va soldado a una sola pieza | Colocarla cuesta por pieza escrita, no por calcularla (encargo del orquestador, tras medirlo Q1) | `WildLook.EveryFrameStuds`, `StillStuds`; `WildBeastView` |
| J4-D12 | La columna no vuelve si una bestia capturada se escapa | Entonces ya tiene su baliza de bestia suelta | `Services/Wonders` |
| J4-D16 | Cada mutación tiene una forma a los pies: sol (`Golden`), esquirlas (`Crystal`), charco (`Shadow`). Es lo único que queda en `Low`, quieta | Se distinguen sin el color, y en `Low` no se veía nada. Diseño de V1 | `Config/CrownLooks` |
| J4-D17 | La forma va también con quien lleva una en brazos, a menos de 120 studs de la cámara, y no con las carretas | En una carreta van varias y se montarían unas sobre otras | `CrownLooks.CarriedStuds`; `Trails.shoe` |
| J4-D18 | Un corral a más de 260 studs de la cámara no tiene auras | Las doce que caben son para los que se ven | `CrownLooks.PenStuds` |

## La estrella y el 5 %

Medido el 2026-12-24 en `tests/balance`: veinte partidas simuladas por caso (diez semillas, parcelas 1 y 4). Es la media de lo que se
adelantan los dos primeros renacimientos frente a la misma partida sin estrella.

| Caso | Primero | Segundo |
|---|---|---|
| Como mide la prueba: se lleva todas, y siempre es la mejor bestia que alcanza | 3,45 % | 3,49 % |
| Lo mismo, sin el pago de cada mutación nueva de J3 | 4,15 % | 2,76 % |
| Una de cada 3 noches | 3,56 % | 1,02 % |
| Una de cada 4 noches | 3,56 % | 1,49 % |
| Una de cada 6 noches | 3,56 % | 0,62 % |
| Sin estrellas hasta el minuto 20 | 0 % | 0,40 % |
| Sobre una bestia cualquiera del bioma, como cae en el juego | 2,33 % | 0,34 % |

- **El pago de colección no es la causa** de lo que adelanta: sin él, el primer renacimiento se adelanta más.
- **Espaciarla no baja el primero** (`EveryNights`): lo decide la primera estrella que se lleva.

La primera caía a los 33 s de empezar, sobre la primera bestia del jugador. Con cuarenta partidas (veinte semillas, parcelas 1 y 4):

| Primera estrella | Primero | Segundo | Fuera de su ventana |
|---|---|---|---|
| A los 33 s, como estaba | 3,36 % | 2,95 % | dos: 689 y 717 s (la ventana empieza en 720) |
| Pasado el tutorial, como queda (J4-D19) | 1,64 % | 2,12 % | ninguna |

Sin estrella, ninguna de las cuarenta baja de 759 s. La prueba mide veinte, con el mismo tope del 5 % y las mismas ventanas.

## Coste

Medido el 2026-12-24 en Studio con `tools/clocked`: ocho corrales de 30 bestias, 240 mutadas, doce auras a la vista y dos pasadas de 12 s cada caso.
Milisegundos por fotograma de la etiqueta `Effects`:

| Caso | Media | p95 | Máximo |
|---|---|---|---|
| Sin mutadas, `High` (antes del cambio) | 0,03 a 0,04 | 0,18 | 0,39 |
| 240 mutadas, `High`: antes | 0,23 a 0,26 | 0,66 | 2,09 |
| 240 mutadas, `High`: **ahora** | 0,16 a 0,17 | 0,54 | 1,90 |
| 240 mutadas, `Low`: antes | 0,18 a 0,30 | 0,86 | 1,80 |
| 240 mutadas, `Low`: **ahora** | 0,08 | 0,15 | 2,31 |

- El gasto era mover las doce auras en cada fotograma aunque sus bestias estuvieran quietas. Ahora solo se toca lo que se mueve, y las formas
  giran por turnos, una de cada tres por fotograma.
- Un primer intento (no ordenar las 240 bestias y no redibujar los haces quietos) no se notó: el coste no estaba ahí.
- Son turnos distintos y con otra carga del equipo. En un teléfono de verdad no se ha medido.

## Bestias salvajes: qué costaban y qué cuestan

`WildBeastView`, siete bestias y 190 piezas, medido con el reloj de `tools/clocked` y el guion de Q1. Studio en este PC con la pantalla bloqueada:
es lo que gasta el código, no el dibujo. En un teléfono no se ha medido.

| Dónde mira la cámara | Antes | Después (media / p95, ms) |
|---|---|---|
| Plaza, el guion de Q1 | 0,472 / 0,597 | 0,008 / 0,012 |
| `Canyon`, junto a una | lo mismo: no dependía del sitio | 0,057 / 0,078 |
| `Volcano`, entre dos | lo mismo | 0,124 / 0,177 |
| `Volcano`, con las tres | lo mismo | 0,135 / 0,191 |

- De dónde salía, en copias de los dibujos: calcular dónde está cada una, 0,012 ms; colocar los cuerpos, 0,42; escribir otra vez las patas, 0,11.
- Un solo `BulkMoveTo` con todo costaba 0,43: ahorra las patas repetidas y poco más. Soldar el cuerpo baja su parte a un tercio.
- En medio de `Volcano` sigue por encima de 0,1. Una cercana cuesta 0,03, casi la mitad por las patas; escribirlas en bloque ahorraría unas centésimas.
  Lo siguiente sería no mover las que quedan detrás de la cámara: hoy el cliente solo sabe dónde está, no hacia dónde mira.

## Fichas de los efectos

**`Shadow` que nace** · peldaño 4, una vez por hora · el jugador siente «esto no pasa nunca» y corre hacia el violeta.
Se ve desde todo el mapa (columna de 640 studs de alto; más allá de 400 studs, dibujada a 400). Se entera por `wonders`, con su lugar.
En gris: una pantalla que se apaga y una línea quebrada blanca. Colores: 242, 218, 255 / 158, 66, 255 / 46, 8, 96.

| t (s) | Fase | Qué | Números |
|---|---|---|---|
| −1,2 a −0,2 | Anticipación | la luz del sitio pasa a una noche violeta | `Config/OmenLight`, en 1 s |
| −0,6 a 0 | Anticipación | un anillo se cierra donde va a caer | de 16 a 2 studs |
| 0 | Golpe | rayo entero, de golpe, con dos ramas; destello y temblor a menos de 300 studs | 0,5 s, una sola bajada |
| 0 a 1,2 | Resto | onda por el suelo que se rompe en tres arcos, y otra oscura detrás; cartel | 90 studs |
| 0,3 | Resto | se abre la columna, y se queda | 15 studs de ancho, más de lejos |
| 1,4 a 2,6 | Salida | vuelve la luz | |

En `Low` o con menos movimiento: cielo, rayo, el anillo claro, columna y cartel. Momento para el sonido: `WonderAppeared` con `Shadow`.

**`Crystal` que nace** · peldaño 3, cada 12 minutos · «hay una, ¿llego?». Un anillo oscuro se cierra a sus pies en 0,4 s, una décima de nada, y el golpe: estallido de cristales y anillo a sus pies, columna azul que se
queda hasta la captura, y una línea para todos. En `Low`: columna y línea, sin el anillo que se cierra. Momento: `WonderAppeared` con `Crystal`.

**Estrella fugaz** · peldaño 4, cada diez minutos · «¡cae allí!». Aviso e hilo dorado en el lugar a los −10 s; cruza el cielo desde −6 s;
el anillo se cierra desde −1,2 s; bola de luz de 11 studs a los 0 s, y la bestia cambia detrás de ella; anillo y chispas de la mutación que
tocó. En `Low`: estrella, estela, hilo y anillo. Momentos: `StarCalled` y `StarFell`.

**Tener una** · peldaño 1 · destellos del color sobre la que duerme cerca (`Golden`, 60 studs), estallido al capturarla, estela corta al
llevarla y aura baja en el corral, tres por corral como mucho; y a los pies, en el corral y en brazos, la forma de su mutación. En `Low`: solo
la forma, quieta.
