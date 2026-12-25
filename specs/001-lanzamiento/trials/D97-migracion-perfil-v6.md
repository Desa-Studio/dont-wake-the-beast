# Ensayo D97 · Migración del perfil a la versión 6 en staging

> **Sustituido el 2026-12-25** por [un solo ensayo](../../011-tercer-ciclo/ensayo-guardado.md), sin haberse hecho. Se conserva como historia.

- **Tarea:** R001-T088 · **Universo de pruebas:** `10785900567` · **Lugar:** `139512560352785`
- **Estado:** **pendiente.** Este archivo es el protocolo, listo para ejecutar; los resultados se
  anotan abajo cuando alguien lo ejecute. R001-T088 no publicó, no reinició servidores ni leyó el
  almacén.
- **Pasa si:** el perfil real de la cuenta de prueba, leído antes de publicar (versión 1 a 5), se lee
  después como versión 6 con las especies y mutaciones de su corral en `collection`, `Meadow` en
  `collectionClaimed` y `settings` con lo que la persona cambió; lo demás queda intacto; y en otro
  servidor el premio de `Meadow` sigue cobrado y no se puede volver a cobrar.
- **Va detrás de:** los ensayos D64 ([D64-migracion-perfil-v2.md](D64-migracion-perfil-v2.md)), D74
  ([D74-migracion-perfil-v3.md](D74-migracion-perfil-v3.md)), D79
  ([D79-migracion-perfil-v4.md](D79-migracion-perfil-v4.md)) y D92
  ([D92-migracion-perfil-v5.md](D92-migracion-perfil-v5.md)), los cuatro sin hacer al escribir esto.

## Dos caminos, un solo perfil

La migración pone en una carga lo que le falte al perfil. El camino sale de la `version` que lee el
paso 1, no de lo que se crea del almacén.

| Camino | `version` del paso 1 | Qué cubre |
|---|---|---|
| A | 5 (D92 hecho con una build del sprint 6) | 5 → 6. Es el preferido |
| B | 1 a 4 (falta D92 y quizá los anteriores) | Las que falten hasta la 6, en una carga. El paso 1 cuenta también como el de cada ensayo sin hacer, y el paso 3 incluye lo que ellos piden |

Lo que un paso 1 cuente para otro ensayo se anota también en el archivo de ese ensayo. En el camino B,
D92 pide una build sin la versión 6 (su P3): deja de poder hacerse solo, y su archivo lo dice.

## Antes de que nadie entre en una versión 6

Las cinco son obligatorias. Si falta una, nadie entra.

1. **Leer y anotar el perfil de partida** (paso 1). La cuenta de D41 (`Player_148009906`) no entra en
   ningún servidor desde antes de esa lectura hasta el paso 3. Si entrara, se repiten el paso 1 y P4.
2. **Comprobar que la versión 6 lo aceptará** (P6).
3. **Guardar la lista de revisiones** de la entrada: es la copia desde la que el usuario podría
   restaurar el perfil.
4. **Publicar y no dejar ningún servidor de una versión anterior** (paso 2): no leen un perfil
   versión 6 y expulsan a quien lo tenga.
5. **No publicar nunca más** en staging una versión sin R001-T087.

## Antes de empezar

Cada punto se comprueba y se anota en «Resultados». Si uno falla, el ensayo no empieza;
P8 y P9 son la excepción y dicen qué hacer.

| # | Comprobación | Esperado |
|---|---|---|
| P1 | La herramienta de Open Cloud del MCP de Studio tiene `universe-datastores.objects:read` y `universe-datastores.versions:list` (Studio, ajustes del Assistant, «MCP Permissions») | Sí. Sin la lectura no hay punto de partida, y sin las revisiones no hay copia |
| P2 | Versión publicada del lugar de staging | Una sin R001-T087. Si ya la lleva, el perfil pudo pasar a versión 6 y el ensayo se rehace con otra cuenta |
| P3 | Lo que se publica lleva R001-T087 y R001-T088, y no lleva una versión 7 del perfil | Sí. Anotar el commit |
| P4 | El camino, por la `version` del paso 1 | 5 → A · 1 a 4 → B |
| P5 | `lune run tools/check` en el commit de P3 | `check: 6 steps passed` |
| P6 | El perfil del paso 1 pasa `ProfileRules.validate` una vez migrado: lo que pide P6 de D92 y, en el camino A, `speedStep`, `secondChances`, `tutorialStep` y `purchaseIds` en su rango. `collection`, `collectionClaimed`, `settings` y `size` no existen todavía | Sí. Si no, el ensayo para antes de publicar y la nota dice qué campo falla |
| P7 | El corral tiene alguna bestia, y sitio para cuatro más | Sí. Sin bestias la migración solo dejaría una colección vacía: se rehace con otra cuenta. Sin sitio, la persona vende antes en el paso 3 y se anota qué vendió |
| P8 | Lo que se publica lleva R001-T094, el panel que cobra el premio | Sí. Sin él, el punto 4 del paso 3 y el 2 del paso 5 se saltan, `collectionClaimed` queda `{}` y las monedas no suben; «Lo que no se vio» lo dice |
| P9 | Lo que se publica lleva R001-T110, el panel de ajustes | Sí. Sin él, el punto 5 del paso 3 se salta y `settings` queda como en la plantilla; «Lo que no se vio» lo dice |

Las lecturas usan `rbx-open-cloud-usage` y, ante un 403, `rbx-permissions`, del MCP de Roblox Studio,
con `open_cloud_invoke`. Ninguna clave se muestra. El ensayo solo lee el almacén.

## Pasos

### 1. Leer el perfil de partida

Antes de publicar.
`GET /cloud/v2/universes/10785900567/data-stores/PlayerProfiles/entries/Player_148009906` y la lista
de revisiones de la misma entrada.

Anotar todos los campos de `Data`, `MetaData.SessionLoadCount` (S), si hay `ActiveSession`, `UserIds`,
`revisionCreateTime` y cada revisión. N es el número de bestias; C, las monedas; K, las parejas de
especie y mutación distintas que hay en `beasts` (sin mutación es `Normal`), escritas una a una.

Esperado: ninguno de los tres campos nuevos ni un `size` en una bestia, sin `ActiveSession`, y los
campos propios de la versión del camino. Después, P4, P6 y P7.

### 2. Publicar y reiniciar

1. `lune run tools/publish -- staging` desde el commit de P3 (D52). Anotar el commit y la versión.
2. Reiniciar los servidores del universo, como en el paso 2 de D74: con la llamada de Open Cloud que
   diga su documentación o, si no la hay, esperando a que no quede ninguno. Anotar cuál.

### 3. Jugar

La persona entra desde la página de la experiencia con la cuenta de D41. **No pisa la placa de cobro ni
sube a la caminadora:** el paso 4 espera unas monedas y un `Speed` exactos. En este orden:

1. anota cuántas bestias ve, el saldo y los renacimientos (esperado: N, C y los del paso 1);
2. abre la colección: están marcadas las K parejas del paso 1 y ninguna más;
3. en el pedestal, mantiene `U` (`Deliver the next biome's four`): entran cuatro bestias en el corral y
   `Meadow` queda con 4 de 4. Si las K parejas ya tenían las cuatro de `Meadow`, entran las del
   siguiente bioma abierto e incompleto (R001-T115): se anota, y en los pasos 4 y 5 se cuentan esas;
4. cobra el premio de `Meadow`: el saldo sube 5.000 una vez. Toca el botón otra vez: no sube más;
5. apaga `Music` en los ajustes;
6. sale en cuanto lo ha hecho, sin esperar: así se mira también el último guardado.

En el camino B hace además, entre 1 y 2, lo que piden los pasos 3 de los ensayos que falten.

### 4. Leer el perfil versión 6

La misma lectura, un minuto después de salir. Esperado: la fila «Paso 4» de la tabla; `createdAt`
igual al del paso 1; las bestias del paso 1 en el mismo orden, sin `size`, y detrás las cuatro de
`Meadow`; en `collection`, las K parejas más las cuatro de `Meadow` en `Normal`, y nada más.

### 5. Volver en otro servidor

Con el servidor anterior cerrado, la persona vuelve a entrar y anota:

1. la colección enseña lo mismo que al salir y la música sigue apagada;
2. el premio de `Meadow` sale cobrado y no se puede pedir otra vez.

Sale, y se hace una lectura más.

### 6. Revisiones

Listar otra vez las revisiones. Esperado: las del paso 1 siguen y hay al menos una nueva por sesión
cerrada (pasos 3 y 5).

## Conteos esperados

| Lectura | `version` | Bestias | `coins` | `collection` | `collectionClaimed` | `settings` | `SessionLoadCount` | `ActiveSession` |
|---|---|---|---|---|---|---|---|---|
| Paso 1 | 1 a 5 | N | C | — | — | — | S | ninguna |
| Paso 4 | 6 | N + 4 | C + 5.000 | K y las cuatro de `Meadow` | `Meadow` | `sound` sí, `music` no, `effects` `Auto` | S + 1 | ninguna |
| Paso 5 | 6 | N + 4 | C + 5.000 | igual | igual | igual | S + 2 | ninguna |

En el camino A, los demás campos son los del paso 1, menos `uncollected` y `settledAt`, que se mueven
solos. En el B, bestias, monedas y lo que esos ensayos cambian son lo que esperan ellos, más lo de esta
tabla.

En el registro del servidor no aparece `profile_mended`: un perfil de la versión 5 no tiene nada que
reparar. Si aparece, se anota qué campo nombra.

## Si algo sale mal

- **La persona es expulsada con «We couldn't load your data»:** el perfil no pasó la validación o cayó
  en un servidor viejo. En los dos casos queda intacto. Se para, se lee la entrada y no se vuelve a
  entrar hasta saber la causa.
- **Falta en `collection` una pareja de K:** se para. Es el foco de revisión 1 de plan-s7, y otra
  entrada la repondría desde el corral y taparía el fallo.
- **Las monedas suben más de 5.000, o suben y `collectionClaimed` está vacío, o al revés:** se para.
  Pagar y anotar van juntos (D95).
- **Una lectura no cuadra con la tabla:** se para y se anota. Nadie escribe en el almacén para
  arreglarlo: restaurar una revisión lo decide el usuario.

## Vuelta atrás

Un servidor sin R001-T087 rechaza un perfil versión 6 y expulsa sin escribir. Por eso, desde el paso 2,
no se publica en staging ninguna versión sin R001-T087. Volver a la versión 5 exige otra migración.

## Desvíos de la ficha de R001-T088

- **Ruling:** el paso 1 no se hizo — la ficha dice que el ensayo no se corre: pide staging y una persona —
  se hace cuando alguien ejecute el protocolo; no hay nada que deshacer.
- **Ruling:** el paso 3 usa el atajo, cobra un premio y cambia un ajuste — sin eso el ensayo solo vería
  una colección copiada, una lista vacía y los ajustes de fábrica — si fuera un error, se saltan los
  puntos 3 a 5 y cambian cuatro columnas.

## Resultados

Pendiente. Se anota aquí, con la fecha y quién lo ejecuta.

### Antes de empezar

Pendiente.

### Lecturas

Pendiente (pasos 1, 4, 5 y 6).

### Lo que vio la persona

Pendiente (pasos 3 y 5).

### Lo que no se vio

Pendiente.
