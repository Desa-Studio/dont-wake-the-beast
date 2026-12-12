# Auditoría: LihFolk Vault V2 (parte de código)

Auditoría de solo lectura. Nada del paquete se ejecutó ni se instaló. Ruta auditada: `dont-wake-the-beast/kit-folk/_audit/vault-v2/LihFolk Vault V2`.

## Veredicto

**Instalar con condiciones.** No se encontró código malicioso, red, ejecución dinámica ni acceso a credenciales en lo revisado. Condiciones:

1. Instalar solo desde una copia fijada (commit o versión 2.5.0 revisada), sin actualización automática. Los hallazgos de abajo valen solo para esta copia.
2. Tratar `lihfolk-systems` como referencia, no como dependencia: no cumple varias reglas de nuestra guía (ver «Encaje con nuestra guía»).
3. Los scripts de `_tools/` y `skills/roblox-blender-modeling/scripts/` no se ejecutan sin revisión previa de quien los lance (ninguno se ejecuta solo).
4. Si el hook estorba, se apaga con `LIHFOLK_HOOK=off`.
5. Antes de usar el lookup hay que tener las notas (`LihFolk Vault V2/` con `.md`), que no estaban en lo extraído; sin ellas el router no sirve.

## Qué se ejecuta solo

Un único hook, `hooks/hooks.json` líneas 4-14:

- Evento `PostToolUse`, matcher `Write|Edit|MultiEdit`, timeout 30 s. No hay `SessionStart`, `Stop`, `UserPromptSubmit` ni `PreToolUse`.
- El comando es una línea doble (bash y PowerShell): en bash/Git Bash ejecuta `hooks/scripts/lihfolk-check.sh`; en PowerShell, `lihfolk-check.ps1` con `-ExecutionPolicy Bypass` (solo para ese proceso; `hooks.json:11`).
- Entrada: el JSON del evento por stdin (`tool_name`, `tool_input.file_path`, `new_string`). Solo actúa si la ruta termina en `.lua`/`.luau` (`lihfolk-check.awk:586-590`, `lihfolk-check.ps1:543`). Lee ese archivo (solo lectura) y lo compara con 17 reglas de `rules.tsv` (wait/spawn deprecados, DataStore sin pcall, ProcessReceipt, remotes sin validar, etc.).
- Salida: solo stdout con JSON. Si hay una regla de severidad error, devuelve `{"decision":"block","reason":...}`; en PostToolUse eso no deshace la edición, solo obliga a Claude a corregir (`lihfolk-check.awk:613`, `lihfolk-check.ps1:565`). Si hay avisos, `additionalContext`. Siempre sale con código 0 (`lihfolk-check.sh:46`, `lihfolk-check.ps1:568-569`).
- No escribe archivos, no usa red, no crea procesos (más allá de `awk`), no toca nada fuera del archivo editado. Lee variables `CLAUDE_PROJECT_DIR`, `CLAUDE_PLUGIN_ROOT` y `LIHFOLK_*` (sh:20, awk:611).
- Efecto en el trabajo: puede añadir hasta 15 observaciones por edición y forzar un turno extra de corrección. Las observaciones indican a Claude que puede añadir `-- lihfolk-ignore: <id>` para silenciar un falso positivo (`awk:604`): es una vía para que el agente se salte la regla, no un riesgo de seguridad.

Nada más se ejecuta solo. Los comandos (`/lihfolk:audit`, `new-system`, etc.) y skills solo corren cuando se invocan. `.github/workflows/vault-checks.yml` solo corre en GitHub Actions del repo original, no en nuestro equipo.

## Hallazgos de seguridad

Sin hallazgos críticos ni altos. Lista completa de lo observado:

| # | Gravedad | Archivo:línea | Qué es |
|---|---|---|---|
| 1 | Informativo | `hooks/hooks.json:11` | `-ExecutionPolicy Bypass` en la rama PowerShell. Acotado al proceso; el script es del propio paquete y se revisó. |
| 2 | Informativo | `LihFolk Vault V2/_tools/link_builder.py:982` | `os.remove` de notas generadas del atlas (solo con marca `GEN`, y no en modo `--check`). Solo si alguien lo lanza a mano. |
| 3 | Informativo | `_tools/api_check.py:39-41` | Lee `%LOCALAPPDATA%\Roblox\Versions` y `~\.vscode\extensions\*\API-Dump.json` (solo lectura de volcados de API). |
| 4 | Informativo | `_tools/api_check.py:107-117`, `_tools/snippets.py:14,61` | `subprocess.run` de `luau` / `luau-compile` locales sobre archivos temporales. Solo manual. |
| 5 | Informativo | `_tools/vault.py:186` | Escribe caché en `_tools/.cache/search.json` dentro del propio paquete; si no puede escribir, sigue (`except OSError: pass`). En una instalación por caché del plugin esa carpeta cambia. |
| 6 | Informativo | `skills/lihfolk-figma/SKILL.md:50` | Muestra un `curl` a `api.figma.com` con `$FIGMA_TOKEN`, pero lo hace el usuario («Claude never handles the token», línea 48). `tools/figma_to_roblox.py` dice no usar red y no hay imports de red. Solo se activa si usáis Figma. |
| 7 | Informativo | `skills/lihfolk-systems/tests/Runner.luau:86-87` | Único `getfenv`/`setfenv` del paquete, en el arnés de pruebas para dar entorno a los specs. No va al juego. |
| 8 | Informativo | `commands/assets.md`, `skills/lihfolk-assets/SKILL.md:14-16` | Busca el pack de assets en `LIHFOLK_ASSETS` o `~/LihFolk-Assets` y puede sugerir fijar la variable de entorno; el comando dice que no cambia ajustes del sistema. |
| 9 | Informativo | `commands/learn.md`, `skills/quality-score/SKILL.md:39,49` | Crea y escribe `.lihfolk/ledger.jsonl` y `.lihfolk/recipes.md` en la carpeta del proyecto (persistencia local propia del kit, sin envío). |
| 10 | Informativo | `skills/lihfolk-worldbuilding/SKILL.md:35-40,109`, `skills/lihfolk-sfx/SKILL.md:78-79` | Piden usar herramientas de Studio MCP (`execute_luau`, `search_asset`) si están conectadas. Es el ámbito Roblox, pero `execute_luau` ejecuta código en vuestro Studio: revisar lo que lanza el agente. |

Respuestas por pregunta:

- **Preguntas 2 (código)**: en todos los `.py`, `.sh`, `.ps1`, `.awk` y `.js` no hay red (requests, urllib, http, socket, curl, fetch), ni `eval`/`exec`/`compile`/`Invoke-Expression`, ni base64/pickle/marshal, ni lectura de credenciales, SSH, cookies o datos de navegador, ni escrituras en `~/.claude`, APPDATA, registro o inicio. Excepciones: los puntos 2-5 de la tabla. El plugin de Obsidian `lihfolk-graph/main.js` (50 líneas, leído entero) solo colorea enlaces del grafo parcheando el render; no usa red ni archivos.
- **Pregunta 3 (instrucciones a la IA)**: en `agents/` (3), `commands/` (6) y los `SKILL.md` no encontré órdenes de exfiltrar datos, leer carpetas ajenas, cambiar ajustes o permisos, desactivar controles, instalar en silencio, contactar servicios externos u ocultar acciones. Sí piden Bash/Python local (ver lookup). Búsqueda por patrones (curl, pip, npm, settings.json, bypass, silently, credential, .env, etc.): solo los puntos 6 y 8 arriba y usos inocuos de «silently» (comportamiento de Roblox).
- **Pregunta 4 (Luau)**: ningún `require(<número>)`, `loadstring`, `TeleportService`, `InsertService`, `MessagingService`, ids de usuario con privilegios ni cadenas ofuscadas. `HttpService` solo para `GenerateGUID` y `JSONEncode/Decode` (`Inventory.luau:164`, `PlayerData.luau:389,488`, `LihFolkTutorial.luau:311,1039`). `PromptProductPurchase`/`PromptGamePassPurchase` solo en Shop y ejemplos de UI, tras una acción del jugador (`Shop.luau:158,235`, `lihfolk-ui/examples/ShopMenu.client.luau:149,195`): no hay prompts ocultos. Cobertura: búsqueda por patrón en todos los `.luau`; lectura completa solo de los módulos citados abajo.

## Licencia

`LICENSE.md` (copyright LihFolk 2026, todos los derechos reservados salvo lo concedido). Permite, gratis: descargar y usar el vault y el plugin para uno mismo o el equipo, también en proyectos comerciales; usar el conocimiento, los fragmentos y los módulos Luau dentro de nuestros juegos (comerciales o de pago) sin crédito; hacer fork en GitHub y copias personales. Del pack de assets: usarlos y modificarlos en nuestros juegos, subirlos a Roblox como assets **privados**.

Prohíbe sin permiso escrito: vender, sublicenciar, resubir o redistribuir notas, vault, plugin o skills (entero o en parte sustancial, modificados o no, incluso dentro de otro kit, guía, curso, plantilla, plugin o base de conocimiento); vender los módulos Luau solos o como librería/kit/plantilla; quitar el aviso o presentarlo como propio; redistribuir los assets solos o en packs (incluida Creator Store con «Distribute»). El dataset de aprendizaje es solo para estudio, no para juegos.

Implicación para nosotros: usar en el juego está bien. **No** copiar sus módulos o skills dentro de nuestro propio kit compartido (agent-kit) ni publicarlos en un repo abierto sin permiso; si agent-kit es un repo privado solo del equipo, el uso «para tu equipo» lo cubre, pero conviene no redistribuirlo fuera. La licencia solo se aplica desde 2.5.0.

## Encaje con nuestra guía

Resumen de `skills/lihfolk-systems`: 65 archivos Luau (20 en `src/`, 26 en `examples/`, 19 en `tests/`), 6.919 líneas en total. **46 empiezan por `--!strict`** (los 20 de `src/` y los 26 de `examples/`). Los 19 sin strict son todos de `tests/` (18 specs y `Runner.luau`). No hay «unos 90 módulos»: son 20 módulos de librería más ejemplos y pruebas. Los 20 módulos de `src/` son: `Config/{LihFolkConfig,LihFolkSecrets}`, `Server/{Codes,Currency,DailyRewards,EggHatch,Inventory,Leaderboard,PlayerData,Policy,Quests,Rebirth,Receipts,Rewards,Shop}` y `Shared/{Feedback,Janitor,Net,Odds,RateLimit,Signal}`.

Cada módulo declara «Status: reviewed, not run in Studio» (19 módulos): el propio autor admite que no se ha ejecutado en Studio.

| Requisito de la guía | Resultado |
|---|---|
| `--!strict` en todo | Cumple en código de juego (46/46); fallan las pruebas (19). |
| Reglas puras separadas del motor | Parcial. Hay funciones puras (`Rebirth.totalCost`, `maxAffordable`, `Odds`), pero viven en el mismo archivo que el servicio con `Players`/`Net`/`PlayerData` (p. ej. `Rebirth.luau:44-96` junto a `Init`/`request`). |
| Servicios que reciben dependencias | No. Cada módulo hace `require` directo de sus vecinos (`Shop.luau:25-31`, `Receipts.luau:25-27`) y guarda estado de módulo (`cfg` en `Rebirth.luau:35`, `products`/`byId` en `Receipts.luau:50-54`). |
| Sin estado global | No: estado a nivel de módulo en casi todos los servicios (singletons). Es lo contrario de nuestra regla. |
| Datos con ProfileStore | **No.** `PlayerData.luau` es propio: sesión con lease en un DataStore, `UpdateAsync`, migraciones, BindToClose, deadline (líneas 5-18, 308-413). No usa ProfileStore (ninguna mención). Diseño sólido, pero choca con el estándar. |
| `ProcessReceipt` con `PurchaseId` en el perfil | Cumple en espíritu: grant + `PurchaseId` en el mismo documento y una sola escritura, `PurchaseGranted` solo tras guardar, duplicado devuelve granted, producto desconocido o perfil no cargado devuelve `NotProcessedYet` (`Receipts.luau:123-154`, `PlayerData.luau:57,226`). Guarda hasta 500 ids por jugador. Único `ProcessReceipt` documentado. |
| Capa de red tipada a mano, validación, rate limit, ids de operación | Cumple casi todo: `Net.luau` crea los remotes, valida cantidad y tipo de argumentos con validadores (`T.integer(0, maxBulk)`), rate limit por token bucket (`RateLimit`), una petición en vuelo por jugador y señal `Violation`, nunca `InvokeClient` (`Net.luau:1-60,273-340`). **No hay ids de operación** (ni nonce ni idempotencia por petición); sustituye eso con el bloqueo «exclusive». |
| Archivos de menos de unos 400 líneas | Casi: `PlayerData.luau` 763 y `EggHatch.luau` 508 lo superan; `Net.luau` 413 e `Inventory.luau` 399 rozan el límite. |

Módulos leídos con detalle: `Receipts.luau` (completo), `Rebirth.luau` (completo), `Net.luau` (cabecera, API y firmas), `Shop.luau` (cabecera y registros de remotes), `PlayerData.luau` (cabecera y llamadas a DataStore, no línea por línea).

Valoración:

- **Datos (`PlayerData`)**: sólido en técnica (fencing por token, UpdateAsync, migraciones, 3 resultados de carga). No encaja: nuestro estándar exige ProfileStore. Solo como referencia.
- **Compras (`Receipts`, `Shop`)**: lógica correcta e idempotente y con política de paid random (`Policy`). Depende del `PlayerData` propio y de sus `require` directos, así que no se puede usar tal cual con ProfileStore; muy buena como referencia para nuestro propio `ProcessReceipt`.
- **Red (`Net`, `RateLimit`)**: lo más reutilizable; casi cumple. Falta ids de operación y es global por módulo. Referencia fuerte o base adaptada.
- **Rebirth**: matemática pura buena (suma geométrica cerrada, comprobada contra errores de coma flotante), pero resetea toda la moneda (incluido el sobrante) y no sabe de stats como Speed. Nuestro rebirth (hasta 10, reinicia stats, carros, biomas) es distinto: solo la matemática como referencia.
- **Shop**: servidor autoritativo, precios por `GetProductInfoAsync`, comprueba pase en servidor, pero está acoplado a `Currency`/`Rewards`/`PlayerData` propios. Referencia.

Utilizables casi tal cual (con cambio mínimo): `Signal`, `Janitor`, `RateLimit`, `Odds` (si hubiera cajas con probabilidades), `Net` (con adaptación). Solo referencia: `PlayerData`, `Receipts`, `Shop`, `Rebirth`, `Currency`, `Inventory`, `Policy`. No usar: `EggHatch`, `Codes`, `DailyRewards`, `Quests`, `Leaderboard` salvo que decidáis tener esas mecánicas.

## Qué usar y qué no

Los 22 skills (descripciones leídas; contenido de cada `SKILL.md` solo hojeado y buscado por patrones):

Útiles para nuestro juego (capturar bestias dormidas, corral, tapiz rodante con stat de Speed, rebirth, carros, 3 biomas, tienda Robux, tutorial):
- `lihfolk` (router de conocimiento) y su agente `lihfolk-lookup`: útil solo si hay notas.
- `roblox-datastore-safety`, `roblox-monetization-compliance`, `roblox-secure-remotes`, `roblox-anti-exploit-review`: núcleo de datos, compras y red.
- `roblox-system-builder`: para sistemas propios (captura, corral, treadmill).
- `lihfolk-tutorial`: onboarding (primeros 60 s, flechas, pistas, saltar/reanudar).
- `lihfolk-worldbuilding`: tres biomas y mapa.
- `roblox-ui-builder`: HUD y menús responsivos.
- `roblox-debugging`, `roblox-performance-audit`: método de depuración y rendimiento en móvil.
- `roblox-asset-import`: si importáis modelos de las bestias.

Útiles con reservas:
- `lihfolk-systems`: referencia (ver arriba).
- `lihfolk-ui`: estilo «dibujo animado/simulator», solo si queréis ese estilo.
- `quality-score`, `council-method`: costosos (varios subagentes) y para trabajo que pidáis puntuar o revisar; no para el flujo diario.
- `roblox-blender-modeling`: solo si modeláis las bestias en Blender.
- `lihfolk-figma`: solo si diseñáis en Figma.
- `lihfolk-assets`: necesita el pack de assets, no extraído.

Irrelevantes para este juego:
- `lihfolk-vfx` (slashes, impactos, proyectiles, auras: efectos de combate), `lihfolk-sfx` (sonidos de combate/golpe), `roblox-trend-game` (planificación de juego de tendencia «robar un ___», con live ops; no es nuestro diseño).

Del resto del paquete: los 6 comandos son envoltorios de skills (`/lihfolk:audit` es el más útil: pasa el chequeador a todo el proyecto). Conviene mantener el hook solo si el equipo quiere ese chequeo automático.

## Qué no pude revisar

- Las notas (`LihFolk Vault V2/` con los `.md`) y el pack de assets: no estaban extraídos; fuera de alcance.
- No ejecuté nada (por regla): no probé el hook, `vault.py` ni las pruebas; todo es lectura estática.
- No leí línea por línea: el motor del hook (`lihfolk-check.awk` 615 líneas y `.ps1` 570 líneas: leí entradas, salidas, E/S de archivos y emisión de JSON, y busqué por patrones; la lógica de detección de reglas no); los 22 `SKILL.md` completos (leí descripciones y fragmentos); los módulos Luau de `src/` salvo los citados; los `.luau` de `lihfolk-vfx`, `lihfolk-sfx`, `lihfolk-ui`, `lihfolk-worldbuilding`, `lihfolk-tutorial` (solo búsqueda de patrones); los scripts de Blender (`lihfolk_*.py`, varios miles de líneas), `figma_to_roblox.py` y `_tools/*.py` (revisados con búsqueda de patrones de red/proceso/ofuscación, no completos); los `.json` grandes (`roblox_api.json`, `api_overrides.json`), imágenes y ejemplos.
- La ausencia de hallazgos se basa en búsqueda por patrones más lectura parcial: una cadena construida dinámicamente o código muy ofuscado en un archivo no leído podría escaparse, aunque no vi bloques codificados.
- El lookup (pregunta 8) no pudo comprobarse sin las notas: ver siguiente apartado.

### Anexo: búsqueda de conocimiento (pregunta 8)

- Router (`skills/lihfolk/SKILL.md`): calcula la ruta absoluta de `LihFolk Vault V2/` a partir de la ruta del skill, y por defecto delega en el agente `lihfolk-lookup` con una primera línea `VAULT=<ruta>`. Pide varias consultas en lotes de hasta 6 y en paralelo.
- Agente (`agents/lihfolk-lookup.md`): `model: haiku`, herramientas `Read, Grep, Glob, Bash`. Ejecuta `python _tools/vault.py` (busca Python como `python`, `python3` o `py`), lee solo la sección necesaria y verifica nombres de API con `--api`. Responde en unas 50 palabras por pregunta. Sin las notas ni `_tools/vault.py` responde «vault path needed».
- `_tools/vault.py`: solo biblioteca estándar, sin red. Lee todos los `.md` del vault (más `SYMPTOMS.md`, `INDEX_SLIM.md`), construye un índice BM25F con sinónimos y lo guarda en `_tools/.cache/search.json`; usa un snapshot de API fechado (`roblox_api.json`).
- Coste: cada consulta es una llamada de subagente Haiku (barata) más unos pocos comandos locales; el skill dice leer solo secciones. Sin Python hace grep a `INDEX_SLIM.md` y `SYMPTOMS.md`. Sin carpeta de notas no funciona: `_tools/` espera los `.md` hermanos (`KB = ...`, `vault.py:32`), así que sin ellas no hay nada que buscar.
