# Rendimiento

Una fila por medición, en el teléfono de referencia y con el lugar de pruebas publicado. La rutina
y las metas iniciales están en el [informe 05](research/05-rendimiento.md); la guía fija las reglas
en su sección «Rendimiento».

Cómo medir en el teléfono: abrir el lugar de pruebas, abrir la consola de desarrollo (en móvil,
desde el menú de Roblox) y leer:

- fotogramas por segundo, 30 s andando sin carga y 30 s andando con una bestia en brazos;
- memoria de Luau (`LuaHeap`, pestaña Memory) a los 2 y a los 10 minutos de partida;
- número de instancias (pestaña Memory o `Stats.InstanceCount`).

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
Las llamadas son sin sombras, que son otras 4.

**Qué cuesta cada etiqueta.** Medias por fotograma en ms, de 1.500 a 1.900 fotogramas por escena, antes y después en el mismo
turno y sin otro Studio abierto (carga del 57 %). Se midieron con un reloj alrededor de cada etiqueta, en una copia del
juego: mientras captura, el MicroProfiler de Studio encarece las que mueven muchas piezas una a una (`WildBeastView` marca
0,35 con él y 0,10 sin él), y cada captura guarda solo unos 20 fotogramas.

| Etiqueta | 2 `High` | 4 `High` | 2 `Low` | 4 `Low` | Presupuesto |
| --- | --- | --- | --- | --- | --- |
| `BeastView` | 0,48 → **0,33** | 0,48 → **0,32** | 0,14 → 0,16 | 0,14 → 0,16 | 0,3: se pasa por 0,03 en `High` |
| `PenView` | 0,53 → **0,28** | 0,53 → **0,27** | 0,26 → 0,17 | 0,27 → 0,17 | cabe |
| `TreadmillView` | — | 0,17 → 0,17 | — | 0,17 → 0,17 | cabe |
| `WildBeastView` | 0,10 → 0,09 | 0,09 → 0,09 | 0,10 → 0,09 | 0,10 → 0,09 | cabe |
| `TutorialView` | 0,09 | 0,09 | 0,09 | 0,09 | cabe |
| `UIMotion` | 0,02 | 0,02 | 0,02 | 0,02 | cabe |
| `Effects` | < 0,01 | 0,01 | < 0,01 | < 0,01 | cabe |

Las demás etiquetas propias, también las del servidor, quedan por debajo de 0,1 ms de media en las cuatro. Con el carro lleno,
`Carry` y `CartView` suman 0,1 a 0,2 con el MicroProfiler. El peor fotograma de `PenView` baja de 7,1 a 3,0 ms.

**Qué rindió cada recorte**, en la escena 2 (`High`), cada uno sobre el anterior:

| Recorte | Etiqueta | Antes | Después |
| --- | --- | --- | --- |
| Posturas guardadas por criatura y clip | `BeastView` | 0,62 | 0,56 |
| Una criatura a más de 30 studs, un fotograma sí y otro no | `BeastView` | 0,56 | 0,37 |
| Los bloques de los corrales, en una sola llamada | `PenView` | 0,59 | 0,52 |
| La pila no se recoloca hasta crecer un 1 %, y de lejos no gira | `PenView` | 0,57 | 0,45 |
| Corrales de 30 a 60 studs, uno de cada tres fotogramas en vez de uno de cada dos | `PenView` | 0,45 | 0,28 |

La última fila compara turnos distintos: parte de la bajada puede ser del PC. Se quitaron tres que no bajaban su medida:
escribir a mano los bucles que juntan las piezas, mover las bestias salvajes en una sola llamada y poner `NearStuds` en 45
(bajaba a 0,16, pero los corrales de al lado se movían cuatro veces por segundo a la vista).

**Memoria (escena 5).** Los diez minutos se apretaron en cinco y medio: diez vueltas de 30 s, abriendo y cerrando los ocho
paneles en cada una. La memoria de los scripts del cliente fue de 8.672 a 8.673 KB entre la primera vuelta y la última, con
78.434 instancias en todas. No crece. Las posturas guardadas ocupan 1,2 MB con las tres especies que ya tienen modelo y dejan
de crecer cuando han salido todas; con las doce serían unos 4,5 MB. El fotograma más largo de cada vuelta, con paneles
abriéndose, fue de 28 a 42 ms: 8 fotogramas de unos 19.000 pasaron de 33.

**Suavidad.** A 30–60 studs, una criatura mueve sus piezas en el 54 % de los fotogramas y ninguna se queda atrás cuando su cuerpo
anda. Un corral a esa distancia avanza 0,13 studs por paso, unos 2 o 3 píxeles.

**El teléfono (E11): `Pendiente`.** Nada de lo anterior dice cómo va en un teléfono. Pasos para medirlo:

1. Publicar la versión en el lugar de pruebas y abrirla en el Android de referencia (R001-T001), con sonido y sin cargar.
2. En `Settings`, poner `Beast effects` en `High`. Con `Auto` bajaría solo a `Low` a mitad de la medida.
3. Andar 30 s por `Meadow`; quedarse 30 s entre los corrales 4 y 5; volver de `Canyon` con el carro lleno. Con ocho jugadores
   si se puede: es lo único que en Studio no se midió.
4. Menú de Roblox → Settings → `Performance Stats`: apuntar los FPS y el peor tiempo de fotograma de cada tramo.
5. Consola de desarrollo → Memory: apuntar `LuaHeap` a los 2 y a los 10 minutos, abriendo cada panel una vez por minuto.
6. Repetir el paso 3 con `Beast effects` en `Low`. Bueno es 30 FPS o más, ningún fotograma de más de 100 ms y memoria plana.

| Fecha | Versión | Teléfono | Detalle | FPS `Meadow` | FPS corrales | FPS vuelta | Peor fotograma | Luau 2 min | Luau 10 min |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Pendiente | — | Pendiente de elegir (R001-T001) | `High` | — | — | — | — | — | — |
| Pendiente | — | Pendiente de elegir (R001-T001) | `Low` | — | — | — | — | — | — |

Para repetir lo de Studio: `tests/perf/full-server.luau` en el servidor, esperar un minuto y `docs/rendimiento-medir.luau` en el
cliente.
