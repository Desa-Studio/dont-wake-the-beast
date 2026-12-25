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

`staging` es el juego de pruebas. La clave se lee de la variable `ROBLOX_LAUNCH_API_KEY`; no se imprime y solo se manda a direcciones `https://*.roblox.com`. Si Roblox
redirigiera a otro sitio, Lune la seguiría: no hay forma de impedírselo. Un programa ya abierto
no ve una variable recién guardada: `$env:ROBLOX_LAUNCH_API_KEY = [Environment]::GetEnvironmentVariable('ROBLOX_LAUNCH_API_KEY', 'User')`.

## Los pasos

| Paso | Qué pone | De dónde sale | Qué cuida |
|---|---|---|---|
| `settings` | Nombre, descripción, ocho plazas y aparatos | [pagina.md](pagina.md), `Config/Game` | Solo cambia lo distinto. El juego de pruebas conserva su nombre |
| `forget` | Qué datos borra Roblox cuando un jugador lo pide | «Datos guardados» de [entorno.md](entorno.md) | Suma a lo que haya; si alguien dejó cambios sin publicar, para |
| `passes`, `products` | 3 pases y 14 productos, con su dibujo | [precios.md](precios.md) y `Config/Shop`, que tienen que coincidir | Los busca por número y por nombre, y otra vez justo antes de crear cada uno. Con dos iguales, o si falta uno que ya creó, para |
| `badges` | 12 insignias, cinco al día | [insignias.md](insignias.md) | Solo en producción. Dice a Roblox que acepta pagar 0: si costara algo, la rechaza |
| `languages` | Español y portugués, con su nombre y descripción | [pagina.md](pagina.md) | El juego de pruebas gana los idiomas y conserva sus nombres |
| `texts` | Los 497 textos del juego, y enciende su uso | `assets/page/locale/game.csv` | Manda solo los que cambian, y enseña cada traducción que va a sustituir |
| `images` | Icono y seis miniaturas de la página | `assets/page/` | Sube cada imagen una vez. Respeta un vídeo que ya esté y no cambia un icono puesto a mano sin `--replace` |
| `home` | Las cinco miniaturas de la portada de Roblox | `assets/page/` | No cambia las que alguien haya elegido a mano sin `--replace` |

Los números de pases, productos e insignias se escriben solos en `Config/Shop.luau` y `Config/Badges.luau`: después hay que hacer commit y publicar.

**`tools/launch-record.json` es su memoria:** qué ha creado en cada juego y qué subida esperaba. **Hay que hacer commit de él después de cada `--apply`.** Repetir una orden no crea nada
dos veces mientras ese archivo esté; sin él, los pases, productos e insignias se encuentran por su nombre, y las imágenes paran y lo dicen. Dos personas no deben usarla a la vez.

**Si una creación se corta a medias,** nadie sabe si Roblox la hizo: la herramienta la busca y, si no aparece, para. Mírala en el panel a los pocos minutos. Si de verdad no está, se repite la
orden con `--retry`, un solo paso cada vez.

**Cada artículo de `Config/Shop.luau` lleva dos números:** `TestId`, el del juego de pruebas, y `LiveId`, el del de verdad. El juego elige solo el suyo (`Rules/ShopIds`), así que crear en
producción no estropea las pruebas ni al revés. Las insignias se crean solo en producción.

## El ensayo del guardado

`lune run tools/rehearse -- --before` va **antes** de publicar en pruebas una versión que cambia el perfil, y `--after`, después de jugar ([protocolo](../specs/011-tercer-ciclo/ensayo-guardado.md)).
La memoria guarda hasta dónde se llegó y `tools/publish` la mira: sin la primera lectura no publica en pruebas, y sin el visto bueno, tampoco en producción. `--without-rehearsal` se lo
salta, avisando. Cada versión nueva del perfil pide su ensayo. Cuando la clave de lanzamiento ya no
exista, `lune run tools/rehearse -- --key` da el enlace de una que solo lee esos perfiles.

## Publicar en producción

Con el sí del usuario para esa vez. Antes, `--apply passes,products` en producción pone sus números, y `--look` tiene que decir de cada uno «is there»; se hace commit y:

```powershell
$env:ROBLOX_OPEN_CLOUD_API_KEY = $env:ROBLOX_LAUNCH_API_KEY; lune run tools/publish -- production
```

## Lo que Roblox no deja hacer con una herramienta

| Qué | Por qué |
|---|---|
| Verificar la cuenta, pagar, contestar el cuestionario, elegir género | No hay ninguna operación para ello en la definición de su API |
| Tabla de líderes | Existe un `LeaderboardsConfig`, pero su formato no está documentado |
| Hacerlo público | Existe (`activate`), pero no se usa: decide quién entra, y eso lo pulsa una persona |
| Crear el juego | Existe, en pruebas, pero pide una clave que valga para todos los juegos de la cuenta |

## Sin confirmar

- Buena parte de estas operaciones están marcadas por Roblox como `EXPERIMENTAL` o `BETA`: insignias, traducciones y portada pueden cambiar. **El primer uso va en el juego de
  pruebas**, menos las insignias, que solo sirven en el juego donde se crean. Si una falla, su paso para, los demás siguen, y queda el camino a mano de [pagina.md](pagina.md) e [insignias.md](insignias.md).
- Que el enlace de la clave marque los once permisos: hay que estar dentro para verlo. El formulario avisa de los que se salta.
- Que crear un producto «a la venta» no lo deje como `Listed`, que se vende también fuera del juego.
- Que `shouldUseLocalizationTable` sea la casilla **Use Translated Content** del panel.

## Fuentes, leídas el 2026-12-25

- [Definición de la API](https://create.roblox.com/docs/cloud), del 18 de diciembre: rutas, campos y permisos.
- [Iconos y miniaturas](https://create.roblox.com/docs/cloud/guides/experience-icons-and-thumbnails), [claves y enlaces con permisos](https://create.roblox.com/docs/cloud/auth/api-keys),
  [insignias](https://create.roblox.com/docs/production/publishing/badges) y [llegar a menores de 16](https://create.roblox.com/docs/production/publishing/kids-and-select).
- Las skills `rbx-open-cloud-usage`, `rbx-permissions` y `rbx-docs-search` de Roblox Studio.
