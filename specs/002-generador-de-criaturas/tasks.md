# 002 · Tareas (versión 1)

Contrato autoritativo: [tasks.json](tasks.json). Esta página lo resume para leerlo; si difieren, manda el JSON. Plan de ejecución: [plan.md](plan.md) (2026-12-13).

## Contrato de ejecución

Una sola línea (A), en orden de número; dentro de un hito, dos tareas sin dependencia entre sí y que no tocan los mismos archivos pueden correr a la vez. Cada hito desde S2 abre con su plan detallado (plan-s<N>.md), escrito con lo que midió el anterior. Permisos permanentes dentro de esta spec (D24): ejecutar Blender y el generador, commits, integrar en main, subir modelos a Roblox y subir el plan a Linear. El aspecto de cada criatura espera la aprobación del usuario en tres puertas (D42). Una criatura hasta aprobar la primera; después, hasta tres en paralelo (D46).

## Hitos

- **S1 · Pruebas de base** (planned, sin fecha (D25)): R002-T001 a R002-T005. Puerta: R002-T005. Salida: Blender corre en este equipo; Un modelo de prueba llega a Roblox y se anima desde el cliente; Presupuesto fijado con medidas.
- **S2 · Meadow Snoozer** (planned, sin fecha (D25)): R002-T006 a R002-T019. Puerta: R002-T019. Salida: La Snoozer pasa sus tres puertas; Se ve dormida dentro del juego sin pasar de su presupuesto.
- **S3 · Las cuatro de Meadow** (planned, sin fecha (D25)): R002-T020 a R002-T027. Puerta: R002-T027. Salida: Las cuatro, con mutaciones y tamaños, dentro del juego; Lanzamiento replanificado.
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
- **Alcance:** `specs/002-generador-de-criaturas/plan-s2.md`
- **Aceptación:**
  - plan-s2.md tiene, por cada tarea del hito, sus archivos, sus interfaces y sus pasos con casillas
  - Usa el presupuesto y las decisiones medidas en S1
  - Las líneas 3 a 5 del Review Focus tienen su prueba en la tarea dueña
- **Verificación:** Autorrevisión de writing-plans hecha

### R002-T007 · Bestiario de las 15 especies

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T006
- **Aprobación:** required. El aspecto lo aprueba el usuario en sus puertas (D21, D42); lo demás está autorizado de forma permanente (D24).
- **Alcance:** `creatures/bestiary.md`
- **Aceptación:**
  - Una línea por criatura: qué es, rasgos, qué brilla, cómo duerme y tamaño
  - Sigue el tema de cada bioma (D27) y los nombres de hoy (D22)
  - Aprobado por el usuario: primera puerta de las quince
- **Verificación:** Aprobación del usuario anotada en creatures/bestiary.md

### R002-T008 · Ficha: formato, carga y validación

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T006
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/fiche.py`, `creatures/fichas/meadow_common.toml`, `creatures/tests/test_fiche.py`
- **Aceptación:**
  - Una ficha describe medidas en studs, anatomía, paleta, huesos, postura de dormir y animaciones
  - Una ficha con un valor imposible se rechaza nombrando el campo
  - La ficha de la Meadow Snoozer carga
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde

### R002-T009 · Esculpido: de volúmenes a ladrillos

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T008
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/sculpt.py`, `creatures/tests/test_sculpt.py`
- **Aceptación:**
  - Volúmenes redondeados que se funden dan una rejilla de ladrillos
  - Cuatro formas de cuerpo: cuadrúpedo, bípedo, reptante y masa sin patas
  - Los ladrillos sueltos se eliminan y se avisa de cuántos
  - La resolución de la rejilla cambia detalle por peso
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde

### R002-T010 · Color y tacos

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T009
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/paint.py`, `creatures/tests/test_paint.py`
- **Aceptación:**
  - Paleta de 16 colores como máximo, con un papel fijo por tono
  - Un rasgo que brilla por criatura; ojos cerrados dormida y de un solo color brillante despierta
  - Cuerpos de tonos naturales y apagados; el color vivo solo en el brillo
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde

### R002-T011 · Huesos y piezas

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T009
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/bones.py`, `creatures/tests/test_bones.py`
- **Aceptación:**
  - Cada ladrillo va al hueso que le toca según la ficha
  - Un hueso sin ladrillos se rechaza con su nombre
  - Las piezas caben en el presupuesto medido en S1
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde

### R002-T012 · Animaciones

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T011
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/clips.py`, `creatures/tests/test_clips.py`
- **Aceptación:**
  - Sleep, Stir, Awake, Idle, Walk y Run como funciones del tiempo a 30 fotogramas por segundo
  - Cuatro posturas de dormir; dormir respira, ronca y a veces se sacude
  - Todas en bucle salvo Awake; los bucles cierran sin salto
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde

### R002-T013 · Vista previa: lámina, GIF y retrato

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T010, R002-T012
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/preview.py`, `creatures/gen/sheet.py`, `creatures/gen/bpy_preview.py`, `creatures/tests/test_sheet.py`
- **Aceptación:**
  - Lámina con frente, lado, detrás, tres cuartos y primeros planos, junto a una figura de tamaño de personaje
  - Un GIF por animación y uno dando la vuelta completa
  - Un retrato limpio por criatura
  - Sin contorno negro: la lámina enseña lo que verá el jugador
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde

### R002-T014 · Comprobaciones y regresión

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T011
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/checks.py`, `creatures/tests/test_checks.py`
- **Aceptación:**
  - Mide altura frente al personaje, proporción cabeza/cuerpo, colores, triángulos y piezas
  - Una criatura por encima del presupuesto se rechaza con las cifras antes de pintar
  - Una criatura aprobada que deja de generarse idéntica se reporta como regresión
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde

### R002-T015 · Exportación y subida

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T013, R002-T014
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/luau.py`, `creatures/gen/cli.py`, `creatures/gen/upload.py`, `creatures/tests/test_luau.py`
- **Aceptación:**
  - Un comando lleva de la ficha a las mallas, los módulos de datos y las imágenes
  - Los módulos de datos son Luau estricto y pasan la puerta
  - Las mallas se suben a Roblox y sus identificadores quedan en los datos
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde; `lune run tools/check` completo

### R002-T016 · Dibujante de criaturas del cliente

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T015
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `src/shared/Types/Creature.luau`, `src/shared/Config/Creatures/`, `src/client/Controllers/CreatureView/`, `tests/client/Controllers/CreatureView/`
- **Aceptación:**
  - Dibuja una criatura con sus piezas y la mueve con los datos de cada animación
  - El cambio entre dos animaciones se funde en 0,2 s
  - De lejos o en Low, una pieza con la pose congelada
  - Las especies sin datos siguen dibujándose como hoy
- **Verificación:** `lune run tools/check` completo; Play en Studio sin errores en la consola

### R002-T017 · Skill creature-generator

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T015
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `.claude/skills/creature-generator/`, `creatures/rounds.md`, `AGENTS.md`
- **Aceptación:**
  - La skill cubre pedir ideas o partir de una referencia, escribir la ficha, generar, revisar y pasar las tres puertas
  - Lleva las reglas de aspecto vigentes y la lista de lo rechazado
  - Registro de rondas por criatura
  - Escrita con superpowers:writing-skills y probada con casos; AGENTS.md apunta a ella
- **Verificación:** Casos de la skill pasados

### R002-T018 · Meadow Snoozer

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T007, R002-T016, R002-T017
- **Aprobación:** required. El aspecto lo aprueba el usuario en sus puertas (D21, D42); lo demás está autorizado de forma permanente (D24).
- **Alcance:** `creatures/fichas/meadow_common.toml`, `creatures/approved/meadow_common/`, `src/shared/Config/Creatures/`
- **Aceptación:**
  - Silueta en gris aprobada por el usuario (segunda puerta)
  - Versión con color y animaciones aprobada por el usuario (tercera puerta)
  - Subida a Roblox y vista dormida dentro del juego dentro de su presupuesto
- **Verificación:** `lune run tools/check` completo; captura en el juego enviada al usuario

### R002-T019 · Cierre de S2

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T018
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `specs/002-generador-de-criaturas/acceptance-evidence.md`
- **Aceptación:**
  - Puerta completa en main y pruebas del generador en verde
  - Evidencia de la Snoozer: lámina, GIF, medidas y captura en el juego
  - Pendientes clasificados
- **Verificación:** Entrada de S2 en acceptance-evidence.md

### R002-T020 · Plan detallado de S3

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T019
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `specs/002-generador-de-criaturas/plan-s3.md`
- **Aceptación:**
  - plan-s3.md tiene archivos, interfaces y pasos de cada tarea del hito
- **Verificación:** Autorrevisión de writing-plans hecha

### R002-T021 · Mutaciones

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T020
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/mutations.py`, `creatures/tests/test_mutations.py`, `src/client/Controllers/CreatureView/`
- **Aceptación:**
  - Golden, Crystal y Shadow salen de la misma ficha: paleta y un rasgo de forma
  - Se ven con la bestia dormida
  - Se tiñen como decidió la prueba P2
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde; `lune run tools/check` completo

### R002-T022 · Tamaños

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T020
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `creatures/gen/sizes.py`, `creatures/tests/test_sizes.py`, `src/client/Controllers/CreatureView/`
- **Aceptación:**
  - Pequeña (−20 %), normal y grande (+25 %) estirando el modelo
  - El dibujo y el cuerpo del servidor se escalan juntos
- **Verificación:** `py -m unittest discover -s creatures/tests -t creatures -v` en verde; `lune run tools/check` completo

### R002-T023 · Dandy Dozer

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T021, R002-T022
- **Aprobación:** required. El aspecto lo aprueba el usuario en sus puertas (D21, D42); lo demás está autorizado de forma permanente (D24).
- **Alcance:** `creatures/fichas/meadow_uncommon.toml`, `creatures/approved/meadow_uncommon/`
- **Aceptación:**
  - Sus tres puertas aprobadas por el usuario
  - Subida y dentro del juego
- **Verificación:** `lune run tools/check` completo

### R002-T024 · Snorehorn

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T021, R002-T022
- **Aprobación:** required. El aspecto lo aprueba el usuario en sus puertas (D21, D42); lo demás está autorizado de forma permanente (D24).
- **Alcance:** `creatures/fichas/meadow_rare.toml`, `creatures/approved/meadow_rare/`
- **Aceptación:**
  - Sus tres puertas aprobadas por el usuario
  - Subida y dentro del juego
- **Verificación:** `lune run tools/check` completo

### R002-T025 · Thundernap

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T021, R002-T022
- **Aprobación:** required. El aspecto lo aprueba el usuario en sus puertas (D21, D42); lo demás está autorizado de forma permanente (D24).
- **Alcance:** `creatures/fichas/meadow_epic.toml`, `creatures/approved/meadow_epic/`
- **Aceptación:**
  - Sus tres puertas aprobadas por el usuario
  - Subida y dentro del juego
- **Verificación:** `lune run tools/check` completo

### R002-T026 · Meadow entero en el juego

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T023, R002-T024, R002-T025
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `src/shared/Config/Creatures/`, `specs/002-generador-de-criaturas/trials/P2-camino-a-roblox.md`
- **Aceptación:**
  - Las cuatro de Meadow con mutaciones y tamaños dentro del juego
  - Peor caso medido con criaturas reales en el Galaxy A06 simulado
- **Verificación:** `lune run tools/check` completo; medición anotada

### R002-T027 · Cierre de S3

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R002-T026
- **Aprobación:** not_required. Autorizado de forma permanente dentro de la spec 002 (D24): commits, integrar en main, subir modelos a Roblox y Linear.
- **Alcance:** `specs/002-generador-de-criaturas/acceptance-evidence.md`, `specs/001-lanzamiento/decisions.md`
- **Aceptación:**
  - Evidencia de las cuatro de Meadow
  - El lanzamiento se vuelve a planificar en la spec 001 (D25)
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
