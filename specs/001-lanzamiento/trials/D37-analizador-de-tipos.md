# Prueba técnica D37 · `luau-lsp analyze` con el analizador de tipos nuevo

- **Tarea:** R001-T005 · **Fecha:** 2026-12-12 · **Herramienta:** luau-lsp 1.70.1
- **Pasa si:** cero errores en el esqueleto del repo, sin falsos positivos que bloqueen.
- **Resultado:** pasa. La puerta usa el analizador nuevo.

## Opciones reales de `luau-lsp analyze`

De `luau-lsp analyze --help`:

```text
Usage: analyze [--help] [--version] [--flag KEY=VALUE] [--no-flags-enabled] [--annotate] [--timetrace] [--formatter VAR] [--no-strict-dm-types] [--sourcemap PATH] [--definitions @NAME=PATH] [--ignore GLOB] [--base-luaurc PATH] [--platform VAR] [--settings PATH] files
```

Lo que usa la puerta:

| Opción | Valor |
|---|---|
| `--definitions=@roblox=<ruta>` | `.cache/globalTypes-1.70.1.d.luau`, descargado por `tools/check` |
| `--sourcemap=<ruta>` | `sourcemap.json`, generado de `test.project.json` para que resuelva también `tests/` |
| `--settings=<ruta>` | `.luau-analyze.json`: plataforma, analizador nuevo y rutas ignoradas |

Tres cosas que no estaban en la guía:

1. **El analizador nuevo no es el de por defecto.** Sin `LuauSolverV2=true`, luau-lsp 1.70.1 usa el
   antiguo. Se activa en `.luau-analyze.json` con `"luau-lsp.fflags.override": { "LuauSolverV2": "true" }`,
   o en la línea de comandos con `--flag:LuauSolverV2=true`.
2. **Las definiciones de Roblox no vienen con la herramienta.** `luau-lsp analyze` no las descarga.
   `tools/check` las baja una vez a `.cache/` desde
   `raw.githubusercontent.com/JohnnyMorganz/luau-lsp/<versión>/scripts/globalTypes.d.luau`, con la
   versión que fija `rokit.toml` (decisión del usuario del 2026-12-12).
3. **`tools/` se analiza con los tipos de Lune.** `lune setup` los instala en
   `~/.lune/.typedefs/0.11.2/` y añade el alias `lune` a `.luaurc`. Cada máquina lo corre una vez.

## Los dos analizadores no aceptan el mismo código

Sobre el esqueleto (`src` y `tests`), antes de tocar nada:

```text
new (--flag:LuauSolverV2=true): exit 1 in 16s, 1 error lines
old (--flag:LuauSolverV2=false): exit 0 in 7s, 0 error lines
default (): exit 0 in 8s, 0 error lines
```

El error del nuevo era legítimo: `Config/Game.luau` declaraba un tipo de lectura y escritura para
una tabla congelada.

```text
src\shared\Config\Game.luau(9,26): TypeError: Expected this to be 'GameConfig', but got '{ read MaxPlayers: number, read Title: string }';
	 * `MaxPlayers` is a read-only property in the latter type, but the former type requires a read-write property
```

Con los campos declarados `read` (`read Title: string`), el nuevo pasa y el antiguo falla:

```text
exit 0 (--flag:LuauSolverV2=true)
src\shared\Config\Game.luau(5,2): TypeError: read keyword is illegal here
tests\smoke.spec.luau(15,10): TypeError: Key 'Title' not found in table 'GameConfig'
exit 1 (--flag:LuauSolverV2=false)
```

Como la guía pide congelar constantes y configuración, hay que elegir uno, y el nuevo es el que
entiende las tablas congeladas. Dos formas de escribirlas que acepta:

```luau
-- Registro con campos fijos: los campos del tipo llevan `read`.
export type GameConfig = { read Title: string, read MaxPlayers: number }
local Game: GameConfig = table.freeze({ Title = "Don't Wake the Beast!", MaxPlayers = 8 })

-- Diccionario: se declara con su tipo y se congela en una sentencia aparte.
local MOUNTS: { [string]: string | false } = { Shared = "src/shared", Packages = false }
table.freeze(MOUNTS)
```

`local SET: { read [string]: boolean } = table.freeze({ ... })` no pasa: el analizador no convierte
una tabla congelada de campos con nombre en un diccionario.

## Resultado sobre el repositorio

Con el analizador nuevo, sobre `src`, `tests` y `tools`, tras corregir `Game.luau` y cuatro
tablas de `tools/lib`: cero errores, unos 17 s. Con un error sembrado
(`local n: number = "x"`):

```text
src/shared/Infra/SeedType.luau(2,19): TypeError: Expected this to be 'number', but got 'string'
exit 1 (--flag:LuauSolverV2=true)
```

No apareció ningún falso positivo que obligue a usar `any`.

## La puerta falla cuando debe

`lune run tools/check` con un defecto sembrado cada vez, deshecho después:

```text
bad-format: exit 1 — check: FAILED at format (exit 1)
unused-variable: exit 1 — check: FAILED at lint (exit 1)
type-error: exit 1 — check: FAILED at types (exit 1)
clock-in-rules: exit 1 — check: FAILED at architecture (exit 1)
broken-test: exit 1 — check: FAILED at tests (exit 1)
```

## Decisión que se anota al cierre (D37)

Analizador nuevo, activado en `.luau-analyze.json`. Los tipos de configuración congelada llevan
campos `read`. El editor de cada desarrollador tiene que activar el mismo analizador
(`luau-lsp.fflags.override`), o mostrará errores que la puerta no da; eso entra en el kit de
trabajo (R001-T008).
