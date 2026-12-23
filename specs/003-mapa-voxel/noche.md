# Noche del 2026-12-22 · trabajo autónomo

Encargo del usuario, en el chat: base + 5 etapas vestidas y jugables, y una UI/UX claramente mejor, todo visto
dentro del juego. Sin preguntas: lo abierto se decide con la spec y las imágenes aprobadas y se anota como Dnn.

**Autoriza, solo esta noche:** subir piezas del mapa sin su aprobación previa (la sustituye un subagente limpio que
compara con el concepto); pasar de 3 a 5 etapas; commits locales; Linear; push a `origin` de `r003-mapa-voxel` al
cerrar cada hito y al final, con la puerta completa en verde, sin claves ni `kit-folk/` y sin `--force`.

**No autoriza:** push a `main` u otra rama, merge, PR, borrar ramas o worktrees, publicar el juego, gastar Robux o
dinero, ni tocar archivos, worktrees o ventanas de Studio de otras sesiones.

**Orden:** 1) cerrar S2, la base en el juego; 2) Meadow, Swamp y Canyon; 3) Frost y Volcano; 4) UI/UX, en su propia
spec; 5) luz, gigantes que respiran y rendimiento (S6). Si algo se atasca tras 3 intentos, se anota y se cambia de tarea.

## Estado

| Hito | Estado | Evidencia |
|---|---|---|
| S2 · Base | en el juego | capturas junto al concepto en [jugado/](jugado/) |
| S3 · Meadow | en el juego, recorrida ida y vuelta | igual |
| S4 · Swamp | en el juego, recorrida ida y vuelta | igual |
| S5 · Canyon | en el juego, recorrida ida y vuelta | 1.200 studs de ida y otros tantos de vuelta en 164 s, con un roce contra una roca-obstáculo |
| S7 · Frost y Volcano | en el juego, recorridas ida y vuelta | 109 s, con dos roces contra rocas-obstáculo |
| UI/UX | Biomas, hecho aquí; el resto lo lleva la otra sesión | ver el reparto |
| S6 · Luz, vida y rendimiento | luz, cielos, gigantes, partículas y auroras hechos; falta medir | |

**Último push:** ninguno.

## Subidas a Roblox

| Conjunto | Modelos | Identificadores de malla |
|---|---|---|
| `base` | `100334954245582`, `124427201328522`, `128380845218908` | [assets.json](../../mapgen/approved/base/assets.json) |
| `meadow` | `107915890128749`, `74103541315822` | [assets.json](../../mapgen/approved/meadow/assets.json) |
| `swamp` | `130381532427086`, `117446787814100`, `110076845496274` | [assets.json](../../mapgen/approved/swamp/assets.json) |
| `canyon` | `137278182796433`, `89896414711318`, `104566984529426` | [assets.json](../../mapgen/approved/canyon/assets.json) |
| `frost` | `73691845798076`, `81612434017925`, `124346260402734` | [assets.json](../../mapgen/approved/frost/assets.json) |
| `volcano` | `83706035019063`, `75804466260857`, `119559594952756` | [assets.json](../../mapgen/approved/volcano/assets.json) |
| `hazards` | `82311385465444`, `137692652384548` | [assets.json](../../mapgen/approved/hazards/assets.json) |

Cielos (lado, arriba, abajo): en `src/shared/Config/Ambience.luau`. Vistas de las etapas para el panel de biomas: en
`src/client/UI/ThemeBiomes.luau`. La de Canyon quedó «en revisión» de Roblox al subirla.

## Fallos y pendientes

- `Arrivals.spec` y `TutorialHint.spec` fallan a veces en la puerta completa y pasan solas: las lleva la otra sesión.
- La suite completa roza su tope de 300 s con cinco etapas.

## Siguiente

Puerta completa en verde, push, láminas junto al concepto y medir el rendimiento.

## Reparto con la otra sesión

La sesión del worktree `noche` ya construye la interfaz (colección, ajustes, mando, HUD, avisos, tutorial, corral, tienda
y biomas) en `src/client/UI/`. Para que dos no escriban los mismos archivos, esta sesión juega y captura cada pantalla
y le pasa los problemas; ella los corrige en su rama. Acordado a las 00:50: esta sesión lleva solo el panel de
biomas; ventanas, tema, corral, mejoras, renacimiento, colección, ajustes, tienda y HUD son suyos. Las pruebas se turnan: `bash .superpowers/turno.sh <comando>`.
