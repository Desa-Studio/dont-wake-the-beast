# Entorno de pruebas

Lo que el equipo necesita para publicar y probar fuera de Studio. Aquí van identificadores y
nombres; ningún secreto.

## Repositorio

- GitHub: <https://github.com/Desa-Studio/dont-wake-the-beast> (público, organización Desa-Studio).
- Rama principal: `main`.

## Roblox

| Qué | Valor |
|---|---|
| Grupo | Desa Studio, `592844336` |
| Experiencia de pruebas | Don't Wake the Beast (Test), privada |
| Universo de pruebas | `10785900567` |
| Lugar de pruebas | `139512560352785` |
| Cuenta del ensayo | `148009906` (`BR899C`) |
| Lugar de integración continua | `96120227645577` |
| Universo de producción | Por crear |
| Lugar de producción | Por crear |

El lugar de integración continua es un segundo lugar de la experiencia de pruebas. Las pruebas
automáticas suben ahí su construcción en cada corrida; nadie juega en él. Se llama Don't Wake the
Beast (CI) y se creó el 2026-12-12 desde Studio, con Archivo → «Publicar como…» → «Añadir como
lugar nuevo».

Un servidor del universo de pruebas monta los atajos de desarrollo (`Services/DevTools`): un
escenario con un aviso que añade una bestia al perfil y un letrero con lo que tiene cada perfil.
El universo de producción tiene que ser otro; `tools/arch` lo comprueba contra esta tabla.
La experiencia de pruebas tiene que seguir privada: allí las compras de prueba son gratis y cualquier jugador cambia su modo para todo el servidor.

La experiencia de pruebas se creó el 2026-12-12 desde Studio, a nombre del grupo. Los datos
guardados se comparten por universo: las pruebas de guardado y las claves de Open Cloud apuntan
siempre al universo de pruebas.

## Clave de Open Cloud

- Variable de entorno y secreto de GitHub: `ROBLOX_OPEN_CLOUD_API_KEY`. En GitHub hay dos, uno
  por entorno: el de `staging` publica y el de `ci` corre las pruebas.
- La crea un usuario desde su cuenta, no desde el grupo: la API de publicación de lugares no
  acepta claves de grupo.
- Permisos de la clave de `staging`, todos limitados a la experiencia de pruebas:
  - `universe:publish`: publicar una versión nueva del lugar. Es el que usa `tools/publish`.
  - `universe-places:write`: guardar una versión sin publicarla.
  - `universe.place.luau-execution-session:read` y `:write`: correr las pruebas por Open Cloud.
  - `universe-datastores.objects:read`, `:create`, `:update` y `:list`: pruebas de guardado.
- La integración continua tiene su propia clave, `dwtb-ci`, guardada con el mismo nombre de
  secreto en el entorno `ci` de GitHub. Solo lleva `universe-places:write` y
  `universe.place.luau-execution-session:read` y `:write`, limitados a la experiencia de pruebas:
  una rama que se sube a GitHub no puede publicar ni tocar datos guardados con ella.
- Las corridas por Open Cloud, las de GitHub y las de un equipo local con `--backend open-cloud`,
  comparten el lugar de integración continua. Cada una sube su propia versión del lugar y corre
  contra esa versión, así que pueden coincidir; lo que comparten es el límite de cinco tareas por
  minuto del dueño de la clave.
- Nombre de la clave en el Creator Dashboard: `dwtb-staging`, creada el 2026-12-12, sin restricción
  de IP. Caduca tras 60 días sin uso.
- El entorno `staging` de GitHub ya existe; el secreto lo guarda quien generó la clave.

## Clave de lanzamiento

- Variable de entorno: `ROBLOX_LAUNCH_API_KEY`. La usa `tools/launch` ([lanzamiento-herramienta.md](lanzamiento-herramienta.md)); todavía no existe.
- `lune run tools/launch -- staging production --key` da el enlace para crearla con sus permisos. Caduca a los 30 días y se borra cuando el juego esté en marcha.
- Lee también, y solo eso, los perfiles del juego de pruebas (`tools/rehearse`). De los del juego de verdad, nada.

## Datos guardados

Los borra Roblox a petición de un jugador si su plantilla está registrada. Lo hace `tools/launch`, que lee esta tabla; a mano, Creator Hub → Data Stores Manager → RTBF Deletion.

| Almacén | Tipo | Clave | Qué guarda |
|---|---|---|---|
| `PlayerProfiles` | Normal, por ProfileStore (D41) | `Player_<UserId>` | El perfil |
| `BestSpeed` | Ordenado (D140) | `Player_<UserId>` | El `Speed` más alto que ha tenido, entero |

`BestSpeed` no se escribe desde Studio, ni con el acceso a la API activado: sus atajos llenarían la tabla de marcas inventadas. Para
probarlo hace falta la experiencia de pruebas publicada.

## Dispositivo de referencia

- Teléfono Android de gama baja: por elegir.

## Ajustes de la experiencia de pruebas

- «Enable Studio Access to API Services» (Game Settings → Security): pendiente de activar. Hace
  falta para probar el guardado desde Studio.
