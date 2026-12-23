# Plan de S7: Frost y Volcano

Dos etapas nuevas después de Canyon, 200 × 400 cada una (D33, D38). El aspecto está en la tabla «Frost y
Volcano» de [spec.md](spec.md); aquí va lo que hace falta para jugarlas. Encargo del usuario en
[noche.md](noche.md).

## Reglas que no cambian

- Las bestias, los obstáculos, el portón, la barrera, la colección, la Legendary y el panel de biomas usan el
  código de hoy: una etapa es configuración. Si algo está escrito para tres etapas, se generaliza.
- `tests/balance/Final.spec`, `Rebirths.spec`, `Biomes.spec` y `Hauls.spec` pasan sin aflojar ninguna ventana.
- El perfil sigue siendo compatible: quien tiene un perfil de versión 6 entra sin perder nada. `biomes` y
  `collection` ya guardan nombres, así que no hace falta otra versión salvo que una prueba demuestre lo
  contrario.
- Texto del jugador en inglés de EE. UU.

## Contenido

| | Frost | Volcano |
|---|---|---|
| Orden | 4.ª | 5.ª |
| Color del suelo (`Color`) | `220, 230, 240` | `122, 103, 106` |
| Obstáculos | Filas de baches (grietas) de 0,78 a 0,88; 5 rocas de hielo; 2 bestias salvajes. Sin barro | Filas de baches de 0,45 a 0,55; 4 charcos de barro (ceniza blanda); 10 rocas; 3 bestias salvajes |
| Se abre tras | El 5.º renacimiento | El 7.º renacimiento |
| `Common` | Frosty Flopper | Ember Napper |
| `Uncommon` | Glacier Grump | Cinder Slumber |
| `Rare` | Snowdrift Snorer | Magma Mumbler |
| `Epic` | Blizzard Dozer | Obsidian Dreamer |
| `Legendary` | Aurora Slumberer | Eruption King |

- Los números (`weight`, `sleepDrain`, `cageDamage`, `coinsPerSecond`, precios, premios de colección) salen de la
  simulación. Punto de partida: cada especie pesa y da más que la `Epic` de la etapa anterior, como en D81.
- Cada etapa conserva los obstáculos de las anteriores, salvo el barro en Frost: el hielo no tiene barro.

## Tareas

### R003-T037 · Piezas de Frost y Volcano

`mapgen/pieces/{frost,volcano}.py`, `mapgen/scenes/{frost,volcano}.py`. Lámina revisada por un subagente limpio,
que sustituye la aprobación (D32); subida y módulos escritos por `mapgen`.

### R003-T038 · Reglas de Frost y Volcano

- **Archivos:** `Types/Biome`, `Config/{World,Biomes,Beasts,Legendary,BiomePrices,Collection}`,
  `Rules/SpawnRules` (`BIOME_SALT`), `Config/BiomeLooks`, y las pruebas que cuentan tres etapas.
- **Pruebas primero:** el orden de las cinco etapas; toda etapa tiene cuatro especies y una Legendary; un viaje recto
  cruza al menos dos baches en cada etapa; ninguna bestia, roca ni barro cae en algo sólido (20 semillas); un perfil
  de versión 6 guardado con `Canyon` abre `Frost` y `Volcano` cerrados y conserva todo lo demás.

### R003-T039 · Bestias de Frost y Volcano

- **Archivos:** `Config/SpeciesLooks/{Frost,Volcano}`, `Legendary`, `UI/CartTheme` (escena), `GlyphFigures`
  (copo; volcán).
- **Aspecto:** como las de Canyon, por bloques: siluetas distintas entre sí, dormidas, legibles a 40 studs.

### R003-T040 · Balance de cinco etapas

- **Archivos:** `tests/balance/`, `docs/balance.md`.
- **Aceptación:** los ritmos de la spec 001 se cumplen; el jugador simulado abre Frost entre el 5.º y el 6.º
  renacimiento y Volcano entre el 7.º y el 8.º; un viaje a cada etapa rinde más por minuto que uno a la anterior
  para quien la acaba de abrir.

### R003-T041 · Las dos etapas en el juego

Se recorren a pie de punta a punta, con compra del portón, captura, carro y vuelta. Capturas al lado de su lámina.
