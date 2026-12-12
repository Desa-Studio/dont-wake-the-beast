# Entorno de pruebas

Lo que el equipo necesita para publicar y probar fuera de Studio. Aquí van identificadores y
nombres; ningún secreto.

## Repositorio

- GitHub: <https://github.com/Desa-Studio/dont-wake-the-beast> (privado, organización Desa-Studio).
- Rama principal: `main`.

## Roblox

| Qué | Valor |
|---|---|
| Grupo | Desa Studio, `592844336` |
| Experiencia de pruebas | Don't Wake the Beast (Test), privada |
| Universo de pruebas | `10785900567` |
| Lugar de pruebas | `139512560352785` |
| Lugar de integración continua | `96120227645577` |
| Universo de producción | Por crear |
| Lugar de producción | Por crear |

El lugar de integración continua es un segundo lugar de la experiencia de pruebas. Las pruebas
automáticas suben ahí su construcción en cada corrida; nadie juega en él. Se llama Don't Wake the
Beast (CI) y se creó el 2026-12-12 desde Studio, con Archivo → «Publicar como…» → «Añadir como
lugar nuevo».

La experiencia de pruebas se creó el 2026-12-12 desde Studio, a nombre del grupo. Los datos
guardados se comparten por universo: las pruebas de guardado y las claves de Open Cloud apuntan
siempre al universo de pruebas.

## Clave de Open Cloud

- Variable de entorno y secreto de GitHub: `ROBLOX_OPEN_CLOUD_API_KEY`. En GitHub vive en el
  entorno `staging`.
- La crea un usuario desde su cuenta, no desde el grupo: la API de publicación de lugares no
  acepta claves de grupo.
- Permisos, todos limitados a la experiencia de pruebas:
  - `universe:publish`: publicar una versión nueva del lugar. Es el que usa `tools/publish`.
  - `universe-places:write`: guardar una versión sin publicarla.
  - `universe.place.luau-execution-session:read` y `:write`: correr las pruebas por Open Cloud.
  - `universe-datastores.objects:read`, `:create`, `:update` y `:list`: pruebas de guardado.
- La integración continua usa de esa clave solo `universe-places:write` y los dos de
  `luau-execution-session`. Hoy comparte la clave y el entorno `staging` con la publicación, así
  que cualquier rama que se sube a GitHub corre con una clave que además publica y lee datos
  guardados.
- Las corridas por Open Cloud, las de GitHub y las de un equipo local con `--backend open-cloud`,
  comparten el lugar de integración continua. Cada una sube su propia versión del lugar y corre
  contra esa versión, así que pueden coincidir; lo que comparten es el límite de cinco tareas por
  minuto del dueño de la clave.
- Nombre de la clave en el Creator Dashboard: `dwtb-staging`, creada el 2026-12-12, sin restricción
  de IP. Caduca tras 60 días sin uso.
- El entorno `staging` de GitHub ya existe; el secreto lo guarda quien generó la clave.

## Dispositivo de referencia

- Teléfono Android de gama baja: por elegir.

## Ajustes de la experiencia de pruebas

- «Enable Studio Access to API Services» (Game Settings → Security): pendiente de activar. Hace
  falta para probar el guardado desde Studio.
