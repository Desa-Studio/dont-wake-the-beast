# Rendimiento

Una fila por medición, en el teléfono de referencia y con el lugar de pruebas publicado. La rutina
y las metas iniciales están en el [informe 05](research/05-rendimiento.md); la guía fija las reglas
en su sección «Rendimiento».

Cómo medir en el teléfono: abrir el lugar de pruebas, abrir la consola de desarrollo (en móvil,
desde el menú de Roblox) y leer:

- fotogramas por segundo, 30 s andando sin carga y 30 s andando con una bestia en brazos;
- memoria de Luau (`LuaHeap`, pestaña Memory) a los 2 y a los 10 minutos de partida;
- número de instancias (pestaña Memory o `Stats.InstanceCount`).

En Studio, la memoria de Luau del juego la da `SceneAnalysisService:GetScriptMemoryAsync()`, o `gcinfo()` leído por un script del propio cliente. `gcinfo()` desde
`execute_luau` lee la del asistente de Studio, y con ella se vio una subida de 3 MB que no existía (`specs/012-cuarto-ciclo/aq-memoria.md`).

| Fecha | Versión | Teléfono | FPS andando | FPS cargando | Luau 2 min | Luau 10 min | Instancias | Notas |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Pendiente | 22 | Pendiente de elegir (R001-T001) | — | — | — | — | — | Sprint 1: falta la medición en el teléfono |
| Pendiente | 23 | Pendiente de elegir (R001-T001) | — | — | — | — | — | Sprint 2: falta la medición en el teléfono; compararla con la del sprint 1 cuando las dos existan |
| Pendiente | 24 | Pendiente de elegir (R001-T001) | — | — | — | — | — | Sprint 3: faltan los dos casos de R001-T044 (Studio con MicroProfiler y corrales llenos al alcance de `PenViewDistance` con 10.000 monedas cada uno; luego el teléfono). No se midió en Studio: con la pantalla bloqueada no pinta |
| Pendiente | — (sprint 4, sin publicar) | Pendiente de elegir (R001-T001) | — | — | — | — | — | Sprint 4: faltan los casos de R001-T057 (ocho jugadores entrenando a la vez, con el bucle de `Treadmill` y la cinta de `TreadmillView`, y el peor caso de corrales del sprint 3; luego el teléfono). No se midió en Studio: con la pantalla bloqueada no pinta. La versión se publica tras el ensayo D64/D74 |
| Pendiente | — (sprint 5, sin publicar) | Pendiente de elegir (R001-T001) | — | — | — | — | — | Sprint 5: falta E11 (ocho jugadores volviendo de `Canyon`, 30 fotogramas en un Android de gama baja). Referencia en PC, abajo. La versión se publica tras los ensayos D64, D74 y D79 |
| Pendiente | — (sprint 6, sin publicar) | Pendiente de elegir (R001-T001) | — | — | — | — | — | Sprint 6: falta la medición en el teléfono. Referencia en PC, abajo. La versión se publica tras los ensayos D64, D74, D79 y D92 |

## Lo que se midió en Studio, solo como referencia

El 2026-12-13, con el build de `d7edc7d` en Studio en escritorio, en una partida de un jugador,
andando 3 s con una bestia en brazos: 41 FPS. En Studio el cliente y el servidor comparten
proceso con el propio Studio, así que la memoria de Luau (869,7 MB) y las instancias (63 635) son
de todo Studio y no sirven como medida del juego. Por eso la fila del sprint 1 sigue pendiente.

### Sprint 5: carro lleno en cada bioma

El 2026-12-22, con la build de `n-t070` en Play, un jugador, ventana de 1438x823 y calidad 21, en el PC
de desarrollo **con otros programas abiertos**: hasta siete Studio a la vez antes de las 04:12 y, después,
pruebas de otros agentes en marcha. No sirve para comparar carros entre sí ni para el teléfono. Tiempo
de fotograma en ms, medido andando por el bioma:

| Carro (bestias) | Bioma | Media | p50 | p95 | p99 | Máx. | FPS | Hora |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 (2) | `Canyon` | 28,3 | 24,8 | 48,1 | 52,4 | 72,1 | 35 | antes de las 04:12, tramo corto |
| 1 (2) | `Swamp` | 19,3 | 17,6 | 30,0 | 52,0 | 89,9 | 52 | antes |
| 1 (2) | `Meadow` | 17,2 | 16,8 | 21,4 | 26,0 | 55,4 | 58 | antes |
| 2 (3) | `Canyon` | 17,0 | 16,6 | 21,1 | 24,2 | 34,5 | 59 | antes |
| 2 (3) | `Swamp` | 20,3 | 18,1 | 34,8 | 53,0 | 71,6 | 49 | antes |
| 2 (3) | `Meadow` | 18,2 | 17,3 | 24,8 | 37,1 | 53,9 | 55 | antes; roto a mitad |
| 3 (4) | `Canyon` | 17,9 | 17,2 | 23,0 | 30,0 | 67,3 | 56 | después |
| 3 (4) | `Swamp` | 16,7 | 15,8 | 19,3 | 23,2 | 557,2 | 60 | después |
| 3 (4) | `Meadow` | 16,7 | 16,3 | 20,3 | 23,5 | 31,1 | 60 | después |
| 4 (5) | `Meadow` | 17,6 | 17,3 | 20,4 | 25,6 | 41,8 | 57 | después |
| 5 (6) | `Canyon` | 13,7 | 13,5 | 16,5 | 20,3 | 61,9 | 73 | después |
| 5 (6) | `Swamp` | 14,1 | 13,6 | 17,6 | 24,2 | 47,4 | 71 | después |
| 5 (6) | `Meadow` | 14,8 | 14,3 | 18,6 | 23,8 | 37,9 | 68 | después; roto a mitad |

El carro 4 lleno no se midió en `Canyon` ni en `Swamp`: se rompió mientras se llenaba. A pie por
`Meadow`, entre 13 y 16 ms. En esta máquina el carro lleno no hunde los fotogramas en ningún bioma; el
pico de 557 ms de `Swamp` ocurrió una vez y no se buscó su causa.

### Sprint 6: andando con la tienda y el tutorial puestos

El 2026-12-22, con la build de `n-t084` en Play, un jugador, en el PC de desarrollo y con pruebas y Studio de
otros agentes en marcha. El tamaño es el del simulador: mide este PC, no un teléfono. Andando 3 a 9 s por la
parcela, la plaza y `Meadow`, la media del fotograma quedó entre 14 y 20 ms en 667x375, entre 13 y 20 en 1024x768 y
entre 13 y 19 en 1920x1080, con el p95 casi siempre bajo 25 ms y picos sueltos de hasta 282 ms sin causa
buscada. No se comparó con el sprint 5 en las mismas condiciones. Se anotaron mientras se jugaba y no se guardó
el registro: no se pueden repasar. Las que cuentan salen de R001-T090.

### Sprint 7: el peor momento, medido (R001-T090)

El 2026-12-23, en Play, un jugador, ventana al frente, vista de 1118 × 791 (no 1280 × 720: es lo que deja la ventana de
Studio) y calidad 21. Máquina: i5-12500H, RTX 3050 de portátil, 32 GB. **El PC no estaba libre del todo:** cada escena
se midió con el turno de pruebas tomado, sin otra suite, pero con los agentes trabajando (carga total del 53 al 69 %, con
la partida incluida). Los milisegundos de fotograma sirven para el presupuesto, no para comparar dos filas de cerca.

**Qué se finge.** `tests/perf/full-server.luau` llena las ocho parcelas con los atributos y las piezas que `PenView` lee. Los
otros siete jugadores no existen: sin personaje, sin viaje y sin red. Las entregas de la 4 son el estado que manda el
servidor, sin entrega real. En la 3 se pusieron a bordo seis bestias de `Canyon` y sus barras se mantuvieron altas para que
no rompieran la jaula. La cámara de la 2 y la 4 está a 30 studs de alto, con los corrales 4 y 5 enteros a la vista.

| Escena | Detalle | FPS antes | FPS después | Media / p95 / máx. antes (ms) | Media / p95 / máx. después (ms) | Llamadas de dibujo |
| --- | --- | --- | --- | --- | --- | --- |
| 1. Andar por `Meadow` | `High` | 83 | 100 | 12,1 / 14,9 / 19,5 | 10,0 / 12,0 / 14,5 | 29 |
| 2. Ocho corrales llenos | `High` | 80 ¹ | 79 | 12,5 / 17,8 / 25,1 | 12,6 / 15,9 / 20,5 | 51 |
| 2 | `Low` | 69 ¹ | 87 | 14,5 / 28,4 / 124,9 | 11,5 / 13,8 / 18,5 | 26 |
| 3. Volver de `Canyon`, carro de 6 | `High` | 81 | 94 | 12,3 / 14,9 / 21,4 | 10,7 / 14,8 / 21,6 | 25 |
| 4. Caminadoras y entregas | `High` | 70 | 81 | 14,3 / 19,8 / 39,3 | 12,3 / 15,4 / 58,6 ² | 56 |
| 4 | `Low` | 79 | 85 | 12,7 / 15,4 / 20,0 | 11,8 / 14,5 / 21,6 | 26 |

¹ Había otro Studio abierto: la comparación de esa fila no vale. ² Un solo fotograma de 2.107 pasó de 33 ms.
Las llamadas son sin sombras, que son otras 4. Cada fila es una sola corrida, y este «después» es de antes de los últimos recortes. **Con el
código final** se repitieron tres (30 s cada una, sin otro Studio, carga del 50 %, vista de 1438 × 823; llamadas con sombras):

| Escena | Detalle | FPS | Media / p95 / máx. (ms) | `BeastView` / `PenView` | Llamadas |
| --- | --- | --- | --- | --- | --- |
| 2 | `High` | 84 | 11,8 / 14,2 / 23,1 | 0,38 / 0,29 | 61 |
| 2 | `Low` | 93 | 10,8 / 13,0 / 17,1 | 0,16 / 0,17 | 31 |
| 4 | `High` | 85 | 11,8 / 14,1 / 23,0 | 0,28 / 0,31 | 59 |

**El fotograma más largo no siempre cabe en 33 ms.** En la 4 hubo uno de 58,6: no volvió a salir en 30 s, y no se sabe su causa. En la 5
hubo 8, el peor de 42. Los que sí tienen causa son los de llenar los paneles del corral, más abajo.

**Otra vez, con las pantallas ya cambiadas** (R001-T097, 2026-12-23, `30e9b24`): escenas 2 y 5, en la copia con reloj (`tools/clocked`), con el turno
tomado y con otro Studio abierto sin ningún lugar. Carga del 62 al 67 %, vista de 1438 × 823, calidad 21, 30 s cada medida:

| Escena | Detalle | FPS | Media / p95 / máx. (ms) | `BeastView` / `PenView` | Llamadas, con sombras |
| --- | --- | --- | --- | --- | --- |
| 2 | `High` | 104 | 9,6 / 11,9 / 21,0 | 0,34 / 0,20 | 48 |
| 2 | `Low` | 110 | 9,1 / 11,0 / 15,1 | 0,15 / 0,13 | 18 |

Son turnos distintos: dicen que las pantallas nuevas no lo han empeorado, no que vaya más rápido. `BeastView` sigue pasándose de 0,3 en `High`. En la
escena 5, diez vueltas de 30 s abriendo los ocho paneles, en `Low`: 19.800 instancias en todas y el montón de Luau entre 6,7 y 10,4 MB, subiendo y
bajando, sin crecer. Seis fotogramas de unos 30.000 pasaron de 33 ms; el peor, de 143, en la segunda vuelta y sin causa conocida.

**Qué cuesta cada etiqueta.** Medias por fotograma en ms, de 1.500 a 1.900 fotogramas por escena, antes y después en el mismo
turno y sin otro Studio abierto (carga del 57 %). El reloj es `os.clock` alrededor de cada etiqueta, en una copia del juego que hace
`lune run tools/clocked` (`tests/perf/Clock.luau`), y no el MicroProfiler: mientras captura, el MicroProfiler de Studio encarece las que mueven muchas piezas una a una (`WildBeastView` marca
0,35 con él y 0,10 sin él), y cada captura guarda solo unos 20 fotogramas.

| Etiqueta | 2 `High` | 4 `High` | 2 `Low` | 4 `Low` | Presupuesto |
| --- | --- | --- | --- | --- | --- |
| `BeastView` | 0,48 → **0,33** | 0,48 → **0,32** | 0,14 → 0,16 | 0,14 → 0,16 | 0,3: **no cabe** en `High` |
| `PenView` | 0,53 → **0,28** | 0,53 → **0,27** | 0,26 → 0,17 | 0,27 → 0,17 | no siempre cabe |
| `TreadmillView` | — | 0,17 → 0,17 | — | 0,17 → 0,17 | cabe |
| `WildBeastView` | 0,10 → 0,09 | 0,09 → 0,09 | 0,10 → 0,09 | 0,10 → 0,09 | cabe |
| `TutorialView` | 0,09 | 0,09 | 0,09 | 0,09 | cabe |
| `UIMotion` | 0,02 | 0,02 | 0,02 | 0,02 | cabe |
| `Effects` | < 0,01 | 0,01 | < 0,01 | < 0,01 | cabe |

En otros dos turnos el código nuevo dio de 0,30 a 0,38 en `BeastView` y de 0,24 a 0,32 en `PenView`: con ocho corrales llenos a la vista,
`BeastView` se pasa del presupuesto hasta en 0,08 ms y `PenView`, hasta en 0,02. En `Low` caben los dos. Las demás etiquetas del cliente
quedan por debajo de 0,1 ms de media, y las del servidor, por debajo de 0,02. Con el carro lleno, `Carry` marca de 0,12 a 0,16 y
`CartView` de 0,03 a 0,10, con el MicroProfiler. El peor fotograma de `PenView` en la escena 2 baja de 7,1 a 3,0 ms. Las marcas de peso
cuestan hasta unos 65 µs cada una con cinco bestias a bordo (medido en R001-T120, no aquí).

**Qué rinde cada recorte.** Se apagó uno cada vez dentro de una misma partida (escena 4, `High`), tres vueltas de 6 s en orden
alterno. Comparar turnos distintos no sirve: el mismo código dio 0,48 en uno y 0,62 en otro. En la segunda y la
tercera hubo otro Studio abierto un rato, igual para todos. Media de las tres:

| Recorte | Etiqueta | Sin él | Con él |
| --- | --- | --- | --- |
| Una criatura a más de 30 studs, un fotograma sí y otro no | `BeastView` | 0,49 | 0,33 |
| Posturas guardadas por criatura y clip | `BeastView` | 0,37 | 0,33 |
| La pila no se recoloca hasta crecer un 1 %, y de lejos no gira | `PenView` | 0,39 | 0,29 |
| Corrales de 30 a 60 studs, uno de cada tres fotogramas en vez de uno de cada dos | `PenView` | 0,36 | 0,29 |

Se quitaron cuatro que no bajaban su medida o costaban demasiado a la vista: mover los corrales en una sola llamada (0,28 frente a
0,29, seis vueltas alternas), mover así las bestias salvajes, escribir a mano los bucles que juntan las piezas, y poner `NearStuds`
en 45. Este último bajaba `PenView` a 0,16 (con otro Studio abierto), pero los corrales de al lado darían saltos de unos 7 píxeles
cuatro veces por segundo.

**Los paneles del corral al vender.** Con 30 bestias, vender la primera rehacía hasta 29 tarjetas de `PenPanel`, aunque estuviera cerrado, y
las 31 filas de `FullPenPrompt`: de 28 a 50 ms y de 36 a 57, un fotograma de 84 a 119 (con otro Studio en marcha). Ahora la tarjeta y la fila
se van con su bestia a su sitio nuevo y solo se hace lo que es nuevo: unos 1,4 ms cada panel (sin otro Studio). **Sigue sin caber** hacerlos
enteros: 26 ms `PenPanel` al llegar el corral y 34 `FullPenPrompt` al abrirse, un fotograma de 60. Si en el teléfono se nota, repartir las
filas en varios fotogramas.

**Los bucles de `UI/`.** Llevan todos su etiqueta. Con cinco bestias a bordo y cinco sueltas delante, de media: `WeightIndicator` 0,02 ms,
`SleepBar` 0,01 y `PlotLabels` menos de 0,01. `WeightIndicator` trabaja cuatro veces por segundo y en ese fotograma llega a 0,95. Solo se
vieron dos marcas a la vez: las demás quedaban fuera de la vista o debajo del HUD.

**Memoria (escena 5).** Los diez minutos se apretaron en cinco y medio: diez vueltas de 30 s, abriendo y cerrando los ocho
paneles en cada una, con el código sin el último recorte. La memoria de los scripts del cliente fue de 8.672 a 8.673 KB entre la
primera vuelta y la última, con 78.434 instancias en todas. No crece. Las posturas guardadas ocupan 1,2 MB con las tres especies que ya tienen modelo y dejan
de crecer cuando han salido todas; con las doce serían unos 4,5 MB. El fotograma más largo de cada vuelta, con paneles
abriéndose, fue de 28 a 42 ms: 8 fotogramas de unos 19.000 pasaron de 33.

**Las que se paran en `Low`.** En un corral propio de 30 bestias con modelo, de 15 a 18 se quedaban paradas a media zancada, porque solo se animan
12. Ahora ninguna: las que cambian de postura van detrás de las que andan, y la que se queda sin turno pasa de golpe a la suya. Visto en
Studio.

**Suavidad.** A 30–60 studs, una criatura mueve sus piezas en el 54 % de los fotogramas y ninguna se queda atrás cuando su cuerpo
anda. Un corral a esa distancia avanza 1,2 píxeles por paso de mediana y 2,1 como mucho (antes, 0,8 y 1,5), en una vista de
1438 × 823. Se comprobó con números y con fotos fijas; nadie lo ha mirado andar en una pantalla grande.

**El teléfono (E11): `Pendiente`.** Nada de lo anterior dice cómo va en un teléfono. Pasos para medirlo:

1. Publicar la versión en el lugar de pruebas y abrirla en el Android de referencia (R001-T001), con sonido y sin cargar.
2. En `Settings`, poner `Beast effects` en `High`. Con `Auto` bajaría solo a `Low` a mitad de la medida.
3. Andar 30 s por `Meadow`; quedarse 30 s entre los corrales 4 y 5; volver de `Canyon` con el carro lleno. Con ocho jugadores
   si se puede: en Studio los otros siete se fingen.
4. Menú de Roblox → Settings → `Performance Stats`: apuntar los FPS y el peor tiempo de fotograma de cada tramo.
5. Con el corral lleno (30), abrir `Pen` y vender la primera bestia; después llegar con otra y vender desde `Your pen is full!`. Mirar si
   el juego se para al vender y al abrirse el aviso.
6. Mirar desde la plaza los corrales de al lado, a 30–60 studs: el ritmo va por fotogramas, así que a 30 FPS una bestia se anima 15
   veces por segundo y su corral avanza otras 15. Si van a saltos, subir `EveryFrameStuds` y `PenWalk.CloseStuds`.
7. Consola de desarrollo → Memory: apuntar `LuaHeap` a los 2 y a los 10 minutos, abriendo cada panel una vez por minuto.
8. Repetir el paso 3 con `Beast effects` en `Low`. Bueno es 30 FPS o más, ningún fotograma de más de 100 ms y memoria plana.

| Fecha | Versión | Teléfono | Detalle | FPS `Meadow` | FPS corrales | FPS vuelta | Peor fotograma | Luau 2 min | Luau 10 min |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Pendiente | — | Pendiente de elegir (R001-T001) | `High` | — | — | — | — | — | — |
| Pendiente | — | Pendiente de elegir (R001-T001) | `Low` | — | — | — | — | — | — |

Para repetir lo de Studio: `tests/perf/full-server.luau` en el servidor, esperar un minuto y `tests/perf/measure.luau` en el cliente. Para lo
que cuesta cada etiqueta, abrir `build/clocked.rbxl`, que hace `lune run tools/clocked`, y en el cliente
`workspace.ClientClock:Invoke("reset")` y, medio minuto después, `Invoke("read")`: también dice qué etiquetas había en cada fotograma de más
de 33 ms. La portada (`src/first`) no lleva reloj: corre antes de que llegue el reloj, y con él el cliente no arrancaba.

### Spec 010: teléfono modesto (2026-12-25)

Con el simulador de `samsung_galaxy_a06` y ocho jugadores en `Meadow`, `MapReach` baja de 0,330 a 0,031 ms por fotograma. Ningún bucle del cliente pasa ya
de 0,1 ms de media en `Low`. En `Auto`, un teléfono entra en `Low` y sube solo si va sobrado: para la medida de arriba, el paso 2 sigue haciendo falta.
El detalle, en `specs/010-segundo-ciclo/t-telefono.md`.

### Spec 003: el mapa vóxel de cinco etapas

Medido el 2026-12-23 en Studio (PC, un jugador, ventana de 1436 × 821) con `Stats.SceneTriangleCount` y
`Stats.SceneDrawcallCount`. No es el teléfono: solo sirve para comparar.

| | Triángulos a la vista | Llamadas de dibujo |
|---|---|---|
| Al aparecer, con todo el mapa dibujado | 640.457 | 167 |
| Al aparecer, con `ReachRules` | 229.503 | 54 |
| Entrando en Meadow, su punto más caro | 268.873 | 67 |
| Swamp, Canyon y Frost, en dos puntos de cada una | de 130.827 a 215.915 | de 53 a 67 |
| Volcano, en dos puntos | 101.821 y 50.841 | 59 y 43 |

Se midió con un alcance de 12 veces el tamaño de cada pieza; después subió a 13 para que no faltaran los
cactus de los muros de Canyon.

Con sombras (D56) el fotograma medio en ese PC pasa de unos 12,5 a unos 19 ms. Con la calidad gráfica en 4 y la
pantalla de un teléfono, en el simulador de Studio, Roblox no dibuja ninguna sombra: el fotograma queda entre 12 y
19 ms y los triángulos, entre 57.000 y 357.000 con un alcance de 15; por ese pico el alcance se quedó en 13. El
simulador imita la pantalla y la calidad, no el procesador del teléfono: M08 sigue sin medir.

Sombras, en el mismo punto (la plaza, mirando a Meadow), con calidad 21 y la media de 150 fotogramas:

| | Fotograma | CPU de dibujo |
|---|---|---|
| Con sombras | 18,0 ms | 13,5 ms |
| Sin las de los gigantes, que respiran | 17,0 ms | 13,1 ms |
| Sin ninguna | 14,7 ms | 11,0 ms |

Con calidad 4 Roblox no dibuja sombras, así que ahí no cuestan. Falta medirlo en un teléfono.

### Spec 005: ocho caminadoras de nivel 10 (R005-T017)

Medido el 2026-12-24 a las 00:45 en Studio, en la copia con reloj (`lune run tools/clocked`), con `tests/perf/full-server.luau` y
`LEVEL = 10`: las ocho parcelas entrenando, el jugador en la plaza y la cámara mirando a los corrales. **La ventana estaba minimizada:**
Studio no dibuja el mundo así, de modo que esta tabla es solo lo que tarda nuestro código. Dibujarlas va aparte, más abajo.

| Pasada (12 s) | `TreadmillView`: media / p95 / p99 / máx. (ms) | Presupuesto |
| --- | --- | --- |
| 1, `High` | 0,143 / 0,269 / 0,400 / 1,26 | 0,3: cabe de media y en el p95 |
| 2, `High` | 0,143 / 0,267 / 0,430 / 1,44 | cabe igual |
| 3, `High` | 0,135 / 0,256 / 0,348 / 0,58 | cabe igual |
| `Low` | 0,144 / 0,276 / 0,428 / 0,78 | cabe igual: `Low` ahorra dibujo, no código |

- **El p99 se pasa:** uno de cada cien fotogramas tarda más de 0,3 ms.
- **Sin nadie entrenando** salió 0,186 de media, pero con el PC más cargado (fotograma de 22,2 ms, contra 13 a 16 en las otras): no
  sirve para comparar.
- **Se dibujan seis de las ocho:** las parcelas 1 y 8 quedan a más de `World.PenViewDistance` (120 studs). Son 100 piezas, 16 emisores
  (14 encendidos), 2 luces encendidas y 130 instancias en total.
- **Triángulos:** 7.232 por caminadora, según su `model.json`. Unos 43.400 las seis; serían 57.900 las ocho.
- **Memoria:** el montón de Luau de todo el cliente, 10,3 MB. La parte de `TreadmillView` no se pudo separar.
- **De lejos, menos:** a más de 70 studs la caminadora se queda quieta, sin sombra y sin efectos; a más de 120 no se dibuja.

**Dibujarlas.** A las 00:59, con la ventana a la vista (1438 × 823, calidad 4 en el menú del juego, otro Studio abierto), en el juego sin
reloj. Cuatro caminadoras de nivel 10 en marcha a la vista, quitadas y puestas tres veces seguidas, 5 s cada vez, con la cámara quieta:

| | Fotograma en las tres (ms) | Llamadas | Triángulos |
| --- | --- | --- | --- |
| Con las cuatro | 9,96 / 9,51 / 9,67 | 99 | 371.940 |
| Sin ellas | 10,61 / 9,24 / 12,80 | 85 | 343.235 |

Cada una suma unos 7.200 triángulos y de 3 a 4 llamadas. En el tiempo del fotograma no se distingue del ruido. No es un teléfono ni se midieron
las sombras de calidad alta.

### Spec 005: las posturas de ocho jugadores (R005-T018)

Medido el 2026-12-24 a las 01:37 en Studio, sobre `eb498a5`, en la copia con reloj (`lune run tools/clocked`). Ocho cuerpos de laboratorio, cuatro R15 y
cuatro R6: cuatro entrenan, dos tiran de una carreta y dos llevan una bestia pesada, todos a menos de 70 studs de la cámara. Los mueve una segunda copia
de `Controllers/Poses`, porque en Studio no hay ocho jugadores. PC con otro Studio jugando, procesador al 68 % (i5-12500H). La ventana no se
miró: esto es lo que tarda nuestro código, no lo que cuesta dibujar. Tres pasadas de 12 s, en milisegundos por fotograma:

| Pasada | Fotograma (media) | `Poses`, hacerlas: media / p95 / p99 / máx. | `PosesWrite`, escribirlas: media / p95 / p99 / máx. |
| --- | --- | --- | --- |
| 1 | 10,1 | 0,171 / 0,277 / 0,382 / 0,63 | 0,097 / 0,211 / 0,259 / 0,43 |
| 2 | 9,7 | 0,160 / 0,272 / 0,366 / 0,54 | 0,087 / 0,193 / 0,227 / 0,29 |
| 3 | 10,1 | 0,169 / 0,282 / 0,393 / 0,57 | 0,094 / 0,202 / 0,238 / 0,46 |

- **En total, unos 0,26 ms por fotograma** a 100 fotogramas por segundo.
- **Escribir va por paso de la simulación, no por fotograma:** son 60 pasos por segundo, así que aquí tocan 4,8 cuerpos por fotograma, a unos 18 µs cada
  uno. A 60 fotogramas por segundo serían los ocho, unos 0,15 ms, y el total, unos 0,31 ms. Esto último es cálculo, no medida.
- **Las dos formas de medir coinciden:** `os.clock` por fuera de `Rig.write` da 0,090, 0,081 y 0,088 ms.
- **Ningún paso falló.** Antes, en esta copia, `PosesWrite` fallaba en todos: el motor rechaza `GetService` dentro de `BindToSimulation`, y el
  reloj lo pedía en cada etiqueta (`0a8feda`).
- **Falta un teléfono.**

### Tanda 1: lo que gasta nuestro código, sin pintar (R007-Q1-T4)

Medido el 2026-12-24 de 22:07 a 22:17 en Studio, sobre `69b2f424`, en la copia con reloj (`lune run tools/clocked`), un jugador, sin otro
Studio y con Blender parado. **Al empezar, la pantalla del PC estaba bloqueada y Studio no pintaba:** a las 22:05 la vista medía 1 × 1. Se desbloqueó
durante la medida, sin que se sepa cuándo, y la vista no se volvió a mirar. Por eso aquí no hay fotogramas, llamadas de dibujo ni memoria de
teléfono: solo lo que tarda nuestro código. Para que corriera, en la copia se cambió `frame = RunService.PreRender` por
`RunService.Heartbeat` en `Main.client.luau`; de ahí cuelgan los bucles del cliente. Un bucle de espera dejó el ritmo en unos 100
fotogramas por segundo, el de las tablas de arriba. El perfil de energía era `Dev`, que recorta el
procesador y la gráfica: con `CS2` estos números pueden bajar.

**Se descartan cuatro tomas,** de 22:08 a 22:10: otra sesión estaba haciendo capturas del escritorio y ocultó Studio unos momentos. Entre ellas, la única en `Low`.

**No compares esta tabla con las de arriba:** aquellas se midieron pintando, con la ventana a la vista.

Milisegundos por fotograma, de 7 a 20 s cada toma. Donde hay dos números son la toma más baja y la más alta:

| Qué | Etiqueta | Media | p95 | Presupuesto (0,3) |
| --- | --- | --- | --- | --- |
| Siete bestias salvajes, desde cualquier sitio | `WildBeastView` | 0,41 a 0,44 | 0,47 a 0,56 | no cabía; **ya recortado** |
| Corrales llenos, una de cada seis mutada | `BeastView` | 0,22 a 0,31 | 0,32 a 0,45 | justo |
| Corrales llenos, todas mutadas | `BeastView` | 0,35 a 0,36 | 0,48 a 0,52 | **no cabe** |
| Corrales llenos, ninguna mutada | `BeastView` | 0,30 a 0,35 | 0,44 a 0,52 | **no cabe** |
| Qué piezas del mapa se ven | `MapReach` | 0,29 a 0,31 | 0,34 a 0,43 | en el límite |
| Corrales llenos, `High` | `PenView` | 0,16 a 0,24 | 0,97 a 1,16 | cabe de media |
| Todas mutadas, `High` | `Effects` | 0,12 a 0,13 | 0,17 a 0,20 | cabe |
| Ninguna mutada, `High` | `Effects` | 0,06 a 0,07 | 0,08 a 0,12 | cabe |
| Tormenta de `Canyon`, a 100 por segundo | `WeatherView` | 0,012 | 0,069 | cabe (su límite es 0,1) |
| Tormenta de `Canyon`, a 60 por segundo | `WeatherView` | 0,018 | 0,071 | cabe |
| Una mascota detrás de su dueño | `CompanionView` | 0,012 | 0,018 | cabe |
| Toro despierto de noche, tres nacimientos seguidos | `GiantView` | 0,08 | 0,19 | cabe |
| `Frost` | `SceneryView` | 0,13 | 0,77 | cabe de media |

- **`WildBeastView` ya está recortado** (`b791fc23`, J4; los números, en la sección siguiente). Lo de esta tabla es de antes: colocaba las siete bestias
  salvajes (190 piezas) en todos los fotogramas, también las que estaban a mil studs.
- **Lo que queda por recortar aquí: `MapReach`.** Mira un número fijo de piezas por fotograma: con menos, gasta menos y el mapa tarda algo más en aparecer.
- **Las auras cuestan unos 0,06 ms** (`Effects`, todas mutadas contra ninguna). J4 midió de 0,16 a 0,17 en total; aquí, 0,13.
- **`BeastView` subió durante la partida,** de 0,22 al principio a unos 0,32, con mutadas o sin ellas: el efecto de las mutadas en ella no se puede
  separar de esa subida. No es de rehacer los corrales: tras seis veces seguidas siguió en 0,30. La causa queda sin aislar.
- **Desde esta cámara se dibujan cinco corrales de los ocho** (150 bestias): los demás quedan a más de `World.PenViewDistance`. Se contó en las últimas
  tomas; en las primeras, no.
- **El peor de `PenView`** fue de 14,4 ms, una vez, durante la escena de noche con Toro.

**El tirón de 185 ms no se ha reproducido.** La misma escena (noche, Toro y tres nacimientos) no dio ningún hueco de más de 45 ms, pero no consta que
Studio estuviera pintando: no descarta que venga de dibujar. Los huecos de 45 a 270 ms que sí hubo cayeron en las tomas descartadas, a la hora de aquellas
capturas del escritorio, y no cuentan. Fuera de ellas solo hubo uno, de 47 ms, entre un fotograma y otro.

Lo que faltaba con pantalla se midió esa misma noche y está en la sección siguiente.

### Tanda 1: con pantalla (R007-Q1-T4)

Medido el 2026-12-24 de 23:05 a 23:13 en Studio, sobre `a69cd140`, en la copia con reloj, un jugador, sin otro Studio, con Blender parado y sin nadie
usando el PC. Ventana a la vista detrás de otras, vista de 1218 × 791, calidad 21. **Perfil de energía `Dev`,** que limita la gráfica a unos 890 MHz: con el
perfil normal los fotogramas serían más cortos. Es este PC, no un teléfono. Una toma por fila, salvo el tirón.

**La plaza,** con la cámara de las escenas 2 y 4. Cada corral lleva 30 bestias y el aspecto de un número distinto de renacimientos. Desde ahí se
dibujan cinco de los ocho; los otros tres quedan a más de `World.PenViewDistance`:

| Corrales | Detalle | FPS | Media / p95 / máx. (ms) | Llamadas | Triángulos | `BeastView` / `PenView` / `Effects` |
| --- | --- | --- | --- | --- | --- | --- |
| Sin llenar | `High` | 93 | 10,8 / 12,3 / 13,8 | 18 | 65.818 | 0,08 / < 0,05 / < 0,05 |
| Ninguna mutada | `High` | 80 | 12,4 / 14,8 / 18,1 | 79 | 104.105 | 0,30 / 0,27 / 0,05 |
| Una de cada seis mutada | `High` | 77 | 12,9 / 15,1 / 17,3 | 160 | 103.940 | 0,25 / 0,27 / 0,11 |
| Todas mutadas | `High` | 74 | 13,4 / 15,8 / 19,7 | 169 | 106.223 | 0,32 / 0,28 / 0,12 |
| Una de cada seis mutada | `Low` | 100 | 10,0 / 11,7 / 14,7 | 64 | 89.586 | 0,16 / 0,09 / 0,06 |
| Todas mutadas | `Low` | 100 | 10,0 / 11,7 / 14,5 | 47 | 89.150 | 0,18 / 0,08 / 0,06 |

- **Ningún fotograma pasó de 33 ms** en las seis filas.
- **Las mutadas doblan las llamadas de dibujo en `High`,** de 79 a 160 o 169, y suman de 0,5 a 1 ms al fotograma. Basta con una de cada seis.
- **`Low` ahorra unos 3 ms** con los corrales llenos.

**Los biomas,** en `High`:

| Escena | FPS | Media / p95 / máx. (ms) | Llamadas | `WildBeastView` | Otras |
| --- | --- | --- | --- | --- | --- |
| `Canyon` con tormenta | 77 | 12,9 / 14,7 / 16,5 | 78 | 0,52 | `WeatherView` 0,019; `CompanionView` 0,013 |
| `Canyon` sin tormenta | 79 | 12,6 / 14,4 / 16,7 | 87 | 0,52 | — |
| `Meadow`, andando 14 s sin carga | 74 | 13,5 / 15,5 / 17,9 | 108 | 0,51 | `BeastView` 0,26 |

**Qué se pasaba de 0,3 ms.** `WildBeastView`, 0,52, en estas filas. Siguen `MapReach`, de 0,30 a 0,32 en todas las tomas, y `BeastView`, 0,32 con todas
mutadas. El clima, la mascota y las auras caben. `Carry` se mide aparte, en la sección siguiente.

**Ya recortado: no lo recortes otra vez.** `b791fc23` (J4, unido en `e69ecf1e`) es posterior a esta medida. Las bestias salvajes solo se mueven cerca de la
cámara. J4 midió solo el código, en otro turno y con la pantalla bloqueada; con dibujo no se ha repetido:

| `WildBeastView`, media en ms | Antes | Con `b791fc23` |
| --- | --- | --- |
| Plaza | 0,47 | 0,008 |
| `Canyon`, junto a una | lo mismo | 0,06 |
| En medio de `Volcano` | lo mismo | 0,12 a 0,14 |

El reparto está en `specs/007-tanda-1/j4-espectaculo.md`.

**El tirón de 185 ms no se ha reproducido.** Noche, Toro y tres nacimientos, dos rondas de 33 s mirando a `Meadow`, la primera sin haber visto nada de
eso en la partida. El peor fotograma fue de 42,5 ms, una vez, en la primera ronda y sin código nuestro del cliente detrás; en la segunda, 25,7. La causa del original no
se conoce; ocurrió una vez, con otras sesiones trabajando en el PC.

**Teléfono barato simulado:** `samsung_galaxy_a06`, 2 GB con carga alta, vista de 705 × 338, calidad 4, efectos en `Low`, corrales llenos y 10 s en cada sitio
antes de medir. Imita la pantalla, la calidad y cuánto mapa se guarda; **no imita el procesador ni la gráfica**, así que sus fotogramas no dicen cómo va:

| Sitio | Memoria de Luau del cliente | Texturas | Mallas | Llamadas | Triángulos |
| --- | --- | --- | --- | --- | --- |
| Plaza | 6,7 MB | 64 MB | 37 MB | 93 | 184.727 |
| `Meadow` | 6,7 MB | 64 MB | 36 MB | 51 | 224.633 |
| `Volcano` | 6,7 MB | 74 MB | 36 MB | 50 | 70.839 |
| Plaza, de vuelta | 6,7 MB | 74 MB | 36 MB | 92 | 110.929 |

Texturas y mallas las cuenta todo el proceso de Studio, no solo el juego. El proceso entero pasó de 2.949 a 2.988 MB en el recorrido. Es muy corto para
hablar de fugas.

**Sigue sin medir:** un teléfono de verdad (la lista está al final de este archivo), el fotograma con seis bestias a bordo, la plaza de noche y el perfil normal del PC.

### Tanda 1: `Carry` antes y después (R007-A1)

Medido el 2026-12-24 de 22:56 a 23:04 en Studio, un turno seguido, sin otro Studio y con Blender en marcha: `ahora`, `tanda` y `antes`, en ese orden, dos vueltas de
8 s por escena. Copias con reloj, los bucles en `Heartbeat`, unos 95 fotogramas por segundo, vista de 775 × 682. `antes` es `d2cf15d6`; `tanda`, `5a298b84`; `ahora`, `c7141960`.
Las bestias son de prueba, solo en el cliente, de las veinte especies, y todas van en una carreta que no para de moverse: 48 son las de ocho carretas de seis. Es este PC, no un teléfono.

Milisegundos por fotograma, media de cada vuelta:

| Escena | Parte | `antes` | `tanda` | `ahora` |
| --- | --- | --- | --- | --- |
| 8 dormidas | `Carry` entera | 0,33 / 0,37 | 0,33 / 0,38 | 0,34 / 0,38 |
| | calcular el sitio | 0,013 / 0,013 | 0,035 / 0,039 | 0,025 / 0,025 |
| 48 dormidas | `Carry` entera | 1,81 / descartada | 1,90 / 2,02 | 1,88 / 1,99 |
| | calcular el sitio | 0,063 / descartada | 0,167 / 0,170 | 0,109 / 0,111 |
| 48 inquietas a la vez | `Carry` entera | 1,72 / 1,90 | 2,41 / 2,56 | 2,19 / 2,44 |
| | calcular el sitio | 0,062 / 0,071 | 0,550 / 0,572 | 0,461 / 0,473 |
| 60 dormidas en el mundo | `sleepingNear`, todas las llamadas | 0,024 / 0,027 | 0,041 / descartada | 0,020 / 0,021 |
| | su p99 | 0,59 / 0,66 | 0,93 / descartada | 0,47 / 0,47 |

- **La tanda puso 0,10 ms con 48 dormidas, 0,49 con 48 inquietas y 0,02 con ocho,** en calcular el sitio. Ahora son 0,05, 0,40 y 0,01.
- **`Carry` no cabe en los 0,3 ms, y tampoco cabía antes.** Con 48 dormidas, unos nueve décimos se van en `Model:PivotTo`, que mueve 956 piezas: de 1,67 a 1,81 ms en las tres
  versiones. Con ocho, de 0,28 a 0,34. Quitar lecturas no lo arregla: hay que mover menos piezas. Está hecho después, en la tabla siguiente.
- **Lo que queda de la inquietud** es mover la cara y las orejas de las de bloques. Las 48 empezaron a la vez y mueven la oreja a la vez: p95 de 1,4 a 1,6 ms. En una partida no coincidirán así.
- **Se descartan dos tomas** en las que el PC se frenó: la segunda de 48 dormidas de `antes` (`Carry` 3,05, p95 6,02) y la segunda de 60 en el mundo de `tanda` (0,081, p99 2,49).
- A las 22:45 el PC iba el doble de lento: 3,73 ms con 48 dormidas en `tanda` y 4,32 en `antes`. No compares tomas de turnos distintos.
- La memoria que ahorra el tope de la reserva de los corrales no se ha medido.

### `Carry` con menos piezas (R007-A1)

Medido el 2026-12-24 de 23:39 a 23:46 en Studio, con copias hechas igual que las de la tabla anterior, dos vueltas de 7 s, sin otro Studio y con dos Blender en marcha: el PC iba más lento que en esa
tabla, así que no se comparan entre ellas. Todo con el perfil de energía `Dev`: el PC pasó a `CS2` a las 23:46:29, ya acabadas las tomas. `Antes` es `a9a327e9`; `ahora`, `24f0d78f`. Milisegundos por fotograma, media de cada vuelta y, entre paréntesis, p95:

| Escena, todas cerca de la cámara | Antes | Ahora | Meta |
| --- | --- | --- | --- |
| 8 dormidas, de bloques | 0,41 (0,62) / 0,48 (0,68) | 0,23 (0,33) / 0,29 (0,44) | 0,3: cabe de media |
| 48 dormidas, de bloques | 2,71 (3,81) / 2,84 (3,99) | 1,21 (1,64) / 1,50 (2,18) | 1: **no cabe** |
| 48 inquietas a la vez, de bloques | 3,11 (5,40) / 3,31 (5,60) | 1,20 (1,67) / 1,20 (1,81) | 1: **no cabe** |
| 8 dormidas, de las veinte especies | 0,45 (0,72) / 0,50 (0,77) | 0,23 (0,33) / 0,24 (0,36) | 0,3: cabe de media |
| 48 dormidas, de las veinte especies | 2,85 (4,20) / 2,61 (3,52) | 1,18 (1,66) / 1,26 (1,82) | 1: **no cabe** |

- **Lo que cuesta una bestia,** en un banco aparte ese mismo rato: de bloques, 80 µs con `PivotTo` y 24 soldada a un eje que no se ve; con malla, 70 con `PivotTo` y 30 si solo se escriben la raíz y lo visible.
- **Una sola `BulkMoveTo` con todas las piezas apenas ayuda:** 2,4 a 2,6 ms frente a 2,9 con las mismas 36 bestias. Lo caro es cada pieza que se mueve, no la llamada. Soldadas, el motor sigue pagando
  por las que arrastra, unos 22 µs por bestia de unas veinte piezas: de ahí no se baja sin dibujarlas con menos piezas.
- **El gasto no se ha escondido en otra parte:** con 48, el fotograma entero crece de 0,6 a 0,8 ms sobre el mismo sitio sin bestias (12,1 y 12,3 ms), y los picos son los mismos (p99, 19 y 20 ms).
- **Las tranquilas de otros a más de 120 studs** van una de cada dos veces. No está medido: en Studio solo hay un jugador, y las suyas van siempre en todos los fotogramas.
- **Nada se descuelga:** 816 fotogramas de una carreta girando con seis bestias. Las tranquilas no se separan de su asiento y ninguna pieza se sale más de 0,04 studs, lo que mueve la respiración.
- Falta un teléfono.

### El pijama del primer renacimiento (R012-AL)

Medido el 2026-12-25 en Studio, en PC y con la ventana a la vista, con `tests/perf/pajamas.luau`: ocho cuerpos R15 que van y vienen a 18 studs.

| | Sin pijama | Con pijama |
|---|---|---|
| `PajamasView`, media por fotograma | 0,011 ms | 0,057 ms |
| `PajamasView`, p95 y peor fotograma | 0,016 y 0,04 ms | 0,07 y 0,207 ms |
| Llamadas de dibujo | 128 | 136 |
| Triángulos | 300.037 | 321.861 |

Vestir a los ocho en el mismo fotograma tarda 2,8 ms, una sola vez. Falta el teléfono de verdad.

## Con un teléfono de verdad: qué mirar

Todo lo de arriba sale de un PC. Esta es la lista para el día que haya un teléfono, a ser posible un Android barato. Hace falta la versión nueva publicada en el lugar de
pruebas, que solo se publica cuando el usuario lo pide. En la plaza hay botones de prueba para traer la noche, una estrella, una bestia mutada o el Gigante sin esperarlos.

**Antes de empezar:** apunta el modelo, la batería y si está cargando, que calienta. Menú de Roblox → Settings → `Performance Stats`, para ver los fotogramas
por segundo. En `Settings` del juego, `Beast effects` en `High`: con `Auto` cambiaría solo a mitad de la prueba.

**Los fotogramas** (30 s en cada sitio; apunta los FPS y el peor tirón). Bueno es 30 o más, sin ningún parón que se note:

- [ ] En la plaza, entre los corrales 4 y 5, de día y con la noche encima.
- [ ] Andando por `Meadow`, sin nada y con la carreta llena.
- [ ] En `Canyon` con la tormenta de arena, y en `Volcano`, donde hay más bestias salvajes.
- [ ] Al despertar el Gigante y al nacer una bestia mutada: ¿se para el juego un momento? La primera vez es la que cuenta.
- [ ] Al vender una bestia con el corral lleno, y al abrir `Pen`.
- [ ] Las dos primeras otra vez con `Beast effects` en `Low`: en el PC ahorra unos 3 ms.

**La memoria y el calor:**

- [ ] Consola de desarrollo → Memory: `LuaHeap` a los 2 y a los 10 minutos. No debe crecer sin parar.
- [ ] Diez minutos seguidos: ¿se calienta, bajan los FPS o se cierra el juego?

**Lo que hay que ver con los ojos:**

- [ ] De noche, ¿se ve el camino, con la pantalla a medio brillo?
- [ ] En las tormentas de los cinco biomas, ¿se distinguen los baches y las bestias?
- [ ] El reloj de la noche, el aviso de la estrella, la barra del Gigante y los botones: ¿se leen, y ninguno tapa a otro ni queda bajo la muesca?
- [ ] La mascota y la carreta: ¿tapan al personaje?
- [ ] Los corrales de los vecinos, desde la plaza: ¿las bestias se mueven a saltos?
- [ ] Una bestia salvaje a lo lejos (más de 300 studs) se queda quieta a propósito: ¿se nota?
- [ ] Las texturas propias: ¿se ven nítidas o borrosas?

**Con más gente,** cuando se pueda: ocho jugadores volviendo de `Canyon` a la vez (E11). En Studio los otros siete se fingían.

Los pasos con detalle y la tabla para apuntar los resultados están en «El teléfono (E11)», más arriba. Lo que no es rendimiento (chat, mala cobertura, un niño sin ayuda) está en
[lanzamiento.md](lanzamiento.md).
