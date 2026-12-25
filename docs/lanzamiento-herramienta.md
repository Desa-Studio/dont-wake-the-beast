# La herramienta del lanzamiento

`tools/launch` pone en Roblox todo lo que su API permite, con lo que ya está aprobado en el repositorio. **Sin `--apply` no cambia nada.** Hasta el 2026-12-25 no se ha
usado contra Roblox: está probada contra uno de mentira, en memoria.

## Órdenes

| Orden | Qué hace | Necesita |
|---|---|---|
| `lune run tools/launch -- production` | Enseña el plan entero: nombres, precios, textos y dibujos | Nada: ni clave ni red |
| `lune run tools/launch -- staging production --key` | Da el enlace que abre el formulario de la clave con los permisos marcados | Los números de los dos juegos en [entorno.md](entorno.md) |
| `lune run tools/launch -- production --look` | Lee Roblox y dice qué falta y cuántos jugadores muy activos van, de los 100 | La clave |
| `lune run tools/launch -- production --apply passes,products` | Hace esos pasos. `all`, todos | La clave **y el sí del usuario para esa ejecución** |

`staging` es el juego de pruebas. La clave se lee de la variable `ROBLOX_LAUNCH_API_KEY`; ni se imprime ni sale hacia nada que no sea `https://*.roblox.com`. Un programa ya abierto
no ve una variable recién guardada: `$env:ROBLOX_LAUNCH_API_KEY = [Environment]::GetEnvironmentVariable('ROBLOX_LAUNCH_API_KEY', 'User')`.

## Los pasos

| Paso | Qué pone | De dónde sale | Qué cuida |
|---|---|---|---|
| `settings` | Nombre, descripción, ocho plazas y aparatos | [pagina.md](pagina.md), `Config/Game` | Solo cambia lo distinto |
| `passes`, `products` | 3 pases y 14 productos, con su dibujo | [precios.md](precios.md) y `Config/Shop`, que tienen que coincidir | Los busca por número y por nombre antes de crearlos; con dos iguales, para |
| `badges` | 12 insignias, cinco al día | [insignias.md](insignias.md) | Dice a Roblox que acepta pagar 0: si costara algo, la rechaza |
| `languages` | Español y portugués, con su nombre y descripción | [pagina.md](pagina.md) | — |
| `texts` | Los 497 textos del juego, y enciende su uso | `assets/page/locale/game.csv` | Manda solo los que cambian |
| `images` | Icono y seis miniaturas de la página | `assets/page/` | Sube cada imagen una vez (`assets/page/uploads.json` lo recuerda) y respeta un vídeo que ya esté |
| `home` | Las cinco miniaturas de la portada de Roblox | `assets/page/` | No pisa las que alguien haya elegido a mano |

Los números de pases, productos e insignias se escriben solos en `Config/Shop.luau` y `Config/Badges.luau`: después hay que hacer commit y publicar. También hay que hacer commit de
`uploads.json`. **Repetir una orden no crea nada dos veces;** si algo falla a medias, se corrige y se repite.

**`Config/Shop.luau` guarda los números de un solo juego.** Antes de publicar en uno, repite `--apply passes,products` para ese: no crea nada, solo vuelve a poner sus números. Así
las pruebas venden lo de pruebas y producción, lo suyo. Las insignias se crean solo en producción.

## Publicar en producción

Con el sí del usuario para esa vez, y después de que `--look` diga que no falta nada:

```powershell
$env:ROBLOX_OPEN_CLOUD_API_KEY = $env:ROBLOX_LAUNCH_API_KEY; lune run tools/publish -- production
```

## Lo que Roblox no deja hacer con una herramienta

| Qué | Por qué |
|---|---|
| Verificar la cuenta, pagar, contestar el cuestionario, elegir género | No hay ninguna operación para ello en la definición de su API |
| Tabla de líderes y borrado de datos (RTBF) | Tampoco |
| Hacerlo público | Existe (`activate`), pero no se usa: decide quién entra, y eso lo pulsa una persona |
| Crear el juego | Existe, en pruebas, pero pide una clave que valga para todos los juegos de la cuenta |

## Sin confirmar

- Buena parte de estas operaciones están marcadas por Roblox como `EXPERIMENTAL` o `BETA`: insignias, traducciones y portada pueden cambiar. **El primer uso va en el juego de
  pruebas.** Si una falla, su paso para, los demás siguen, y queda el camino a mano de [pagina.md](pagina.md) e [insignias.md](insignias.md).
- Que el enlace de la clave marque los once permisos: hay que estar dentro para verlo. El formulario avisa de los que se salta.
- Que crear un producto «a la venta» no lo deje como `Listed`, que se vende también fuera del juego.
- Que `shouldUseLocalizationTable` sea la casilla **Use Translated Content** del panel.

## Fuentes, leídas el 2026-12-25

- [Definición de la API](https://create.roblox.com/docs/cloud), del 18 de diciembre: rutas, campos y permisos.
- [Iconos y miniaturas](https://create.roblox.com/docs/cloud/guides/experience-icons-and-thumbnails), [claves y enlaces con permisos](https://create.roblox.com/docs/cloud/auth/api-keys),
  [insignias](https://create.roblox.com/docs/production/publishing/badges) y [llegar a menores de 16](https://create.roblox.com/docs/production/publishing/kids-and-select).
- Las skills `rbx-open-cloud-usage`, `rbx-permissions` y `rbx-docs-search` de Roblox Studio.
