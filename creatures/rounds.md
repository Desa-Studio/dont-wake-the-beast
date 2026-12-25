# Registro de rondas

Una fila por cada corrección del usuario a una criatura. La meta es que cada criatura necesite
menos rondas que la anterior (D45).

- **Puerta:** 1 línea del bestiario, 2 silueta, 3 color.
- **Ronda:** cuántas veces ha visto el usuario esa puerta de esa criatura.
- **Quedó en:** `ficha` si vale solo para esa criatura, o `regla` y su texto en
  [rules.md](rules.md) si vale para todas.

| Criatura | Puerta | Ronda | Fecha | Corrección, con las palabras del usuario | Quedó en |
|---|---|---|---|---|---|
| Meadow Snoozer | 2 | 1 | 2026-12-14 | «Las articulaciones y las patas en general se ven planas, parece más un mob de Minecraft.» | `regla` «Nada de aspecto de mob de Minecraft»; ficha (patas con hombro, codo y garra); generador (rótulas, D90) |
| Meadow Snoozer | 2 | 1 | 2026-12-14 | «Necesitamos mayor nivel de detalle, polígonos, voxels.» | `regla` «Mucho detalle»; ficha (ladrillo de 0,075); comprobación `detail` y topes nuevos (D91) |
| Dandy Dozer | 2 | 1 | 2026-12-14 | «Dormida hacia arriba es muy rara, acurrucado como en la imagen se vería mejor» (foto de un perro acurrucado) | `ficha`: duerme en ovillo, con su propia pose (`sleep_pose`); línea del bestiario cambiada |
| Dandy Dozer | 2 | 2 | 2026-12-14 | «Debe ser tal cual como la foto, ACURRUDA es una posición más natural» | `regla` «Acurrucada es acurrucada de verdad»; ficha (lomo en tres piezas, cola unida a las caderas, patas recogidas debajo); tope de huesos de 8 a 9 (D101) |
| Dandy Dozer | 2 | 3 | 2026-12-14 | «Sí, apruebo» | Silueta v03 aprobada. Para el color, el ovillo pasa al lado derecho, para que la cara se vea en las vistas de revisión |
| Dandy Dozer | 3 | 1 | 2026-12-14 | «Apruebo» | Color y animaciones v04 aprobados; subida como recurso `84456516581840` |
| Dandy Dozer | 3 | 2 | 2026-12-14 | «Sí, baja el brillo» (tras verla en el juego: los penachos se quemaban en blanco y tapaban la cabeza) | `ficha`: `glow_level = 0.7` en los penachos; el juego lo aplica (D103) |
| Dandy Dozer | 3 | 3 | 2026-12-14 | «Que deje de brillar» (tras ver los penachos al 70 %) | `ficha`: `glow_level = 0` en los penachos, que el juego dibuja como el resto del cuerpo; los ojos siguen brillando despierta (D104) |
| Snorehorn | 2 | 1 | 2026-12-19 | «Silueta C, 3mil triangulos pero cambia el diseño del cuerno, se ve raro» (tras pedir una propuesta por estilo de diseño y tres propuestas en low poly) | Pendiente de su elección entre tres cuernos (rinoceronte, ariete, íbice). La silueta C (joroba de bisonte) y el low poly a 3.000 triángulos aún no están en la ficha ni en el generador: cambian D01 y D11 y piden una decisión nueva |
| Snorehorn | 2 | 2 | 2026-12-19 | «2. de ariete» (entre tres cuernos: de rinoceronte, de ariete y de íbice) | Cuerno elegido: nace de la frente, apunta hacia delante y sube en la punta. Irá a la ficha junto con la silueta C cuando el generador haga low poly |
| Snorehorn | 2 | 3 | 2026-12-19 | «Apruebo» | Silueta v05 aprobada, ya en low poly: silueta C, cuerno de ariete, 2.978 de 3.000 triángulos, duerme de bruces |
| Snorehorn | 3 | 1 | 2026-12-19 | «Tenemos que mejorar la manera y animaciones de sleep de las bestias, tienen que verse reales, las que has recomendado hasta el momento no se ven naturales, sino animaciones sin sentido forzadas» | `regla` «Dormir como un animal de verdad», pendiente de que la confirme; pide rediseñar la postura y la animación de dormir en el generador (para todas las bestias). Del color y de las otras animaciones no dijo nada |
| Snorehorn | 3 | 2 | 2026-12-19 | «Usa el animal real» (como referencia de cómo duerme cada bestia) y, entre tres posturas de jabalí y bisonte reales, «1. Sobre el vientre» | Postura elegida: echada sobre el vientre, patas recogidas por sus articulaciones, sobre una cadera, la mandíbula apoyada en el suelo (prueba `trials/P5-dormir`). Llega a la ficha cuando el generador esculpa el cuerpo dormido; la regla «Dormir como un animal de verdad» queda confirmada por sus respuestas |
| Snorehorn | 2 | 4 | 2026-12-21 | «Apruebo» (la postura dormida, sobre el vientre) | Postura dormida v09 aprobada: 0,06 studs de salto de la cabeza al despertar; de pie no cambia. Vuelve a la tercera puerta con su cuerpo dormido |
| Snorehorn | 3 | 3 | 2026-12-21 | «Apruebo» | Color, respiración, despertar y demás animaciones v10 aprobados; falta verla dentro del juego |
| Snorehorn | 3 | 4 | 2026-12-21 | Sin corrección del usuario: el agente vio en el juego que el cuerno se quemaba a amarillo | `ficha`: `glow_level = 0.7` en el cuerno, el naranja de la lámina aprobada; enviado al usuario con capturas del juego. Subida como recurso `89945608247675` |
| Meadow Snoozer | 2 | 2 | 2026-12-22 | «Apruebo la silueta» (en low poly y dormida en ovillo, junto a la foto de un tejón) | Silueta v10 aprobada, con la cola corta: el bestiario pasa de «el hocico bajo la cola» a «junto a la cola». Antes de enseñarla se acortaron las orejas, que dormida parecían cuernos |
| Meadow Snoozer | 3 | 1 | 2026-12-22 | «Sí, apruebo» | Color, respiración, despertar y demás animaciones v11 aprobados; falta verla dentro del juego |
| Meadow Snoozer | 3 | 2 | 2026-12-22 | Sin corrección del usuario: vista en el juego por el agente | `ficha`: `glow_level = 0.7` en la franja (D130). Subida como recurso `111480197177853`; capturas enviadas |
| Thundernap | 3 | 1 | 2026-12-23 | «Sí, apruebo» | Silueta, postura dormida, color y animaciones v02 aprobados de una vez, sobre la lámina en color y los GIF |
| Dandy Dozer | 3 | 4 | 2026-12-23 | «Sí, apruebo» (rehecha en low poly; se le avisó de que los penachos parecen estrellas) | Lámina y animaciones v04 en low poly aprobadas de una vez; sustituyen a la de vóxel (R002-T045) |
| Las cuatro del Meadow | 3 | mutaciones | 2026-12-23 | «Sí, todas» | `Golden`, `Crystal` y `Shadow` de la Snoozer, la Dandy Dozer (v02), la Snorehorn y la Thundernap aprobadas (R002-T021). Se le avisó de que la cresta de la Snoozer dorada sale naranja en la lámina y roja en el juego |
| Las cuatro del Meadow y sus mutaciones | en el juego | 1 | 2026-12-23 | «Sí, todas» | Capturas de dentro del juego dadas por buenas: Thundernap, Dandy Dozer low poly y las doce mutaciones. La melena de la Thundernap se queda como está |
| Las 21 de Swamp, Canyon, Frost, Volcano y las cinco Legendary | 3 | 1 | 2026-12-24 | «Sí, las cuatro. Bestias privadas en Roblox, tráiler B de noche, icono A y main» (a las 23:53, a la sesión que coordina la tanda, que lo recogió como el sí a las 21) | Silueta, postura dormida, color y animaciones aprobados de una vez, sobre las láminas de las 22:06. Las versiones: Swamp `common` v05, `uncommon` v02, `rare` v02, `epic` v03, `legendary` v05; Canyon v05, v02, v04, v03, v04; Frost v05, v02, v03, v01, v04; Volcano v03, v03, v02, v02, v04; Slumberstag v06. Sus 48 mutaciones no entran: se le enseñaron después. Falta verlas dentro del juego |
| Las 16 de Swamp, Canyon, Frost y Volcano que no son Legendary | 3 | mutaciones | 2026-12-25 | «Sí, todas. Subo las 48 privadas: Golden, Crystal y Shadow de cada una» (a las 00:14, a la sesión que coordina la tanda) | `Golden`, `Crystal` y `Shadow` de las 16 aprobadas sobre sus láminas `mutaciones-*.png` y subidas. Falta verlas dentro del juego. Las cinco Legendary no tienen |
