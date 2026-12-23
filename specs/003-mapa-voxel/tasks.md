# 003 · Tareas (versión 1)

Contrato autoritativo: [tasks.json](tasks.json). Esta página lo resume para leerlo; si difieren, manda el JSON. Plan de ejecución: [plan.md](plan.md).

## Contrato de ejecución

Una sola línea (A), en orden de número; dentro de un hito, dos tareas sin dependencia entre sí y que no tocan los mismos archivos pueden correr a la vez. Cada hito desde S2 abre con su plan detallado (plan-s<N>.md). Nada se sube a Roblox sin permiso del usuario; push, merge y PR, solo cuando los pida.

## Hitos

- **S1 · Prueba técnica y forma nueva** (planned, sin fecha): R003-T001 a R003-T006. Puerta: R003-T006. Salida: La prueba P1 contestada; El mapa tiene la forma nueva y el balance de hoy.
- **S2 · Piezas, juego y base** (planned, sin fecha): R003-T007 a R003-T018. Puerta: R003-T018. Salida: El generador hace piezas con tacos y el juego las dibuja; La base aprobada en el juego.
- **S3 · Meadow** (planned, sin fecha): R003-T019 a R003-T022. Puerta: R003-T022. Salida: Meadow aprobado en el juego.
- **S4 · Swamp** (planned, sin fecha): R003-T023 a R003-T026. Puerta: R003-T026. Salida: Swamp aprobado en el juego.
- **S5 · Canyon** (planned, sin fecha): R003-T027 a R003-T030. Puerta: R003-T030. Salida: Canyon aprobado en el juego.
- **S6 · Luz, movimiento y medida** (planned, sin fecha): R003-T031 a R003-T035. Puerta: R003-T035. Salida: M01 a M09 con evidencia.

## Tareas

### R003-T001 · Plan y registro de la spec 003

- **Hito:** S1 · **Línea:** A · **Dueño:** equipo · **Estado:** done · **Depende de:** nada
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/003-mapa-voxel/plan.md`, `specs/003-mapa-voxel/tasks.json`, `specs/003-mapa-voxel/tasks.md`, `specs/003-mapa-voxel/decisions.md`
- **Aceptación:**
  - S1 detallado y fichas de S2 a S6
  - Cada parte de la spec tiene su tarea
  - El plan está en Linear con sus hitos y bloqueos
- **Verificación:** Autorrevisión de writing-plans hecha

### R003-T002 · Prueba P1: tacos sobre una pieza y sobre el suelo

- **Hito:** S1 · **Línea:** A · **Dueño:** equipo · **Estado:** done · **Depende de:** R003-T001
- **Aprobación:** required. Subir a Roblox espera el permiso del usuario para esa subida. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/003-mapa-voxel/trials/P1-tacos/`
- **Aceptación:**
  - P1-tacos.md contesta las cinco preguntas con captura y cifra
  - Si falla la 1, la 2 o la 5, se para y se le cuenta al usuario
- **Verificación:** P1-tacos.md con sus capturas de Studio

### R003-T003 · Base ancha y etapas estrechas

- **Hito:** S1 · **Línea:** A · **Dueño:** equipo · **Estado:** done · **Depende de:** R003-T001
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/World.luau`, `src/shared/Rules/WorldLayout.luau`, `src/shared/Rules/LooseRules.luau`, `src/server/Services/World/Map.luau`, `tests/`
- **Aceptación:**
  - Base de 368 y etapas de 200 centradas
  - Ocho muros sin rendijas, también sin Canyon (M04)
  - Una bestia suelta nunca sale del mapa
- **Verificación:** `lune run tools/check` completo en verde

### R003-T004 · El decorado de hoy, en la forma nueva

- **Hito:** S1 · **Línea:** A · **Dueño:** equipo · **Estado:** done · **Depende de:** R003-T003
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Rules/DecorRules.luau`, `src/client/Controllers/BiomeView/Plan.luau`, `tests/`
- **Aceptación:**
  - Nada de fuera del muro cae sobre terreno pisable
  - Los hombros de la plaza quedan cubiertos de punta a punta
- **Verificación:** `lune run tools/check` completo en verde

### R003-T005 · Los mismos obstáculos por viaje

- **Hito:** S1 · **Línea:** A · **Dueño:** equipo · **Estado:** done · **Depende de:** R003-T003
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/Biomes.luau`, `docs/balance.md`, `tests/balance/Crossings.spec.luau`, `tests/shared/Rules/`
- **Aceptación:**
  - Cruces esperados a menos de un 20 % de los de hoy (M07)
  - Ningún obstáculo sale de los 200 de ancho
  - Las pruebas de balance siguen en sus ventanas
- **Verificación:** `lune run tools/check` completo en verde

### R003-T006 · Cierre de S1: la forma, jugada

- **Hito:** S1 · **Línea:** A · **Dueño:** equipo · **Estado:** done · **Depende de:** R003-T002, R003-T004, R003-T005
- **Aprobación:** required. El usuario ve la forma en el juego. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/003-mapa-voxel/acceptance-evidence.md`
- **Aceptación:**
  - M01 desde los corrales 1, 4 y 8; M03 con el quinto carro; M04 en las cuatro esquinas
  - Capturas enviadas al usuario
- **Verificación:** `lune run tools/check` completo en verde; entrada en acceptance-evidence.md

### R003-T007 · Plan detallado de la base

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** done · **Depende de:** R003-T006
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/003-mapa-voxel/plan-s2.md`, `specs/003-mapa-voxel/tasks.json`, `specs/003-mapa-voxel/tasks.md`
- **Aceptación:**
  - El plan usa las respuestas de P1
  - Subido a Linear
- **Verificación:** Autorrevisión de writing-plans hecha

### R003-T008 · Generador: rejilla y malla con tacos

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** done · **Depende de:** R003-T007
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `mapgen/voxels.py`, `mapgen/mesher.py`, `mapgen/stud.py`, `mapgen/tests/`
- **Aceptación:**
  - Caras del mismo color y plano unidas, con UV del mundo entre 8
  - Ninguna malla pasa de 20.000 triángulos
- **Verificación:** `py -m unittest discover -s mapgen/tests -t .` en verde

### R003-T009 · Generador: comprobaciones, lámina y órdenes

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** done · **Depende de:** R003-T008
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `mapgen/piece.py`, `mapgen/checks.py`, `mapgen/sheet.py`, `mapgen/cli.py`, `mapgen/README.md`, `mapgen/tests/`
- **Aceptación:**
  - Techos de 1.500, 4.000 y 15.000 triángulos y 60 modelos en total
  - Una pieza de campo que taparía una bestia se rechaza
  - Una pieza central deja 20 de ancho y 12 de alto
  - `check`, `sheet`, `approve`, `export` y `luau` por conjunto
- **Verificación:** `py -m unittest discover -s mapgen/tests -t .` en verde

### R003-T010 · Generador: exportación y módulo Luau

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T009
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `mapgen/bpy_export.py`, `mapgen/luau.py`, `src/shared/Types/MapPiece.luau`, `src/shared/Config/MapPieces/`, `mapgen/tests/`
- **Aceptación:**
  - Lo que se sube es lo que se aprobó
  - El módulo generado pasa la puerta del juego
- **Verificación:** `py -m unittest discover -s mapgen/tests -t .` en verde; `lune run tools/check` completo en verde

### R003-T011 · El cliente dibuja piezas de malla

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T010
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/Controllers/MapPieceView.luau`, `src/client/Controllers/BiomeView/`, `src/shared/Types/Block.luau`, `src/shared/Types/ClientContext.luau`, `tests/client/`
- **Aceptación:**
  - Una malla que falla deja la zona jugable, con un solo aviso
  - BiomeView empieza con las piezas listas o a los 10 s
- **Verificación:** `lune run tools/check` completo en verde

### R003-T012 · Piezas fijas: cajas sólidas y sitios sin bestias

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T010
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/Landmarks.luau`, `src/shared/Config/ValidateWorld.luau`, `src/shared/Rules/LandmarkRules.luau`, `src/shared/Rules/SpawnRules.luau`, `src/server/Services/World/Landmarks.luau`, `tests/`
- **Aceptación:**
  - M02 con 20 semillas en los tres biomas
  - Un personaje rodea lo sólido y un carro lo atraviesa (D21)
  - Sin Canyon no aparece ninguna pieza suya
  - Los cruces esperados siguen a menos de un 20 %
- **Verificación:** `lune run tools/check` completo en verde

### R003-T013 · Suelo con tacos

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T007
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/server/Services/World/Parts.luau`, `src/server/Services/World/Map.luau`, `src/server/Services/World/Strips.luau`, `tests/server/Services/World/`
- **Aceptación:**
  - Un taco por stud, alineado entre suelos vecinos
  - El suelo sigue al mismo nivel, sin bordes que enganchen un carro
- **Verificación:** `lune run tools/check` completo en verde

### R003-T014 · Piezas de la base, aprobadas en lámina y subidas

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T010
- **Aprobación:** required. El aspecto lo aprueba el usuario (M09). Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide. Subir a Roblox espera su permiso.
- **Alcance:** `mapgen/pieces/base.py`, `mapgen/approved/base/`, `src/shared/Config/MapPieces/Base.luau`
- **Aceptación:**
  - Las piezas de «Corrales» y «Plaza» de la spec, con la tortuga
  - El usuario aprueba la lámina antes de subir nada
- **Verificación:** `py -m unittest discover -s mapgen/tests -t .` en verde; lámina enviada al usuario

### R003-T015 · Corrales vestidos

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T011, R003-T012, R003-T013, R003-T014
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/Controllers/BaseView/`, `src/shared/Config/BaseLooks.luau`, `src/server/Services/World/Map.luau`, `tests/`
- **Aceptación:**
  - Ocho colores y un hueco de entrada de 34
  - El cartel cuelga entre los colmillos con sus tres datos y no choca
  - Caminadora, entrega y placa conservan su sitio
  - Los cinco carros salen sin tocar nada
- **Verificación:** `lune run tools/check` completo en verde; capturas

### R003-T016 · Plaza: mercado, carros y tortuga

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T015
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/Controllers/BaseView/`, `src/shared/Config/BaseLooks.luau`, `tests/client/`
- **Aceptación:**
  - Los cinco carros reales sobre pedestales con el rótulo de su renacimiento
  - Nada sólido a menos de 20 del centro de la boca de Meadow
- **Verificación:** `lune run tools/check` completo en verde; capturas

### R003-T017 · Los tres portones

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T011, R003-T012
- **Aprobación:** required. El aspecto lo aprueba el usuario (M09). Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide. Subir a Roblox espera su permiso.
- **Alcance:** `mapgen/pieces/gates.py`, `src/shared/Config/Landmarks.luau`, `src/client/Controllers/GateView.luau`, `tests/`
- **Aceptación:**
  - Un portón distinto por etapa (D11)
  - La barrera de Swamp y Canyon se comporta como hoy (M06)
- **Verificación:** `lune run tools/check` completo en verde; capturas

### R003-T036 · Ladera y bosque de la base

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T011, R003-T014
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/Controllers/BaseView/`, `src/shared/Config/BaseLooks.luau`
- **Aceptación:**
  - Las tres laderas y como mucho 70 árboles a la vista, en sitios fijos
  - Nada entra en la zona de juego ni tapa la tortuga
- **Verificación:** `lune run tools/check` completo en verde; capturas

### R003-T018 · Cierre: la base aprobada en el juego

- **Hito:** S2 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T016, R003-T017, R003-T036
- **Aprobación:** required. El aspecto lo aprueba el usuario (M09). Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/003-mapa-voxel/acceptance-evidence.md`
- **Aceptación:**
  - El usuario aprueba la base vista dentro del juego (M09)
- **Verificación:** `lune run tools/check` completo en verde; entrada en acceptance-evidence.md

### R003-T019 · Plan detallado de Meadow

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T018
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/003-mapa-voxel/plan-s3.md`, `specs/003-mapa-voxel/tasks.json`, `specs/003-mapa-voxel/tasks.md`
- **Aceptación:**
  - El plan usa lo que midió el hito anterior
  - Cada pieza tiene su tipo, su sitio y su techo de triángulos
  - Subido a Linear
- **Verificación:** Autorrevisión de writing-plans hecha

### R003-T020 · Piezas de Meadow, aprobadas en lámina y subidas

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T019
- **Aprobación:** required. El aspecto lo aprueba el usuario (M09). Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide. Subir a Roblox espera el permiso del usuario para esa subida.
- **Alcance:** `mapgen/pieces/meadow.py`, `mapgen/approved/meadow/`, `src/shared/Config/MapPieces/Meadow.luau`
- **Aceptación:**
  - Gigante, huesos y piezas pequeñas sin repetir animal con otra zona (D12, D18)
  - `py -m mapgen check` sin problemas: triángulos, ocultar, paso libre
  - El usuario aprueba la lámina antes de subir nada
- **Verificación:** `py -m unittest discover -s mapgen/tests -t .` en verde; lámina enviada al usuario

### R003-T021 · Meadow montado en el juego

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T020
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/BiomeLooks/Meadow.luau`, `src/shared/Config/Landmarks.luau`, `tests/`
- **Aceptación:**
  - Un cuarto a un tercio menos de elementos que en el primer concepto y un tramo tranquilo entre piezas grandes (D19)
  - M02 y M05 con 20 semillas; M03 con el quinto carro
  - Cada 40 studs del camino, hacia los cuatro lados, se ve una pieza grande y tres tipos pequeños
  - Los obstáculos cambian de aspecto y no de regla
- **Verificación:** `lune run tools/check` completo en verde; capturas del recorrido

### R003-T022 · Cierre: Meadow aprobado en el juego

- **Hito:** S3 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T021
- **Aprobación:** required. El aspecto lo aprueba el usuario (M09). Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/003-mapa-voxel/acceptance-evidence.md`
- **Aceptación:**
  - El usuario aprueba la zona vista dentro del juego (M09)
  - Partida anotada con la salida real de los comandos
- **Verificación:** `lune run tools/check` completo en verde; entrada en acceptance-evidence.md

### R003-T023 · Plan detallado de Swamp

- **Hito:** S4 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T022
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/003-mapa-voxel/plan-s4.md`, `specs/003-mapa-voxel/tasks.json`, `specs/003-mapa-voxel/tasks.md`
- **Aceptación:**
  - El plan usa lo que midió el hito anterior
  - Cada pieza tiene su tipo, su sitio y su techo de triángulos
  - Subido a Linear
- **Verificación:** Autorrevisión de writing-plans hecha

### R003-T024 · Piezas de Swamp, aprobadas en lámina y subidas

- **Hito:** S4 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T023
- **Aprobación:** required. El aspecto lo aprueba el usuario (M09). Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide. Subir a Roblox espera el permiso del usuario para esa subida.
- **Alcance:** `mapgen/pieces/swamp.py`, `mapgen/approved/swamp/`, `src/shared/Config/MapPieces/Swamp.luau`
- **Aceptación:**
  - Gigante, huesos y piezas pequeñas sin repetir animal con otra zona (D12, D18)
  - `py -m mapgen check` sin problemas: triángulos, ocultar, paso libre
  - El usuario aprueba la lámina antes de subir nada
- **Verificación:** `py -m unittest discover -s mapgen/tests -t .` en verde; lámina enviada al usuario

### R003-T025 · Swamp montado en el juego

- **Hito:** S4 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T024
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/BiomeLooks/Swamp.luau`, `src/shared/Config/Landmarks.luau`, `tests/`
- **Aceptación:**
  - Un cuarto a un tercio menos de elementos que en el primer concepto y un tramo tranquilo entre piezas grandes (D19)
  - M02 y M05 con 20 semillas; M03 con el quinto carro
  - Cada 40 studs del camino, hacia los cuatro lados, se ve una pieza grande y tres tipos pequeños
  - Los obstáculos cambian de aspecto y no de regla
- **Verificación:** `lune run tools/check` completo en verde; capturas del recorrido

### R003-T026 · Cierre: Swamp aprobado en el juego

- **Hito:** S4 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T025
- **Aprobación:** required. El aspecto lo aprueba el usuario (M09). Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/003-mapa-voxel/acceptance-evidence.md`
- **Aceptación:**
  - El usuario aprueba la zona vista dentro del juego (M09)
  - Partida anotada con la salida real de los comandos
- **Verificación:** `lune run tools/check` completo en verde; entrada en acceptance-evidence.md

### R003-T027 · Plan detallado de Canyon

- **Hito:** S5 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T026
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/003-mapa-voxel/plan-s5.md`, `specs/003-mapa-voxel/tasks.json`, `specs/003-mapa-voxel/tasks.md`
- **Aceptación:**
  - El plan usa lo que midió el hito anterior
  - Cada pieza tiene su tipo, su sitio y su techo de triángulos
  - Subido a Linear
- **Verificación:** Autorrevisión de writing-plans hecha

### R003-T028 · Piezas de Canyon, aprobadas en lámina y subidas

- **Hito:** S5 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T027
- **Aprobación:** required. El aspecto lo aprueba el usuario (M09). Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide. Subir a Roblox espera el permiso del usuario para esa subida.
- **Alcance:** `mapgen/pieces/canyon.py`, `mapgen/approved/canyon/`, `src/shared/Config/MapPieces/Canyon.luau`
- **Aceptación:**
  - Gigante, huesos y piezas pequeñas sin repetir animal con otra zona (D12, D18)
  - `py -m mapgen check` sin problemas: triángulos, ocultar, paso libre
  - El usuario aprueba la lámina antes de subir nada
- **Verificación:** `py -m unittest discover -s mapgen/tests -t .` en verde; lámina enviada al usuario

### R003-T029 · Canyon montado en el juego

- **Hito:** S5 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T028
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/BiomeLooks/Canyon.luau`, `src/shared/Config/Landmarks.luau`, `tests/`
- **Aceptación:**
  - Un cuarto a un tercio menos de elementos que en el primer concepto y un tramo tranquilo entre piezas grandes (D19)
  - M02 y M05 con 20 semillas; M03 con el quinto carro
  - Cada 40 studs del camino, hacia los cuatro lados, se ve una pieza grande y tres tipos pequeños
  - Los obstáculos cambian de aspecto y no de regla
  - El dragón va en una cueva abierta tras el muro del final, que no se mueve
- **Verificación:** `lune run tools/check` completo en verde; capturas del recorrido

### R003-T030 · Cierre: Canyon aprobado en el juego

- **Hito:** S5 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T029
- **Aprobación:** required. El aspecto lo aprueba el usuario (M09). Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/003-mapa-voxel/acceptance-evidence.md`
- **Aceptación:**
  - El usuario aprueba la zona vista dentro del juego (M09)
  - Partida anotada con la salida real de los comandos
- **Verificación:** `lune run tools/check` completo en verde; entrada en acceptance-evidence.md

### R003-T031 · Plan detallado de luz, movimiento y medida

- **Hito:** S6 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T030
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `specs/003-mapa-voxel/plan-s6.md`, `specs/003-mapa-voxel/tasks.json`, `specs/003-mapa-voxel/tasks.md`
- **Aceptación:**
  - Subido a Linear
- **Verificación:** Autorrevisión de writing-plans hecha

### R003-T032 · La luz de cada zona

- **Hito:** S6 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T031
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/Ambience.luau`, `src/client/Controllers/AmbienceView.luau`, `tests/client/`
- **Aceptación:**
  - Cambia en 2 s al cruzar un portón, solo en ese cliente
  - Ir y volver deprisa no deja la luz a medias
- **Verificación:** `lune run tools/check` completo en verde; capturas

### R003-T033 · Movimiento y partículas

- **Hito:** S6 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T031
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/Controllers/SceneryMotion.luau`, `tests/client/`
- **Aceptación:**
  - Gigantes que respiran y farolillos que se mecen, en un solo bucle
  - Con los efectos al mínimo, todo quieto y sin partículas
- **Verificación:** `lune run tools/check` completo en verde; GIF

### R003-T034 · Medida en el teléfono y recorte

- **Hito:** S6 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T032, R003-T033
- **Aprobación:** required. El equipo elige el teléfono de referencia. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `docs/rendimiento.md`
- **Aceptación:**
  - Recorrido completo a 30 fotogramas por segundo o más (M08)
  - Si se recorta, en el orden de la spec
- **Verificación:** Fila en docs/rendimiento.md

### R003-T035 · Aceptación M01 a M09 y cierre

- **Hito:** S6 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T034
- **Aprobación:** required. Integrar en main espera a que el usuario lo pida.
- **Alcance:** `specs/003-mapa-voxel/acceptance-evidence.md`
- **Aceptación:**
  - Los nueve criterios con su evidencia
  - Defectos abiertos clasificados
- **Verificación:** `lune run tools/check` completo en verde; acceptance-evidence.md completo

### R003-T037 · Piezas de Frost y Volcano

- **Hito:** S7 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T010
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `mapgen/pieces/frost.py`, `mapgen/pieces/volcano.py`, `mapgen/scenes/`, `mapgen/approved/`
- **Aceptación:**
  - Lámina de cada etapa aprobada por un subagente limpio (D32)
  - Piezas subidas y sus módulos escritos
- **Verificación:** `lune run tools/check` completo en verde; capturas

### R003-T038 · Reglas de Frost y Volcano

- **Hito:** S7 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T021
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/`, `src/shared/Types/Biome.luau`, `src/shared/Rules/SpawnRules.luau`, `tests/`
- **Aceptación:**
  - Cinco etapas en orden, con cuatro especies y una Legendary cada una
  - Un perfil de versión 6 entra sin perder nada
- **Verificación:** `lune run tools/check` completo en verde; capturas

### R003-T039 · Bestias de Frost y Volcano

- **Hito:** S7 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T038
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/shared/Config/SpeciesLooks/`, `src/client/UI/CartTheme.luau`, `src/client/UI/Primitives/GlyphFigures.luau`
- **Aceptación:**
  - Diez especies con siluetas distintas
  - Escena e icono de cada etapa en el panel de biomas
- **Verificación:** `lune run tools/check` completo en verde; capturas

### R003-T040 · Balance de cinco etapas

- **Hito:** S7 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T038
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `tests/balance/`, `docs/balance.md`
- **Aceptación:**
  - Los ritmos de la spec 001 se cumplen
  - Frost se abre entre el 5.º y el 6.º renacimiento y Volcano entre el 7.º y el 8.º
- **Verificación:** `lune run tools/check` completo en verde; capturas

### R003-T041 · Frost y Volcano en el juego

- **Hito:** S7 · **Línea:** A · **Dueño:** equipo · **Estado:** planned · **Depende de:** R003-T037, R003-T038, R003-T039, R003-T040
- **Aprobación:** not_required. Commits de la tarea autorizados (AGENTS.md); push, merge y PR solo cuando el desarrollador lo pide.
- **Alcance:** `src/client/Controllers/`, `specs/003-mapa-voxel/`
- **Aceptación:**
  - Recorridas a pie de punta a punta, con compra, captura, carro y vuelta
  - Capturas al lado de su lámina
- **Verificación:** `lune run tools/check` completo en verde; capturas
