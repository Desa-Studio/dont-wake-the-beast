# Decisiones de la spec 003 · Mapa vóxel

## Del usuario (2026-12-22)

| Decisión | Regla | Origen |
|---|---|---|
| D01 | El mapa es vóxel, no low poly. | «Low Poly no, debe ser Voxel» |
| D02 | Solo la base (corrales y plaza) es ancha; las etapas son más estrechas y van centradas. | «quedaría como un rectángulo y después de un rectángulo siguen cuadrados centrados» |
| D03 | Etapas largas: 200 × 400 cada una, frente a la opción de cuadrados de 240 × 240. | «La forma número 1, es decir, largas» |
| D04 | Muy detallado y con muchos elementos; ninguna etapa plana ni vacía. | «quiero que el diseño del mapa sea muy detallado» |
| D05 | Cubos medianos con tacos. | Eligió la muestra D entre cuatro |
| D06 | El suelo de juego es llano y muy vestido; el relieve va a los lados. | Eligió entre tres opciones |
| D07 | Tema: tierra de bestias gigantes. | Eligió entre cuatro temas |
| D08 | La plaza lleva exhibición de carros y mercado, sin estatua ni jardines como piezas propias. | Eligió dos de cuatro |
| D17 | Un poco menos de elementos en las etapas que en el primer concepto. | «disminuir un poco, no tanto, pero sí un poco, la carga de elementos» |
| D18 | Cada zona tiene su propio gigante y su propio esqueleto. | «todas tienen el mismo animal grande y los mismos calaveras o esqueletos» |

## Del constructor, aprobadas con la spec el 2026-12-22

| Decisión | Regla | Motivo |
|---|---|---|
| D09 | Campo de 152 y margen de 24 a cada lado, donde no duermen bestias. | Permite piezas grandes sin esconder ninguna bestia |
| D10 | Barro 7 en Swamp y 4 en Canyon, 10 rocas y 2 bestias salvajes con recorrido de 70. | Un viaje recto cruza tantos obstáculos como hoy |
| D11 | Un portón de hueso o roca por etapa, distinto en cada una; la barrera actual llena el arco. | Marca el cambio de zona sin tocar la regla de D78 (spec 001) |
| D12 | Gigantes: tortuga (base), toro (Meadow), cocodrilo (Swamp), dragón (Canyon). Esqueletos: mamut, serpiente, reptil de tres cuernos y garra. | Cuenta el tema y da una referencia visible desde lejos |
| D13 | Cada etapa tiene su luz, que cambia solo para quien la cruza. | Las distingue sin gastar piezas |
| D14 | Piezas modeladas por código, subidas a Roblox y colocadas por el juego. | Detalle sin miles de bloques |
| D15 | Las bestias siguen en low poly. | El usuario pidió vóxel para el mapa y no habló de las bestias |
| D16 | Las piezas sólidas tienen sitio fijo y lo que sale de la semilla las evita. | Nada aparece dentro de una pieza |
| D19 | Los elementos bajan entre un cuarto y un tercio y se deja un tramo tranquilo entre piezas grandes. | Concreta D17 |
| D20 | Una pieza con tacos no cambia de tamaño: las variantes de tamaño son modelos aparte. Solo los árboles de la ladera varían un 15 %. Concreta las reglas 1 y 7 de las piezas. | Escalar una pieza descuadra sus tacos con los del suelo |
| D21 | Lo sólido del decorado usa el grupo `Furniture`: un personaje lo rodea y un carro lo atraviesa. | Un carro no puede quedarse enganchado (M03); es la regla de la caminadora |
| D22 | El generador de piezas vive en `mapgen/`, aparte de `creatures/`, y reutiliza su `gen/blender.py`. | Las criaturas son low poly sin textura; el mapa, vóxel con tacos |
| D23 | Para una bestia suelta, el terreno a los lados de las etapas cuenta como una roca. | `LooseRules` ya rebota en las rocas y no hace falta otra regla |

## Permisos

| Decisión | Regla | Origen |
|---|---|---|
| D24 | Permiso permanente dentro de la spec 003 para subir a Roblox: las piezas de la prueba P1 y, después, cada grupo de piezas cuyo aspecto haya aprobado el usuario. Push, merge y PR siguen esperando a que los pida. | «Las que apruebe», 2026-12-22 |
