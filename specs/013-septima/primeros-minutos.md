# 013 · Los primeros minutos: cuántos viajes caben y cuánto sube el premio

Estudio de J1 para la octava, 2026-12-25. Rama `primeros-minutos`. **No cambia nada del juego.** Lo pidió el orquestador por «Don't Wake Sammy»: cuatro viajes en
tres minutos, cada uno mucho mejor que el anterior (`docs/oddblock-2026-12-25/hallazgos-videos.md`).

**En una frase:** a un jugador normal ya le caben unas tres entregas en tres minutos; lo que falla es que el premio sube una vez y luego se cae: **+1, +8, +1, +1** por
segundo. Y entre la primera y la segunda pasan 97 s.

## Cómo está hoy

Tutorial y mapa de `tanda-1` (`23881eb8`), 96 partidas por jugador: 12 mapas y las 8 parcelas.

| | Normal | Torpe |
|---|---|---|
| Entregas en 3 min, de media | 3,4 | 2,0 |
| Entregas en 5 min | 6,5 | 4,6 |
| Segundo de las cuatro primeras | 20 · 118 · 151 · 181 | 31 · 153 · 206 · 242 |
| Lo que suma cada una, por segundo | 1 · 8 · 1 · 1 | 1 · 8 · 1 · 1 |
| Fin del tutorial | 126 s | 173 s |
| **Mayor espera entre dos entregas** | **97 s** | **120 s** |
| Mayor rato sin que pase nada (captura, entrega, cobro, mejora o fin del entreno) | 33 s | 39 s |

**En qué se van los segundos:**

| | Andar vacío | Cargar | Entrenar | Leer | Capturar | Comprar | Calmar | Película y cobro |
|---|---|---|---|---|---|---|---|---|
| Normal, 3 min | 52 | 60 | 30 | 13 | 9 | 8 | 3 | 5 |
| Normal, 5 min | 99 | 107 | 30 | 20 | 17 | 17 | 3 | 6 |
| Torpe, 3 min | 40 | 47 | 37 | 25 | 9 | 13 | 4 | 4 |
| Torpe, 5 min | 78 | 86 | 37 | 41 | 17 | 30 | 5 | 5 |

**Por qué se cae el premio:**

1. **Cinta y viaje largo, seguidos.** Entre la primera y la segunda entrega van 30 s de cinta y la Snorehorn, a más de 300 studs: casi un minuto y medio.
2. **Al acabar el tutorial, la flecha lleva a la bestia más cercana que te sirva** (`Lead.nearestBeast`, `BeastFinder`). Es casi siempre otra Meadow Snoozer, +1.
3. **El premio de verdad no se ve.** Cada especie nueva paga 60 s de lo que produce: 60, 180, 480 monedas. Esperan en la ventana `Index`, y en el tutorial su botón está
   escondido y sin marca.

**Dos datos del encargo son viejos.** Los 31 a 47 s hasta la primera entrega y los dos viajes de T021 son de la spec 005; `R009-N` acercó después la primera bestia.

## Las tres palancas

Se suman. Ninguna toca pesos, barras, hoyos ni precios, y nada se vende.

| | Qué | Trabajo |
|---|---|---|
| **1. La Snorehorn del tutorial, más cerca** | Duerme a 0,3 del prado, no a 0,6–0,8, puesta para ese jugador como ya se hace con la primera | Pequeño |
| **2. Un viaje más antes de la cinta** | Una Dandy Dozer puesta a 0,2, sin poder despertar, como las otras dos del tutorial | Mediano: un paso más y su frase |
| **3. El cuarto viaje, una Snorehorn `Golden`** | Puesta a 0,2 al acabar el tutorial. Es la primera que puede despertarse de verdad | Mediano: `layFor` no pone mutaciones |

| | Hoy | 1 | 1 + 2 | **1 + 2 + 3** |
|---|---|---|---|---|
| Normal, entregas a los | 20 · 118 · 151 · 181 | 20 · 90 · 127 · 157 | 20 · 53 · 120 · 154 | **20 · 53 · 120 · 155** |
| Torpe, entregas a los | 31 · 153 · 206 · 242 | 31 · 120 · 174 · 212 | 31 · 74 · 159 · 212 | **31 · 74 · 159 · 215** |
| Suma cada una | 1 · 8 · 1 · 1 | 1 · 8 · 1 · 1 | 1 · 3 · 8 · 1 | **1 · 3 · 8 · 16** |
| Mayor espera entre entregas, normal y torpe | 97 y 120 s | — | — | **66 y 85 s** |

El normal hace los cuatro antes de los 3 minutos en 36 de 48 partidas. El torpe hace tres y llega al cuarto a los 3:35.

**Lo que mueven en el resto** (75 partidas; límites de hoy, 720–1.080 y 2.100–2.700 s):

| | 1.er renacimiento | 2.º | Fuera de límites | Mayor rato sin nada nuevo antes del 1.º |
|---|---|---|---|---|
| Hoy, con el tutorial | 897 s | 2.481 s | 0 | 138 s |
| 1 + 2 | 900 | 2.493 | 0 | 147 s |
| **1 + 2 + 3** | **937** (826 a 1.054) | **2.479** | **0** | **159 s** |

Los diez renacimientos, en 12 partidas: ninguno sale más corto que el anterior, y el décimo cambia 16 s.

## Cuál haría y cuál no

**Haría las tres, en ese orden.** La 1 sola ya quita 28 s de espera. La 3 es la que hace que el premio siga subiendo, y enseña lo que es una mutada.

**Y una cuarta cosa, gratis:** pagar en la entrega, a la vista, las monedas de cada especie nueva mientras dura el tutorial. El simulador ya las cuenta como cobradas al llegar,
así que no mueve ninguna de estas cifras. Falta decidir si la ventana `Index` pierde gracia.

**No haría:**

| Qué | Por qué no |
|---|---|
| **La Epic (Thundernap, +20) de cuarto viaje** | Quien no usa `Calm` la pierde 48 de 48 veces; con la `Golden`, 5 de 48. Y gasta en el minuto 3 la última especie del prado y su premio de 5.000: el mayor rato sin nada nuevo sube a 189 s |
| **Cinta de 15 s y no de 30** | Gana 10 s, pero la Snorehorn sale `Risky` en 78 de 96 y no en 47, y el primer renacimiento se retrasa un 2,9 % |
| **La flecha a la mejor bestia, no a la más cercana** | Baja de 3,4 a 2,3 entregas en tres minutos, y todas suman lo mismo: +8, +8, +8 |

## Cómo se midió, y cuánto fiarse

- **El jugador** recorre el camino de las flechas (`PathRules`) y pisa los hoyos que le tocan, con las reglas y los `Config` reales. El normal tarda 1,5 s en leer cada orden; el torpe, 4, se
  desvía un 25 %, toca `Capture` antes de mantenerlo y se queda 7 s de más en la cinta. **Esos tiempos los elegí yo.**
- **Contrastado con lo jugado:** hasta la primera bestia, 9,9 s en Studio (`R009-N`) y 9,9 aquí. La vuelta con la Snorehorn, 35,6 s en T021 y unos 40 aquí, desde la misma parcela.
- **Contrastado con Q1,** que jugó el tutorial entero en un iPhone 7 simulado (`ba8d3149`). Tardó 221 s, unos 85 de ellos pausas suyas; la segunda columna se las resta. Es un mínimo: su
  andador va recto y no duda.

  | Segundo | Q1 | Q1 sin pausas | Normal | Torpe |
  |---|---|---|---|---|
  | Primera entrega | 70 | ~25 | 20 | 31 |
  | Segunda entrega | 205 | ~132 | 118 | 153 |
  | Hoja de mejoras (aquí, la compra) | 221 | ~136 | 126 | 173 |

  La cinta le llevó 31 s, ir a por la Snorehorn unos 25 y traerla unos 38: lo mismo que aquí. **Mi jugador normal va, por tanto, entre 5 y 14 s adelantado,** y sus 3,4 entregas en tres
  minutos serán más bien tres. Lo que no crece sigue siendo el premio, y la mayor espera sería de unos 107 s y no de 97. **Un niño de verdad estará más cerca del torpe.**
- **Los renacimientos,** con `ProgressSim` fuera de Roblox. Sin tocar nada da 848 y 2.408 s, lo mismo que `docs/balance.md`. Para cada palanca empieza con lo que deja su tutorial.
- **La columna 1 + 2 + 3 y las esperas** son de 48 partidas; el resto, de 96.
- **Sin medir:** otros jugadores que se lleven la bestia puesta, la noche y las burbujas doradas. Las palancas no están jugadas, ni los minutos 4 y 5: Q1 dejó de jugar tras la mejora.
- **Antes de hacer la 2:** un paso más corre los números de `tutorialStep`, que se guardan en el perfil. Hay que decidir qué pasa con quien esté a medias.
- Guiones: `D:\desa-studio-trabajo\tanda1\j1\min\` (`many`, `last`, `epic`, `novel` y `ten`). Se corren con `lune` desde el repo.

## Decidido para la octava (orquestador, 2026-12-25)

Hecho en la rama `premio-sube` (2026-12-26); lo jugado va al final.

- **PM-D01.** Van las tres, cada una en su commit y en este orden: la Snorehorn más cerca, la Snorehorn `Golden` de cuarto viaje y la Dandy Dozer antes de la cinta.
- **PM-D02.** Perfil versión 13, con migración. Nadie repite un paso ni pierde nada: quien ya pasó por la cinta sigue donde estaba, con el número corrido. `tools/rehearse -- --before` pasa con
  un perfil parado en cada paso.
- **PM-D03.** Las monedas de la especie nueva se pagan a la vista al entregar solo mientras `Index` está escondido en el tutorial. Después se cobran allí, como hoy.
- **PM-D04.** Se nota que la `Golden` es una mutada, sin prometer que siempre pasa. Nadie más se la puede llevar, y nadie se queda sin la suya si llegan dos a la vez.
- **PM-D05.** Si el primer renacimiento pasa de 1.000 s de media, se para y se avisa.
- **PM-D06.** Cada paso, una frase de muy pocas palabras. Nada nuevo que leer parado.

## Hecho y jugado (rama `premio-sube`, 2026-12-26)

| Entrega (segundos desde que el jugador empieza) | 1.ª, Common | 2.ª, Dandy Dozer | 3.ª, Snorehorn | 4.ª, `Golden` |
|---|---|---|---|---|
| Suma al corral | +1/s | +3/s | +8/s | +16/s |
| Paga en el acto | 60 | 180 | 480 | 960 |
| Jugado en Studio, iPhone 7 simulado, 2,5 s de pausa por orden | 31 | 76 | 153 | 192 |
| Simulado, normal | 20 | 49 | 110 | 138 |
| Simulado, torpe | 31 | 68 | 147 | 193 |

- **Mayor espera entre entregas:** 77 s jugado; 60 el normal y 78 el torpe. En 144 partidas simuladas nadie pierde la `Golden`, ni quien no usa `Calm`.
- **Renacimientos:** el primero a 910 s de media (835 a 1.033) y el segundo a 2.434. Antes, 886 y 2.466 con el mismo método.
- **Un jugador más:** quien la jugó es un guion que anda por el camino de las flechas. Compró la mejora con un clic mandado a mano, y eso cambia unos segundos entre tomas: la `Golden` llegó
  a los 192, 194 y 197 s.

### Decidido al hacerlo

- **PM-D07.** Las bestias del tutorial duermen al 10, 14,6 y 20 % del prado, y la `Golden` al 10 %. Con el 20 y el 30 % que se simuló al principio, jugado salían 208 s y 83 de espera.
- **PM-D08.** Una bestia puesta es solo de su jugador: los demás no la ven, no la despiertan y no la cogen, **tampoco si se le escapa**. Si no, con dos cuentas se sacarían doradas sin fin. En
  brazos la ve todo el mundo.
- **PM-D09.** La `Golden` no toca el perfil. Se debe a quien acabó los pasos, trajo una Snorehorn y ninguna dorada, no ha cobrado metas ni renacido y tiene menos de 5 bestias. Vuelve una vez
  si se pierde y nunca trae a la madre. Si no hay sitio, no se señala otra en su lugar.
- **PM-D10.** Mientras la `Golden` espera sigue el tutorial en pantalla: sin meta, tienda ni `Index`. Al entregarla sale la despedida.
- **PM-D11.** Las monedas se leen bajo el `+3/s`, sobre el corral, y en la escena de la primera bestia. Con ellas ya se paga la primera mejora: el paso que esperaba en la placa desaparece.
- **PM-D12.** La versión 13 solo mueve a quien tenía 4, 5 o 6 pasos: uno más. Quien iba por la cinta (3) coge antes la Dandy Dozer. El embudo de las estadísticas gana la marca `Uncommon`, así
  que `Train`, `Rare` y `Upgrade` cambian de número.

### Sin probar

- `tools/rehearse -- --before` contra Roblox: se hace justo antes de publicar. Con un perfil parado en cada uno de los siete puntos de la versión 12 pasa en las pruebas de la herramienta.
- Dos jugadores a la vez en Studio: solo en las pruebas, con dos y con ocho.
- Un teléfono de verdad y un niño de verdad.
- El `+3/s` se monta un momento sobre la frase de arriba en el teléfono; las monedas no.

Vídeo: `D:\desa-studio-trabajo\autonomo\galeria\pm-primeros-tres-minutos.mp4` (3 min 20 s, siete tramos unidos).

### Remates tras la revisión de la octava (2026-12-26)

- **PM-D13.** La Dandy Dozer no se va si el niño coge antes otra bestia: le espera hasta que la entrega.
- **PM-D14.** La `Golden` se va a los 3 minutos solo si nadie va a por ella: no con él a menos de 60 studs ni mientras se acerca. Quien la pierde tarde tiene la segunda con sus 3 minutos.
- **PM-D15.** El rótulo dice todo lo que se cobra, también lo que esperaba de esa especie de antes: `New! +1,440 coins`.
- **PM-D16.** Una bestia que no puede despertar no pide `Calm`: ni la primera, ni la Dandy Dozer, ni la Snorehorn. La `Golden` sí.
- **PM-D17.** En el viaje de la `Golden` guiada no hay `Second Chance`: ni gasta la gratis ni abre la ventana de Robux (orquestador, como D109).
- **PM-D18.** Solo esconde tienda, metas e `Index` en la sesión en que se acaban los pasos. Quien vuelve otro día no tiene tutorial: solo la flecha, si no ha pedido otro camino, por la clave
  `golden`. Las monedas de la dorada le esperan entonces en el `Index`.

## Las metas del minuto 3 al 10 (rama `metas-orden`, 2026-12-26)

Q1 jugó obedeciendo: tras la dorada, del 3:10 al 6:00, cero viajes. El simulador lo repite: 239 s sin traer una bestia el normal, 295 el lento. El ritmo de Q1 es el del lento.

| Minuto | Normal, antes | Normal, ahora | Lento, antes | Lento, ahora |
|---|---|---|---|---|
| 0 | Common, Uncommon · 4/s | igual | Common · 1/s | igual |
| 1 | Rare · 12/s | igual | Uncommon · 4/s | igual |
| 2 | dorada · 31/s | dorada, Rare · 40/s | Rare · 12/s | igual |
| 3 | **nada** · 31/s | Rare · 48/s | dorada · 31/s | dorada, Rare · 40/s |
| 4 | **nada** · 31/s | dos Epic · 92/s | **nada** · 31/s | Rare · 48/s |
| 5 | **nada** · 31/s | Epic · 114/s | **nada** · 31/s | Epic · 70/s |
| 6 | Epic, Common · 54/s | Epic dorada, Epic · 158/s | **nada** · 31/s | Epic · 92/s |
| 7 | dos Common · 56/s | Epic · 180/s | **nada** · 31/s | Epic · 114/s |
| 8 | Epic · 78/s | Epic · 201/s | Epic, Common · 54/s | Epic dorada · 158/s |
| 9 | Epic · 100/s | Epic · 220/s | dos Common · 56/s | Epic · 180/s |

Una partida (semilla 1, parcela 4), con lo que hace el corral al acabar el minuto. En 48 partidas:

| | Normal, antes | Normal, ahora | Lento, antes | Lento, ahora |
|---|---|---|---|---|
| Mayor espera sin traer una, tras la dorada y en diez minutos (mediana / peor) | 239 / 250 s | 56 / 67 s | 295 / 306 s | 68 / 83 s |
| La misma, hasta el primer renacimiento | sin medir | 63 / 69 s | sin medir | 84 / 90 s |
| Partidas con más de 75 s | 48 | 0 | 48 | 12 |
| Bestias en diez minutos | 10 | 13 | 8 | 10 |
| Primer renacimiento, media | 989 s | 940 s | 1.181 s | 1.256 s |
| Monedas de las metas hasta renacer | 7.887 | 60.971 | 7.887 | 60.971 |

El orden: 5 bestias, siesta, Rare, 300 de `Speed`, Epic, 3 mejoras, Epic, 400, Epic, 500, Epic dorada, 600, Epic, 700, Epic, 850, Epic, 1.000, Epic, 1.200, Epic, 1.400, Epic, 1.600, Epic, 1.800, Epic, 2.000 y renacer.

- **PM-D19.** Las metas nuevas van en `Big`, atadas a su sitio de la lista con `After`, y no dentro de `List`: lo guardado es cuántas de la lista llevas, y así no se mueve la de nadie. Sin
  versión nueva del perfil. Quien iba a medias sigue en su meta, con los viajes de ese tramo delante: hasta cinco si le faltaban los 1.000 de `Speed`.
- **PM-D20.** La primera pasa de 4 bestias a 5: las cuatro las deja ya el tutorial. Quien la tenía cumplida sin cobrar trae una más.
- **PM-D21.** Cada viaje cuenta lo que llega desde que se pide, no lo que hay en el corral: nunca sale cumplido.
- **PM-D22.** Si al llegar su turno una de cinta o de mejoras ya está hecha, se paga con la anterior y no se enseña (`Skips`). La `Epic` y las 8 bestias de la lista pasan así.
- **PM-D23.** La bestia de cada viaje es como la del tutorial: solo de su jugador, con la flecha puesta sola, sin madre y sin `Second Chance`. Vuelve si se pierde. Mientras espera la
  dorada no hay ninguna. Clave de estado nueva: `goalBeast`.
- **PM-D24.** Más monedas en total que antes: los mismos segundos de corral, más o menos, pero con el corral al doble. No adelanta nada, porque el renacimiento se las lleva y lo que falta es `Speed`.
- **PM-D25.** Para la primera meta se ponen dos bestias cerca como mucho: vendiendo una de las cinco salían sin fin (lo vio la revisión; repetido, diez seguidas).
- **PM-D26.** La siesta se pide solo tras la primera meta, antes del viaje a por la Rare, o ya pasado el primer renacimiento: en otro sitio serían dos metas seguidas sin viaje. Quien acuesta
  una por su cuenta cobra cuando sea.
- **PM-D27.** El encargo de otra bestia de J3 (`Another`) se queda para quien llega a la siesta pasado el primer renacimiento: antes, la meta siguiente ya es un viaje.
- **PM-D28.** Cobrar una meta ya no quita la `Golden` a quien volvió otro día: si había cobrado alguna se mira solo al entrar.
- **PM-D29.** La siesta cede a los 30 s a quien no le hace caso, no a los 60 (`NapSeconds`, orquestador). Quien abre `My Pen`, aunque sea en el último segundo, para esa cuenta: con la ventana
  abierta no cede, y al cerrarla tiene lo que quede de sus 35 s.
- **PM-D30.** `Get the golden Epic!` espera a la dorada: otra Epic no cuenta ni se la lleva. La flecha tampoco manda a una normal.
- **PM-D31.** Los 30 s de la siesta corren también con la línea plegada en el bioma, que ya se leyó entera. Detrás de una ventana siguen sin correr.
- **PM-D32.** Tramos más cortos hasta renacer: 700 y 850 en vez de 800, y 1.200, 1.400, 1.600, 1.800 y 2.000 en vez de 1.300, 1.600 y 2.000. Las Epic de esos viajes duermen al 10 % del bioma.
- **La mayor espera, medida hasta el primer renacimiento** y no solo diez minutos (mediana / peor de 48): el normal, de 88 / 88 a 63 / 69 s; el lento, de 108 / 112 a 84 / 90. Seis de las 48 del lento
  pasan de 90 por décimas, camino de la novena Epic. Cuesta tiempo: el que obedece renace de media a los 940 s (eran 865) y el lento a los 1.256 (eran 1.130). Con el simulador de
  `docs/balance.md`, 837 y 2.410 s. Supone que baja de la cinta en cuanto tiene la velocidad: que alguien se lo diga es de BK.
- **Jugado con BK dentro** (a1ff1885, escritorio, guion que solo baja de la cinta si algo en pantalla se lo dice): hasta el minuto 15, la mayor espera fue de 77 s, y en los siete tramos de cinta
  la línea mandó bajar a los 2,4 s de tener la velocidad. Desde la quinta Epic el corral está lleno y cada viaje abre la ventana de vender una.
- **Jugado en Studio** (guion que obedece, 2,5 s de pausa por orden, escritorio): entregas a los 249, 303, 381, 436, 505, 572 y 645 s, tras la dorada a los 207. La mayor espera, 78 s,
  también de los 300 de `Speed` a la primera Epic. Con la quinta Epic se llena el corral y sale su ventana para vender una.
- **Quien no acuesta a ninguna**, mayor espera (mediana / peor de 48): si lo intenta y no puede, 67 / 76 s el normal y 77 / 90 el lento; si ni lo intenta, 70 / 71 y 72 / 85. Con 60 s eran 91 / 101
  y 102 / 115.
- **Sin cumplir del todo:** 12 de las 48 partidas del lento pasan de 75 s una vez, de 300 de `Speed` a la primera Epic. La peor, 83.
