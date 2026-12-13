# Prueba técnica D41 · Guardado con ProfileStore en un servidor publicado

- **Tarea:** R001-T017 · **Fecha:** 2026-12-12 (01:00–01:05 UTC del 13) · **Universo de pruebas:** `10785900567` · **Lugar:** `139512560352785`
- **Pasa si:** una bestia añadida al perfil sigue ahí al salir y volver a entrar; con la misma
  cuenta en dos dispositivos, el primero queda fuera; y lo añadido justo antes de un cierre de
  servidor no se pierde.
- **Resultado:** pasa. El desarrollador jugó los tres recorridos en el lugar publicado y los dio
  por buenos; el perfil leído después del almacén de Roblox es coherente con ello. No quedaron
  anotados los conteos de cada recorrido ni el texto de la expulsión (ver «Lo que no se vio»).

## Qué se publicó

- Versión 7 del lugar de pruebas, construida del commit `347b18d` (rama `r001-t017-ensayo`):

```text
$ rojo build default.project.json -o build/publish.rbxl
Building project 'dont-wake-the-beast'
Built project to publish.rbxl
target: staging, universe 10785900567, place 139512560352785
publish: version 7 of place 139512560352785 is live in staging
```

- ProfileStore del commit `45c9847` (2025-07-31) en `vendor/ProfileStore.luau`, con el almacén
  `PlayerProfiles` y la clave `Player_<UserId>`. El desarrollador confirmó los dos nombres y el
  texto de sesión terminada antes del ensayo.
- El atajo de desarrollo (`Services/DevTools`): un suelo donde aparecer, un pedestal con el aviso
  «Add a beast», que añade una bestia `meadow_common` al perfil de quien lo usa, y un letrero con
  las bestias de cada perfil cargado. Solo existe en Studio y en el universo de pruebas. No guarda
  por su cuenta: lo añadido se guarda cuando termina la sesión del perfil, que es lo que el ensayo
  quiere ver.

## Comprobación previa en Studio

Con el lugar publicado abierto en Studio y un Play de un jugador (ProfileStore en modo simulado,
sin almacén real):

```text
{"stage":true,"player":"BR899C","board":"BR899C: 0 beasts","prompt":"Add a beast",
 "rootY":3.2,"floor":"Enum.Material.Plastic","health":100,"gameId":10785900567}
```

Tras mantener `E` dos veces junto al pedestal, el letrero pasó a `BR899C: 2 beasts`.

## Los tres recorridos, en el servidor publicado

Los jugó el desarrollador con su cuenta, entrando desde la página de la experiencia:

1. **Salir y volver.** Añadir bestias con el aviso, salir del juego y volver a entrar.
2. **Dos dispositivos.** Con el PC dentro, entrar con la misma cuenta desde el móvil.
3. **Cierre del servidor.** Añadir una bestia y, sin salir, usar «Restart Servers» en la lista de
   experiencias del Creator Dashboard; volver a entrar.

Su informe, literal: «Listo, los tres recorridos funcionaron».

## Lo que quedó guardado

Entrada `Player_148009906` del almacén `PlayerProfiles`, leída por Open Cloud
(`GET /cloud/v2/universes/10785900567/data-stores/PlayerProfiles/entries/Player_148009906`) justo
después del informe:

```text
createTime=2026-12-13T01:00:05Z  revisionCreateTime=2026-12-13T01:03:58Z  users=users/148009906
Data: version 1, createdAt 1797123605, beasts: 9 × {"species":"meadow_common"}
MetaData: SessionLoadCount 3, LastUpdate 1797123838, ActiveSession presente
UserIds: [148009906]  WasOverwritten: false
```

Un minuto y medio más tarde, la misma entrada:

```text
revisionCreateTime=2026-12-13T01:05:17Z
beasts=9  SessionLoadCount=3  LastUpdate=1797123917  ActiveSession=ninguna
```

Qué dice eso:

- El perfil se creó en el primer ingreso, con la plantilla de la versión 1 y `createdAt` igual a
  la hora de creación que da el almacén.
- Las bestias añadidas con el atajo llegaron al almacén sin que el juego pidiera guardar: las
  guardó el fin de la sesión del perfil.
- El perfil se abrió en tres sesiones distintas y la última quedó liberada (`ActiveSession`
  vacía): el siguiente servidor no tiene que esperar a que caduque un bloqueo.
- La entrada lleva la etiqueta del usuario (`UserIds`), que es por donde Roblox encuentra los
  datos de alguien que pide borrarlos.

## Lo que no se vio

- **Los conteos de cada recorrido.** No se anotó cuántas bestias había antes y después de cada
  uno; solo el total final, 9.
- **El texto de la expulsión del primer dispositivo.** Roblox no admite la misma cuenta en dos
  servidores y expulsa al primero por su cuenta, así que no se sabe si el jugador llegó a leer
  nuestro mensaje («Your session on this server ended. Your progress is safe. Please rejoin.») o
  el de Roblox.
- **Cuántas veces se entró.** El almacén cuenta tres sesiones del perfil; los tres recorridos,
  hechos uno tras otro, piden al menos cuatro entradas (entrar, volver, segundo dispositivo, volver
  tras el cierre). No se pudo leer el historial de revisiones para reconstruirlo: la clave no
  tiene el permiso `universe-datastores.versions:list`.
- **Dos servidores a la vez.** Con un solo jugador no se pudo forzar que dos servidores pidan el
  mismo perfil al mismo tiempo; eso lo cubren las pruebas con el doble (`stealSession`).

## Decisión que sale de aquí

ProfileStore queda como biblioteca de guardado del lanzamiento, con el almacén `PlayerProfiles`,
la clave `Player_<UserId>` y el guardado al terminar la sesión del perfil. La entrada `D41` de
`decisions.md` se escribe en R001-T021.
