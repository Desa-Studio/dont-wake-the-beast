# Texturas e iconos de la interfaz

Imágenes propias del equipo, dibujadas desde cero por `make-textures.ps1` (PowerShell con
System.Drawing). Están subidas bajo el grupo Desa Studio; sus identificadores viven en
`src/client/UI/Assets.luau`, que es el único archivo del juego que los nombra.

| Archivo | Para qué | Identificador |
|---|---|---|
| `studs.png` | Mosaico de bloques, blanco sobre transparente, sobre caras y paneles | `112772574349214` |
| `sunburst.png` | Rayos que giran detrás del icono de una casilla | `129851944857731` |
| `header.png` | Cabecera de bloques de una ventana | `88506421989981` |
| `panel-common.png` | Panel de rareza | `84683795048134` |
| `panel-uncommon.png` | Panel de rareza | `73364082777027` |
| `panel-rare.png` | Panel de rareza | `97267176981367` |
| `panel-epic.png` | Panel de rareza | `81891871923009` |
| `panel-legendary.png` | Panel de rareza | `132754729076174` |
| `panel-mythic.png` | Panel de rareza | `85073245608161` |
| `panel-divine.png` | Panel de rareza | `139234139682642` |
| `panel-cosmic.png` | Panel de rareza | `91103743771090` |
| `shine.png` | Destello en diagonal; subido, sin usar todavía | `83022457058552` |
| `focus.png` | Aro de foco para mando; subido, sin usar todavía | `87111980701460` |

Para rehacerlas: `powershell -File assets/ui/make-textures.ps1 -OutDir assets/ui`. Una imagen que
cambia se sube de nuevo bajo el grupo y su identificador nuevo se anota aquí y en `Assets.luau`.

## Iconos

Desde el 2026-12-25 los iconos son los de [iconos/](iconos/README.md), en color. Los dibuja `vector/export.py`.

Los blancos anteriores (`icon-*.png`, de `make-icons.ps1`) ya no salen en el juego.

---

## Los blancos anteriores: viaje

`make-icons.ps1` dibuja desde cero, igual que las texturas, los iconos del viaje: blancos sobre
transparente, a 256 px, con un contorno oscuro para que se lean sobre cualquier color. Se rehacen
con `powershell -File assets/ui/make-icons.ps1 -OutDir assets/ui` y se suben con la herramienta
`upload_image` del MCP de Roblox Studio, que solo acepta URL: se sirven un momento desde
`http://127.0.0.1` (por ejemplo `python -m http.server`) sobre una copia de los PNG. Subidos el
2026-12-13.

| Archivo | Para qué | Identificador |
|---|---|---|
| `icon-sleep.png` | Barra `Sleep` (luna con dos Z) | `120634784226196` |
| `icon-sprint.png` | Botón `Sprint` (rayo con líneas de velocidad) | `78275656657765` |
| `icon-calm.png` | Botón `Calm` (dos notas de nana) | `110467313817951` |
| `icon-reach.png` | Indicador de peso `Easy` (marca de visto) | `75919921121731` |
| `icon-tight.png` | Indicador de peso `Risky` (reloj de arena) | `75863697092770` |
| `icon-heavy.png` | Indicador de peso `Too heavy` (pesa) | `126614664224236` |
| `icon-help.png` | `Calm` para otro jugador (corazón con más); subido, sin usar todavía | `95988917633350` |

## Iconos de la economía (R001-T042)

Dibujados por el mismo `make-icons.ps1` y subidos con `upload_image` el 2026-12-13, como los del
viaje.

| Archivo | Para qué | Identificador |
|---|---|---|
| `icon-coin.png` | Contador de monedas (moneda con estrella) | `125655748358833` |
| `icon-paw.png` | Botón y panel `Pen`, bestias del corral (huella) | `78887368177384` |
| `icon-upgrades.png` | Botón y panel `Upgrades` (flecha hacia arriba) | `82661825144513` |
| `icon-feeder.png` | Mejora `Feeder` (cuenco con comida) | `76361654800125` |
| `icon-softgrip.png` | Mejora `Soft Grip` (manopla acolchada) | `82062886396664` |
| `icon-lock.png` | Mejora bloqueada hasta tener carro (candado) | `86211443599412` |
| `icon-check.png` | Mejora en su nivel máximo (insignia con visto) | `100537534429968` |

`Calm Kit` usa `icon-calm.png`; `Cage` y `Suspension` usarán `Cart`, que aún no existe (el panel de
renacimiento también lo usa para `+ Cart`).

## Iconos del progreso (R001-T055)

Dibujados por el mismo `make-icons.ps1` y subidos con `upload_image` el 2026-12-13.

| Archivo | Para qué | Identificador |
|---|---|---|
| `icon-speed.png` | Contador de `Speed` (velocímetro) | `98134486531157` |
| `icon-treadmill.png` | Botón `Train`/`Stop` y recompensa `Treadmill level` del renacimiento (caminadora) | `106935310089306` |
| `icon-energydrink.png` | Botón `Energy Drink` (lata con rayo) | `75362174183374` |
| `icon-rebirth.png` | Botón y panel `Rebirth` (dos flechas en círculo) | `111359991876853` |

## Iconos de la tienda (R001-T082)

Dibujados por el mismo `make-icons.ps1` el 2026-12-22 y **sin subir**: no tienen identificador.
Mientras tanto, `Glyph` dibuja la figura de cada uno (`GlyphFigures.luau`). Al subirlos, el
identificador va a `Assets.Icons` con el nombre del icono y la figura deja de verse.

| Archivo | Para qué |
|---|---|
| `icon-shop.png` | Botón y panel `Shop` (bolsa con estrella) |
| `icon-speedx2.png` | `x2 Speed` |
| `icon-speedx4.png` | `x4 Speed` |
| `icon-speedx8.png` | `x8 Speed` |
| `icon-speedx16.png` | `x16 Speed` |
| `icon-speedx32.png` | `x32 Speed` (una estrella por escalón desde el quinto) |
| `icon-speedx64.png` | `x64 Speed` |
| `icon-speedx128.png` | `x128 Speed` |
| `icon-speedx256.png` | `x256 Speed` |
| `icon-doublecoins.png` | `2x Coins` (dos monedas) |
| `icon-autocollect.png` | `Auto Collect` (imán con moneda) |
| `icon-vip.png` | `VIP`, para T078 (corona) |
| `icon-coinssmall.png` | `Bag of Coins` (saco) |
| `icon-coinsmedium.png` | `Chest of Coins` (cofre) |
| `icon-coinslarge.png` | `Vault of Coins` (caja fuerte) |
| `icon-calmrefill.png` | `Calm Refill` (nota con más) |
| `icon-instantrepair.png` | `Instant Repair` (martillo) |
| `icon-secondchance.png` | `Second Chance`, para T108 (corazón con más) |

Los demás iconos de `Assets.Icons` aún no existen: mientras su identificador esté vacío, la pieza
`Icon` dibuja una ficha con la inicial del nombre.
