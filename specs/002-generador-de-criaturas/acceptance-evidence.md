# Evidencia de aceptación · 002-generador-de-criaturas

Una entrada por hito. Cada afirmación lleva la salida real o dice que falta.

## S1 · Pruebas de base

Cierre redactado el 2026-12-13 sobre la rama `r002-s1-pruebas`. Salida del hito según `tasks.md`:
Blender corre en este equipo; un modelo de prueba llega a Roblox y se anima desde el cliente;
presupuesto fijado con medidas.

| Salida | Estado |
| --- | --- |
| Blender corre en este equipo | Hecho (R002-T002): Blender 5.2 sin interfaz dibuja con EEVEE; `gen.blender.run` lo lanza y lo vigila |
| Un modelo de prueba llega a Roblox | Hecho (R002-T003 y R002-T004): recurso `78291615357014`, siete piezas con su nombre, tamaño, color y tacos. Detalle en el [ensayo P2](trials/P2-camino-a-roblox.md) |
| Se anima desde el cliente | Hecho (R002-T005): 120 copias, 600 piezas movidas con `BulkMoveTo`, 1,20 ms por fotograma en el PC |
| Presupuesto fijado con medidas | **A medias.** Medido: las llamadas de dibujo no crecen con las copias (9 con 720 piezas). No medido: el límite de piezas y triángulos, ni nada en un teléfono. Los topes de D67 son de partida y se confirman en S2 |

### Pruebas

`py -m unittest discover -s creatures/tests -t creatures`, el 2026-12-13:

```
Ran 27 tests in 28.870s

OK
```

### Revisión

Una revisión con contexto limpio de `main...r002-s1-pruebas`: ningún hallazgo crítico y cuatro
importantes, corregidos en `c7d1236`:

- Pruebas de geometría que fallan si la malla queda del revés, descolocada o con huecos.
- Prueba de la conversión de ejes completa al exportar.
- Un run de Blender que acaba bien sin escribir su archivo ahora falla, y el plazo agotado tiene
  su prueba.
- D66, D67 y D72 reescritas para decir solo lo medido.

Hallazgos menores sin corregir:

- ~~Una variable `BLENDER_EXE` que apunta a un archivo que no existe se ignora sin avisar.~~
  Corregido el 2026-12-24.
- ~~La salida y los errores de Blender se juntan y pueden perder el orden.~~ Corregido el
  2026-12-24.
- `probe.py` no limpia el `.npz` ni la imagen si Blender falla.
- Un índice de color o de hueso fuera de rango da un error sin contexto. Lo cubre R002-T008.
- `Mesh.normals` no se usa al exportar; los vértices no se sueldan.

### Pendiente

- Repetir la medición en un teléfono real.
- Aclarar si `MeshPart.Color` actúa sobre una pieza con textura (D72).
- Comprobar que el juego de pruebas, que es de usuario, carga mallas del grupo (D71).

## S2 · Meadow Snoozer

Cierre redactado el 2026-12-14. Salida del hito según `tasks.md`: la Snoozer pasa sus tres
puertas; se ve dormida dentro del juego sin pasar de su presupuesto.

| Salida | Estado |
| --- | --- |
| La Snoozer pasa sus tres puertas | Hecho. Bestiario aprobado sin cambios; silueta aprobada en su segunda ronda (v04); color y animaciones aprobados a la primera (v05) |
| Se ve dormida dentro del juego | Hecho en Studio, con una copia local del juego: 5 bestias de la especie dibujadas como criatura y 17 con bloques; dormida en ovillo, apoyada en el suelo, con las púas brillando y la burbuja |
| Sin pasar de su presupuesto | Dentro de los topes vigentes: 13.734 triángulos de cerca (tope 16.000), 1.852 y 1.920 de lejos (tope 2.500), 9 piezas, 13 colores. **Los topes siguen sin medir en un teléfono** (D91) |

### Rondas con el usuario (D45)

| Puerta | Rondas | Qué pidió |
| --- | --- | --- |
| 1 · Bestiario | 1 | Nada: aprobado tal cual |
| 2 · Silueta | 2 | «Las articulaciones y las patas se ven planas, parece más un mob de Minecraft» y «mayor nivel de detalle, polígonos, voxels» |
| 3 · Color | 1 | Nada: «súbela» |

Las dos correcciones quedaron como reglas en `creatures/rules.md` y como cambios del generador
(rótulas, D90; detalle y topes, D91). Detalle en `creatures/rounds.md`.

### Lo que encontró verla dentro del juego

Dormida se hundía unos 0,26 studs en el suelo: la postura bajaba el cuerpo más de lo que deja la
barriga, y las láminas, sin suelo, no lo enseñaban. Corregido en el generador, con una
comprobación nueva y con un suelo en los GIF (D93). Costó una segunda subida: el recurso bueno es
`74036466992747`; el `78434778794917` queda sin usar (D94).

### Pruebas

- `py -m unittest discover -s creatures/tests -t creatures`: 147 pruebas, `OK`.
- `py -m gen check meadow_common --all`: `meadow_common: no problems`.
- `lune run tools/check` con los datos de la Snoozer: `check: 6 steps passed`, 1.147 pruebas.

### Revisiones

Tres con contexto limpio durante el hito (núcleo de Python, dibujante del cliente y cambios de
las rondas). Lo importante quedó corregido con prueba; los menores sin corregir están en el
registro de la ejecución.

### Pendiente

- Medir en un teléfono real y confirmar o bajar los topes de D91.
- Verla en un servidor publicado: no se publica en staging antes del ensayo D64 de la spec 001.
- Animar la criatura en brazos y en el corral, y dibujar las mutaciones sobre ella (S3).
- Que el servidor use el cuerpo de la ficha (D59): es de la spec 001.
- Animaciones de bípedo, reptante y masa, cuando llegue su primera criatura (D78).

## S3 y S4 · lo hecho hasta el 2026-12-25

Entrada de las tareas que se dan por hechas. No es el cierre de S3 ni el de S4 (R002-T027 y R002-T033), que siguen abiertos.

| Tarea | Prueba |
| --- | --- |
| R002-T022 · Tamaños | El juego los dibuja desde antes: `Sizes.spec` de `BeastView` y de `Carry`. `preview` pinta `sizes.png`: `test_preview.py`, y miradas las láminas de `meadow_common`, `meadow_legendary` y `canyon_legendary`, sin nada cortado ni montado |
| R002-T029 · Formas nuevas | `a4ba8c51`: alas, varias cabezas y tentáculos |
| R002-T030, T031 y T032 · Swamp, Canyon y las Legendary | Aprobadas por el usuario el 2026-12-24 ([rounds.md](../../creatures/rounds.md)), subidas (`8564915c`) y en el juego (`2bd4170e`). Vistas allí: «Q1 miró las 25 en el juego» ([t11-caras.md](../008-tanda-2/t11-caras.md)) |

### Pendiente

- El visto bueno del usuario a los tamaños de la Dandy Dozer y la Thundernap (R002-T023 y R002-T025).
- El ensayo P3 (R002-T026), `plan-s4.md` (R002-T028) y los dos cierres.
