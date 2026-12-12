@AGENTS.md

## Propio de Claude

- Revisión con contexto limpio: un subagente que recibe el rango de commits y la lista de revisión
  de `docs/guia-de-ingenieria.md`, y lee con `git diff` y `git show`.
- Subagentes: `haiku` para búsquedas mecánicas, `sonnet` para explorar o revisar algo acotado; el
  modelo de la sesión para construir.
- `.mcp.json` registra el MCP de Roblox Studio y el de Linear. Antes de tocar una API de Roblox,
  llama a `list_roblox_skills` y carga la skill que corresponda.
- Para probar en Studio sin interfaz: `execute_luau` contra el lugar que sirve
  `rojo serve test.project.json`.
