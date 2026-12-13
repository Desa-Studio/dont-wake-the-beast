# Texturas de la interfaz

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
Los iconos aún no existen: mientras su identificador esté vacío, la pieza `Icon` dibuja una
ficha con la inicial del nombre.
