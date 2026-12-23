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
| S2 · Base | en curso | piezas subidas; falta dibujarlas en el juego |
| S3 · Meadow | pendiente | |
| S4 · Swamp | pendiente | |
| S5 · Canyon | pendiente | |
| S7 · Frost y Volcano | pendiente | |
| UI/UX | pendiente | |
| S6 · Luz, vida y rendimiento | pendiente | |

**Último push:** ninguno.

## Subidas a Roblox

| Conjunto | Modelos | Identificadores de malla |
|---|---|---|
| `base` | `100334954245582`, `124427201328522`, `128380845218908` | [assets.json](../../mapgen/approved/base/assets.json) |

## Fallos y pendientes

Ninguno todavía.

## Siguiente

R003-T011 y T012: el cliente dibuja las piezas y el servidor las hace sólidas.

## Reparto con la otra sesión

La sesión del worktree `noche` ya construye la interfaz (colección, ajustes, mando, HUD, avisos, tutorial, corral, tienda
y biomas) en `src/client/UI/`. Para que dos no escriban los mismos archivos, esta sesión juega y captura cada pantalla
y le pasa los problemas; ella los corrige en su rama. Las pruebas se turnan: `bash .superpowers/turno.sh <comando>`.
