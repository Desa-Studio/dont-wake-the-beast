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
| UI/UX | Biomas, hecho aquí; el resto lo lleva la otra sesión | [spec 004](../004-interfaz/spec.md), con lo que se vio jugando |
| S6 · Luz, vida y rendimiento | hecho y medido en PC; falta el teléfono | [rendimiento.md](../../docs/rendimiento.md) |

**Último push:** el commit de esta nota, con la puerta en verde (los anteriores: `f618194` y `7974aa2`).

**Viaje con carro:** el cuarto, vacío, ida y vuelta por las cinco etapas en 121 s; el quinto, con tres bestias, de Canyon a
casa en 58 s. Ninguno se enganchó.

## Subidas a Roblox

| Conjunto | Modelos | Identificadores de malla |
|---|---|---|
| `base` | `100334954245582`, `124427201328522`, `128380845218908` | [assets.json](../../mapgen/approved/base/assets.json) |
| `meadow` | `107915890128749`, `74103541315822` | [assets.json](../../mapgen/approved/meadow/assets.json) |
| `swamp` | `130381532427086`, `117446787814100`, `110076845496274` | [assets.json](../../mapgen/approved/swamp/assets.json) |
| `canyon` | `137278182796433`, `89896414711318`, `104566984529426` | [assets.json](../../mapgen/approved/canyon/assets.json) |
| `frost` | `73691845798076`, `81612434017925`, `124346260402734` | [assets.json](../../mapgen/approved/frost/assets.json) |
| `volcano` | `83706035019063`, `75804466260857`, `119559594952756` | [assets.json](../../mapgen/approved/volcano/assets.json) |
| `hazards` | `134867692624593` (rocas de basalto; sustituye a `82311385465444`), `137692652384548` | [assets.json](../../mapgen/approved/hazards/assets.json) |

Cielos (lado, arriba, abajo): en `src/shared/Config/Ambience.luau`. Vistas de las etapas para el panel de biomas: en
`src/client/UI/ThemeBiomes.luau`. La de Canyon quedó «en revisión» de Roblox al subirla.

## Fallos y pendientes

- El tercer push falló a las 02:53: las auroras nuevas pasaban de 400 bloques; con columnas de 10 studs caben.
- El primer push falló a la 01:40: con dos partidas de la otra sesión abiertas, las pruebas pasaron del tope de 300 s.
  Se repitió sin carga. La otra rama subió ese tope a 600 s; aquí no se ha tocado, para que lo decida el usuario.
- **La CI de GitHub falla en esta rama** aunque en local pasa todo: las pruebas devuelven a Open Cloud 170 MB y el máximo
  son 4, así que allí no se ve ningún resultado. Causa sin encontrar. En `noche-2026-12-22` la CI ya fallaba antes por
  otro motivo: cuatro pruebas de `Carry/Arms.spec`.
- Avisos de la otra sesión para cuando se unan las ramas: con 30 bestias el corral queda apretado y se atraviesan al
  pasear (pide más sitio, sin pisar la entrega ni la placa); y su `UI/World/PlotLabels.luau` ya pone los rótulos
  «Your pen», «Drop here!» y «Your coins», que solo ve el dueño: hay que quedarse con un solo juego de rótulos.
- Para unir las ramas, según la otra sesión: su commit bueno es `72c946d` (2901 de 2901, dato suyo). Su suite usa
  `jest.project.json`: lo que esta rama añade a `test.project.json` va también ahí. Sobra entonces el bucle de
  `BiomeView.spec.luau` que quita etiquetas. Sus ventanas ya traen fondo opaco y crecen en PC (`Window.growthFor`):
  revisar `BiomesPanel`.
  Chocan cinco archivos: los cuatro de antes y `docs/rendimiento.md`, donde se quedan los apartados de ambas.
  `BiomeControls.buy` espera al servidor sin tope y puede dejar Unlock apagado: usar `src/shared/Infra/Requests.luau`.
  Quitar de `Layouts.spec` la excepción `OTHERS = "Biomes"` al traer el panel.
- Sin probar: un teléfono real y varios jugadores a la vez.
- Unir esta rama con `noche-2026-12-22` da choques en `docs/balance.md`, `tests/balance/Hauls.spec.luau`,
  `src/shared/Types/ClientContext.luau` y `tests/client/ClientHarness.luau`. Al unir, `SettingsControls` tiene que
  llamar también a `setDetail` de `SceneryView`, `MapPieceView` y `AmbienceView`.
- La vista de Canyon del panel de biomas quedó en revisión de Roblox al subirla; en el juego ya se ve.

## Siguiente

El visto bueno del usuario a cada zona, y unir las dos ramas cuando lo pida.

## Reparto con la otra sesión

La sesión del worktree `noche` ya construye la interfaz (colección, ajustes, mando, HUD, avisos, tutorial, corral, tienda
y biomas) en `src/client/UI/`. Para que dos no escriban los mismos archivos, esta sesión juega y captura cada pantalla
y le pasa los problemas; ella los corrige en su rama. Acordado a las 00:50: esta sesión lleva solo el panel de
biomas; ventanas, tema, corral, mejoras, renacimiento, colección, ajustes, tienda y HUD son suyos. Las pruebas se turnan: `bash .superpowers/turno.sh <comando>`.
