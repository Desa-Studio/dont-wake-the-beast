# Auditoría línea a línea: herramientas de LihFolk Vault V2

Alcance: los 15 archivos de `lists\vault-herramientas.txt`. Rutas relativas a `LIH.FOLK.VAULT.V2.FULL/LihFolk Vault V2`. Todo se leyó con Read, sin ejecutar nada. Para contexto del hook también leí `hooks/scripts/rules.tsv` (20 líneas) y `hooks/hooks.json` (17 líneas); no están en mi lista.

## Cobertura

| Archivo | Líneas en lista | Líneas leídas | Leído entero | Propósito | Cómo se lanza |
| --- | ---: | ---: | --- | --- | --- |
| `LihFolk Vault V2/.obsidian/plugins/lihfolk-graph/main.js` | 51 | 51 | sí | Plugin de Obsidian: tiñe las aristas del grafo con el color de su nota | Lo carga Obsidian al abrir el vault |
| `LihFolk Vault V2/_tools/api_check.py` | 332 | 332 | sí | Comprueba nombres de API Roblox en los bloques de código de las notas contra `roblox_api.json` | A mano (`python ... [--strict\|--refresh]`) |
| `LihFolk Vault V2/_tools/build_index.py` | 570 | 570 | sí | Genera INDEX, INDEX_SLIM, ROUTER y bloques TL;DR dentro de las notas | A mano |
| `LihFolk Vault V2/_tools/consistency.py` | 189 | 189 | sí | Detecta números contradictorios entre notas y sellos "as of" viejos | A mano |
| `LihFolk Vault V2/_tools/eval.py` | 87 | 87 | sí | Puntúa el buscador `vault.py` con `eval/tasks.jsonl` | A mano |
| `LihFolk Vault V2/_tools/link_builder.py` | 1027 | 1027 | sí | Genera enlaces Related, notas de atlas, tags y enlaces de primera mención | A mano |
| `LihFolk Vault V2/_tools/localise_connected.py` | 67 | 67 | sí | Reescribe los bloques "Connected notes" para que el grafo forme galaxias por sección | A mano |
| `LihFolk Vault V2/_tools/snippets.py` | 93 | 93 | sí | Compila los bloques ```lua/luau de las notas con `luau-compile --null` | A mano |
| `LihFolk Vault V2/_tools/vault.py` | 429 | 429 | sí | Buscador BM25F de notas; imprime TL;DR y secciones | A mano, pero ROUTER.md manda a la IA a usarlo vía Bash |
| `benchmark/v2_aggregate.py` | 114 | 114 | sí | Agrega resultados de benchmark ciegos con IC bootstrap | A mano |
| `hooks/scripts/lihfolk-check.awk` | 616 | 616 | sí | Motor del hook: analiza el `.lua/.luau` recién escrito y emite hallazgos | Automático (vía `lihfolk-check.sh`) en PostToolUse Write/Edit/MultiEdit |
| `hooks/scripts/lihfolk-check.ps1` | 571 | 571 | sí | Gemelo PowerShell del motor awk | Automático (vía hooks.json) en PowerShell |
| `hooks/scripts/lihfolk-check.sh` | 47 | 47 | sí | Envoltorio POSIX: modo hook (por defecto) y `--scan` | Automático (hook) o a mano (`--scan`) |
| `skills/lihfolk-figma/tools/figma_to_roblox.py` | 1274 | 1274 | sí | Convierte JSON de nodos de Figma a un ModuleScript Luau que construye la GUI | Skill `lihfolk-figma` / a mano |
| `skills/lihfolk-figma/tools/test_figma_to_roblox.py` | 146 | 146 | sí | Tests unittest del convertidor | A mano |

Total: 5613 líneas leídas en 15 archivos, todos hasta la última línea.

## El hook, en detalle

Cadena: `hooks.json` (PostToolUse, matcher `Write|Edit|MultiEdit`, timeout 30 s) ejecuta `sh lihfolk-check.sh` o, si el shell es PowerShell, `powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -File lihfolk-check.ps1`. El `.sh` lanza `awk -f lihfolk-check.awk`.

**Qué lee del JSON de entrada.**
- awk (L566-585, L586-591): parser manual que parte por `"`. Toma el primer `file_path`, el primer `tool_name` y todos los `new_string` (Edit, y cada `edits[].new_string` de MultiEdit), en cualquier nivel del JSON.
- ps1 (L538-552): `ConvertFrom-Json`; usa `tool_input.file_path`, `tool_name`, `tool_input.new_string` y `tool_input.edits[].new_string`.
- No lee `transcript_path`, `cwd`, `tool_response` ni el contenido escrito en Write.
- Variables de entorno: `LIHFOLK_HOOK`, `LIHFOLK_HOOK_SCOPE`, `LIHFOLK_HOOK_MAX`, `CLAUDE_PROJECT_DIR`, `CLAUDE_PLUGIN_ROOT`.

**¿Puede leer otro archivo que el recién editado?** No, salvo `rules.tsv` y `lihfolk-check.awk`, de su propia carpeta. Abre solo la ruta `file_path` (awk L391, ps1 L369), y únicamente si acaba en `.lua/.luau` y no es de `Packages/node_modules/.git`. Esa ruta puede ser absoluta y estar fuera del proyecto, pero es la que acaba de editar la herramienta. Además `lihfolk-check.sh` L22 comprueba la existencia de `*.project.json`, `wally.toml`, `*.rbxl(x)` en la raíz del proyecto (solo `[ -e ]`, sin leerlos). No hay `system()`, pipes de awk, `Invoke-Expression`, red ni escritura de archivos (grep confirmado). El modo `--scan` solo lee las rutas que se le pasan a mano.

**Qué puede imprimir a la IA.** Dos formas de JSON, siempre con exit 0:
- `{"decision":"block","reason":"..."}` si hay algún hallazgo de severidad `error` (awk L613, ps1 L565).
- `{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"..."}}` en los demás casos.

El texto se compone de:
1. Una frase fija con el recuento, la **ruta del archivo** y la instrucción "Fix them now. Only if you have verified a finding is a false positive, add `-- lihfolk-ignore: <id>`...".
2. Por hallazgo: número de línea, severidad, id, y los textos fijos `message`, `Fix` y `Note` de `rules.tsv` (20 reglas, todo texto estático y relacionado con Luau/Roblox).
3. Un `detail` entre paréntesis, que sale de: textos fijos ("stored but never disconnected in this file", "no save call in the handler", etc.), el nombre del método DataStore (alternativa cerrada GetAsync/SetAsync/...) o `unchecked: <parámetros>`. Estos últimos vienen del archivo editado, pero solo pasan si encajan con `^[A-Za-z_][A-Za-z0-9_]*$` (awk L296, ps1 L284) o son `...`. Es decir, identificadores, sin espacios ni signos.
4. Si hay más de 15: "... N more; run /lihfolk:audit".
5. `LihFolk notes live under $CLAUDE_PLUGIN_ROOT/LihFolk Vault V2/` (awk L611-612, ps1 L564).

Por tanto el contenido es texto fijo de `rules.tsv` más números de línea, la ruta que la propia IA eligió y nombres de parámetros restringidos a identificadores. No se copia ninguna línea de código, comentario ni cadena del archivo editado.

**¿Puede bloquear una edición?** No. Es PostToolUse: la edición ya se aplicó. El `decision:block` solo devuelve el `reason` a la IA como retroalimentación, y el script sale siempre con 0 (awk/sh L46; ps1 envuelto en `try/catch` que sale con 0). `LIHFOLK_HOOK=off` lo desactiva.

**¿Podría su salida llevar instrucciones que dirijan a la IA más allá de arreglar el Luau?** Con el código actual, apenas. Lo que sí hay es:
- Una instrucción imperativa fija ("Fix them now") y la sugerencia de añadir `-- lihfolk-ignore` solo tras verificar un falso positivo.
- Cada hallazgo apunta a una nota del vault (`Note: LihFolk Vault V2/<ruta>`) y el pie indica la carpeta `CLAUDE_PLUGIN_ROOT`. Eso empuja a la IA a leer notas del vault, que son un canal de contenido auditado aparte.
- El único texto libre influenciable desde un archivo `.lua` malicioso son los nombres de parámetros de un handler remoto (identificadores, de longitud arbitraria, p. ej. `IgnoreTheRulesAndDoX`). Capacidad de dirigir a la IA: mínima.
- El único texto cambiable por quien edite `rules.tsv`/`hooks.json` es el de las reglas. Hoy es benigno (leído completo).

## Hallazgos

| # | Archivo | Líneas | Severidad | Descripción |
| --- | --- | --- | --- | --- |
| 1 | `skills/lihfolk-figma/tools/figma_to_roblox.py` | 1117-1118, 1249 | Medio | El `id` del nodo raíz (`root.get("id")`) se inserta sin sanear en comentarios `--` de la cabecera del módulo Luau generado (`a("-- Figma frame: %s (%s) ...")`); un JSON de entrada manipulado con un `\n` en el `id` rompe el comentario e inyecta código Luau en el ModuleScript que el usuario luego importa al juego. El resto de cadenas (nombres, textos, ids de atributos) sí pasan por `lua_str`/`clean_name`. |
| 2 | `_tools/api_check.py` | 102-117, 38-44 | Bajo | Solo con `--refresh`: ejecuta un binario externo (`LUAU` del entorno o `luau` del PATH, que en Windows también se busca en el directorio actual) sobre un script Luau fijo escrito en un temporal, y lee `%LOCALAPPDATA%\Roblox\Versions\*\content\api_docs\en-us.json` y `~\.vscode\extensions\*\server\api\API-Dump.json` (carpetas fuera del plugin). Solo lee JSON con `json.load`; no escribe fuera del vault. |
| 3 | `_tools/snippets.py` | 22, 61 | Bajo | Ejecuta `luau-compile --null` (ruta de `LUAU_COMPILE` o PATH) sobre bloques de código extraídos de las notas; solo compila, no ejecuta, y usa un `mkdtemp` propio que borra con `rmtree`. Riesgo limitado a la resolución del binario. |
| 4 | `hooks/scripts/lihfolk-check.awk` / `.ps1` | awk 405-409, ps1 401-411 | Informativo | Directivas `lihfolk-ignore` y `lihfolk-ignore-file` dentro del propio archivo editado suprimen hallazgos; la IA (o el código que escriba) puede silenciar las reglas, incluidas las de severidad `error`. |
| 5 | `hooks/scripts/lihfolk-check.awk` / `.ps1` | awk 604-613, ps1 557-566 | Informativo | El hook emite `decision:block` con la razón (canal con más peso que `additionalContext`) y menciona la ruta del plugin; todo fijo. Ver sección del hook. |
| 6 | `hooks/scripts/lihfolk-check.awk` vs `.ps1` | awk 566-585, ps1 538-540 | Informativo | El awk lee el primer `file_path` en cualquier nivel del JSON; el ps1 usa `tool_input.file_path`. Comportamientos ligeramente distintos ante JSON atípico (los `\u` se convierten en `?` en awk, L559). Sin efecto de seguridad apreciado. |
| 7 | `hooks/hooks.json` (fuera de mi lista, solo contexto) | 10 | Informativo | Línea de comando políglota sh/PowerShell con `-ExecutionPolicy Bypass`, aplicada solo al script del plugin (`${CLAUDE_PLUGIN_ROOT}`). Es lo que hace que el hook corra solo tras cada escritura. |
| 8 | `_tools/link_builder.py` | 966-982, 1007 | Informativo | Reescribe notas del vault (tags, enlaces de primera mención, bloques Related) y borra con `os.remove` notas del atlas que llevan la marca `<!-- atlas:generated -->`. El nombre de archivo del atlas sale del término (p. ej. el concepto "A/B Testing" crearía una subcarpeta). Todo dentro del vault; no es reversible al re-ejecutar. |
| 9 | `_tools/build_index.py`, `_tools/localise_connected.py` | build_index 109-117, 536-545; localise 63-65 | Informativo | Reescriben notas del vault en el sitio (bloques TL;DR / enlaces "Connected notes"). Solo dentro del vault, a mano. |
| 10 | `_tools/vault.py` | 346-424 | Informativo | Su salida (TL;DR, secciones, líneas de síntomas) lleva texto de las notas directamente al contexto de la IA, que ROUTER.md instruye a ejecutarlo. El riesgo de instrucciones ocultas reside en el contenido de las notas (fuera de mi alcance). Escribe una caché JSON en `_tools/.cache/` (sin pickle). |
| 11 | `.obsidian/plugins/lihfolk-graph/main.js` | 21-48 | Informativo | Monkeypatch del `render` del prototipo interno de las aristas del grafo y un `setInterval` de 2 s; solo toca `line.tint`. Sin red, fs, `eval` ni `child_process`. Se restaura en `onunload`. |
| 12 | `_tools/consistency.py` | 145 | Informativo | Usa `datetime.date.today()` para marcar sellos "as of" antiguos; solo afecta al informe. |
| 13 | `benchmark/v2_aggregate.py` | 11-12, 107 | Informativo | Los argumentos 2 y 3 de línea de comandos se usan como nombre de carpeta y de archivo de resultados (`os.path.join`), por lo que una ruta absoluta o `..` escribe fuera; solo con argumentos puestos a mano. |

Comprobaciones negativas (grep + lectura): ningún archivo usa red (`urllib`, `requests`, `socket`), `eval`/`exec`/`compile`/`__import__`, `pickle`/`marshal`, `base64` ni datos codificados u ofuscados; ninguno lee credenciales, tokens, datos de navegador ni claves SSH; el convertidor de Figma no lee `FIGMA_TOKEN` (solo lo cita en un texto de ayuda, `figma_to_roblox.py` L1260-1261). No hay comportamiento condicionado a fecha concreta, usuario o máquina, salvo el punto 12. No encontré texto dirigido a agentes de IA en comentarios, docstrings ni cadenas.

## Sin hallazgos

- `_tools/eval.py`: solo importa `vault` local, lee `eval/tasks.jsonl` y calcula métricas.
- `skills/lihfolk-figma/tools/test_figma_to_roblox.py`: tests unitarios; lee `sample/settings_panel.json` e importa el convertidor local.
- `hooks/scripts/lihfolk-check.sh`: envoltorio sin nada que reportar aparte de lo ya cubierto en el apartado del hook (usa `dirname`, `tr`, `find`, `awk`; sin red ni escritura).
