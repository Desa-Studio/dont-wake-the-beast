# Ensayo D64 · Migración del perfil a la versión 2 en staging

> **Sustituido el 2026-12-25** por [un solo ensayo](../../011-tercer-ciclo/ensayo-guardado.md), sin haberse hecho. Se conserva como historia.

- **Tarea:** R001-T039 · **Universo de pruebas:** `10785900567` · **Lugar:** `139512560352785`
- **Estado:** **pendiente.** Este archivo es el protocolo, listo para ejecutar; los resultados se
  anotan abajo cuando alguien lo ejecute. R001-T039 escribió el protocolo y no publicó, no
  reinició servidores ni leyó el almacén.
- **Pasa si:** un perfil versión 1 real de staging se lee como versión 2 con las mismas bestias y
  todo lo nuevo a 0; tras entregar, cobrar y salir, el almacén guarda la versión 2 con la bestia
  nueva, el saldo y `settledAt`; y al volver en otro servidor el saldo es el mismo.
- **Recoge:** el aplazado del sprint 1 «Repetir el ensayo de guardado con conteos y permiso de
  revisiones» (ver [D41-profilestore.md](D41-profilestore.md), «Lo que no se vio»).
- **Encadenado con D74:** el ensayo del perfil versión 3
  ([D74-migracion-perfil-v3.md](D74-migracion-perfil-v3.md)) va detrás de este. Si este no está
  terminado cuando se publique en staging una versión con R001-T046 (perfil versión 3), ya no se
  puede seguir: publicar la versión 24 queda prohibido y el perfil versión 1 pasa a la 3 en una
  carga. Entonces lo cubre el camino B de D74: su paso 1 es el paso 1 de este ensayo (se anota en
  «Lecturas», abajo) y su paso 3 incluye la entrega y el cobro de este. Lo único que no se ve es un
  perfil versión 2 guardado por la versión 24, y se anota en «Lo que no se vio».

## Antes de empezar

Cada punto se comprueba y se anota en «Resultados». Si uno falla, el ensayo no empieza.

| # | Comprobación | Esperado |
|---|---|---|
| P1 | La clave de staging (variable `ROBLOX_OPEN_CLOUD_API_KEY`, clave `dwtb-staging`) tiene `universe-datastores.objects:read` y `universe-datastores.versions:list` (precondición 1 de [plan-s3.md](../plan-s3.md#precondiciones-y-riesgos)) | Sí. Si falta, se sigue con el tablero de `DevTools` en lugar de las lecturas por Open Cloud y la nota lo dice |
| P2 | La versión publicada del lugar de staging es la del sprint 2 | 23. Si es mayor, alguien publicó una rama con R001-T035 y el perfil de partida puede ser ya versión 2: se anota y se busca otra cuenta con perfil versión 1 |
| P3 | La rama que se publica tiene R001-T035, R001-T039 y la línea A hasta R001-T037 (`Wallet`, `Pen`, placa de cobro, con `EconomyRules` de R001-T036) | Sí. Sin R001-T037 no hay monedas ni nadie escribe `settledAt` (lo pone al día `Pen` en sus liquidaciones y al salir, D63): el paso 3 no puede cobrar y el paso 4 no puede pedir `coins > 0` ni `settledAt` distinto de 0 |
| P4 | Una cuenta de prueba con perfil versión 1 en staging (precondición 2) | La del desarrollador de D41, con 9 bestias, si nadie la tocó desde el 2026-12-13 |
| P5 | `lune run tools/check` en la rama que se publica | `check: 6 steps passed` |

Las lecturas usan la skill `rbx-open-cloud-usage` y, ante un 403, `rbx-permissions`, del MCP de
Roblox Studio, con `open_cloud_invoke`. La clave nunca se muestra: se nombra la variable.

## Pasos

### 1. Leer el perfil versión 1

`GET /cloud/v2/universes/10785900567/data-stores/PlayerProfiles/entries/Player_<UserId>` y, con
P1, la lista de revisiones de la misma entrada.

Anotar: `version`, número de bestias, especie y mutación de cada una, `createdAt`,
`MetaData.SessionLoadCount`, si hay `ActiveSession`, `UserIds`, `revisionCreateTime` y cuántas
revisiones lista.

Esperado: `version = 1`, 9 bestias `meadow_common` sin mutación (si es la cuenta de D41), sin
`ActiveSession`, sin `coins`, `uncollected`, `settledAt` ni `upgrades`.

### 2. Publicar y reiniciar

1. `lune run tools/publish -- staging` desde la rama de P3 (D52). Anotar el commit y la versión
   del lugar que imprime (esperado: 24 o mayor).
2. Reiniciar los servidores del universo para que nadie caiga en uno de la versión 23, que no lee
   la versión 2 y expulsa con «We couldn't load your data». La llamada de Open Cloud se busca
   antes en la documentación con `rbx-open-cloud-usage` y no se da por supuesta. Si no existe o la
   clave no tiene el permiso, se espera a que la lista de servidores del lugar quede vacía.
   Anotar cuál de las dos cosas se hizo.

Desde aquí no se publica en staging ninguna versión 23 o anterior (D64, «Vuelta atrás»).

### 3. Jugar

La persona entra desde la página de la experiencia y, en este orden:

1. mira el corral y el contador de monedas: anota cuántas bestias ve y el saldo (esperado: las del
   paso 1 y 0 monedas; sin aviso de regreso, porque `settledAt = 0` no produce nada en la
   ausencia);
2. captura una bestia y la entrega en su zona: anota especie y mutación;
3. espera a que el corral acumule monedas y pisa la placa de cobro: anota el saldo tras cobrar;
4. sale del juego y anota la hora.

Con el corral por encima de su capacidad (9 bestias caben en 10; si la cuenta tuviera más de 10,
D64 conserva todas y el corral no acepta otra): anotar si la entrega se aceptó o quedó esperando.

### 4. Leer el perfil versión 2

La misma lectura del paso 1, un minuto después de salir (el almacén guarda al terminar la sesión
del perfil).

Esperado: `version = 2`; las bestias del paso 1 en el mismo orden y, al final, la entregada;
`coins` igual al saldo que vio la persona tras cobrar (> 0); `uncollected` ≥ 0; `settledAt`
distinto de 0 y cercano a la hora de salida (hora Unix); los seis niveles de `upgrades` a 0;
`createdAt` igual al del paso 1; `SessionLoadCount` uno más que en el paso 1; sin
`ActiveSession`; `UserIds` con la cuenta.

### 5. Volver en otro servidor

Con el servidor anterior cerrado (un servidor vacío se cierra solo; si la lista de servidores
aún lo muestra, se espera), la persona vuelve a entrar.

Anotar: el saldo que muestra el contador (esperado: el `coins` del paso 4), el aviso de regreso
con lo producido en la ausencia (como mucho 7.200 s de producción, D63) y, tras salir, una lectura
más: `coins` igual o mayor, `SessionLoadCount` uno más, sin `ActiveSession`.

### 6. Revisiones

Con P1, listar las revisiones de la entrada. Anotar cuántas hay y su hora.

Esperado: al menos una revisión nueva por cada sesión cerrada (pasos 3 y 5) más las de los
guardados periódicos y de las entregas (`Persistence.saveNow`). Una revisión de menos indica una
sesión que no guardó al cerrarse.

## Conteos esperados

| Lectura | `version` | Bestias | `coins` | `settledAt` | `upgrades` | `SessionLoadCount` | `ActiveSession` |
|---|---|---|---|---|---|---|---|
| Paso 1 | 1 | N (9 en la cuenta de D41) | — | — | — | S | ninguna |
| Paso 4 | 2 | N + 1 | C > 0 | ≠ 0 | todos 0 | S + 1 | ninguna |
| Paso 5 | 2 | N + 1 | ≥ C | ≥ el del paso 4 | todos 0 | S + 2 | ninguna |

## Resultados

Empezado el 2026-12-13 por el agente del cierre del sprint 3 (R001-T044), sin persona; parado
en P1.

### Antes de empezar

| # | Resultado |
|---|---|
| P1 | Falla por la vía del MCP de Studio: `open_cloud_invoke` responde «Scope 'universe-datastores.objects:read' has not been granted» (y lo mismo con `versions:list`). Se conceden en Studio, ajustes del Assistant, «MCP Permissions». Los permisos de la clave `dwtb-staging` no se comprobaron |
| P2 | 24, no 23: el agente publicó la versión 24 desde `0bff1ac` (paso 2.1) antes de leer el perfil. Nadie ha entrado en la 24 con la cuenta de D41, así que su perfil sigue siendo versión 1 hasta que entre: **el paso 1 va antes de esa entrada** |
| P3 | Sí: `0bff1ac` lleva T035–T043 |
| P4 | Sin comprobar (pide la lectura de P1) |
| P5 | `check: 6 steps passed in 40 s`, 823 pruebas |

### Lecturas

Pendiente (pasos 1, 4, 5 y 6, con la salida de cada lectura sin la clave).

### Lo que vio la persona

Pendiente (paso 3 y 5).

### Lo que no se vio

Pendiente.
