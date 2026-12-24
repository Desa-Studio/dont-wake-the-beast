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

## Del constructor, al planificar la base (2026-12-22)

| Decisión | Regla | Motivo |
|---|---|---|
| D25 | El tono que cambia de un cubo a otro va en la textura, no en el color de los vértices. La textura tiene dos mitades: tacos para las caras de arriba y cubos lisos con su borde para las demás. | Con un tono por cubo la tortuga cuesta 50.578 triángulos y con uno por zona, 29.808; y en P1 los costados salían lisos, sin que se notaran los cubos |
| D26 | Techos: 1.500 triángulos por pieza pequeña, 4.000 por árbol, roca o corral, y 20.000 por gigante, portón o ladera, en una sola malla. Se mantienen los 250.000 a la vista. | Lo medido: los portones del concepto cuestan entre 11.000 y 20.000 |
| D27 | De un gigante o una ladera solo se modela lo que se puede ver desde el mapa. | La mitad de atrás de la tortuga no la ve nadie |
| D28 | Las laderas y el suelo de la plaza son piezas modeladas, no bloques. | Las terrazas con bosque son lo que más pesa en el parecido con las imágenes aprobadas |
| D29 | Cada lámina y cada captura del juego se enseña al lado de su imagen de concepto y desde la misma cámara. | El usuario juzga por el parecido: «¿Por qué no se ve igual que en las imágenes que diseñaste?» |
| D30 | R003-T036 coloca las laderas y el bosque de la base. | Faltaba en el plan |

## Permisos

| Decisión | Regla | Origen |
|---|---|---|
| D24 | Permiso permanente dentro de la spec 003 para subir a Roblox: las piezas de la prueba P1 y, después, cada grupo de piezas cuyo aspecto haya aprobado el usuario. Push, merge y PR siguen esperando a que los pida. | «Las que apruebe», 2026-12-22 |
| D31 | El usuario aprueba el aspecto de las 25 piezas de la base (lámina v05, guardada en `mapgen/approved/base/`) y su subida a Roblox. | «Sí, súbelas», 2026-12-22 |
| D32 | Durante la noche del 2026-12-22 las piezas del mapa se suben sin que el usuario apruebe antes su lámina: las compara con el concepto un subagente limpio. Sustituye la espera de D24. | Encargo del usuario, [noche.md](noche.md) |
| D33 | El mapa pasa de 3 a 5 etapas. Sustituye el no objetivo «Un cuarto bioma». | Encargo del usuario, [noche.md](noche.md) |
| D34 | Push de `r003-mapa-voxel` a `origin` al cerrar cada hito de esa noche, con la puerta en verde. Nada más se publica. | Encargo del usuario, [noche.md](noche.md) |
| D35 | Un bache que cae bajo el pie de un portón, a más de 76 studs del centro, se queda ahí: la piedra lo tapa. Las filas de Meadow no se mueven. | Correrlas 8 studs cambiaba el balance probado de los viajes a Canyon (`Hauls.spec`) y nadie cruza por ahí |
| D36 | El dibujo de las piezas fijas lo hace `LandmarkView`, con una sola lista de sitios que escribe `mapgen` desde la misma escena de la lámina, en lugar de `BaseView` y `BaseLooks`. Lo sólido lo pone el servidor en `World/Solids`. | La lámina aprobada y el juego coinciden por construcción, y las etapas usan lo mismo |
| D37 | La cueva del dragón pasa del fondo de Canyon a su lado oeste, hacia el final, abierta hacia el campo. El muro invisible sigue recto. | Con D33, detrás de Canyon empieza Frost: el fondo ya no es el fin del mapa. Volcano cierra el mapa con el volcán |
| D38 | Frost: oso polar, ballena y arco de hielo. Volcano: salamandra, pterosaurio y portón de basalto. Detalle en la spec. | Propuesta del encargo; no repite gigante, esqueleto ni portón |
| D39 | El agua, el hielo y la lava del suelo van a ras, no medio stud hundidos. | La losa del servidor, que es la que se pisa, taparía el hueco; a ras no hay diferencia entre lo que se ve y lo que se pisa |
| D40 | El camino de cada etapa pasa por el centro de sus dos portones. | Al ir las etapas seguidas, el trazado del concepto saltaba 40 studs en cada portón |
| D41 | Ninguna bestia duerme a menos de 4 studs de algo sólido, ni a menos de 30 por delante o por detrás de un cráneo o de la pieza que cruza el camino; las rocas y las patrullas guardan los mismos 4 studs de lo sólido, y el barro puede tocarlo, pero no meterse debajo. Una misma semilla da otros puntos de sueño que antes de la spec 003. | Regla 3 de las piezas y D16; los puntos salen al azar en cada servidor y ningún perfil los guarda |
| D42 | Lo pequeño del campo (flores, matas, setas) cede el sitio: no se dibuja donde la semilla pone un bache, barro o una roca, y se esconde bajo una bestia. No da sombra. | Nada tapa un obstáculo ni una bestia; ahorra en teléfonos |
| D43 | Los baches son rectángulos de tierra oscura con borde claro, del tamaño exacto de su zona. | Como en el concepto; el óvalo de antes no coincidía con lo que hace tropezar |
| D44 | Frost no tiene barro y sus baches van de 0,78 a 0,88 de su largo, porque la ballena ocupa el centro. | Plan en [plan-s7.md](plan-s7.md) |
| D45 | El barro se dibuja como un charco ovalado sobre su zona rectangular, que se oculta en ese cliente. | Lo que frena es la zona del servidor; el óvalo cabe dentro |
| D46 | Cada etapa tiene su cielo: un degradado con nubes vóxel planas (`mapgen/skies.py`), igual en los cuatro lados. La base usa el de Meadow. Cambia a mitad de la transición de luz. | Con el cielo de Roblox, Swamp y Canyon no se parecían al concepto |
| D47 | Los farolillos no se mecen: son una sola malla con su poste. En su lugar se mueven los gigantes, las mariposas, las partículas, la niebla de Swamp y las auroras. | Partir la malla de cada farol duplicaba las piezas del campo |
| D48 | `Built` dice cuántas partes puso el servidor en la etapa, y el cliente la viste cuando las tiene todas. | Visto jugando: la marca llegaba antes que las rocas y Canyon quedaba sin vestir |
| D50 | Los baches de Canyon pasan de su mitad (0,45 a 0,55 de su largo) a justo detrás de su portón (0,095 a 0,128) y el barro baja de 4 charcos a 3. Sustituye, para Canyon, «conservan su zona» de la spec. | Con el mapa de 200, quien iba sin mejoras traía el carro lleno el 37 % de las veces (400 mapas; la meta de D117 es menos del 25 %): sus dos bestias dormían antes de los baches y volvían sin cruzarlos. Ahora es un 18 %. Con 4 charcos se cruzaba un 22 % más de barro que antes y D10 admite un 20 %. Lo demás que se probó, en `docs/balance.md` |
| D51 | Frost y Volcano son configuración: usan las bestias, los obstáculos, el portón y el panel de siempre, sin otra versión del perfil. Quien tenía Canyon conserva todo y encuentra las dos etapas cerradas. Las salvajes son su `Rare`, con el recorrido de las de Canyon. La Legendary sigue apareciendo en una etapa al azar, ahora entre cinco. | El perfil guarda nombres (D79, D97); lo comprueban `ProfileRulesV6.spec` y `BuyBiome.spec` |
| D52 | Números de Frost y Volcano: 5 y 32 millones para abrirlas (Frost, 5,5 desde J3-D16 de la spec 007), premios de 2 y 10 millones, y las especies de `docs/balance.md`. La barra baja más despacio cuanto más lejos está la etapa. | Simulación de 100 partidas: Frost se abre entre el 5.º y el 6.º renacimiento y Volcano entre el 7.º y el 8.º en todas, y cada renacimiento tarda más que el anterior. El 10.º dura unos 26 min más |
| D53 | `Hauls.spec` mide con 32 mapas las dos partes que dependen de unos segundos (sin mejoras y sin `Calm`) y exige la carga ligera también en Frost y Volcano. El sprint 5 simulado fija sus tres etapas. | Con 4 mapas la suerte movía el resultado; los umbrales no cambian |
| D49 | Cada cliente dibuja solo la etapa donde está y las vecinas, y cada pieza hasta 13 veces su tamaño (7 con los efectos al mínimo). El resto sale del mundo, no se destruye. | Medido en Studio al aparecer: 640.000 triángulos a la vista sin el recorte. Con él, entre 51.000 y 269.000 en once puntos con 12 veces |
| D54 | Las auroras son cortinas de columnas de bloques que ondulan, no un `Beam`. | El `Beam` se veía como un foco plano |
| D55 | La tarjeta de cada bioma enseña una vista real de la etapa. | El icono de antes no decía qué hay detrás del portón; los retratos salen de capturas del juego |
| D56 | La luz del lugar proyecta sombras (`Technology = ShadowMap`); los suelos y lo pequeño del campo no dan sombra, y con los efectos al mínimo no la da nada. Cambia D115 de la spec 001, que fijó `Voxel` por el brillo: con `ShadowMap` el brillo se conserva igual. | Es lo que más separaba el juego del concepto. Cuesta de 3 a 4 ms por fotograma en el PC de trabajo; en un teléfono está sin medir |
| D57 | Cielos nuevos para Canyon (azul violeta sobre arena) y Volcano (violeta sobre naranja). | Los primeros se apartaban del concepto |
| D58 | Las rocas de Volcano son de basalto con ceniza arriba y una veta de brasa. | Las de color óxido parecían pasteles |
| D59 | La exhibición enseña los carros tal como son en el juego. | Lo pide la spec, aunque en el dibujo del concepto salen de otra forma |
| D60 | En todo el mapa es por la mañana (de las 8:36 a las 10:36 según la etapa), con el sol por el este. | Los gigantes del oeste miran al camino: con sol de tarde, el toro, el oso y el dragón quedaban a contraluz |
| D61 | Al unir el mapa con la interfaz, la marca `Risky` despierta menos de lo que prometía: `Marks.spec` pasa de «menos del 40 % llega con todas dormidas» a «menos del 65 %, y 20 puntos menos que `Easy`», medido con 30 mapas. Ningún número del juego cambia. Provisional: es cuestión de balance. | El mapa aprobado, de 200 studs, tiene menos barro y embestidas. `Easy` sigue cumpliendo en las cinco etapas. Cifras en `docs/balance.md` |
| D62 | El rótulo «Your pen» cuelga a 24 studs, por encima del arco del corral. | A 10 studs lo tapaba el letrero nuevo desde la plaza, que es de donde tiene que verse |
| D63 | `Beast effects` llega también al mapa: alcance de las piezas, sombras, aire y auroras, desde el arranque. Comprar una etapa deja de esperar a los 8 s sin respuesta y se puede repetir sin pagar dos veces. | Cada rama tenía su mitad: el ajuste no avisaba a las vistas del mapa y la compra esperaba sin límite |
| D64 | En la nube la suite corre en grupos de 70 archivos, uno detrás de otro, y la puerta falla si un `*.spec.luau` de `tests/` no corre exactamente una vez. En Studio sigue en una sola corrida. Sustituye «las pruebas corren en una sola tarea de Open Cloud por ejecución», de R001-T007. | Una tarea de Open Cloud vive cinco minutos como máximo y la suite entera los pasó con el mapa de cinco etapas. A la vez serían cinco tareas de golpe, todo lo que admite el dueño de la clave en un minuto: dos ramas se estorbarían |
