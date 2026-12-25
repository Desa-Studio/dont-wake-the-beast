# Ensayo D79 · Migración del perfil a la versión 4 en staging

> **Sustituido el 2026-12-25** por [un solo ensayo](../../011-tercer-ciclo/ensayo-guardado.md), sin haberse hecho. Se conserva como historia.

- **Tarea:** R001-T065 · **Universo de pruebas:** `10785900567` · **Lugar:** `139512560352785`
- **Estado:** **pendiente.** Este archivo es el protocolo, listo para ejecutar; los resultados se
  anotan abajo cuando alguien lo ejecute. R001-T065 no publicó, no reinició servidores ni leyó el
  almacén.
- **Pasa si:** el perfil real de la cuenta de prueba, leído antes de publicar (versión 1, 2 o 3), se
  lee después como versión 4 con `biomes == {"Swamp"}`, `cartBroken == false`, `rebirths` dos más y
  lo demás intacto; y al volver en otro servidor `Swamp` está abierto y el carro sale enganchado.
- **Va detrás de:** los ensayos D64 ([D64-migracion-perfil-v2.md](D64-migracion-perfil-v2.md)) y D74
  ([D74-migracion-perfil-v3.md](D74-migracion-perfil-v3.md)), los dos sin hacer al escribir esto.

## Tres caminos, un solo perfil

La migración pone en una carga lo que le falte al perfil. El camino sale de la `version` que lee el
paso 1, no de lo que se crea del almacén.

| Camino | `version` del paso 1 | Qué cubre |
|---|---|---|
| A | 2 (D64 hecho, D74 no) | 2 → 3 → 4 en una carga. El paso 1 cuenta también como el de D74 |
| B | 1 (D64 sin hacer) | 1 → 2 → 3 → 4 en una carga. El paso 1 cuenta también como el de D64 y el de D74 |
| C | 3 (D74 hecho con una build del sprint 4) | 3 → 4. Es el preferido: precondición 2 de [plan-s5.md](../plan-s5.md) |

Lo que un paso 1 cuente para otro ensayo se anota también en el archivo de ese ensayo.

## Antes de que nadie entre en una versión 4

Las cinco son obligatorias. Si falta una, nadie entra.

1. **Leer y anotar el perfil de partida** (paso 1). La cuenta de D41 (`Player_148009906`) no entra en
   ningún servidor desde antes de esa lectura hasta el paso 3. Si entrara, se repiten el paso 1 y P4.
2. **Comprobar que la versión 4 lo aceptará** (P6).
3. **Guardar la lista de revisiones** de la entrada: es la copia desde la que el usuario podría
   restaurar el perfil.
4. **Publicar y no dejar ningún servidor de una versión anterior** (paso 2): no leen un perfil
   versión 4 y expulsan a quien lo tenga.
5. **No publicar nunca más** en staging una versión sin R001-T059.

## Antes de empezar

Cada punto se comprueba y se anota en «Resultados». Si uno falla, el ensayo no empieza.

| # | Comprobación | Esperado |
|---|---|---|
| P1 | La herramienta de Open Cloud del MCP de Studio tiene `universe-datastores.objects:read` y `universe-datastores.versions:list` (precondición 1 de plan-s5; Studio, ajustes del Assistant, «MCP Permissions») | Sí. Sin la lectura no hay punto de partida, y sin las revisiones no hay copia |
| P2 | Versión publicada del lugar de staging | Una sin R001-T059: 24 (sprint 3) o la build del sprint 4 con la que se hizo D74. Si ya lleva R001-T059, el perfil pudo pasar a versión 4 y el ensayo se rehace con otra cuenta |
| P3 | Lo que se publica lleva R001-T059 a R001-T065 y no lleva R001-T073 (perfil versión 5, D92) | Sí. Anotar el commit |
| P4 | El camino, por la `version` del paso 1 | 2 → A · 1 → B · 3 → C |
| P5 | `lune run tools/check` en el commit de P3 | `check: 6 steps passed` |
| P6 | El perfil del paso 1 pasa `ProfileRules.validate` una vez migrado: `coins` entero y ≥ 0, `upgrades` y `rebirths` en su rango, `speed` y `drinkUntil` finitos y ≥ 0, especies y mutaciones conocidas; `biomes` y `cartBroken` no existen todavía | Sí. Si no, el ensayo para antes de publicar y la nota dice qué campo falla |

Las lecturas usan `rbx-open-cloud-usage` y, ante un 403, `rbx-permissions`, del MCP de Roblox Studio,
con `open_cloud_invoke`. Ninguna clave se muestra. El ensayo solo lee el almacén.

## Pasos

### 1. Leer el perfil de partida

Antes de publicar.
`GET /cloud/v2/universes/10785900567/data-stores/PlayerProfiles/entries/Player_148009906` y la lista
de revisiones de la misma entrada.

Anotar todos los campos de `Data`, `MetaData.SessionLoadCount` (S), si hay `ActiveSession`, `UserIds`,
`revisionCreateTime` y cada revisión. N es el número de bestias; C, las monedas (0 si no existe el
campo); R, los renacimientos (0 si no existe).

Esperado: ni `biomes` ni `cartBroken`, sin `ActiveSession`, y los campos propios de la versión del
camino. Después, P4 y P6.

### 2. Publicar y reiniciar

1. `lune run tools/publish -- staging` desde el commit de P3 (D52). Anotar el commit y la versión.
2. Reiniciar los servidores del universo, como en el paso 2 de D74: con la llamada de Open Cloud que
   diga su documentación o, si no la hay, esperando a que no quede ninguno. Anotar cuál.

### 3. Jugar

La persona entra desde la página de la experiencia con la cuenta de D41 y, en este orden:

1. anota cuántas bestias ve, el saldo, el `Speed` y los renacimientos (esperado: N, C, los del paso 1
   y R). El muro de `Swamp` está cerrado;
2. abre `Biomes`: con menos de 40.000 monedas, el botón de `Swamp` dice lo que falta
   (`Need 40,000` con el saldo a 0) y el de `Canyon`, `Needs Swamp`;
3. usa `Add 10,000 coins` (tecla N) y pisa la placa de cobro, las veces que haga falta, hasta tener al
   menos 40.000 en el saldo: las monedas van al corral y pasan al saldo al cobrar. Anota el saldo, K;
4. compra `Swamp` en el panel: el botón espera, la tarjeta se abre y el saldo queda en K − 40.000. Al
   cerrar el panel cerca del muro, el muro se deshace; lo cruza andando;
5. usa `Add a rebirth` (tecla J) dos veces: aparece el carro. No reinicia ni cobra nada;
6. aparca el carro, lo vuelve a sacar y lo deja **aparcado**, sin romperlo;
7. sale y anota la hora. No vuelve a pisar la placa.

Si el paso 1 fue el de D74 o el de D64 (caminos A y B), entre 3 y 4 hace además lo que ellos piden y
este no: `Add 5,000 Speed`, una `Energy Drink` (2.000 monedas, que se restan de K) y, con sitio en el
corral, una entrega (E = 1).

### 4. Leer el perfil versión 4

La misma lectura, un minuto después de salir. Esperado: la fila «Paso 4» de la tabla; `createdAt`
igual al del paso 1; las bestias del paso 1 en el mismo orden; ningún campo dice que el carro quedó
aparcado (D79).

### 5. Volver en otro servidor

Con el servidor anterior cerrado, la persona vuelve a entrar y anota: `Swamp` dice `Open` en el panel
y su muro no está (E12), `Canyon` pide 750.000 monedas, y el carro sale enganchado y entero aunque lo
dejara aparcado. Cruza a `Swamp`, sale, y se hace una lectura más.

### 6. Revisiones

Listar otra vez las revisiones. Esperado: las del paso 1 siguen y hay al menos una nueva por sesión
cerrada (pasos 3 y 5).

## Conteos esperados

| Lectura | `version` | Bestias | `coins` | `rebirths` | `biomes` | `cartBroken` | `SessionLoadCount` | `ActiveSession` |
|---|---|---|---|---|---|---|---|---|
| Paso 1 | 1, 2 o 3 | N | C (— en B) | R (— en A y B) | — | — | S | ninguna |
| Paso 4 | 4 | N + E | K − 40.000 | R + 2 | `["Swamp"]` | `false` | S + 1 | ninguna |
| Paso 5 | 4 | N + E | ≥ el del paso 4 | R + 2 | `["Swamp"]` | `false` | S + 2 | ninguna |

E = 0 en el camino C. `speed`, `drinkUntil` y `upgrades`: los del paso 1 en el C; en el A y el B, los
que esperan D74 y D64. Si R + 2 pasa de 10, `Add a rebirth` se para en 10 y así se anota.

## Si algo sale mal

- **La persona es expulsada con «We couldn't load your data»:** el perfil no pasó la validación o cayó
  en un servidor viejo. En los dos casos queda intacto. Se para, se lee la entrada y no se vuelve a
  entrar hasta saber la causa.
- **Una lectura no cuadra con la tabla:** se para y se anota. Nadie escribe en el almacén para
  arreglarlo: restaurar una revisión lo decide el usuario.

## Vuelta atrás

Un servidor sin R001-T059 rechaza un perfil versión 4 y lo deja intacto. Por eso, desde el paso 2, no
se publica en staging ninguna versión sin R001-T059.

## Desvíos de la ficha de R001-T065

- **Ruling:** el paso 1 no se hizo — falta la precondición 1 y el encargo de esa noche prohibía abrir
  staging — se hace cuando alguien ejecute el protocolo; no hay nada que deshacer.
- **Ruling:** el paso 3 termina con el carro aparcado, no enganchado — así el paso 5 comprueba que lo
  aparcado no se guarda — si fuera un error, basta con sacar el carro antes de salir.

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
