# 002 · Tareas (versión 6)

Contrato autoritativo: [tasks.json](tasks.json). Esta página lo resume para leerlo; si difieren, manda el JSON. Plan de ejecución: [plan.md](plan.md), [plan-s2.md](plan-s2.md), [plan-s3.md](plan-s3.md), [plan-low-poly.md](plan-low-poly.md) y [plan-dormir.md](plan-dormir.md).

## Contrato de ejecución

Una sola línea (A), en orden de número; dentro de un hito, dos tareas sin dependencia entre sí y que no tocan los mismos archivos pueden correr a la vez. Cada hito desde S2 abre con su plan detallado (plan-s<N>.md), escrito con lo que midió el anterior. Permisos permanentes dentro de esta spec (D24): ejecutar Blender y el generador, commits, integrar en main, subir modelos a Roblox y subir el plan a Linear. El aspecto de cada criatura espera la aprobación del usuario en tres puertas (D42). Una criatura hasta aprobar la primera; después, hasta tres en paralelo (D46).

## Hitos

- **S1 · Pruebas de base** (planned, sin fecha (D25)): R002-T001 a R002-T005. Puerta: R002-T005. Salida: Blender corre en este equipo; Un modelo de prueba llega a Roblox y se anima desde el cliente; Presupuesto fijado con medidas.
- **S2 · Meadow Snoozer** (planned, sin fecha (D25)): R002-T006 a R002-T019. Puerta: R002-T019. Salida: La Snoozer pasa sus tres puertas; Se ve dormida dentro del juego sin pasar de su presupuesto.
- **S3 · Las cuatro de Meadow** (planned, sin fecha (D25)): R002-T020 a R002-T027 y R002-T034 a R002-T058. Puerta: R002-T027. Salida: El generador hace low poly y las tres primeras están rehechas en ese estilo; Las cuatro, con mutaciones y tamaños, dentro del juego; Lanzamiento replanificado.
- **S4 · Swamp, Canyon y Legendary** (planned, sin fecha (D25)): R002-T028 a R002-T033. Puerta: R002-T033. Salida: Las once restantes dentro del juego.

## Tareas

### R002-T001 · Plan y registro de la spec 002

- **Hito:** S1 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** nada
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `specs/002-generador-de-criaturas/plan.md`, `specs/002-generador-de-criaturas/tasks.json`, `specs/002-generador-de-criaturas/tasks.md`, `specs/002-generador-de-criaturas/spec.md`, `specs/002-generador-de-criaturas/decisions.md`, `specs/001-lanzamiento/decisions.md`
- **Aceptación:**
  - La spec 002 figura como aprobada y su efecto está anotado en la spec 001 (D83)
  - plan.md tiene los pasos de S1 y las fichas de S2 a S4
  - El plan está en Linear con sus hitos y bloqueos
- **Verificación:** Autorrevisión de writing-plans hecha

### R002-T002 · Blender sin interfaz en este equipo (prueba P1)

- **Hito:** S1 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T001
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/blender.py`, `creatures/gen/bpy_probe.py`, `creatures/tests/test_blender.py`, `creatures/README.md`, `.gitignore`
- **Aceptación:**
  - find_blender usa BLENDER_EXE o la versión más alta instalada, y si falta nombra la variable
  - run ejecuta Blender sin interfaz con --factory-startup y falla si el guion no imprime GEN_OK
  - El guion de prueba pinta una imagen de 256 × 256
  - Un guion que falla no deja archivos de salida
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde

### R002-T003 · Modelo de prueba: de la rejilla al archivo de mallas

- **Hito:** S1 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T002
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/grid.py`, `creatures/gen/mesh.py`, `creatures/gen/stud.py`, `creatures/gen/probe_model.py`, `creatures/gen/bpy_export.py`, `creatures/gen/probe.py`, `creatures/assets/stud_512.png`, `creatures/tests/test_mesh.py`, `creatures/tests/test_probe.py`
- **Aceptación:**
  - mesh.build saca solo caras expuestas y funde las coplanarias del mismo color
  - La malla de un hueso sale cerrada; un hueso sin ladrillos lanza EmptyPiece con su nombre
  - Posiciones en studs y UV sobre una rejilla de tacos continua
  - El modelo de prueba tiene seis piezas dentro de 5.000 triángulos y se exporta a GLB con siete mallas
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde

### R002-T004 · El modelo de prueba llega a Roblox

- **Hito:** S1 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T003
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `specs/002-generador-de-criaturas/trials/P2-camino-a-roblox.md`
- **Aceptación:**
  - probe.glb subido a Roblox y traído a Studio como siete MeshPart con su nombre
  - Anotado si se ven el color de los vértices y la textura de taco, el tamaño en studs y la orientación
  - Identificadores de los recursos y tiempo de moderación anotados
  - Captura enviada al usuario
- **Verificación:** Ensayo P2 escrito con lo observado en Studio

### R002-T005 · Animación desde el cliente y presupuesto medido (prueba P2)

- **Hito:** S1 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T004
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `spikes/creatures/Crowd.client.luau`, `spikes/creatures/README.md`, `specs/002-generador-de-criaturas/trials/P2-camino-a-roblox.md`, `specs/002-generador-de-criaturas/decisions.md`
- **Aceptación:**
  - 120 copias medidas en el Galaxy A06 simulado en tres variantes: piezas, dos niveles y una pieza
  - Presupuesto de piezas y triángulos y distancia de cambio de nivel fijados con medidas
  - Decidido cómo se tiñe una mutación y si las piezas rígidas bastan, con capturas
  - Decisiones anotadas desde D66; límite del simulador anotado
- **Verificación:** Ensayo P2 completo; capturas y tabla enviadas al usuario

### R002-T006 · Plan detallado de S2

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T005
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `specs/002-generador-de-criaturas/plan-s2.md`, `specs/002-generador-de-criaturas/decisions.md`, `specs/002-generador-de-criaturas/tasks.json`, `specs/002-generador-de-criaturas/tasks.md`
- **Aceptación:**
  - plan-s2.md tiene archivos, interfaces y pasos de cada tarea del hito
  - Decisiones D73 a D82 anotadas
  - El plan está en Linear
- **Verificación:** Autorrevisión de writing-plans hecha

### R002-T007 · Bestiario de las 15 especies

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T006
- **Aprobación:** required. El aspecto lo aprueba el usuario en sus puertas (D21, D42); lo demás está autorizado de forma permanente (D24).
- **Alcance:** `specs/002-generador-de-criaturas/bestiario.md`
- **Aceptación:**
  - Una línea por cada una de las 15 especies: qué es, forma de cuerpo, rasgos, qué brilla, cómo duerme y tamaño
  - Los nombres existentes no cambian; los de Canyon y Legendary se proponen
  - Aprobado por el usuario: primera puerta de las quince (D23)
- **Verificación:** Bestiario aprobado por el usuario en el chat

### R002-T008 · Ficha: formato, carga y validación

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T006
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/fiche.py`, `creatures/fichas/meadow_common.toml`, `creatures/tests/test_fiche.py`
- **Aceptación:**
  - La ficha de la Snoozer carga: TOML con volúmenes, huesos, materiales y postura (D75)
  - Un hueso o volumen con espejo se desdobla en izquierdo y derecho
  - Un valor imposible lanza FicheError con la ruta del campo: tamaño 0, hueso desconocido, forma sin sus huesos, más de 16 colores, noveno hueso, tercera pieza que brilla, clave desconocida
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde

### R002-T009 · Esculpido: de volúmenes a ladrillos

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T008
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/sculpt.py`, `creatures/tests/test_sculpt.py`
- **Aceptación:**
  - Los volúmenes se funden con una unión suave y se convierten en ladrillos simétricos
  - Los ladrillos sueltos se eliminan y se cuentan
  - Cada ladrillo sabe su volumen más cercano
  - Con una pose se mueven los volúmenes de cada hueso; con coarse=2 sale el nivel lejano (D76)
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde

### R002-T010 · Color y tacos

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T009
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/paint.py`, `creatures/gen/mesh.py`, `creatures/tests/test_paint.py`, `creatures/tests/test_mesh.py`
- **Aceptación:**
  - Cada ladrillo toma el material de su volumen y el tono de cómo está expuesto: claro arriba, sombra debajo
  - Un volumen de pintura cambia el color sin añadir ladrillos
  - Lo que brilla tiene un solo color; la paleta no pasa de 16
  - Un taco por ladrillo (D74)
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde

### R002-T011 · Huesos y piezas

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T009
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/bones.py`, `creatures/gen/mesh.py`, `creatures/tests/test_bones.py`
- **Aceptación:**
  - Cada ladrillo va al hueso de su volumen más cercano
  - Una pieza por hueso, medida desde su pivote
  - La pieza hija repite una capa de su padre en la articulación (D66)
  - Un hueso sin ladrillos lanza EmptyPiece con su nombre
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde

### R002-T012 · Animaciones

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T011
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/clips.py`, `creatures/tests/test_clips.py`
- **Aceptación:**
  - Seis animaciones como datos, con una clave cada 1/15 s (D77); solo Awake suena una vez
  - Cuatro posturas de dormir distintas; Sleep respira, ronca con burbuja y oculta los ojos
  - El cuadrúpedo anda en diagonales y ningún giro pasa de 75°
  - Una forma de cuerpo sin animaciones todavía se rechaza nombrando el campo (D78)
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde

### R002-T013 · Vista previa: lámina, GIF y retrato

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T010, R002-T012, R002-T014
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/bpy_preview.py`, `creatures/gen/preview.py`, `creatures/gen/sheet.py`, `creatures/tests/test_sheet.py`, `creatures/tests/test_preview.py`
- **Aceptación:**
  - Lámina con seis vistas, figura de escala y medidas; sin contorno (D36)
  - Vuelta completa, un GIF por animación y retrato
  - Modo silueta en gris para la segunda puerta
  - Un render que falla no deja archivos
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde; lámina gris de prueba mirada

### R002-T014 · Comprobaciones y regresión

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T011, R002-T012
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/checks.py`, `creatures/gen/pipeline.py`, `creatures/tests/test_checks.py`
- **Aceptación:**
  - pipeline.build lleva de la ficha a rejilla, piezas, mallas lejanas y animaciones
  - check devuelve cada problema con su cifra y su tope: triángulos, caja, cabeza, ojos, brillo, pies y ladrillos sueltos
  - identity es estable y cambia con un ladrillo; una criatura aprobada que cambia se nombra (D60)
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde

### R002-T015 · Exportación y subida

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T013, R002-T014
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/luau.py`, `creatures/gen/cli.py`, `creatures/gen/__main__.py`, `creatures/gen/bpy_export.py`, `creatures/tests/test_luau.py`, `creatures/tests/test_cli.py`, `src/shared/Types/Creature.luau`, `creatures/README.md`
- **Aceptación:**
  - py -m gen con check, silhouette, preview, export, approve y luau
  - Nada se pinta ni se exporta si check da problemas
  - Cada versión va a su carpeta v<NN>, con la anterior al lado (D43)
  - El módulo de datos generado es Luau estricto, congelado y determinista
  - La subida con el MCP de Studio está escrita en el README (D80)
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde; `lune run tools/check -- --fast` sobre un módulo generado

### R002-T016 · Dibujante de criaturas del cliente

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T015
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `src/client/Controllers/BeastView/CreaturePose.luau`, `src/client/Controllers/BeastView/CreatureTemplates.luau`, `src/client/Controllers/BeastView/CreatureDrawings.luau`, `src/client/Controllers/BeastView/init.luau`, `src/shared/Config/CreatureView.luau`, `src/shared/Config/Creatures/`, `src/client/Main.client.luau`, `src/shared/Types/ClientContext.luau`, `tests/`, `specs/002-generador-de-criaturas/trials/P2-camino-a-roblox.md`
- **Aceptación:**
  - Comprobado en el lugar de pruebas del juego que una malla del grupo carga (D71) y aclarado D72
  - El cliente crea las plantillas de las piezas al arrancar (D84, que cambia D79)
  - Dos niveles de dibujo con cambio a 60 studs y margen; como mucho 40 animadas; un BulkMoveTo por fotograma
  - Fundido de 0,2 s entre animaciones
  - Una especie sin plantillas, o cuya malla falla, se dibuja con bloques y sin errores
  - Una criatura con datos no lleva Zzz (D30)
- **Verificación:** `lune run tools/check` completo; visto en Studio con captura

### R002-T017 · Skill creature-generator

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T015
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `.claude/skills/creature-generator/SKILL.md`, `creatures/rules.md`, `creatures/rounds.md`, `AGENTS.md`
- **Aceptación:**
  - La skill cubre petición, tres puertas, órdenes, revisión de la lámina, subida y correcciones
  - creatures/rules.md con las reglas de aspecto y la lista de lo rechazado
  - creatures/rounds.md registra las rondas por criatura (D45)
  - Puntero en AGENTS.md (D10)
- **Verificación:** Casos de prueba de la skill según superpowers:writing-skills

### R002-T018 · Meadow Snoozer

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T007, R002-T016, R002-T017
- **Aprobación:** required. El aspecto lo aprueba el usuario en sus puertas (D21, D42); lo demás está autorizado de forma permanente (D24).
- **Alcance:** `creatures/fichas/meadow_common.toml`, `creatures/approved/meadow_common/`, `src/shared/Config/Creatures/`, `creatures/rounds.md`
- **Aceptación:**
  - Silueta en gris aprobada por el usuario (segunda puerta), con las articulaciones juzgadas (D66)
  - Versión con color y animaciones aprobada por el usuario (tercera puerta)
  - Subida a Roblox y vista dormida dentro del juego, dentro de los topes de D67
  - Rondas anotadas
- **Verificación:** `lune run tools/check` completo; captura dentro del juego enviada al usuario

### R002-T019 · Cierre de S2

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T018
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `specs/002-generador-de-criaturas/acceptance-evidence.md`
- **Aceptación:**
  - Revisión con contexto limpio hecha y lo importante corregido
  - Puerta completa en main
  - Evidencia de S2 y lo que quede pendiente
- **Verificación:** Entrada de S2 en acceptance-evidence.md

### R002-T020 · Plan detallado de S3

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T019
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `specs/002-generador-de-criaturas/plan-s3.md`, `specs/002-generador-de-criaturas/decisions.md`, `specs/002-generador-de-criaturas/tasks.json`, `specs/002-generador-de-criaturas/tasks.md`
- **Aceptación:**
  - plan-s3.md tiene archivos, interfaces y pasos de cada tarea del hito
  - Decisiones D95 a D99 anotadas
  - El plan está en Linear
- **Verificación:** Autorrevisión de writing-plans hecha

### R002-T021 · Mutaciones

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T020, R002-T041, R002-T054
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/fiche.py`, `creatures/gen/pipeline.py`, `creatures/gen/checks.py`, `creatures/gen/preview.py`, `creatures/gen/sheet.py`, `creatures/gen/luau.py`, `creatures/gen/cli.py`, `src/shared/Types/Creature.luau`, `src/client/Controllers/BeastView/`, `creatures/fichas/meadow_common.toml`, `creatures/approved/meadow_common/`, `tests/`, `creatures/tests/`
- **Aceptación:**
  - Una mutación es una variante de la ficha: materiales sustituidos y volúmenes añadidos, con mallas propias (D96)
  - Añadir mutaciones no cambia la identidad de la criatura base (D97)
  - Cada variante lleva su cuerpo dormido
  - El juego dibuja una bestia mutada con su variante; si no la tiene o no carga, con la criatura base
  - Las tres mutaciones de la Snoozer aprobadas por el usuario, que elige entre mallas propias y el recoloreado plano (D69)
  - Subidas y vistas en el juego
- **Verificación:** `lune run tools/check` completo; mutations.png aprobada por el usuario

### R002-T022 · Tamaños

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T020, R002-T041, R002-T057
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `src/shared/Config/CreatureView.luau`, `src/client/Controllers/BeastView/`, `creatures/gen/preview.py`, `creatures/gen/cli.py`, `tests/`, `creatures/tests/`
- **Aceptación:**
  - El cliente escala el dibujo a 0,8 o 1,25 según el atributo Size de la bestia (D98)
  - La escala vale también para el cuerpo dormido y su respiración
  - Un tamaño desconocido se dibuja normal
  - La vista previa enseña los tres tamaños junto al personaje
- **Verificación:** `lune run tools/check` completo
- **Hecho en R001-T114** (2026-12-22): el dibujo a 0,8 y 1,25 según `Size`, también en el cuerpo dormido, su
  respiración y su burbuja, y un tamaño desconocido dibujado normal, con sus pruebas. Falta la vista previa.

### R002-T023 · Dandy Dozer

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T021, R002-T022
- **Aprobación:** required. El aspecto lo aprueba el usuario en sus puertas (D21, D42); lo demás está autorizado de forma permanente (D24).
- **Alcance:** `creatures/fichas/meadow_uncommon.toml`, `creatures/approved/meadow_uncommon/`, `src/shared/Config/Creatures/`, `creatures/rounds.md`
- **Aceptación:**
  - Silueta aprobada por el usuario (segunda puerta)
  - Color, animaciones, mutaciones y tamaños aprobados (tercera puerta)
  - Subida y dentro del juego, dentro de los topes
  - Rondas anotadas
- **Verificación:** `lune run tools/check` completo; captura dentro del juego enviada al usuario

### R002-T024 · Snorehorn

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T041, R002-T042, R002-T054, R002-T057, R002-T058
- **Aprobación:** required. El aspecto lo aprueba el usuario en sus puertas (D21, D42); lo demás está autorizado de forma permanente (D24).
- **Alcance:** `creatures/fichas/meadow_rare.toml`, `creatures/approved/meadow_rare/`, `src/shared/Config/Creatures/`, `creatures/rounds.md`
- **Aceptación:**
  - Ficha con la silueta C, el cuerno de ariete y 3.000 triángulos como máximo (D107)
  - Silueta aprobada por el usuario (segunda puerta)
  - Ficha con su esqueleto de esculpir y la postura sobre el vientre, como un jabalí (D120)
  - Postura dormida aprobada por el usuario (segunda puerta)
  - Color, respiración y despertar aprobados, con captura dentro del juego (tercera puerta)
  - Subida, con su cuerpo dormido, y dentro del juego, dentro de su techo
  - Rondas anotadas
  - Sus mutaciones y tamaños, con puerta propia en R002-T021 y R002-T022
- **Verificación:** `lune run tools/check` completo; captura dentro del juego enviada al usuario

### R002-T025 · Thundernap

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T021, R002-T022, R002-T041, R002-T054, R002-T057
- **Aprobación:** required. El aspecto lo aprueba el usuario en sus puertas (D21, D42); lo demás está autorizado de forma permanente (D24).
- **Alcance:** `creatures/fichas/meadow_epic.toml`, `creatures/approved/meadow_epic/`, `src/shared/Config/Creatures/`, `creatures/rounds.md`
- **Aceptación:**
  - Nace con su cuerpo dormido: echada sobre el vientre, como un bisonte (D126)
  - Silueta y postura dormida aprobadas por el usuario (segunda puerta)
  - Color, animaciones, mutaciones y tamaños aprobados (tercera puerta)
  - Subida y dentro del juego, dentro de los topes
  - Rondas anotadas
- **Verificación:** `lune run tools/check` completo; captura dentro del juego enviada al usuario

### R002-T026 · Meadow entero en el juego

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T023, R002-T024, R002-T025, R002-T044, R002-T045, R002-T057
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `src/client/Controllers/BeastView/init.luau`, `src/client/Controllers/Carry/Follow.luau`, `src/client/Controllers/PenView/init.luau`, `src/shared/Types/ClientContext.luau`, `tests/`, `specs/002-generador-de-criaturas/trials/P3-meadow-en-el-juego.md`
- **Hecho en R001-T112** (2026-12-22): deja las bestias del corral despiertas, con sus piezas y los clips `Walk` e `Idle` (D99), y
  cambia sus bloques por la criatura cuando llegan sus mallas. Quedan aquí las cuatro especies, las mutaciones y la medida.
- **Aceptación:**
  - En brazos la criatura duerme o se revuelve: `Stir` es el cuerpo dormido respirando más rápido (D122); en el corral está despierta, con sus piezas (D99)
  - Un dibujo entregado deja de animarse al destruirse
  - Medido en Studio con las cuatro especies, mutaciones y tamaños: llamadas de dibujo, triángulos y paso de animación
  - Anotado lo que sigue sin medirse
- **Verificación:** `lune run tools/check` completo; ensayo P3 escrito

### R002-T027 · Cierre de S3

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T026
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `specs/002-generador-de-criaturas/acceptance-evidence.md`, `specs/001-lanzamiento/decisions.md`
- **Aceptación:**
  - Revisión con contexto limpio hecha y lo importante corregido
  - Evidencia de S3 con las rondas de cada criatura
  - Anotado en la spec 001 que el lanzamiento se vuelve a planificar (D25) y qué reglas del juego esperan
- **Verificación:** Entrada de S3 en acceptance-evidence.md

### R002-T028 · Plan detallado de S4

- **Hito:** S4 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T027
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `specs/002-generador-de-criaturas/plan-s4.md`
- **Aceptación:**
  - plan-s4.md tiene archivos, interfaces y pasos de cada tarea del hito
- **Verificación:** Autorrevisión de writing-plans hecha

### R002-T029 · Formas de cuerpo nuevas

- **Hito:** S4 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T028
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/sculpt.py`, `creatures/tests/test_sculpt.py`
- **Aceptación:**
  - Alas, tentáculos y varias cabezas, dentro del presupuesto
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde

### R002-T030 · Las cuatro de Swamp

- **Hito:** S4 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T028
- **Aprobación:** required. El aspecto lo aprueba el usuario en sus puertas (D21, D42); lo demás está autorizado de forma permanente (D24).
- **Alcance:** `creatures/fichas/`, `creatures/approved/`
- **Aceptación:**
  - Mudnapper, Bogsnore, Mossy Mumbler y Gloomgator con sus tres puertas aprobadas
  - Subidas y dentro del juego
- **Verificación:** `lune run tools/check` completo

### R002-T031 · Las cuatro de Canyon

- **Hito:** S4 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T028
- **Aprobación:** required. El aspecto lo aprueba el usuario en sus puertas (D21, D42); lo demás está autorizado de forma permanente (D24).
- **Alcance:** `creatures/fichas/`, `creatures/approved/`
- **Aceptación:**
  - Las cuatro especies de Canyon con sus tres puertas aprobadas
  - Subidas y dentro del juego
- **Verificación:** `lune run tools/check` completo

### R002-T032 · Las tres Legendary

- **Hito:** S4 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T029
- **Aprobación:** required. El aspecto lo aprueba el usuario en sus puertas (D21, D42); lo demás está autorizado de forma permanente (D24).
- **Alcance:** `creatures/fichas/`, `creatures/approved/`
- **Aceptación:**
  - Una Legendary por bioma con sus tres puertas aprobadas
  - Subidas y dentro del juego
- **Verificación:** `lune run tools/check` completo

### R002-T033 · Cierre de S4

- **Hito:** S4 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T030, R002-T031, R002-T032
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `specs/002-generador-de-criaturas/acceptance-evidence.md`
- **Aceptación:**
  - Las quince dentro del juego
  - Registro de rondas por criatura: cada una necesitó menos que la anterior, o se explica por qué no
- **Verificación:** Entrada de S4 en acceptance-evidence.md

### R002-T034 · Plan del cambio a low poly

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T020
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `specs/002-generador-de-criaturas/`, `creatures/rules.md`
- **Aceptación:**
  - spec.md en su versión 3 y decisiones D105 a D115
  - plan-low-poly.md, tasks.json y tasks.md en su versión 5
  - Reglas de aspecto y línea de la Snorehorn al día
  - Hito y tareas en Linear
- **Verificación:** Lo subido a Linear, leído de vuelta

### R002-T035 · Prueba P4: uniones, caras planas y color sin textura

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T034
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `specs/002-generador-de-criaturas/trials/P4-low-poly/`
- **Aceptación:**
  - Cuatro piezas de la Snorehorn reducidas, subidas al laboratorio y giradas en Studio
  - P4-low-poly.md contesta, con capturas: unión limpia en reposo y al girar, caras planas y color sin textura, tiempo de la reducción
  - Si alguna respuesta es «no», se para y se le cuenta al usuario (D115)
- **Verificación:** P4-low-poly.md con sus capturas de Studio

### R002-T036 · La ficha: techo de triángulos, cápsula que se afila y celda calculada

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T035
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/fiche.py`, `creatures/gen/sculpt.py`, `creatures/gen/paint.py`, `creatures/gen/clips.py`, `creatures/tests/`
- **Aceptación:**
  - La ficha lleva `triangles` (500 a 8.000) y una cápsula puede llevar `tip`
  - La celda sale del lado más largo: 128 celdas
  - Un material es un solo color
  - Una ficha del estilo anterior se rechaza nombrando el campo
- **Verificación:** `py -m unittest discover -s tests -t .` desde creatures/, entera en verde

### R002-T037 · Piezas lisas

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T036
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/smooth.py`, `creatures/gen/bones.py`, `creatures/gen/pipeline.py`, `creatures/gen/mesh.py`, `creatures/tests/`
- **Aceptación:**
  - Una malla cerrada por hueso, con el reparto de celdas de hoy
  - Los vértices de fuera quedan sobre la superficie lisa; los de los cortes, donde estaban
  - La criatura entera, dormida y de pie, sale igual
- **Verificación:** `py -m unittest discover -s tests -t .` desde creatures/, entera en verde

### R002-T038 · Reducción con Blender

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T037
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/reduce.py`, `creatures/gen/bpy_reduce.py`, `creatures/tests/`
- **Aceptación:**
  - El techo se reparte por superficie, con un mínimo de 24 triángulos por pieza
  - Cada pieza y la criatura entera quedan en su techo o por debajo
  - Cada triángulo sale con sus vértices, la normal de su cara y un solo color
  - Las mallas reducidas se guardan y se leen iguales
- **Verificación:** `py -m unittest discover -s tests -t .` desde creatures/, entera en verde

### R002-T039 · Comprobaciones e identidad

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T038
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/checks.py`, `creatures/tests/`
- **Aceptación:**
  - Topes nuevos: 8.000 de cerca, 1.000 de lejos y el techo de cada ficha
  - La comprobación de ladrillos desaparece
  - La identidad no mira los triángulos (D112)
  - Una criatura aprobada en el estilo anterior queda como pendiente y no falla (D113)
- **Verificación:** `py -m unittest discover -s tests -t .` desde creatures/, entera en verde

### R002-T040 · Lámina y GIF sin tacos

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T039
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/preview.py`, `creatures/gen/bpy_preview.py`, `creatures/gen/stud.py`, `creatures/assets/`, `creatures/tests/`
- **Aceptación:**
  - La lámina, la vuelta y los GIF se pintan con las mallas reducidas, con caras planas y sin textura
  - La lámina dice los triángulos y el techo
  - La textura de taco y su código se borran
- **Verificación:** `py -m unittest discover -s tests -t .` desde creatures/, entera en verde

### R002-T041 · Órdenes, exportación y módulos de datos

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T040
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/cli.py`, `creatures/gen/bpy_export.py`, `creatures/gen/luau.py`, `creatures/tests/`
- **Aceptación:**
  - Cada versión pintada guarda sus mallas reducidas; `approve` las conserva
  - `export` y `luau` usan las mallas aprobadas y se niegan sin ellas
  - Sin Blender, `check` lo dice en una línea
  - `check --all` nombra a las del estilo anterior como pendientes y pasa
  - `py -m gen check meadow_rare` corre de principio a fin
- **Verificación:** `py -m unittest discover -s tests -t .` desde creatures/, entera en verde

### R002-T042 · El juego dibuja una criatura sin textura

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T035
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `src/client/Controllers/BeastView/CreatureTemplates.luau`, `tests/client/Controllers/BeastView/`
- **Aceptación:**
  - Una criatura con `TextureId` vacío se dibuja sin textura
  - Una con textura conserva sus tacos, en la misma partida
- **Verificación:** `lune run tools/check` completo

### R002-T043 · README y skill al día

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T041
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/README.md`, `.claude/skills/creature-generator/SKILL.md`
- **Aceptación:**
  - El README describe las órdenes, la ficha y la subida del low poly
  - La skill no habla de ladrillos ni de tacos
- **Verificación:** Sin enlaces rotos; la skill, revisada con superpowers:writing-skills

### R002-T044 · Meadow Snoozer en low poly

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T024, R002-T054, R002-T057
- **Aprobación:** required. El aspecto lo aprueba el usuario en sus puertas (D21, D42); lo demás está autorizado de forma permanente (D24).
- **Alcance:** `creatures/fichas/meadow_common.toml`, `creatures/approved/meadow_common/`, `src/shared/Config/Creatures/`, `creatures/rounds.md`
- **Aceptación:**
  - Nace con su cuerpo dormido: en ovillo, como un tejón (D126)
  - Silueta y postura dormida aprobadas por el usuario (segunda puerta)
  - Color, respiración y despertar aprobados, con captura dentro del juego (tercera puerta)
  - Subida y dentro del juego, en 2.000 triángulos o menos
  - Rondas anotadas
- **Verificación:** `lune run tools/check` completo; captura dentro del juego enviada al usuario

### R002-T045 · Dandy Dozer en low poly

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T024, R002-T054, R002-T057
- **Aprobación:** required. El aspecto lo aprueba el usuario en sus puertas (D21, D42); lo demás está autorizado de forma permanente (D24).
- **Alcance:** `creatures/fichas/meadow_uncommon.toml`, `creatures/approved/meadow_uncommon/`, `src/shared/Config/Creatures/`, `creatures/rounds.md`
- **Aceptación:**
  - Nace con su cuerpo dormido: acurrucada, como el perro de la foto del usuario (D126)
  - Silueta y postura dormida aprobadas por el usuario (segunda puerta)
  - Color, respiración y despertar aprobados, con captura dentro del juego (tercera puerta)
  - Subida y dentro del juego, en 2.500 triángulos o menos
  - Rondas anotadas
- **Verificación:** `lune run tools/check` completo; captura dentro del juego enviada al usuario

### R002-T046 · Plan de «dormir como un animal de verdad»

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T034
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `specs/002-generador-de-criaturas/`, `creatures/rules.md`
- **Aceptación:**
  - spec.md en su versión 4 y decisiones D119 a D126
  - plan-dormir.md, tasks.json y tasks.md en su versión 6
  - Columna «Duerme» del bestiario al día
  - Tareas nuevas y cambios de las que ya existían, en Linear
- **Verificación:** Lo subido a Linear, leído de vuelta

### R002-T047 · Prueba P6: respirar por tamaño y despertar con cambio de malla

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T046
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `specs/002-generador-de-criaturas/trials/P6-respirar-y-despertar/`
- **Aceptación:**
  - El cuerpo dormido de la Snorehorn de la prueba P5 y sus piezas de pie, subidos al laboratorio
  - P6-respirar-y-despertar.md contesta, con capturas y medidas: cómo se ve la respiración por tamaño a 12 y a 40 studs, cuánto cuestan 40 bestias respirando y qué gesto cubre mejor el cambio de malla
  - Pasa si a 12 studs no se nota que crezcan la cabeza o el cuerno ni que algo resbale por el suelo, y si 40 bestias respirando añaden 0,5 ms por fotograma o menos
  - Si no pasa, se prueba el cuerpo partido en un tronco que respira y el resto quieto; si tampoco, se para y se le cuenta al usuario (D125)
  - Un GIF o una tira de fotogramas del despertar, enseñado al usuario salga como salga
  - Anotados el gesto elegido y los ángulos de la postura de levantarse
- **Verificación:** P6-respirar-y-despertar.md con sus capturas de Studio

### R002-T048 · La ficha: esqueleto de esculpir y postura de dormir

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T047
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/fiche.py`, `creatures/tests/`
- **Aceptación:**
  - La ficha lleva `[asleep]`: articulaciones escritas a mano, la postura con el animal que copia y el lado, y la articulación de cada volumen y de cada punto
  - No depende de la forma del cuerpo ni tiene el tope de 75° de las piezas
  - Una ficha sin `[asleep]` carga como hoy; `sleep` y `sleep_pose` no cambian de formato
  - Un esqueleto a medias es un error que nombra el campo
- **Verificación:** `py -m unittest discover -s tests -t .` desde creatures/, entera en verde

### R002-T049 · Esculpido dormida: una malla que descansa en el suelo

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T048
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/asleep.py`, `creatures/gen/sculpt.py`, `creatures/gen/pipeline.py`, `creatures/tests/`
- **Aceptación:**
  - La bestia entera esculpida en su postura como una sola malla, con lo que queda bajo el suelo cortado plano
  - Sin los ojos; lo que brilla, en una malla aparte
  - Una segunda malla, lejana, de la misma postura
  - Mide cuánto cortó el suelo, lo que no llega a él, su apoyo y su huella
  - Con la postura vacía sale la criatura de pie
- **Verificación:** `py -m unittest discover -s tests -t .` desde creatures/, entera en verde

### R002-T050 · Reducción del cuerpo dormido, de cerca y de lejos

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T049
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/reduce.py`, `creatures/tests/`
- **Aceptación:**
  - El cuerpo dormido y su brillo se reducen bajo el techo de la ficha, repartido por superficie
  - La malla lejana dormida sale del cuerpo dormido, bajo el techo lejano
  - Se guardan, se leen y entran en la huella de las mallas; un archivo sin ellas se lee como hoy
  - Unas mallas sin el cuerpo dormido o sin su brillo no casan con su ficha
- **Verificación:** `py -m unittest discover -s tests -t .` desde creatures/, entera en verde

### R002-T051 · La respiración como dato

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T050
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/clips.py`, `creatures/gen/pipeline.py`, `creatures/gen/preview.py`, `creatures/gen/luau.py`, `creatures/tests/`
- **Aceptación:**
  - `Sleep`: 4 s, 2,5 % más alta, 1,5 % más ancha, 1,6 s inspirando; `Stir`: 1,6 s y la mitad de recorrido (D122)
  - La burbuja crece al espirar y revienta
  - Una criatura con cuerpo dormido no tiene animaciones de huesos `Sleep` ni `Stir`
  - `Awake` parte de la postura de levantarse, con el gesto que eligió P6
  - Una criatura sin cuerpo dormido conserva sus seis animaciones
- **Verificación:** `py -m unittest discover -s tests -t .` desde creatures/, entera en verde

### R002-T052 · Comprobaciones dormida e identidad con la postura

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T051
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/checks.py`, `creatures/tests/`
- **Aceptación:**
  - Una parte que flota, una bestia enterrada o apoyada en un punto, y un cuerpo dormido por encima del techo son problemas, con su regla y su cifra
  - La identidad cambia con la postura y con el esqueleto, y no con el texto de lo que copia
  - La identidad de una criatura sin cuerpo dormido es la de hoy
- **Verificación:** `py -m unittest discover -s tests -t .` desde creatures/, entera en verde

### R002-T053 · Lámina, vuelta y GIF con la bestia dormida

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T052
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/preview.py`, `creatures/gen/sheet.py`, `creatures/tests/`
- **Aceptación:**
  - La lámina gana una fila con la bestia dormida: tres cuartos, de lado y desde arriba
  - La lámina dice lo que copia, su huella y sus triángulos dormida
  - La vuelta completa enseña el cuerpo dormido
  - `Sleep.gif` y `Stir.gif` son la respiración; `Awake.gif` enseña el cambio de malla
  - En gris, la fila dormida y la vuelta: la segunda puerta juzga la postura
  - Una criatura sin cuerpo dormido se pinta como hoy
- **Verificación:** `py -m unittest discover -s tests -t .` desde creatures/, entera en verde

### R002-T054 · Exportación, `assets.json`, módulo de datos y órdenes

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T053
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/luau.py`, `creatures/gen/cli.py`, `creatures/tests/`
- **Aceptación:**
  - El `.glb` lleva `SleepBody` y, si algo brilla, `SleepGlow`
  - `luau` se niega si a `assets.json` le falta el identificador de alguna de las dos
  - El módulo de datos lleva `Asleep`: mallas, cajas, punto del hocico dormida y respiraciones
  - El módulo de una criatura sin cuerpo dormido es el de hoy (D124)
  - `check` dice en una línea que una criatura no tiene cuerpo dormido y `approve` se niega con ella
  - `py -m gen check meadow_rare` corre de principio a fin
- **Verificación:** `py -m unittest discover -s tests -t .` desde creatures/, entera en verde

### R002-T055 · El tipo `Creature`, la respiración y las plantillas del cuerpo dormido

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T047
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `src/shared/Types/Creature.luau`, `src/client/Controllers/BeastView/CreaturePose.luau`, `src/client/Controllers/BeastView/CreatureTemplates.luau`, `tests/`
- **Aceptación:**
  - `Creature.Asleep` es opcional: los módulos de la Snoozer y la Dandy Dozer no se tocan (D124)
  - Una sola función dice cuándo se dibuja el cuerpo dormido: con `Sleep` y con `Stir`
  - La respiración y la burbuja son funciones puras, con la misma cuenta que el generador
  - Hay plantilla del cuerpo dormido y de su brillo; si una malla falla, la especie se queda en sus bloques con un aviso
  - Un cuerpo dormido sin sus respiraciones no se dibuja
- **Verificación:** `lune run tools/check` completo

### R002-T056 · El juego dibuja el cuerpo dormido: respira, en brazos, de lejos y la burbuja

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T055
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `src/client/Controllers/BeastView/CreatureDrawings.luau`, `tests/`
- **Aceptación:**
  - Dormida de cerca se ve el cuerpo dormido y ninguna pieza
  - Respira cambiando de tamaño, apoyada en el suelo, dentro del bucle que ya existe y sin crear nada en caliente
  - Más allá de las que se animan, y en brazos, está quieta; el dibujo quieto es solo el cuerpo dormido
  - De lejos se ve la malla lejana dormida
  - La burbuja sale del punto del hocico dormida
  - Una criatura sin cuerpo dormido se dibuja como hoy, junto a una que lo tiene
- **Verificación:** `lune run tools/check` completo

### R002-T057 · El cambio de malla al despertar y de vuelta

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T056
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `src/client/Controllers/BeastView/CreatureDrawings.luau`, `tests/`
- **Aceptación:**
  - En el primer fotograma de `Awake` se esconde el cuerpo dormido y aparecen las piezas en su postura de levantarse, sin mezcla (D123)
  - De despierta a dormida el cambio es seco
  - Nunca se ven a la vez el cuerpo dormido y las piezas, ni ninguna de las dos cosas
  - Una bestia que despierta lejos enseña su malla lejana de pie; una que despierta en brazos se dibuja suelta con sus piezas
  - Entre dos animaciones de las piezas sigue la mezcla de 0,2 s
- **Verificación:** `lune run tools/check` completo

### R002-T058 · README y skill al día

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T054
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/README.md`, `.claude/skills/creature-generator/SKILL.md`
- **Aceptación:**
  - El README describe `[asleep]`, lo que enseñan la lámina y los GIF, y la subida del cuerpo dormido
  - La skill dice que la segunda puerta juzga también la postura dormida, junto a una foto del animal
- **Verificación:** Sin enlaces rotos; la skill, revisada con superpowers:writing-skills
