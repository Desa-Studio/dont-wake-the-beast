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

## Lo que se midió en Studio, solo como referencia

El 2026-12-13, con el build de `d7edc7d` en Studio en escritorio, en una partida de un jugador,
andando 3 s con una bestia en brazos: 41 FPS. En Studio el cliente y el servidor comparten
proceso con el propio Studio, así que la memoria de Luau (869,7 MB) y las instancias (63 635) son
de todo Studio y no sirven como medida del juego. Por eso la fila del sprint 1 sigue pendiente.
