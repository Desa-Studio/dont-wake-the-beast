# Insignias del juego

La lista exacta para crearlas en Roblox. **Ninguna está creada todavía:** hace falta que el dueño del grupo lo autorice.

## Lo que cuesta

- Roblox deja crear **cinco gratis cada 24 horas** por juego (el día cambia a las 00:00 GMT). De la sexta en adelante, el mismo
  día, cada una cuesta **100 Robux**.
- Las doce en tres días: **0 Robux** (cinco, cinco y dos). Las doce de golpe: **700 Robux**.
- El coste es el mismo con dibujo propio o sin él.

Fuente: [Badges, documentación de Roblox](https://create.roblox.com/docs/production/publishing/badges), leída el 2026-12-24.

## La lista

En este orden, que es también el de la página del juego. El dibujo de cada una es `assets/badges/<clave>.png`, de 512 × 512, con lo
importante dentro del círculo que recorta Roblox.

| Día | Clave | Name | Description | Cómo se gana |
|---|---|---|---|---|
| 1 | `FirstBeast` | First Catch! | Bring your first sleeping beast home. | La primera bestia entregada |
| 1 | `FirstRebirth` | Born Again | Do your first rebirth. | El primer renacimiento |
| 1 | `FullPen` | Full House | Fill your pen with beasts. | El corral lleno, con el sitio que tenga en ese momento |
| 1 | `OpenSwamp` | Into the Swamp | Unlock the Swamp. | Abrir `Swamp` |
| 1 | `FirstLegendary` | Living Legend | Bring a Legendary beast home. | La primera `Legendary` entregada |
| 2 | `OpenCanyon` | Canyon Runner | Unlock the Canyon. | Abrir `Canyon` |
| 2 | `OpenFrost` | Ice Cold | Unlock the Frost. | Abrir `Frost` |
| 2 | `OpenVolcano` | Hot Feet | Unlock the Volcano. | Abrir `Volcano` |
| 2 | `FirstCrystal` | Crystal Clear | Bring a Crystal beast home. | La primera `Crystal` entregada |
| 2 | `FirstShadow` | Afraid of the Dark? | Bring a Shadow beast home. | La primera `Shadow` entregada |
| 3 | `GiantCalmed` | Giant Whisperer | Help calm the Giant before it wakes up. | Calmar al Gigante con los demás |
| 3 | `AllBeasts` | Beast Expert | Bring home every beast that isn't Legendary. | Las 20 especies que no son `Legendary` |

## Cómo se crean

Lo hace `tools/launch`, cinco al día y sin aceptar ningún coste ([lanzamiento-herramienta.md](lanzamiento-herramienta.md)). Lee de esta tabla la clave, el nombre y el texto. A mano sería así:

1. [Creator Dashboard](https://create.roblox.com/dashboard/creations) → el juego de **producción** → **Create Badge**. Una insignia
   solo funciona en el juego donde se creó: las del juego de pruebas no sirven en el de verdad.
2. Sube el dibujo, copia `Name` y `Description` de la tabla y deja **Badge is Enabled** encendido.
3. Copia su **Asset ID** en su fila de `src/shared/Config/Badges.luau`. No hay que tocar nada más.

Se pueden crear después del lanzamiento: quien ya lo había hecho recibe la suya la próxima vez que entre. La excepción es
`GiantCalmed`, que no deja rastro en el perfil: esa se gana desde que existe.

## Los dibujos

Los hace `assets/badges/make-badges.py` con las láminas de las bestias aprobadas (`creatures/approved/`). Si una bestia cambia,
se corre otra vez. Cuando haya una `Legendary` aprobada, conviene que la suya la saque a ella: hoy es una Snorehorn dorada con corona.
