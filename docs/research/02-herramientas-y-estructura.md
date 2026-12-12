# Stage 2: herramientas, estructura y automatización (Luau + Rojo)

Fecha de la investigación: 2026-12-11. Investigación de escritorio: no se instaló ni ejecutó nada.
Convención: "(fuente)" = confirmado en la fuente citada en `## Fuentes`; "(juicio)" = opinión propia;
"sin verificar en fuente" = no pude abrir o confirmar la fuente.

## Resumen

- Toolchain: **Rokit** con `rokit.toml` commiteado y versiones exactas (Rojo 7.7.1, luau-lsp 1.70.1,
  Selene 0.33.0, StyLua 2.6.0, Lune 0.11.2).
- Sync: **Rojo 7.7.1** (estable desde 2026-10-02). Argon es alternativa real pero con menos ecosistema; no se adopta.
- Puertas: `stylua --check`, `selene --deny-warnings`, `luau-lsp analyze` en strict, tests. Todo detrás de un único
  comando local `lune run tools/check` y repetido en GitHub Actions.
- Paquetes: **pesde 0.7.6** si hace falta algún paquete (resuelve tipos sin `wally-package-types`, a verificar);
  por defecto, pocas dependencias y vendorizadas. Wally está en alpha (0.4.0-alpha.1) tras 3 años sin estable.
- Publicación: `rojo build` + Open Cloud (`PATCH /assets/v1/assets/{placeId}`), clave en GitHub Environments
  (`staging` y `production`), nunca en el repo.
- Hooks: `.githooks/` con `core.hooksPath` (sin dependencias nuevas, funciona en Windows con Git Bash).
- Lo que no pude confirmar: flags exactos de `luau-lsp analyze` en 1.70.1, nombre del archivo de definiciones
  Roblox y soporte `.luau` en la doc de Rojo (ver Dudas abiertas).

## Recomendaciones

### 1. Gestor de toolchain: Rokit (fijar versiones en `rokit.toml`)

- Rokit sigue siendo el estándar del repo `rojo-rbx` (instalador PowerShell oficial para Windows; comandos
  `rokit init`, `rokit add`, `rokit install`) (fuente). Última versión 1.2.0 (2025-09-30): estable pero con poco
  ritmo de releases (juicio: aceptable, es solo un instalador).
- Fijar versión exacta en `[tools]`; el equipo y CI ejecutan `rokit install`. Nunca `latest`.
- Aftman y Foreman: sin verificar en fuente su estado, pero la guía oficial de Rojo ya apunta a Rokit.

```toml
# rokit.toml
[tools]
rojo = "rojo-rbx/rojo@7.7.1"
luau-lsp = "JohnnyMorganz/luau-lsp@1.70.1"
selene = "Kampfkarren/selene@0.33.0"
stylua = "JohnnyMorganz/StyLua@2.6.0"
lune = "lune-org/lune@0.11.2"
# pesde se instala con su propio `pesde self-install` (gestiona sus versiones); ver recomendación 4.
```

Rokit pide confirmar cada herramienta nueva (modelo de confianza): revisar el diff de `rokit.toml` en cada PR.

### 2. Sync: Rojo 7.7.1

- 7.7.1 (2026-10-02) corrige rutas Windows con prefijo `\\?\`; 7.7.0 (2026-07-02) trae websockets y syncback (fuente).
  7.6.1 ya permite comentarios y comas finales en `*.project.json`/`.meta.json` (fuente).
- Buenas prácticas:
  - Un `default.project.json` para el juego; un `test.project.json` para el place de tests (mismo `src/`, más `tests/`).
  - Todo `$path` relativo al archivo de proyecto; sin rutas absolutas.
  - Scripts `init.luau` convierten una carpeta en módulo; `*.server.luau` = Script, `*.client.luau` = LocalScript,
    `*.luau` = ModuleScript. La doc de Rojo consultada solo documenta `.lua`; el soporte `.luau` es de versiones
    anteriores (juicio, sin verificar en fuente en esta pasada). Primera tarea: probarlo en un repo vacío.
  - `.meta.json` solo para propiedades de scripts y `className` de carpetas (fuente: Sync details).
  - Se puede usar `.json`/`.toml` como ModuleScript de datos (fuente), pero sin tipos; preferir módulos Luau tipados.
  - `sourcemap.json` es artefacto generado: `rojo sourcemap default.project.json -o sourcemap.json`; va a `.gitignore`
    (Rojo ya lo añade a los `.gitignore` de plantillas desde 7.6.1, fuente).
  - `globIgnorePaths` para excluir archivos que no deben sincronizarse (fuente).
  - `emitLegacyScripts`: dejar el valor por defecto (`true`) salvo decisión explícita (fuente).

```json
{
  "name": "DontWakeTheCargo",
  "emitLegacyScripts": true,
  "globIgnorePaths": ["**/*.spec.luau", "**/*.md"],
  "tree": {
    "$className": "DataModel",
    "ReplicatedStorage": {
      "Shared": { "$path": "src/shared" },
      "Packages": { "$path": "roblox_packages" }
    },
    "ServerScriptService": {
      "Server": { "$path": "src/server" }
    },
    "ServerStorage": {
      "ServerPackages": { "$path": "roblox_server_packages" }
    },
    "StarterPlayer": {
      "StarterPlayerScripts": {
        "Client": { "$path": "src/client" }
      }
    },
    "Workspace": {
      "$properties": { "FilteringEnabled": true },
      "Map": { "$path": "assets/maps" }
    }
  }
}
```

(Las carpetas `roblox_packages`/`roblox_server_packages` son las que genera pesde; sin verificar en fuente.
Quitar `FilteringEnabled` si Rojo se queja: es solo ejemplo de `$properties`.)

- Alternativas: **Argon** es la única seria (sync de mallas con textura, apertura automática de Studio, soporte
  wally/roblox-ts integrado, según su autor; fuente: hilo DevForum). Pero el ecosistema (Wally, StyLua, plantillas,
  agentes de IA con conocimiento previo) asume Rojo y `rojo build` es el camino estable a CI (juicio). El sync nativo
  de scripts de Roblox: sin verificar en fuente; no se considera para CI.

### 3. Análisis estático: luau-lsp + Selene + StyLua

Versiones: luau-lsp 1.70.1 (2026-09-27), Selene 0.33.0 (2026-11-30), StyLua 2.6.0 (2026-10-10) (fuente: releases).

**luau-lsp analyze** (CLI para CI con resolución Rojo y tipos de la API, fuente README). Flags confirmados en el
changelog: `--sourcemap`, `--definitions:@nombre=ruta` (forma nombrada desde 1.56.0), `--docs`, `--settings`
(desde 1.22; `ignoreGlobs` y `definitionFiles` se aplican desde 1.39), `--base-luaurc`, `--ignore`, `--platform`
(desde 1.30; con `roblox` y sin definiciones avisa desde 1.52), `--flag:NAME=VALUE` (fuente: CHANGELOG). Avisos:
- `analyze` pasa por defecto al **nuevo solver de tipos** en el changelog ("Unreleased" cuando lo leí): confirmar
  con `--help` si 1.70.1 ya lo incluye; `--flag:LuauSolverV2=false` mantiene el viejo.
- Las definiciones Roblox (`globalTypes.d.luau`) se descargan del repo de luau-lsp (carpeta `scripts/`, fuente README);
  nombre exacto y URL por etiqueta: sin verificar en fuente. Un script (`tools/fetch-types.luau`) las baja a `.cache/`.
- Strict por defecto vía `.luaurc` (`languageMode`); es el mecanismo estándar de Luau (juicio basado en conocimiento
  previo, sin verificar en esta pasada).

```json
{
  "languageMode": "strict",
  "lint": { "*": true },
  "lintErrors": true,
  "typeErrors": true
}
```

```text
# comando (lo ejecuta tools/check.luau)
luau-lsp analyze --platform=roblox --definitions:@roblox=.cache/globalTypes.d.luau \
  --sourcemap=sourcemap.json --settings=.luau-analyze.json src tests tools
```

```json
// .luau-analyze.json  (comentarios solo ilustrativos; quitarlos en el archivo real)
{
  "luau-lsp.diagnostics.strictDatamodelTypes": true,
  "luau-lsp.ignoreGlobs": ["roblox_packages/**", "roblox_server_packages/**", "vendor/**"]
}
```

**Selene** (lint de estilo/bugs que el type-checker no ve). El `std` Roblox se declara en `selene.toml`; la
generación del `roblox.yml` (`selene generate-roblox-std`) no aparece en la doc consultada: sin verificar en fuente.
Lints útiles (juicio, de la lista de selene): `unused_variable`, `shadowing`, `undefined_variable`,
`mismatched_arg_count`, `incorrect_standard_library_use`, `suspicious_reverse_loop`, `must_use`,
`roblox_incorrect_color3_new_bounds`, `global_usage`.

```toml
# selene.toml
std = "roblox"

[config]
unused_variable = { ignore_pattern = "^_" }
empty_if = { comments_count = true }

[lints]
shadowing = "deny"
global_usage = "deny"
```

```text
selene --deny-warnings src tests tools
```

Solape: luau-lsp ya avisa variables sin uso/globales (lints de Luau). Selene se queda por `shadowing`, `must_use`
y los lints Roblox; si el ruido supera el beneficio, eliminarlo (juicio).

**StyLua**:

```toml
# stylua.toml
syntax = "Luau"
column_width = 100
line_endings = "Unix"
indent_type = "Tabs"
indent_width = 4
quote_style = "AutoPreferDouble"
call_parentheses = "Always"
collapse_simple_statement = "Never"

[sort_requires]
enabled = false
```

```text
# .styluaignore
roblox_packages/
roblox_server_packages/
vendor/
.cache/
```

```text
# .gitattributes (Windows: evita diffs CRLF que rompen --check)
* text=auto eol=lf
*.rbxm binary
*.rbxl binary
```

### 4. Paquetes: pesde 0.7.6 (si hacen falta); vendor para lo trivial

- **pesde** 0.7.6 (2026-11-28; releases semanales-mensuales; fuente: GitHub releases del repo `pesde-pkg/pesde`):
  registro propio, también consume Wally y Git (`wally-compat`), lockfile `pesde.lock` (fuente: README en docs.rs).
  Un post del DevForum afirma que resuelve tipos sin herramienta extra (comentario informal, sin verificar).
- **Wally** 0.3.2 (2023-06) y solo prereleases desde entonces (0.4.0-alpha.1, 2026-10-12) (fuente). Sus módulos de
  enlace rompen la resolución de tipos salvo que corra `wally-package-types` tras cada install (fuente: DevForum).
  No pude abrir el repo de `wally-package-types` (sin verificar en fuente su estado).
- **Forest** (anuncio 2026-07-30): proyecto nuevo con lockfile hash-verificado y mirror de Wally (fuente DevForum);
  demasiado joven para un lanzamiento en 3 semanas (juicio).
- Recomendación (juicio): en el MVP evitar dependencias. Si se necesita alguna (p. ej. señales, Promise), usar pesde con
  `pesde.lock` commiteado, y tratar `roblox_packages/` como generado (`.gitignore`) y reinstalado con `pesde install`
  en CI. Alternativa vendor: copiar el código a `vendor/` con licencia y commit fijo si el paquete es pequeño y estable.
- Checklist para aceptar una dependencia: licencia permisiva; última release < 12 meses; tests o uso conocido en
  juegos publicados; tamaño y superficie pequeños; sin `require` por assetId ni `HttpService` ni `loadstring`;
  versión exacta en el manifiesto (sin rangos); leer el diff de cada actualización en un PR propio.

### 5. Layout del repo

Ver `## Estructura de carpetas propuesta`. Reglas:
- Un solo punto de entrada por contexto: `src/server/init.server.luau`, `src/client/init.client.luau`.
- Dependencias hacia abajo: `shared` no importa de `server`/`client`; ninguno importa de `tests`.
- Lógica pura (sin `game`, sin servicios) en módulos propios para poder probarla con Lune.
- Datos/contenido (precios, tablas de loot, textos, dificultad) en `src/shared/Content/*.luau`: módulos que
  devuelven tablas con tipo exportado (`export type`), sin lógica. `.json` solo si lo edita alguien sin Luau.
- Nombres: módulos `PascalCase.luau`; scripts de entrada `init.server.luau`/`init.client.luau`; tests
  `Nombre.spec.luau` junto a la carpeta `tests/` espejo (los `.spec` están excluidos de `default.project.json`).
- Assets binarios (`.rbxm`) en `assets/`; si el repo pasa de ~100 MB, Git LFS (juicio).

### 6. Automatización

**Comando único** (Lune: solo necesita Rokit y funciona igual en Windows y Linux; `just` exigiría otra herramienta):
`lune run tools/check`.

```lua
-- tools/check.luau
local process = require("@lune/process")

local fast = table.find(process.args, "--fast") ~= nil

local steps: { { name: string, cmd: string, args: { string } } } = {
	{ name = "format", cmd = "stylua", args = { "--check", "src", "tests", "tools" } },
	{ name = "lint", cmd = "selene", args = { "--deny-warnings", "src", "tests", "tools" } },
}

if not fast then
	table.insert(steps, { name = "sourcemap", cmd = "rojo", args = { "sourcemap", "default.project.json", "-o", "sourcemap.json" } })
	table.insert(steps, {
		name = "types",
		cmd = "luau-lsp",
		args = {
			"analyze", "--platform=roblox", "--definitions:@roblox=.cache/globalTypes.d.luau",
			"--sourcemap=sourcemap.json", "--settings=.luau-analyze.json", "src", "tests", "tools",
		},
	})
	table.insert(steps, { name = "tests", cmd = "lune", args = { "run", "tools/test" } })
	table.insert(steps, { name = "build", cmd = "rojo", args = { "build", "default.project.json", "-o", "build/game.rbxl" } })
end

for _, step in steps do
	print(`==> {step.name}`)
	local result = process.exec(step.cmd, step.args, { stdio = "inherit" })
	if not result.ok then
		print(`FALLO en {step.name}`)
		process.exit(1)
	end
end
print("todas las puertas pasan")
```

(API `process.exec`/`process.args` de Lune: conocimiento previo, sin verificar contra la versión 0.11.2.)

**Pre-commit** sin dependencias: `git config core.hooksPath .githooks` (lo ejecuta `tools/setup.luau` tras clonar).

```sh
#!/bin/sh
# .githooks/pre-commit  (rápido: formato y lint)
exec lune run tools/check -- --fast
```
```sh
#!/bin/sh
# .githooks/pre-push  (completo)
exec lune run tools/check
```

**GitHub Actions** (`ubuntu-latest`; fijar acciones por SHA; la acción de Rokit y su versión: sin verificar en fuente):

```yaml
# .github/workflows/ci.yml
name: ci
on:
  push:
  pull_request:
permissions:
  contents: read
jobs:
  gates:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4   # fijar por SHA
      - uses: CompeyDev/setup-rokit@v0.1.2   # verificar; fijar por SHA
      - run: rokit install
      - run: lune run tools/fetch-types
      - run: lune run tools/check
```

### 7. Lune

- Runtime Luau independiente (Rust) con APIs de fs, net y stdio, y una librería opcional `roblox` para leer/escribir
  archivos de place y modelos; scheduler portado de Roblox (fuente: README; v0.11.2, 2026-11-30).
- Sirve para: scripts de tooling (`check`, `fetch-types`, `publish`), y tests de lógica pura fuera de Studio.
- Límites: no emula el DataModel ni servicios (`Players`, `DataStoreService`...); la doc dice "cierta compatibilidad" y
  que no es para ejecutar juegos completos (fuente). Lo que toque `game` se prueba en Studio (place de tests).
  El framework de tests concreto lo cubre otro stage.

### 8. Publicación (staging y producción)

Fuente: guía Open Cloud de place publishing (create.roblox.com).
- Endpoint: `PATCH https://apis.roblox.com/assets/v1/assets/{placeId}`, cabecera `x-api-key`, multipart con `request`
  (JSON `{"assetId":"...","assetType":"Place","published":true}`) y `fileContent` (`.rbxl`). Respuesta asíncrona:
  `operations/{id}`; consultar `GET /assets/v1/operations/{id}` hasta `done: true`.
- Scopes: `universe:publish` para publicar, `universe-places:write` para guardar sin publicar. La clave debe crearse
  bajo una cuenta de usuario (las de grupo no pueden tener permiso de publicar).
- No actualiza `EditableImage`, `EditableMesh`, `PartOperation`, `SurfaceAppearance`, `BaseWrap`: si el juego
  los necesita, esos assets se publican desde Studio (afecta al diseño: preferir MeshParts normales).
- Dos places, dos IDs: `staging` (universo de prueba) y `production`. Flujo: push a `main` publica a staging; tag
  `v*` (o trigger manual aprobado) publica a producción.
- Secretos: `ROBLOX_API_KEY` como secreto de GitHub **Environment** (uno por entorno, el de producción con revisor
  obligatorio); claves distintas por entorno; restringir por IP si es viable; caducidad; sin claves en `.env`
  commiteado ni en logs. El ID de place/universo no es secreto (va en variables del Environment).

```yaml
# .github/workflows/publish.yml
name: publish
on:
  workflow_dispatch:
    inputs:
      environment: { description: "staging o production", required: true, default: staging }
permissions:
  contents: read
jobs:
  publish:
    runs-on: ubuntu-latest
    environment: ${{ inputs.environment }}
    steps:
      - uses: actions/checkout@v4   # fijar por SHA
      - uses: CompeyDev/setup-rokit@v0.1.2
      - run: rokit install
      - run: lune run tools/fetch-types
      - run: lune run tools/check
      - name: Subir y publicar
        env:
          ROBLOX_API_KEY: ${{ secrets.ROBLOX_API_KEY }}
          PLACE_ID: ${{ vars.PLACE_ID }}
        run: |
          set -eu
          op=$(curl -sS --fail-with-body -X PATCH "https://apis.roblox.com/assets/v1/assets/${PLACE_ID}" \
            -H "x-api-key: ${ROBLOX_API_KEY}" \
            -F "request={\"assetId\":\"${PLACE_ID}\",\"assetType\":\"Place\",\"published\":true};type=application/json" \
            -F "fileContent=@build/game.rbxl;type=application/octet-stream" | sed -n 's/.*"path":"\([^"]*\)".*/\1/p')
          for i in $(seq 1 30); do
            r=$(curl -sS -H "x-api-key: ${ROBLOX_API_KEY}" "https://apis.roblox.com/assets/v1/${op}")
            echo "$r" | grep -q '"done":true' && { echo "$r" | grep -q '"error"' && { echo "$r"; exit 1; }; exit 0; }
            sleep 5
          done
          echo "timeout esperando la operación"; exit 1
```

Localmente: `rojo build -o build/game.rbxl` y publicar solo desde CI (nadie guarda la clave en su PC).

## Estructura de carpetas propuesta

```text
.
├── default.project.json      # place del juego
├── test.project.json         # place de tests (src + tests)
├── rokit.toml                # versiones fijadas de las herramientas
├── pesde.toml / pesde.lock   # solo si hay paquetes
├── .luaurc  .luau-analyze.json  selene.toml  stylua.toml  .styluaignore  .gitattributes  .gitignore
├── .githooks/                # pre-commit (rápido) y pre-push (completo)
├── .github/workflows/        # ci.yml, publish.yml
├── src/
│   ├── shared/               # ReplicatedStorage.Shared: tipos, utilidades, reglas puras
│   │   ├── Content/          # datos/config tipados (precios, tablas, textos); sin lógica
│   │   ├── Types/            # export type compartidos
│   │   └── Util/             # funciones puras
│   ├── server/               # ServerScriptService.Server
│   │   ├── init.server.luau  # único punto de entrada del servidor
│   │   ├── Services/         # sistemas del servidor
│   │   └── Data/             # persistencia (otro stage)
│   └── client/               # StarterPlayerScripts.Client
│       ├── init.client.luau  # único punto de entrada del cliente
│       ├── Controllers/      # sistemas del cliente
│       └── UI/               # interfaz
├── assets/
│   ├── maps/                 # .rbxm exportados de Studio
│   └── models/               # otros .rbxm
├── tests/
│   ├── unit/                 # lógica pura, se ejecutan con Lune
│   └── integration/          # se ejecutan en Studio con test.project.json
├── tools/                    # scripts Lune: check, test, fetch-types, setup
├── vendor/                   # dependencias vendorizadas (si las hay)
├── roblox_packages/          # generado por pesde, ignorado por git
├── build/  .cache/           # generados, ignorados por git
└── docs/
    ├── research/             # esta investigación
    └── decisions/            # decisiones de arquitectura (una por archivo)
```

## Puertas de calidad

Una tarea cuenta como hecha solo si, desde la raíz del repo, pasan en este orden (todo lo cubre `lune run tools/check`):

1. `rokit install` (toolchain coincide con `rokit.toml`)
2. `stylua --check src tests tools`
3. `selene --deny-warnings src tests tools`
4. `rojo sourcemap default.project.json -o sourcemap.json`
5. `luau-lsp analyze --platform=roblox --definitions:@roblox=.cache/globalTypes.d.luau --sourcemap=sourcemap.json --settings=.luau-analyze.json src tests tools` (0 errores, 0 avisos)
6. `lune run tools/test` (tests unitarios de lógica pura)
7. `rojo build default.project.json -o build/game.rbxl` (el place compila)

Atajo antes de commit: `lune run tools/check -- --fast` (pasos 2 y 3). Los tests de integración en Studio
se ejecutan a mano o con la herramienta de tests elegida por el otro stage antes de publicar a producción.

## Alternativas consideradas

- Aftman, Foreman: sustituidos de facto por Rokit en el ecosistema Rojo; sin verificar en fuente su estado.
- Argon: sincronización alternativa con buenas ideas, ecosistema menor; descartada por riesgo en 3 semanas.
- Script sync nativo de Roblox: sin verificar en fuente; no sirve para builds de CI.
- Wally: estándar histórico pero sin release estable desde 2023 y con el problema de tipos; descartado frente a pesde.
- Forest: registro nuevo (2026-07) con buenas ideas (lockfile con hashes, tipos nativos); revisar en 6 meses.
- `just` o Makefile en vez de Lune: añaden otra herramienta y fallan en Windows sin instalarlas; Lune ya está en Rokit.
- `pre-commit` (Python) o lefthook: más potentes, pero otra dependencia; los hooks nativos de Git bastan.
- Solo luau-lsp sin Selene: más simple; se puede quitar Selene si el equipo lo prefiere (juicio).
- Open Cloud vía `rbxcloud` (CLI Rust, vista en docs.rs v0.17.0): válida, pero `curl` en CI no añade dependencia.

## Dudas abiertas

1. Flags y comportamiento reales de `luau-lsp analyze` 1.70.1 (solver nuevo por defecto, nombre/URL del archivo de
   definiciones, uso de `--sourcemap`): ejecutar `luau-lsp analyze --help` en la primera tarea del repo.
2. Soporte `.luau` en la doc de Rojo 7.7.1 (la doc solo cita `.lua`): validar con un repo vacío antes de fijar el
   estándar de nombres.
3. Cómo ejecutar tests de integración en Studio sin interfaz (headless) desde CI: no investigado en este stage.
4. Layout de pesde (`roblox_packages`) y si realmente resuelve tipos sin ayuda: verificar con un paquete real.
5. Terreno y mapa grande: `.rbxm` no incluye `Terrain`; decidir si el mapa se mantiene en Studio y se hace
   syncback, o se genera por código (afecta a `default.project.json`).
6. Acción `setup-rokit` (nombre, versión, SHA): no verificada; alternativa, descargar Rokit con su instalador.
7. Decisión del equipo: ¿tolerar Selene como puerta obligatoria o solo luau-lsp + StyLua?
8. Decisión del equipo: ¿quién crea la clave Open Cloud (debe ser de usuario, no de grupo) y dónde se custodia?

## Fuentes

- Rojo releases (API GitHub), v7.7.1 2026-10-02, v7.7.0 2026-07-02, v7.6.1 2025-11-07: https://github.com/rojo-rbx/rojo/releases
- Rojo docs, Project format: https://rojo.space/docs/v7/project-format/
- Rojo docs, Sync details: https://rojo.space/docs/v7/sync-details/
- Rokit, README (instalación Windows, comandos), v1.2.0 2025-09-30: https://github.com/rojo-rbx/rokit
- luau-lsp releases, 1.70.1 2026-09-27: https://github.com/JohnnyMorganz/luau-lsp/releases
- luau-lsp README y CHANGELOG (flags de analyze): https://github.com/JohnnyMorganz/luau-lsp
- Selene releases, 0.33.0 2026-11-30; doc de std: https://kampfkarren.github.io/selene/usage/std.html
- StyLua releases, v2.6.0 2026-10-10: https://github.com/JohnnyMorganz/StyLua/releases
- Lune, README, v0.11.2 2026-11-30: https://github.com/lune-org/lune
- Wally releases, 0.4.0-alpha.1 2026-10-12 (última estable 0.3.2, 2023-06-05): https://github.com/UpliftGames/wally/releases
- pesde, README (docs.rs 0.7.3) y releases, v0.7.6 2026-11-28: https://docs.rs/crate/pesde/0.7.3/source/README.md ; https://github.com/pesde-pkg/pesde/releases
- pesde, docs: https://docs.pesde.daimond113.com/
- DevForum, Forest Package Manager, 2026-07-30: https://devforum.roblox.com/t/forest-package-manager-the-modern-package-platform-for-roblox/4766024
- DevForum, hilo de Argon (comparativa con Rojo, opiniones antiguas): https://devforum.roblox.com/t/argon-full-featured-tool-for-roblox-development/2021776
- Roblox, Usage guide for place publishing: https://create.roblox.com/docs/cloud/guides/usage-place-publishing
- rbxcloud (CLI Open Cloud), v0.17.0: https://docs.rs/crate/rbxcloud/0.17.0
