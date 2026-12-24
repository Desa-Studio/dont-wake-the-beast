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
- Sin probar: un teléfono real y varios jugadores a la vez.
- La vista de Canyon del panel de biomas quedó en revisión de Roblox al subirla; en el juego ya se ve.

## La unión con la interfaz (2026-12-23, pedida por el usuario)

Rama `r003-union`, cortada de `r003-mapa-voxel` (`145abba`), con `noche-2026-12-22` hasta `db51a0c` (cierre de la interfaz,
criaturas nuevas de Meadow, `Speed` hasta x256 y tabla de líderes). En GitHub está en `2d3e318`; la suma de `db51a0c` es solo local.

**Qué se arregló al juntarlas,** además de los cinco choques de git:

- `Beast effects` no llegaba al mapa, y en un aparato que arranca en `Low` las sombras seguían encendidas (D63).
- Comprar una etapa esperaba sin límite: ahora se puede repetir a los 8 s, y el servidor cobra una vez (D63).
- El rótulo «Your pen» quedaba detrás del letrero nuevo (D62).
- «Unlock Volcano: 32,000,000» no cabía en su botón: desde un millón se escribe `32M`.
- La marca `Risky` avisa de más en el mapa nuevo; `Marks.spec` cambia su límite (D61). Es cuestión de balance.
- Las pruebas agotaban la memoria de Studio: el arnés del cliente no soltaba lo que cada prueba conectaba
  (`tests/client/HarnessTroves.luau`). Con eso, la suite tiene diez minutos de tope, también en el ejecutor.

**Jugado en Studio:** compra de Swamp, quinto carro de la base a Volcano y vuelta, captura y entrega en Meadow, `Biomes`,
`Index`, `Settings` con `Low`, y el HUD en un iPhone 7 simulado. Capturas en [jugado/union/](jugado/union/).

**Queda:**

- El corral lleno: con 10 criaturas de Meadow se ve bien, con 20 algunas se tocan y con 30 se atraviesan. El recinto donde
  pasean mide 26 × 18 studs. Agrandarlo o enseñar menos bestias es decisión del usuario.
- La tienda (R001-T123, de la otra sesión): un `x2 Speed` repetido con un cliente modificado puede pagar tanto como una `Bag of
  Coins`. Avisada; hay que cerrarlo antes de vender nada.
- La CI de GitHub: fallaban las cuatro pruebas de los hombros R6, porque el lugar de la nube no da pasos de simulación; ahora
  corren solo en Studio, como las de `HumanoidEvents`. Queda otro límite: la tarea de Open Cloud se corta a los cinco minutos
  y la suite dura más o menos eso; hay que partirla.

## Siguiente

El visto bueno del usuario a cada zona, y decidir si `r003-union` se sube a GitHub y entra en `main`.

## Reparto con la otra sesión

La sesión del worktree `noche` ya construye la interfaz (colección, ajustes, mando, HUD, avisos, tutorial, corral, tienda
y biomas) en `src/client/UI/`. Para que dos no escriban los mismos archivos, esta sesión juega y captura cada pantalla
y le pasa los problemas; ella los corrige en su rama. Acordado a las 00:50: esta sesión lleva solo el panel de
biomas; ventanas, tema, corral, mejoras, renacimiento, colección, ajustes, tienda y HUD son suyos. Las pruebas se turnan: `bash .superpowers/turno.sh <comando>`.
