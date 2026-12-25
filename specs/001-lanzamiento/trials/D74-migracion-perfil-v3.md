# Ensayo D74 · Migración del perfil a la versión 3 en staging

> **Sustituido el 2026-12-25** por [un solo ensayo](../../011-tercer-ciclo/ensayo-guardado.md), sin haberse hecho. Se conserva como historia.

- **Tarea:** R001-T053 · **Universo de pruebas:** `10785900567` · **Lugar:** `139512560352785`
- **Estado:** **pendiente.** Este archivo es el protocolo, listo para ejecutar; los resultados se
  anotan abajo cuando alguien lo ejecute. R001-T053 escribió el protocolo y la validación del
  perfil versión 3; no publicó, no reinició servidores ni leyó el almacén.
- **Pasa si:** el perfil real de la cuenta de prueba, leído antes de publicar (versión 2 o 1), se
  lee después como versión 3 con las mismas bestias más la entregada, `speed`, `rebirths` y
  `drinkUntil` con lo que hizo la persona, y lo demás intacto; y al volver en otro servidor el
  `Speed` y la bebida son los mismos.
- **Va detrás de:** el ensayo D64 ([D64-migracion-perfil-v2.md](D64-migracion-perfil-v2.md)),
  parado en P1 desde el cierre del sprint 3. Staging sirve la versión 24 (perfil versión 2) y el
  perfil de la cuenta de D41 sigue en versión 1 mientras esa cuenta no entre.

## Dos caminos, un solo perfil

La versión 3 migra en una carga lo que le falte: un perfil versión 2 pasa por 2 → 3 y uno versión
1, por 1 → 2 → 3. Qué camino toca lo decide la lectura del paso 1, no lo que se crea del almacén.

| Camino | Cuándo | Qué cubre |
|---|---|---|
| A | D64 terminado y anotado antes de publicar la versión 3: el paso 1 lee versión 2 | D64 (1 → 2, guardado por la versión 24) y después D74 (2 → 3) |
| B | D64 sin terminar cuando se publica la versión 3: el paso 1 lee versión 1 | D64 y D74 en una carga (1 → 3). El paso 3 incluye la entrega y el cobro de D64, así que sus conteos se comprueban sobre la versión 3. Lo único que no se ve es un perfil versión 2 guardado por la versión 24 |

En el camino B, el paso 1 de este ensayo cuenta también como paso 1 de D64 y se anota en los dos
archivos. Desde que se publica la versión 3, D64 ya no puede seguir su propio protocolo, porque
publicar la versión 24 o anterior queda prohibido (ver «Vuelta atrás»).

## Antes de que nadie entre en una versión 3

Estas cinco cosas son obligatorias. Si falta una, nadie entra.

1. **Leer y anotar el perfil de partida** (paso 1). La cuenta de D41 (`Player_148009906`) no entra
   en ningún servidor desde antes de esa lectura hasta el paso 3. Si entrara (por ejemplo, en la
   versión 24 en el camino B, que deja el perfil en versión 2), se repite el paso 1 y se rehace P4.
2. **Comprobar que la versión 3 lo aceptará** (P6): un perfil que no pasa
   `ProfileRules.validate` no se carga. Queda intacto, pero el ensayo no prueba nada.
3. **Guardar la lista de revisiones** de la entrada (paso 1, con P1). Es la copia desde la que el
   usuario podría restaurar el perfil si algo saliera mal.
4. **Publicar y no dejar ningún servidor de la versión 24 o anterior** (paso 2): no leen un
   perfil versión 3 y expulsan a quien lo tenga.
5. **No publicar nunca más** en staging una versión sin R001-T046.

## Antes de empezar

Cada punto se comprueba y se anota en «Resultados». Si uno falla, el ensayo no empieza.

| # | Comprobación | Esperado |
|---|---|---|
| P1 | La herramienta de Open Cloud del MCP de Studio tiene `universe-datastores.objects:read` y `universe-datastores.versions:list` (precondición 1 de [plan-s4.md](../plan-s4.md#precondiciones-y-riesgos); se conceden en Studio, ajustes del Assistant, «MCP Permissions») | Sí. Sin ellos el ensayo no empieza: sin la lectura del paso 1 no hay punto de partida, y sin las revisiones no hay copia |
| P2 | Versión publicada del lugar de staging | 24 (la del cierre del sprint 3, `0bff1ac`). Si es mayor, alguien publicó otra cosa: se anota cuál y si lleva R001-T046. Si la lleva, el perfil pudo pasar ya a versión 3 y el ensayo se rehace con otra cuenta |
| P3 | Lo que se publica es `main` con R001-T046 a R001-T053 integradas (como mínimo T046, T048 con `DevTools.addSpeed`, T053 con la validación, y T055 con el aviso `Train` y el botón de la bebida) | Sí. Anotar el commit |
| P4 | El camino: ¿tiene D64 sus resultados anotados y en verde? | Sí → camino A. No → camino B |
| P5 | `lune run tools/check` en el commit de P3 | `check: 6 steps passed` |
| P6 | El perfil del paso 1 cumple lo que la versión 3 exige: `coins` entero y ≥ 0 (en versión 1 no existe y vale), `upgrades` enteros en su rango, especies y mutaciones conocidas, `beasts` como lista | Sí. Si no, el ensayo para antes de publicar y la nota dice qué campo falla |

Las lecturas usan la skill `rbx-open-cloud-usage` y, ante un 403, `rbx-permissions`, del MCP de
Roblox Studio, con `open_cloud_invoke`. Ninguna clave se muestra: se nombra la variable. El ensayo
solo lee el almacén; nunca escribe ni borra una entrada.

## Pasos

### 1. Leer el perfil de partida

Antes de publicar.
`GET /cloud/v2/universes/10785900567/data-stores/PlayerProfiles/entries/Player_148009906` y la
lista de revisiones de la misma entrada.

Anotar: `version`, número de bestias con especie y mutación de cada una, `createdAt`, `coins`,
`uncollected`, `settledAt`, `upgrades`, `MetaData.SessionLoadCount`, si hay `ActiveSession`,
`UserIds`, `revisionCreateTime` y cada revisión que lista (identificador y hora).

Esperado:

- **Camino A:** `version = 2`, las bestias del final de D64 (N), `coins` = C entero, `upgrades`
  todos a 0, sin `speed`, `rebirths` ni `drinkUntil`, sin `ActiveSession`.
- **Camino B:** `version = 1`, 9 bestias `meadow_common` sin mutación (N = 9), sin `coins`,
  `uncollected`, `settledAt`, `upgrades`, `speed`, `rebirths` ni `drinkUntil`, sin
  `ActiveSession`. Se anota también en «Lecturas» de D64.

Con la lectura hecha, P6.

### 2. Publicar y reiniciar

1. `lune run tools/publish -- staging` desde el commit de P3 (D52). Anotar el commit y la versión
   del lugar que imprime (esperado: 25 o mayor).
2. Reiniciar los servidores del universo para que nadie caiga en uno de la versión 24, que no lee
   la versión 3 y expulsa con «We couldn't load your data». La llamada de Open Cloud se busca
   antes en la documentación con `rbx-open-cloud-usage` y no se da por supuesta. Si no existe o la
   clave no tiene el permiso, se espera a que la lista de servidores del lugar quede vacía.
   Anotar cuál de las dos cosas se hizo.

Desde aquí no se publica en staging ninguna versión 24 o anterior (D74 y «Vuelta atrás», abajo).

### 3. Jugar

La persona entra desde la página de la experiencia con la cuenta de D41 y, en este orden:

1. mira el corral, el contador de monedas y el de `Speed`: anota cuántas bestias ve, el saldo y el
   `Speed` (esperado: N bestias, C monedas en el camino A o 0 en el B, `Speed` 0);
2. si el corral tiene sitio (menos de 10 bestias, la capacidad del nivel 0 de `Pen`), captura una
   bestia y la entrega en su zona: anota especie y mutación, y E = 1. Con el corral lleno (el
   camino A, si D64 lo dejó en 10) no entrega nada: E = 0, porque una entrega con el corral lleno
   pide vender y eso mueve el saldo;
3. usa los avisos de `DevTools` «Add 5,000 Speed» (tecla M) y «Add 10,000 coins» (tecla N): anota
   el `Speed` (esperado: 5.000). Las 10.000 monedas van al corral, no al saldo (`Pen.credit`): el
   contador de monedas no cambia todavía;
4. pisa la placa de cobro: anota el saldo tras cobrar, K (esperado: al menos el saldo del punto 1
   más 10.000);
5. compra una `Energy Drink` con su botón, sin subir a la caminadora: anota la hora y el saldo
   (esperado: K − 2.000, el precio del nivel 0) y la cuenta atrás del botón (300 s);
6. sale del juego enseguida y anota la hora.

Ni pisa otra vez la placa ni entrena: así el `Speed` y el saldo guardados son cifras exactas.

### 4. Leer el perfil versión 3

La misma lectura del paso 1, un minuto después de salir.

Esperado: `version = 3`; las bestias del paso 1 en el mismo orden y, al final, la entregada si
E = 1; `coins = K − 2000`; `uncollected` ≥ 0; `settledAt` distinto de 0 y cercano a la hora de
salida; `upgrades` iguales a los del paso 1 (todos 0 en el B); `speed = 5000`; `rebirths = 0`;
`drinkUntil` = hora Unix de la compra + 300 (± 2 s); `createdAt` igual al del paso 1 (en el B,
el de la versión 1); `SessionLoadCount` uno más; sin `ActiveSession`; `UserIds` con la cuenta.

### 5. Volver en otro servidor

Con el servidor anterior cerrado (un servidor vacío se cierra solo; si la lista aún lo muestra, se
espera), la persona vuelve a entrar; mejor antes de que pasen los 300 s de la bebida.

Anotar: el contador de `Speed` (esperado: 5.000), el saldo (esperado: el `coins` del paso 4) y la
cuenta atrás de la bebida (esperado: lo que quedaba de los 300 s, porque la bebida corre también
sin conexión, D72; si ya pasaron, el botón no muestra ninguna). Después sube a su caminadora con
`Train`, entrena unos 10 s, baja con `Stop`, anota el `Speed` que muestra el contador y si la
bebida seguía activa, y sale.

Una lectura más, un minuto después: `speed` igual al que mostró el contador (más de 5.000: unos
5.100 con la bebida activa, a 5 por segundo por 2; unos 5.050 sin ella), `drinkUntil` igual al del
paso 4 (la bebida que se acaba no lo borra), `coins` igual o mayor, `SessionLoadCount` uno más,
sin `ActiveSession`.

### 6. Revisiones

Listar otra vez las revisiones de la entrada. Anotar cuántas hay y su hora.

Esperado: las del paso 1 siguen en la lista (son la copia del perfil de partida) y hay al menos una
nueva por cada sesión cerrada (pasos 3 y 5), más las de los guardados periódicos, la entrega y la
bebida (`saveSoon`, D75). Una revisión de menos indica una sesión que no guardó al cerrarse.

## Conteos esperados

N, C y S salen del paso 1; E y K, del paso 3.

| Lectura | `version` | Bestias | `coins` | `settledAt` | `upgrades` | `speed` | `rebirths` | `drinkUntil` | `SessionLoadCount` | `ActiveSession` |
|---|---|---|---|---|---|---|---|---|---|---|
| Paso 1, camino A | 2 | N | C | ≠ 0 | todos 0 | — | — | — | S | ninguna |
| Paso 1, camino B | 1 | 9 | — | — | — | — | — | — | S | ninguna |
| Paso 4 | 3 | N + E | K − 2.000 | ≠ 0 | los del paso 1 | 5.000 | 0 | compra + 300 | S + 1 | ninguna |
| Paso 5 | 3 | N + E | ≥ K − 2.000 | ≥ el del paso 4 | los del paso 1 | el del contador, > 5.000 | 0 | el del paso 4 | S + 2 | ninguna |

## Si algo sale mal

- **La persona es expulsada con «We couldn't load your data»:** el perfil no pasó la validación o
  cayó en un servidor viejo. En los dos casos queda intacto (`ProfileRules.migrate` trabaja sobre
  una copia y no toca lo guardado si falla). Se para, se lee la entrada, se anota qué servidor y
  qué versión, y no se vuelve a entrar hasta saber la causa.
- **Una lectura no cuadra con la tabla:** se para y se anota. Nadie escribe en el almacén para
  arreglarlo: si hiciera falta restaurar una revisión del paso 1, lo decide el usuario.

## Vuelta atrás

Un servidor de la versión 24 o anterior rechaza un perfil versión 3, expulsa con «We couldn't load
your data» y lo deja intacto. Por eso, desde el paso 2 no se publica en staging ninguna versión
sin R001-T046.

## Desvíos de la ficha de R001-T053

- **Ruling:** el paso 3 compra la bebida, y el paso 5 entrena con `Train`, en lugar de dejar
  `drinkUntil == 0` como pedía el paso 7 de la ficha — la ficha supone que la rama no tiene los
  botones de R001-T055, pero `main` ya los tiene, y así el ensayo comprueba `drinkUntil` y el
  entrenamiento, como pide el apartado del perfil versión 3 de plan-s4 — si fuera un error, basta
  con saltar el punto 3.5 y la parte de entrenar del paso 5: la tabla queda con `drinkUntil = 0`,
  `coins = K` y `speed = 5000`.
- **Ruling:** la entrega y el cobro de D64 entran en el paso 3 de los dos caminos; la entrega,
  solo con sitio en el corral — en el camino B son la única forma de ver los conteos de D64, y el
  cobro es además lo que pasa al saldo las 10.000 monedas de `DevTools`, que van al corral — si
  fuera un error, el camino A salta la entrega y la tabla lo recoge con E = 0.
- **Ruling:** R001-T053 toca también `tests/server/Services/TreadmillDrink.spec.luau`, que no está
  en su ficha — dos pruebas de R001-T048 sembraban un perfil con `speed` infinito o `drinkUntil`
  no finito, que la validación ya no carga: la de `speed` lo escribe tras cargar y la de la bebida
  comprueba que el perfil no carga — si fuera un error, la guarda de `Treadmill` ante una bebida
  no finita guardada queda sin prueba, pero ningún perfil así llega ya a ella.
- **Ruling:** R001-T053 no ejecuta los pasos 6 a 8 de su ficha (leer, publicar, ensayar) — falta
  la precondición 1 y el encargo fue dejar el protocolo listo sin tocar staging — el sprint 4 no
  cierra sin este ensayo (D74), igual que D64 en el sprint 3.

## Resultados

Pendiente. Se anota aquí, con la fecha y quién lo ejecuta: el camino (A o B), cada punto de
«Antes de empezar», cada lectura (sin la clave), lo que vio la persona en los pasos 3 y 5, las
revisiones y lo que no se vio.

### Antes de empezar

Pendiente.

### Lecturas

Pendiente (pasos 1, 4, 5 y 6).

### Lo que vio la persona

Pendiente (pasos 3 y 5).

### Lo que no se vio

Pendiente.
