# Ensayo D92 · Migración del perfil a la versión 5 en staging

> **Sustituido el 2026-12-25** por [un solo ensayo](../../011-tercer-ciclo/ensayo-guardado.md), sin haberse hecho. Se conserva como historia.

- **Tarea:** R001-T081 · **Universo de pruebas:** `10785900567` · **Lugar:** `139512560352785`
- **Estado:** **pendiente.** Este archivo es el protocolo, listo para ejecutar; los resultados se
  anotan abajo cuando alguien lo ejecute. R001-T081 no publicó, no reinició servidores ni leyó el
  almacén.
- **Pasa si:** el perfil real de la cuenta de prueba, leído antes de publicar (versión 1, 2, 3 o 4),
  se lee después como versión 5 con `tutorialStep == 6`, `secondChances == 0`, y `speedStep` y
  `purchaseIds` con la compra de prueba del paso 3 y nada más; lo demás queda intacto; y al volver en
  otro servidor el escalón de `Speed` sigue comprado y el tutorial no aparece
  (esto último, solo si se cumple P9).
- **Va detrás de:** los ensayos D64 ([D64-migracion-perfil-v2.md](D64-migracion-perfil-v2.md)), D74
  ([D74-migracion-perfil-v3.md](D74-migracion-perfil-v3.md)) y D79
  ([D79-migracion-perfil-v4.md](D79-migracion-perfil-v4.md)), los tres sin hacer al escribir esto.

## Dos caminos, un solo perfil

La migración pone en una carga lo que le falte al perfil. El camino sale de la `version` que lee el
paso 1, no de lo que se crea del almacén.

| Camino | `version` del paso 1 | Qué cubre |
|---|---|---|
| A | 4 (D79 hecho con una build del sprint 5) | 4 → 5. Es el preferido: precondición 4 de [plan-s6.md](../plan-s6.md) |
| B | 1, 2 o 3 (falta D79 y quizá D74 y D64) | Las que falten hasta la 5, en una carga. El paso 1 cuenta también como el de cada ensayo sin hacer, y el paso 3 incluye lo que ellos piden |

Lo que un paso 1 cuente para otro ensayo se anota también en el archivo de ese ensayo. En el camino B,
D79 pide una build sin R001-T073 (su P3): deja de poder hacerse solo, y su archivo lo dice.

## Antes de que nadie entre en una versión 5

Las cinco son obligatorias. Si falta una, nadie entra.

1. **Leer y anotar el perfil de partida** (paso 1). La cuenta de D41 (`Player_148009906`) no entra en
   ningún servidor desde antes de esa lectura hasta el paso 3. Si entrara, se repiten el paso 1 y P4.
2. **Comprobar que la versión 5 lo aceptará** (P6).
3. **Guardar la lista de revisiones** de la entrada: es la copia desde la que el usuario podría
   restaurar el perfil.
4. **Publicar y no dejar ningún servidor de una versión anterior** (paso 2): no leen un perfil
   versión 5 y expulsan a quien lo tenga.
5. **No publicar nunca más** en staging una versión sin R001-T073.

## Antes de empezar

Cada punto se comprueba y se anota en «Resultados». Si uno falla, el ensayo no empieza;
P9 es la excepción y dice qué hacer.

| # | Comprobación | Esperado |
|---|---|---|
| P1 | La herramienta de Open Cloud del MCP de Studio tiene `universe-datastores.objects:read` y `universe-datastores.versions:list` (Studio, ajustes del Assistant, «MCP Permissions») | Sí. Sin la lectura no hay punto de partida, y sin las revisiones no hay copia |
| P2 | Versión publicada del lugar de staging | Una sin R001-T073. Si ya la lleva, el perfil pudo pasar a versión 5 y el ensayo se rehace con otra cuenta |
| P3 | Lo que se publica lleva R001-T073, R001-T081, R001-T076 y R001-T109, y no lleva la versión 6 del perfil (D97) | Sí. Anotar el commit. Sin R001-T081 no se publica: los campos nuevos entrarían sin validar |
| P4 | El camino, por la `version` del paso 1 | 4 → A · 1, 2 o 3 → B |
| P5 | `lune run tools/check` en el commit de P3 | `check: 6 steps passed` |
| P6 | El perfil del paso 1 pasa `ProfileRules.validate` una vez migrado: lo que pide P6 de D79 y, en el camino A, `biomes` una lista sin saltos y `cartBroken` un booleano. `speedStep`, `secondChances`, `tutorialStep` y `purchaseIds` no existen todavía | Sí. Si no, el ensayo para antes de publicar y la nota dice qué campo falla |
| P7 | El perfil del paso 1 ya jugó: tiene alguna bestia, monedas en el saldo o en el corral, `speed`, renacimientos, mejoras, biomas o una bebida | Sí. Si no, `tutorialStep` esperado es 0 y así se anota |
| P8 | Todos los `Id` de `Config.Shop` están a 0 | Sí: las compras del paso 3 son de prueba (D93) y no cobran. Si alguno no lo está, esa clave no se toca |
| P9 | Lo que se publica lleva R001-T079 y R001-T108, que son las que enseñan el tutorial | Sí. Sin las dos, que no aparezca no prueba nada: el ensayo sigue, y «Lo que no se vio» dice que el tutorial no se miró; `tutorialStep` se comprueba igual en la lectura |

Las lecturas usan `rbx-open-cloud-usage` y, ante un 403, `rbx-permissions`, del MCP de Roblox Studio,
con `open_cloud_invoke`. Ninguna clave se muestra. El ensayo solo lee el almacén.

## Pasos

### 1. Leer el perfil de partida

Antes de publicar.
`GET /cloud/v2/universes/10785900567/data-stores/PlayerProfiles/entries/Player_148009906` y la lista
de revisiones de la misma entrada.

Anotar todos los campos de `Data`, `MetaData.SessionLoadCount` (S), si hay `ActiveSession`, `UserIds`,
`revisionCreateTime` y cada revisión. N es el número de bestias; C, las monedas; R, los renacimientos
(0 si no existe el campo).

Esperado: ninguno de los cuatro campos de la versión 5, sin `ActiveSession`, y los campos propios de
la versión del camino. Después, P4, P6 y P7.

### 2. Publicar y reiniciar

1. `lune run tools/publish -- staging` desde el commit de P3 (D52). Anotar el commit y la versión.
2. Reiniciar los servidores del universo, como en el paso 2 de D74: con la llamada de Open Cloud que
   diga su documentación o, si no la hay, esperando a que no quede ninguno. Anotar cuál.

### 3. Jugar

La persona entra desde la página de la experiencia con la cuenta de D41. **No pisa la placa de cobro ni
sube a la caminadora:** el paso 4 espera las mismas monedas y el mismo `Speed`. En el camino B los usa solo
para lo que pidan los ensayos que falten. En este orden:

1. anota cuántas bestias ve, el saldo, el `Speed` y los renacimientos (esperado: N, C, los del paso 1
   y R). No aparece ninguna indicación del tutorial (solo cuenta si se cumple P9);
2. comprueba junto al pedestal que el atajo dice `Purchases: Buy`;
3. compra `x2 Speed` una vez en la tienda. La fila dice `TEST` y no se cobra nada. Anota la hora y que
   la fila pasa a comprada;
4. sale en cuanto ve el aviso de la compra, sin esperar: así se mira también el último guardado.

En el camino B hace además, entre 1 y 2, lo que piden los pasos 3 de los ensayos que falten.

Si la build todavía no lleva el panel (R001-T082), el punto 3 se salta: `speedStep` queda en 0 y
`purchaseIds` vacío, y «Resultados» dice que la compra no se miró.

### 4. Leer el perfil versión 5

La misma lectura, un minuto después de salir. Esperado: la fila «Paso 4» de la tabla; `createdAt`
igual al del paso 1; las bestias del paso 1 en el mismo orden; un solo texto en `purchaseIds`, que
empieza por `sim-`.

### 5. Volver en otro servidor

Con el servidor anterior cerrado, la persona vuelve a entrar y anota: `x2 Speed` sigue comprado, la
caminadora entrena al doble, el tutorial no aparece (con P9) y no llega ningún aviso de
compra. Sale, y se hace una lectura más.

### 6. Revisiones

Listar otra vez las revisiones. Esperado: las del paso 1 siguen y hay al menos una nueva por sesión
cerrada (pasos 3 y 5).

## Conteos esperados

| Lectura | `version` | Bestias | `coins` | `speedStep` | `secondChances` | `tutorialStep` | `purchaseIds` | `SessionLoadCount` | `ActiveSession` |
|---|---|---|---|---|---|---|---|---|---|
| Paso 1 | 1 a 4 | N | C | — | — | — | — | S | ninguna |
| Paso 4 | 5 | N | C | 1 | 0 | 6 | 1 texto | S + 1 | ninguna |
| Paso 5 | 5 | N | ≥ C | 1 | 0 | 6 | el mismo | S + 2 | ninguna |

En el camino A, `rebirths`, `biomes`, `cartBroken`, `drinkUntil`, `upgrades` y `speed` son los del paso
1 (en el paso 5 `speed` sube, porque ahí sí se usa la caminadora). En el B, bestias, monedas y esos
campos son los que esperan los ensayos que se hacen a la vez.

## Si algo sale mal

- **La persona es expulsada con «We couldn't load your data»:** el perfil no pasó la validación o cayó
  en un servidor viejo. En los dos casos queda intacto. Se para, se lee la entrada y no se vuelve a
  entrar hasta saber la causa.
- **`tutorialStep` es 0 en un perfil que ya jugó:** se para. El jugador vería el tutorial desde cero
  (foco de revisión 5 de plan-s6).
- **`speedStep` es 1 y `purchaseIds` está vacío, o al revés:** se para. Entregar y anotar van juntos
  (D86); con un recibo real sería una compra repetida o perdida.
- **Una lectura no cuadra con la tabla:** se para y se anota. Nadie escribe en el almacén para
  arreglarlo: restaurar una revisión lo decide el usuario.

## Vuelta atrás

Un servidor sin R001-T073 rechaza un perfil versión 5 y expulsa sin escribir. Por eso, desde el paso 2,
no se publica en staging ninguna versión sin R001-T073. Volver a la versión 4 exige otra migración.

## Desvíos de la ficha de R001-T081

- **Ruling:** el paso 1 no se hizo — falta la precondición 4 y el encargo de esa noche prohibía abrir
  staging — se hace cuando alguien ejecute el protocolo; no hay nada que deshacer.
- **Ruling:** el paso 3 incluye una compra de prueba — sin ella el ensayo solo vería ceros y una lista
  vacía, y no el guardado de un recibo — si fuera un error, se salta el punto 3 y cambian dos columnas.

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
