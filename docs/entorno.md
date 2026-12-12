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
| Universo de producción | Por crear |
| Lugar de producción | Por crear |

La experiencia de pruebas se creó el 2026-12-12 desde Studio, a nombre del grupo. Los datos
guardados se comparten por universo: las pruebas de guardado y las claves de Open Cloud apuntan
siempre al universo de pruebas.

## Clave de Open Cloud

- Variable de entorno y secreto de GitHub: `ROBLOX_OPEN_CLOUD_API_KEY`. En GitHub vive en el
  entorno `staging`.
- La crea un usuario desde su cuenta, no desde el grupo: la API de publicación de lugares no
  acepta claves de grupo.
- Permisos, limitados al universo de pruebas: publicar lugares (`universe-places:write`), sesiones
  de ejecución de Luau (lectura y escritura) y DataStores (lectura y escritura).
- Operaciones concretas: `universe-places:write`, `universe.place.luau-execution-session:read` y
  `:write`, y `universe-datastores.objects:read`, `:create`, `:update` y `:list`.
- Nombre de la clave en el Creator Dashboard: `dwtb-staging`.
- Estado: pendiente de generar. El entorno `staging` de GitHub ya existe; falta guardar el secreto.

## Dispositivo de referencia

- Teléfono Android de gama baja: por elegir.

## Ajustes de la experiencia de pruebas

- «Enable Studio Access to API Services» (Game Settings → Security): pendiente de activar. Hace
  falta para probar el guardado desde Studio.
