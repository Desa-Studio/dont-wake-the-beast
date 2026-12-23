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
