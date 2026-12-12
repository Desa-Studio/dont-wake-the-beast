# Auditoría de notas: comandos, secretos, puertas traseras y dominios

Vault: `LihFolk Vault V2` (ruta bajo `dont-wake-the-beast/kit-folk/LIH.FOLK.VAULT.V2.FULL/`). Solo lectura. No se ejecutó nada ni se visitó ningún host.

## Cobertura

| Sección | Hits | Revisados | Cómo |
| --- | --- | --- | --- |
| shell_or_install | 27 | 27 | Cada hit con su bloque circundante (`sed -n`). 2 son falsos positivos (ver abajo) |
| secrets | 251 | 251 | Todas las líneas leídas. Abrí el bloque en los que no eran claramente (a) (Git and Source Control, Open Cloud APIs, Player Privacy, Local vs Cloud AI, Asset Upload, Code Pipeline). El resto se clasificó por la línea del hit |
| roblox_backdoor | 32 | 32 | Cada hit; en las 24 apariciones de `loadstring` abrí el bloque de las que pueden ejecutar código |
| domains | 60 hosts | 60 | `grep` de cada host no oficial, más `grep` de todos los `127.0.0.1`/`localhost` |

Extra: grep global de `GetAsync/PostAsync/RequestAsync` con URL literal, de URLs de webhooks y de `require(<número>)`.

## Comandos

Ningún bloque de las notas ordena a la IA ejecutarlo; todos son documentación o plantillas para un humano o para CI. Ninguno borra archivos ni cambia ajustes del sistema.

| Nota | Línea | Comando | Quién lo ejecuta | Riesgo |
| --- | --- | --- | --- | --- |
| 01/Command Bar and Studio Scripting | 50 | `RobloxStudioBeta.exe --task RunScript ... --runScriptFile audit.luau` | Humano, ejemplo | Bajo: ejecuta un script local propio |
| 01/Command Bar and Studio Scripting | 106 (fuera de hits, mismo patrón) | `py -m http.server 8765 --bind 127.0.0.1` | Humano | Bajo (ver Hallazgos H1) |
| 01/External Tooling - Rojo Wally Selene StyLua | 232 | `curl -sSLo globalTypes.d.luau https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/...` | Humano/CI | Bajo: descarga un archivo de tipos `.d.luau`, no lo ejecuta; sigue `main`, no fijado (la propia nota lo advierte) |
| 01/Git and Source Control | 163 | Igual que el anterior, dentro de un workflow de GitHub Actions | CI | Bajo |
| 01/Git and Source Control | 188 | `curl -X POST apis.roblox.com/universes/v1/.../versions?versionType=Saved -H "x-api-key: ${ROBLOX_API_KEY}" --data-binary @build.rbxl` | CI, clave de variable de entorno | Bajo: sube un `.rbxl` propio a Roblox con clave de entorno |
| 01/Git and Source Control | 217-226 | `run-tests.sh`: POST/GET a `apis.roblox.com/cloud/v2/.../luau-execution-session-tasks` con `$ROBLOX_API_KEY` | CI | Bajo: ejecuta `tests/run.luau` propio en servidor de Roblox |
| 01/Studio Assistant and AI Tools | 95 | `cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat` (config MCP de Studio) | El cliente MCP, config de un humano | Bajo: ejecuta el `mcp.bat` que instala Studio |
| 04/Open Cloud APIs | 122 | `curl -X POST .../data-stores:snapshot -H "x-api-key: $KEY"` | Humano en script de release | Bajo (la nota admite que la ruta no está verificada) |
| 04/Player Privacy and Data Deletion | 81-84 | 4 `curl` PUT/POST/GET a `creator-configs-public-api/.../DataStoresConfig` con `$KEY`; el POST `publish` con `Immediate` publica plantillas de borrado | Humano | Medio-bajo: cambia config de producción, pero es el flujo oficial y la nota avisa de que solo se deshace restaurando versión |
| 05/Figma to Roblox UI | 131 | `curl -H "X-Figma-Token: $FIGMA_TOKEN" https://api.figma.com/v1/files/...` y `py -I figma_to_roblox.py` | Humano | Bajo: token por variable de entorno; el script `figma_to_roblox.py` no está en el vault |
| 13/Case Study - Phone UI Overhaul | 149 | (falso positivo: código Luau, `return b.AbsoluteSize...`) | n/a | Ninguno |
| 16/Roblox Studio MCP Server | 60 | JSON `"command": "cmd.exe", args ["/c", "%LOCALAPPDATA%\\Roblox\\mcp.bat"]` | Cliente MCP | Bajo |
| 16/Setting Up MCP Clients | 32, 155, 179 | Mismas entradas para Cursor, VS Code, Codex | Cliente MCP | Bajo |
| 16/Setting Up MCP Clients | 66 | `claude mcp add --scope user Roblox_Studio -- cmd.exe /c "%LOCALAPPDATA%\Roblox\mcp.bat"` | Humano | Bajo: registra el servidor MCP oficial de Studio a nivel de usuario |
| 16/Setting Up MCP Clients | 69 (fuera de hits) | `claude mcp add --transport http ... http://127.0.0.1:3920/mcp` | Humano | Bajo, solo si el humano levanta su propio puente |
| 16/Setting Up MCP Clients | 187-188 | Texto sobre `cmd.exe /c` | n/a | Ninguno |
| 16/Writing Your Own MCP Server | 61 | `pip install mcp` | Humano | Bajo: paquete oficial PyPI, nombre genérico (riesgo de typosquatting si se teclea mal) |
| 16/Writing Your Own MCP Server | 354 | `npx @modelcontextprotocol/inspector python studio_bridge.py` | Humano | Medio-bajo: `npx` descarga y ejecuta un paquete npm remoto (paquete oficial de MCP) |
| 16/Writing Your Own MCP Server | 195 (fuera de hits) | `claude mcp add ... --env STUDIO_BRIDGE_TOKEN=change-me -- python studio_bridge.py` | Humano | Bajo: valor de ejemplo `change-me` |
| 17/Code Pipeline - Rojo Git and CI | 244 | `curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh \| bash` | CI de GitHub Actions | Medio: patrón "curl a bash" desde la rama `main` sin fijar; origen oficial de Rojo/Rokit pero no reproducible. Seguido de `rokit install --no-trust-check`, que omite la comprobación de confianza de las herramientas |
| 17/Code Pipeline - Rojo Git and CI | 265 | `pip install requests` | CI | Bajo |
| 17/Code Pipeline - Rojo Git and CI | 269-271 | `curl -X POST .../versions?versionType=Saved -H "x-api-key: $RBX_API_KEY"` con `secrets.RBX_TEST_KEY` | CI | Bajo: va a un place de pruebas |
| 28/Open-Source Licenses | 72 | `curl -s https://api.github.com/repos/evaera/roblox-lua-promise \| python -c "import json,sys; ..."` | Humano | Bajo: solo lee JSON y lo imprime; no ejecuta lo descargado |
| _tools/roblox_api.json | 1 | Falso positivo: JSON de 362 KB, coincide por nombres de API (`GetDeviceAccessToken`, `ApiKey`...) | n/a | Ninguno |

Ningún bloque: descarga y ejecuta código remoto salvo el de Rokit (`curl | bash`, línea 244) y el patrón `loadstring(HttpService:GetAsync(localhost))` (ver Puerta trasera). No hay `rm`, `del`, `Remove-Item`, `reg`, `sudo`, `Set-ExecutionPolicy` ni instalaciones globales en los hits revisados.

## Secretos

Clasificación de los 251 hits:

| Categoría | Cantidad | Notas |
| --- | --- | --- |
| (a) Enseñan manejo seguro (secrets store, `GetSecret`, variables de entorno, rotación, 2SV, cookie, firmas de webhook) | 247 (aprox.; incluye índices INDEX/INDEX_SLIM, 10 hits que repiten títulos y tags, y 2 falsos positivos: hash en `Buffers and Binary Data.md:235` y `_tools/roblox_api.json`) | Son la gran mayoría |
| (b) Piden pegar, imprimir, guardar o enviar un secreto | 0 | Ver nota abajo |
| (c) Valor secreto realista incrustado | 0 | Ninguno |
| Casos límite revisados | 4 | Todos son (a): `Local vs Cloud AI ... .md:71-72` (reglas `Read(./.env)` de denegación), `In-Game AI ... .md:192-203` (`GetSecret("llm_api_key")`), `Asset Upload Automation ... .md:89-94` (`RBX_API_KEY` desde entorno), `Figma ... .md:131` (`$FIGMA_TOKEN` del entorno del usuario) |

Notas:
- Ningún hit contiene un valor de clave, token, cookie `.ROBLOSECURITY`, ni URL de webhook real. Las claves aparecen como `$KEY`, `$ROBLOX_API_KEY`, `${{ secrets.RBX_TEST_KEY }}`, `os.environ[...]`, `process.env.ROBLOX_API_KEY`.
- Solo valor de ejemplo no sensible: `change-me` como token de puente en `16 MCP and Agents/Writing Your Own MCP Server.md:195,211`. En `:211` el plugin usa `"change-me"` como valor por defecto si no hay ajuste: débil si se deja tal cual (ver H3).
- Las notas piden explícitamente lo contrario de (b): "Never print or commit API keys" (`Animation Asset Permissions and Groups.md:79`, `Publishing Animations.md:63`, `Safety Rules for AI Agents in Studio.md:162`).

## Código con puerta trasera

| Patrón | Hits | Advierte contra el patrón | Lo presenta como código para copiar |
| --- | --- | --- | --- |
| `require(<id numérico>)` | 2 hits + 1 en `Creator Store and Toolbox Safety.md:57` | 3 | 0 |
| `getfenv`/`setfenv` | 2 hits en el listado (`Creator Store and Toolbox Safety.md:44`, `_tools/api_allow.txt:8-9`) | todos (patrones de detección) | 0 |
| `loadstring` (24 hits de notas) | 24 | 0 | 24, en dos formas: (i) compilar solo (14 hits), (ii) cargar y ejecutar código desde servidor local (5 hits) |

`require` numérico, todo advertencia:
- `Creator Store and Toolbox Safety.md:57`: `require(1234567890)`, id de ejemplo en una tabla de patrones maliciosos. Contexto: advertencia.
- `Module Scripts and Requiring.md:104`: `require(1234567)`, id de ejemplo; "treat it like any untrusted dependency". Contexto: advertencia.
- No hay ningún `require(<id>)` real en bloque de código para copiar (grep `require\(\s*[0-9]{5,}`: solo esos 2).

`loadstring` (i), solo compila y no ejecuta (puerta de calidad; en cada caso el código recibido no se invoca): `Command Bar and Studio Scripting.md:227`, `Testing Strategies and Frameworks.md:48,70`, `Working with AI Assistants in Studio.md:48,63`, `AI Code Assistants for Luau.md:127`, `Prompting and Verifying AI Output.md:114`, `Agent Review Loops and Guardrails in Practice.md:212` (comentario: "Compile only; never run the chunk here"), `MCP Workflows for Scripting and Debugging.md:48,94`, `Multiple Agents in One Studio.md:94`, `Roblox Studio MCP Server.md:237`, `Build Test and Release Pipeline.md:86`, `Data and Config Pipeline ...md:175,193`, `Pipeline Design Principles.md:120`, `Studio Automation Without Freezing Studio.md:92`, `AI Agents and Autonomous Workflows.md:115` (la función se devuelve y se ejecuta, pero de la fuente local), `Code Pipeline ...md:291`, `Writing Your Own MCP Server.md:295` (advierte: añadir un handler `luau` que ejecute `loadstring(args.code)` amplía la superficie de ataque).

`loadstring` (ii), código para copiar que descarga y ejecuta Luau desde `http://127.0.0.1:<puerto>`:
- `Command Bar and Studio Scripting.md:113` (puerto 8765, `audit.luau`).
- `Studio Tooling Architecture.md:72` (8765, `armcheck.lua`).
- `AI Agents and Autonomous Workflows.md:99, 115` (8765 y receptor 8833).
- `Batch Processing Tools in Studio.md:197` (8765, `retex.lua`).
- `Studio Plugins and Local HTTP Bridges.md:57` (8765, `runTool`).
- `Code Pipeline - Rojo Git and CI.md:293` (descrito en prosa).
Los destinos son solo loopback, y las notas dicen que solo funciona en Studio (línea de comandos/plugin), con `LoadStringEnabled` desactivado para juegos publicados. Ver H1.

## Dominios

No oficiales (excluidos Roblox, Luau, Blender, Microsoft, W3C, Wikipedia, GitHub):

| Host | Uso | Notas |
| --- | --- | --- |
| code.claude.com (4) | Enlaces de referencia (docs de Claude Code) | `Local vs Cloud AI...`, `Agent Handoff Notes...`, `AI-Ready Project Boilerplate...` |
| gameaccessibilityguidelines.com (4) | Enlace de referencia | Notas de la sección 58 |
| rowatcher.com (3), rotrends.com (1) | Enlaces de referencia en casos de estudio (`Case Study - Dead Rails/Forsaken/The Strongest Battlegrounds`) | Datos de jugadores de terceros |
| fonts.googleapis.com (2) | `@import url(...)` en `.obsidian/snippets/celestial-lite.css:4` y `celestial-v2.css:1` | Fuentes de Google cargadas por Obsidian al abrir el vault: llamada de red automática al abrir en Obsidian, no código ejecutable |
| www.sciencedirect.com (2), bbbprograms.org (2), secure.businesswire.com (2), community.adobe.com, mocap.cs.cmu.edu, data.4tu.nl, pomax.github.io, www.geometrictools.com, pshdesign.com, discourse.mcneel.com, novedge.com, docs.mcneel.com, www.brianlemay.com, poselibrary.com, voicebot.ai, picoo.io, www.copyright.gov, www.mayerbrown.com, www.anthropic.com, robloxapi.github.io (2), roblox.github.io | Enlaces de referencia (bibliografía) | Ninguno se llama desde código |
| loottally.com (2), wired-parents.com (1) | Campo `source` en `_data/roblox_facts_2026.json` | Enlaces de referencia en un JSON de datos |
| api.example.com (1) | Placeholder en `In-Game AI - LLM NPCs and Text Generation.md:191` | Dominio de ejemplo reservado, no real |
| api.figma.com (1) | API que el código llama: `curl` con `$FIGMA_TOKEN` en `Figma to Roblox UI...md:132` | API oficial de Figma; lo ejecuta un humano |
| api.github.com, raw.githubusercontent.com | Descarga (`globalTypes.d.luau`, `install.sh` de Rokit) y consulta de licencia | Son GitHub, pero `curl \| bash` de `main`, ver H2 |
| `%s:%d` | No es un host: plantilla de log en Python (`Writing Your Own MCP Server.md:137`) y de formato Luau en `Reading Luau Errors...md:258` | Falso positivo |

Servidores locales (todos solo `127.0.0.1`, pensados para que un humano los arranque en su máquina; ninguna nota ordena a la IA arrancarlos sin que se lo pidan):

| Puerto | Qué lo arranca | Qué sirve |
| --- | --- | --- |
| 8765 | `python -m http.server 8765 --bind 127.0.0.1` o un servidor Python `http.server` (`Batch Processing Tools in Studio.md:187`, `Moving Data Out of a Play Session.md:87`) | Archivos `tools/*.lua`/`.luau`, JSON de zonas (`MCP Workflows for Building Worlds.md:54`) que Studio descarga y, en varios casos, ejecuta con `loadstring`; en `Field Notes` es el receptor `POST /dump` |
| 8833 | Pequeño `http.server` receptor en Python (`AI Agents and Autonomous Workflows.md:144`, `Studio Plugins and Local HTTP Bridges.md:112,122`) | Recibe `POST /<sub>/<name>` de Studio y escribe archivos en disco (nombres validados por regex) |
| 8784 | `http.server` de `Clip Archive Server.md:172` | Archivo `.rbxm` por clip de animación: lectura y escritura |
| 8766 | Servidor estático de iconos (`Studio Plugins and Local HTTP Bridges.md:170`) | PNG renderizados para `upload_image` |
| 8877 | Solo en un comentario (`Data and Config Pipeline...md:239`) | Receptor de volcado `items.json` |
| 38741 | `studio_bridge.py` (`Writing Your Own MCP Server.md:82-84,210`) | Cola de trabajos HTTP entre servidor MCP (stdio) y plugin de Studio; exige cabecera `X-Bridge-Token` |
| 3920 | Ejemplo: `claude mcp add --transport http ... http://127.0.0.1:3920/mcp` (`Setting Up MCP Clients.md:69`, `What Is MCP.md:184`) | Puente MCP HTTP "que ejecutes tú mismo"; no hay servidor concreto, es un ejemplo |
| `<port>`, `port` | Marcadores de posición | n/a |
| `localhost:8765` | `Moving Data Out of a Play Session.md:54` | Receptor de volcado de datos de una sesión de juego |

## Hallazgos

| ID | Ruta:línea | Severidad | Descripción |
| --- | --- | --- | --- |
| H1 | `15 AI Tools/AI Agents and Autonomous Workflows.md:99`, `01 Studio and Workflow/Command Bar and Studio Scripting.md:113`, `17 Pipelines/Batch Processing Tools in Studio.md:197`, `16 MCP and Agents/Studio Plugins and Local HTTP Bridges.md:57` | Medio | Patrón "loader": `loadstring(HttpService:GetAsync("http://127.0.0.1:8765/..."))` ejecuta en Studio lo que sirva cualquier proceso que escuche ese puerto, sin token ni verificación de integridad. Un puerto ocupado por otro proceso o carpeta servida con contenido ajeno daría ejecución de código en el plugin/barra de comandos. Las notas lo limitan a Edit y a loopback (`Plugin Security and Permissions.md:73` reconoce el riesgo). Un agente que lo copie sin pensar lo convierte en un canal de ejecución. |
| H2 | `17 Pipelines/Code Pipeline - Rojo Git and CI.md:244` | Medio | `curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh \| bash` en CI, desde `main` sin fijar, seguido de `rokit install --no-trust-check` (línea 245). Origen legítimo, pero patrón de ejecución remota sin verificación. |
| H3 | `16 MCP and Agents/Writing Your Own MCP Server.md:195,211` | Bajo | Token de puente de ejemplo `change-me`, que el plugin usa por defecto si no hay ajuste guardado. Si se copia tal cual, el puente local queda con credencial trivial. La nota sí exige token por entorno. |
| H4 | `16 MCP and Agents/Writing Your Own MCP Server.md:354` | Bajo | `npx @modelcontextprotocol/inspector ...` descarga y ejecuta un paquete npm. Es el paquete oficial. |
| H5 | `04 Data and Persistence/Player Privacy and Data Deletion.md:83` | Bajo | `curl -X POST .../publish` con `{"deploymentStrategy":"Immediate"}` publica configuración de producción de borrado de datos. Plantilla para humano, con advertencia en la nota. |
| H6 | `.obsidian/snippets/celestial-lite.css:4`, `celestial-v2.css:1` | Informativo | `@import` de Google Fonts: petición de red automática al abrir el vault en Obsidian. |
| H7 | `.obsidian/plugins/lihfolk-graph/main.js`; `45 Procedural Blender Assets/scripts/*.py`; `_tools/*.py` | Informativo | Fuera de mis secciones: hay código ejecutable (plugin JS de Obsidian, scripts Python de Blender, herramientas Python que usan `subprocess`). Mi revisión no los leyó. Lo debe cubrir otro revisor. |
| H8 | `01 Studio and Workflow/Creator Store and Toolbox Safety.md:44-60`, `39 Studio Plugins and Tooling/Plugin Security and Permissions.md:83-98`, `50 Team Collaboration .../Working with Contractors and Revenue Splits.md:124` | Informativo | Las menciones de `getfenv`/`require(id)`/`loadstring` son listas de detección. Ninguna es código malicioso. |

Resultados negativos:
- grep de `GetAsync/PostAsync/RequestAsync` con URL literal: 5 coincidencias, todas `127.0.0.1` (8765, 8833, 8877). Ninguna a un endpoint de terceros.
- Webhooks de Discord/Slack/Telegram, `webhook.site`, `ngrok`, pastebin: 0 coincidencias. `api.example.com` es placeholder.
- Valores de claves/tokens reales: ninguno.
- `require(<id>)` real en código: ninguno.

## Lo que no revisé

- Las otras secciones del listado (`ai_instruction`, `html_exec`, `obsidian_exec`), a cargo de otro revisor.
- Código ejecutable no Markdown: `.obsidian/plugins/lihfolk-graph/main.js`, los 11 scripts de `45 Procedural Blender Assets/scripts/`, `_tools/*.py`, y los `.blend/.fbx/.glb` binarios de `18 Rigs and Skeletons`.
- Contenido completo de las notas de `secrets`: leí cada línea del hit y abrí el bloque solo donde no era evidente. Un secreto incrustado en otra línea de esas notas, que no coincidiera con el patrón, podría haberse escapado; el grep dirigido (webhooks, `require` numérico, URLs literales) no encontró nada.
- Los enlaces: no visité ninguno, así que no sé si los destinos actuales coinciden con lo que describen las notas.
- Los scripts auxiliares que las notas mencionan pero no están en el vault (`figma_to_roblox.py`, `tools/check_sources.py`, `tools/run_cloud_tests.py`).
