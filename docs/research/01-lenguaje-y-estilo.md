# 01 - Luau: lenguaje, tipado y estilo

Fecha de la investigación: 2026-12-11. Etapa 1 de 6. Las etapas de tooling, arquitectura, red/datos, rendimiento y testing quedan fuera salvo donde una regla del lenguaje depende de ellas.

## Resumen

- `--!strict` en todo archivo de código, fijado a nivel de proyecto con `.luaurc` (`languageMode`) y, en Studio, con `Workspace.LuauTypeCheckMode`. Ningún archivo nuevo entra sin tipos.
- Nuevo solver de tipos: salió de beta el 2025-11-20 y la beta de Studio se retiró el 2026-01-07. Los proyectos en `nocheck`/`nonstrict` pasan solos al solver nuevo; los que usan strict quedan en el viejo salvo que se active `Workspace.UseNewLuauTypeSolver`. Recomendación: activarlo (proyecto nuevo, sin deuda), vigilando memoria en Studio.
- Clases: patrón `setmetatable` con tipo público escrito a mano; no usar la sintaxis `class` nativa (sigue siendo RFC/preview, no verificada como estable en Studio).
- Estilo: Roblox Lua Style Guide como base (nombres, orden del archivo) con StyLua como autoridad de formato; límites duros de tamaño de archivo y función (propuestos aquí, son criterio propio).
- Anti-redundancia: un módulo por concepto, un único lugar para constantes y tipos, cero `Utils.lua` genérico, y comprobación mecánica (lint `FunctionUnused`/`ImportUnused`, búsqueda de duplicados) en CI y en la revisión.
- Prohibido: `wait`/`spawn`/`delay`, `Instance.new(clase, padre)`, globales mutables, `any` sin comentario, números mágicos, `pairs`/`ipairs` por costumbre.
- Sintaxis muy reciente (`if local`, `const`, `class`): sin adoptar hasta confirmar que formateador, linter y LSP la parsean (ver Dudas abiertas).

## Reglas recomendadas

### A. Modo estricto y configuración

**1. Todo archivo `.luau` lleva `--!strict` en la primera línea, sin excepciones salvo lista corta justificada.**
Razón: strict propaga tipos entre sentencias y señala `nil` no manejado, campos inexistentes y llamadas con argumentos erróneos; nonstrict solo comprueba lo anotado y trata lo desconocido como `any` (luau.org/types, confirmado). Es la mayor diferencia respecto al proyecto anterior (0/177).
```luau
--!strict
local Inventory = {}
```
Comprobable: `rg -L -- "^--!strict" src --glob "*.luau"` no devuelve nada (el linter de CI lo hace automático, ver regla 3).

**2. `.luaurc` en la raíz con `languageMode: "strict"` y lints en `"*"`.**
Razón: el formato (`languageMode`, `lint`, `aliases`, herencia desde carpetas padre) está confirmado en el RFC `config-luaurc` (estado Implemented); sin fichero el valor por defecto es nonstrict. Ejemplo (verificar nombres de campos contra la versión de luau-lsp instalada, ver Dudas):
```json
{
  "languageMode": "strict",
  "lint": { "*": true },
  "lintErrors": true,
  "aliases": { "Shared": "./src/shared" }
}
```
Además, fijar `Workspace.LuauTypeCheckMode = Strict` en el place para que Studio coincida con CI (docs de Roblox, confirmado: la propiedad existe y cada script puede sobrescribirla; las plantillas nuevas arrancan en Nonstrict, así que hay que cambiarlo).

**3. CI falla con cualquier error de tipo o lint (`luau-lsp analyze` o `luau-analyze`), no solo con errores de sintaxis.**
Razón: el 80 % del valor de strict se pierde si los errores son solo advertencias en el editor. (Comando exacto y flags: etapa de tooling.)

**4. Activar el nuevo solver (`Workspace.UseNewLuauTypeSolver = Enabled`) y escribir código que sea válido en ambos.**
Razón: el anuncio oficial (2025-11-20) dice que el viejo sigue disponible durante 2026; no encontré fecha de retirada. El proyecto nace sin deuda, así que conviene el solver que Roblox desarrolla. Riesgos conocidos y confirmados: mensajes de error más largos, más memoria/lentitud en Studio, errores de corrección ("blocked type", "inference failed", strict a veces demasiado estricto). Mitigación: si un error es falso positivo, anotar el tipo explícitamente en vez de usar `any`; si una función es demasiado costosa para el solver, simplificar su tipo.
Nota: Studio desactiva el chequeo en scripts extremadamente grandes (notas de septiembre 2026, vía resultado de búsqueda, sin abrir la fuente); otra razón para la regla 14 (archivos pequeños).

**5. `--!nocheck`/`--!nonstrict` solo con un comentario `-- Reason:` en la línea siguiente y entrada en una lista de excepciones del repo.**
Razón: evita que la deuda vuelva sin que nadie decida. Comprobable con `rg "^--!(nocheck|nonstrict)"`.

### B. Patrones de tipado

**6. Tipos exportados: `export type` junto a la definición del concepto, un tipo público por concepto.**
Razón: el consumidor importa el tipo del módulo dueño; así no hay tipos duplicados en otros módulos.
```luau
--!strict
export type Item = {
	id: string,
	count: number,
}
local Item = {}
return Item
```
Uso: `local Item = require(Shared.Item); local function give(item: Item.Item) end`.

**7. Módulo = tabla local tipada, retornada al final; no mezclar tabla de módulo con estado global.**
```luau
--!strict
local Currency = {}

function Currency.format(amount: number): string
	return string.format("%d", amount)
end

return table.freeze(Currency)
```
Razón: la tabla congelada impide monkey-patching y evita que un agente añada funciones desde fuera.

**8. Clases: patrón `setmetatable` con el tipo de instancia y el tipo de clase escritos a mano (no `typeof(setmetatable(...))` para la API pública).**
Razón: la guía oficial de estilo muestra el patrón (`__index` a sí mismo, constructor `new`, métodos con `self` tipado); un comentario de la DevForum (septiembre 2026, confirmado en el hilo) señala que derivar el tipo con `typeof(Clase.new())` expone campos privados y deforma el diseño. Para código interno pequeño, `typeof` es aceptable.
```luau
--!strict
local Cooldown = {}
Cooldown.__index = Cooldown

export type Cooldown = typeof(setmetatable(
	{} :: { _duration: number, _readyAt: number },
	Cooldown
))

function Cooldown.new(duration: number): Cooldown
	return setmetatable({ _duration = duration, _readyAt = 0 }, Cooldown)
end

function Cooldown.tryUse(self: Cooldown, now: number): boolean
	if now < self._readyAt then
		return false
	end
	self._readyAt = now + self._duration
	return true
end

return Cooldown
```
Comprobable: la regla es "un patrón de clase en todo el repo". Si hace falta herencia, preferir composición.

**9. Uniones etiquetadas para estados, con un campo discriminante literal, y `never` para exhaustividad.**
Razón: el solver comprueba que se cubren todas las variantes (confirmado en la DevForum, con la corrección de que el chequeo avisa pero no impide la ejecución).
```luau
type Result<T> =
	{ ok: true, value: T }
	| { ok: false, error: string }

local function describe(r: Result<number>): string
	if r.ok then
		return tostring(r.value)
	end
	return r.error
end
```
Los "enums" son uniones de cadenas literales: `type Rarity = "Common" | "Rare" | "Epic"`.

**10. Genéricos solo cuando hay dos usos reales; si no, tipo concreto.**
Razón: los genéricos complican los errores del solver. `type Signal<T...> = ...` y `<T>(list: {T}) -> T?` son válidos y están confirmados en el lenguaje.

**11. Funciones de tipo (type functions) no se escriben en código de juego.**
Razón: existen y son estables (luau.org/types/type-functions: se ejecutan durante el análisis, incluyen `keyof`), pero añaden carga al solver y no hay formador o revisor que las lea con soltura; permitirlas solo en una librería de tipos con aprobación.

**12. Instancias y servicios: anotar variables con la clase concreta y refinar `FindFirstChild`/`WaitForChild` con el cast mínimo.**
Razón: `GetService("Players")` ya devuelve `Players`; los hijos por nombre no se pueden tipar solos.
```luau
local Players = game:GetService("Players")
local root = character:WaitForChild("HumanoidRootPart") :: BasePart -- Reason: guaranteed by rig
```
Mejor aún: describir la estructura esperada con un tipo (`type CharacterRig = Model & { HumanoidRootPart: BasePart }`) y convertir una sola vez en el borde, no en cada uso.

**13. `any` y `::` están permitidos solo en los bordes (datos externos, instancias por nombre, `HttpService`/DataStore) y siempre con comentario `-- Reason:`.**
Razón: los casts son comprobados (el tipo debe ser subtipo o `any`), pero un `any` apaga la comprobación aguas abajo. Datos externos: validar en el borde y devolver un tipo concreto o `Result`. Comprobable: `rg "::\s*any|: any"` debe tener un comentario cerca.

### C. Estilo y legibilidad

**14. Límites duros (propuestos, criterio propio, no oficiales): archivo <= 300 líneas, función <= 40 líneas, <= 4 parámetros (si hay más, tabla tipada), anidación <= 3 niveles.**
Razón: el proyecto anterior tenía un módulo de UI de 4.000 líneas; un archivo grande es también más caro de analizar para el solver y para un agente con ventana de contexto. Superar el límite exige dividir el módulo por concepto, no comentar una excepción. Comprobable en CI con un script de conteo de líneas.

**15. Seguir la Roblox Lua Style Guide para nombres y orden; StyLua decide el formato.**
Confirmado en roblox.github.io/lua-style-guide: `PascalCase` para clases y módulos que exportan un objeto, `camelCase` para locales, miembros y funciones, `LOUD_SNAKE_CASE` para constantes locales, prefijo `_` para miembros privados, nombre del archivo = nombre del objeto exportado, orden: comentario de propósito, servicios, `require`s (alfabéticos), constantes, funciones, `return`. Nota: la guía prescribe tabuladores, 100 columnas y comillas dobles; las acepta el formateador por defecto, que manda (etapa de tooling).

**16. Un orden de archivo fijo, que el agente copia de una plantilla.**
```luau
--!strict
-- Purpose: one line.
local Players = game:GetService("Players")

local Item = require(script.Parent.Item)

local MAX_STACK = 99

export type Slot = { item: Item.Item, count: number }

local Inventory = {}
-- ...
return Inventory
```

**17. Comentarios: explican el porqué, no el qué; doc comment de una línea en cada función exportada; sin banners de sección.**
Razón: la guía oficial lo exige explícitamente ("explain why"; sin banners, divide el archivo). Los tipos ya documentan el qué.

**18. Retornos tempranos y cláusulas de guarda en lugar de anidar.**
```luau
local function use(item: Item?)
	if not item then
		return
	end
	-- main path here
end
```

**19. Inmutabilidad por defecto en datos compartidos: `table.freeze` en configuración y constantes; `table.clone` antes de modificar una copia.**
Razón: `freeze` es poco costoso, evita mutaciones accidentales, y lo recomienda el RFC de `const` (que aclara que `const` no sustituye a `freeze`: impide reasignar, no mutar).
```luau
local Config = table.freeze({ maxSlots = 24, regenSeconds = 5 })
local copy = table.clone(Config) -- clone is shallow and unfrozen
```
Nota: `freeze` es superficial; congelar también las tablas anidadas con una función única `deepFreeze` en el módulo de utilidades.

**20. Sintaxis moderna estable: interpolación con backticks, `if-then-else` como expresión, asignación compuesta, iteración generalizada.**
```luau
local label = `{name} x{count}`
local size = if isBoss then 3 else 1
total += price * count
for key, value in config do -- generalized iteration, no pairs()/ipairs() needed
end
```
Excepción: para recorrer un arreglo en orden, `ipairs` sigue siendo explícito; la guía oficial dice `ipairs` para listas y `pairs` para diccionarios. Aquí elegimos: `for i, v in list do` para ambos, ya que el orden de listas está garantizado (criterio propio, ver Alternativas). Sobre concatenación, un benchmark de la DevForum midió `..` más rápido que backticks y otros usuarios obtuvieron otros resultados; no optimizar por esto, usar lo más legible.

**21. Una función hace una cosa y devuelve un tipo; fallos esperados se devuelven (`Result`/`nil` + razón), solo los usos inválidos lanzan error.**
Confirmado en la guía de estilo oficial (apartado de errores). Envolver con `pcall` solo en el borde que puede lanzar (DataStore, HTTP, `MarketplaceService`).

### D. Evitar redundancia (agentes)

**22. Antes de crear una función, buscar. El agente debe ejecutar la búsqueda y citar en el PR "reutilizado X" o "nuevo porque Y".**
Razón: la duplicación en código escrito por agentes nace de no conocer lo existente. Comprobable: el PR incluye esa línea.

**23. Un módulo por concepto, con nombre del concepto; prohibidos `Utils`, `Helpers`, `Common`, `Misc`.**
Razón: los cajones de sastre crecen sin dueño. Una función de utilidad entra en el módulo del tipo que manipula (`Vector3Util`, `TableUtil` por familia, no genérico) y solo se mueve a `shared` cuando hay un segundo consumidor real (regla de tres consumidores no hace falta; con dos basta).

**24. Constantes, balance y textos viven en un solo sitio por dominio (`Config/<Dominio>.luau`, congelados, tipados).**
Razón: un número mágico repetido es duplicado. El resto del código importa la constante por nombre. Los tipos de datos compartidos viven en el módulo dueño (regla 6) o en `src/shared/Types` si no tienen dueño claro, nunca redeclarados.

**25. Detección mecánica en CI y revisión.**
- Lints del propio Luau (confirmados, luau.org/lint): `LocalUnused`, `FunctionUnused`, `ImportUnused`, `DuplicateFunction`, `DuplicateLocal`, `UnreachableCode`, `DeprecatedApi`, `DeprecatedGlobal`, `TableOperations`, `UnknownGlobal`, `GlobalUsedAsLocal`, `LocalShadow`, `MisleadingAndOr`, `ImplicitReturn`.
- Nota: `FunctionUnused` solo cubre funciones locales; las exportadas sin consumidor requieren un script de búsqueda de símbolos (referencias de `require` por función) o herramienta de la etapa de tooling.
- Duplicados: herramienta de copy-paste (por ejemplo `jscpd`, sin verificar en fuente para Luau) con un umbral bajo, o revisión periódica por un agente de limpieza con contexto limpio.
- Un archivo de 300 líneas (regla 14) y un módulo por concepto hacen la duplicación visible en el diff.

### E. Anti-patrones prohibidos (cada uno es revisable con `rg`)

**26. No `wait()`, `spawn()`, `delay()`; usar `task.wait`, `task.spawn`, `task.defer`, `task.delay`.**
Razón: la biblioteca `task` es la API vigente (docs de Roblox, confirmado); los antiguos están marcados como obsoletos por el lint `DeprecatedGlobal`. Cancelar con `task.cancel(thread)`. `task.defer` para trabajo posterior al código actual; `task.spawn` para ejecutar ya.

**27. No `Instance.new("Part", parent)`; crear, configurar propiedades y asignar `Parent` al final.**
Razón: asignar el padre antes de configurar replica cada cambio y dispara eventos; es un consejo muy extendido y de la propia documentación de Roblox, pero no pude abrir la fuente oficial (la página `Instance` no lo menciona) -> sin verificar en fuente. Aun así es bajo riesgo como regla.
```luau
local part = Instance.new("Part")
part.Anchored = true
part.Parent = workspace
```

**28. No globales: `_G`, `shared` y variables sin `local` prohibidos.**
Razón: el lint `UnknownGlobal`/`GlobalUsedAsLocal` los detecta; el estado vive en módulos con dueño.

**29. No yield en el código del hilo principal de módulos al hacer `require`.**
Razón: un `require` que cede bloquea a quien lo llama. La inicialización pesada va en funciones explícitas (`start()`) o en `task.spawn`. La guía oficial: no ceder en el hilo principal; envolver con `task.spawn`/`task.defer` los yields (adaptada de la guía, que usa `coroutine.wrap`).

**30. No números ni cadenas mágicas: constantes con nombre (regla 24) o uniones de literales (regla 9).**

**31. No `pcall` que traga errores en silencio; registrar o devolver el error.**

**32. No `table.insert(t, 1, x)`/`table.remove(t, 1)` en bucles ni `#t` en tablas con huecos; el lint `TableOperations` lo señala.**

**33. No conexiones sin desconectar: guardar `RBXScriptConnection` y `Disconnect()` o usar un limpiador por ciclo de vida.**
Razón: la documentación de rendimiento de Roblox lo pide (confirmado).

**34. No `typeof(x) == "..."` en bucles calientes ni polimorfismo de tipos con `any`; mejorar con uniones etiquetadas.**
(Criterio propio.)

**35. Sintaxis nueva (`if local`, `while local`, `const`, `class`): no usar hasta pasar el chequeo de la regla 36.**

**36. Puerta de adopción de sintaxis nueva: solo se adopta si el formateador, el linter y luau-lsp del repo la parsean sin error y se anota la decisión.**
Razón: un parseo fallido en la herramienta bloquea a toda la plantilla (etapa de tooling). Estado conocido: `if local`/`while local` salieron de beta el 2026-12-02 (post DevForum); `const` aparece en notas de la versión 711 pero con mensajes contradictorios sobre su disponibilidad (ver Dudas).

## Alternativas consideradas

- **Dejar nonstrict por defecto y migrar luego**: rechazado. Repite el proyecto anterior; con IA generando código, el coste de tipar al principio es mínimo y la corrección gana mucho.
- **Mantener solver viejo en strict hasta que lo retiren**: rechazado como opción por defecto. No hay fecha de retirada documentada; empezar en el nuevo evita una migración. Se conserva como plan B si Studio se vuelve inutilizable por memoria en este repo.
- **Sintaxis nativa `class` (RFC "Classes", rfcs.luau.org/syntax-classes)**: rechazada para el lanzamiento. El RFC no declaraba estado de aceptación en la página abierta; las notas de Luau 0.747-0.749 (noviembre-diciembre de 2026) hablan de clases anidadas, constructores base y `MissingConstructor`, lo que indica desarrollo activo, pero no confirmé que esté estable en Studio ni que StyLua la formatee. Revisar en 3 meses.
- **`typeof(setmetatable(...))` para todo tipo público de clase**: aceptable en interno, rechazado en API pública (ver regla 8).
- **Librerías de clases (Middleclass, etc.)**: rechazadas; añaden dependencia y el tipado se pierde.
- **`pairs`/`ipairs` explícitos en todo**: la guía oficial los prescribe. Elegimos iteración generalizada (`for k, v in t do`) por brevedad y porque el solver la tipa; es una decisión del proyecto, no de la guía.
- **Constantes con `const`**: pospuesto (regla 36).
- **Límites de tamaño más holgados (500+ líneas)**: rechazados por el antecedente del módulo de 4.000 líneas; 300 es criterio propio, ajustable tras el primer sprint.
- **`Utils.lua` central**: rechazado (regla 23).

## Dudas abiertas

1. **Estado exacto del solver viejo y plazo de retirada**: solo sé que "sigue disponible durante 2026". No hay fuente que diga qué pasa en 2027.
2. **Memoria de Studio con el solver nuevo**: hay informes de la DevForum (incluidos tras la salida general) de uso alto y bloqueos; Roblox dice que mejoró. Medir en este repo en la primera semana.
3. **`const`**: las notas de la versión 711 dicen que introduce `const`, pero un hilo de marzo de 2026 dice que aún no funcionaba; `if const` se anunció como lanzado el 2026-12-02. Hay que probarlo en el Studio y el LSP del equipo.
4. **Sintaxis `class` en Studio**: sin verificar en fuente (RFC abierto; Luau 0.749 menciona `MissingConstructor`).
5. **Campos de `.luaurc`** (`lintErrors`, `typeErrors`, `aliases` bajo luau-lsp): la página `luau.org/config` devolvió 404; el RFC `config-luaurc` confirma `languageMode`, `lint` y `aliases`. `lintErrors` lo recuerdo de la documentación del analizador y no lo pude comprobar -> sin verificar en fuente. Cualquier comando exacto se fija en la etapa de tooling.
6. **`Instance.new` con padre**: regla comúnmente aceptada, no verificada en documentación oficial.
7. **Detector de funciones exportadas sin uso**: no hay solución oficial; depende del tooling.
8. **Límites numéricos (300 líneas, 40 por función)**: criterio propio sin fuente; pendiente de calibrar.
9. **Versión actual de Luau en Studio**: las versiones de Luau de código abierto (0.746-0.750, 2026-11-07 a 2026-12-11) no se corresponden uno a uno con la versión del cliente; no abrí las notas de Studio recientes.

## Fuentes

- Luau, "Type checking" (luau.org/types; página `/typecheck` redirige aquí; modos `nocheck`/`nonstrict`/`strict`, casts, estructural). Sin fecha visible. https://luau.org/types
- Luau, "Type functions". Sin fecha visible. https://luau.org/types/type-functions
- Luau, "Linting" (28 reglas de lint). Sin fecha visible. https://luau.org/lint
- Luau, noticias (última entrada: "Luau Recap for 2025: Runtime", 2025-12-19; el enlace directo dio 404, no leí el cuerpo). https://luau.org/news
- Luau RFC "Configuration files (`.luaurc`)", estado Implemented. https://rfcs.luau.org/config-luaurc
- Luau RFC "Require by string with aliases". https://rfcs.luau.org/require-by-string-aliases.html
- Luau RFC "Classes". Sin fecha visible. https://rfcs.luau.org/syntax-classes.html
- Luau RFC "Const keyword" (solo vista en resultados de búsqueda, no abierta). https://rfcs.luau.org/const-keyword.html
- Luau, repositorio de RFCs (política de retroceso del parser, 2026-10-15). https://github.com/luau-lang/rfcs
- Luau, versiones 0.746 a 0.750 (2026-11-07 a 2026-12-11). https://github.com/luau-lang/luau/releases
- Roblox DevForum, "[General Release] Luau's New Type Solver", 2025-11-20. https://devforum.roblox.com/t/general-release-luau%E2%80%99s-new-type-solver/4084991
- Roblox DevForum, "UseNewLuauTypeSolver changes itself from Default to Enabled", 2025-11-22 a 2025-11-24. https://devforum.roblox.com/t/usenewluautypesolver-changes-itself-from-default-to-enabled-even-after-setting-it-to-default/4090097
- Roblox DevForum, "New Type Solver [Beta]" (cierre 2025-12-10). https://devforum.roblox.com/t/new-type-solver-beta/3155804
- Roblox DevForum, "[Beta] if local Statements and Expressions" (beta 2026-10-06, lanzamiento completo 2026-12-02). https://devforum.roblox.com/t/beta-if-local-statements-and-expressions/4918297
- Roblox DevForum, "Release Notes for 711" (2026-03-05; comentarios sobre `const`). https://devforum.roblox.com/t/release-notes-for-711/4473831
- Roblox DevForum, "Luau Reference" (2026-09-22, verificado contra Studio 733). https://devforum.roblox.com/t/luau-reference-lesser-known-features-syntax-and-patterns-with-working-examples/4887964
- Roblox DevForum, "New Luau Type Solver causing extremely high memory usage" (solo título en resultados, no abierto). https://devforum.roblox.com/t/new-luau-type-solver-causing-extremely-high-memory-usage/4110630
- Roblox Creator Docs, "Type checking". Sin fecha. https://create.roblox.com/docs/luau/type-checking
- Roblox Creator Docs, `task` library. Sin fecha. https://create.roblox.com/docs/reference/engine/libraries/task
- Roblox Creator Docs, "Performance optimization: design". Sin fecha. https://create.roblox.com/docs/performance-optimization/design
- Roblox Lua Style Guide. Sin fecha visible. https://roblox.github.io/lua-style-guide/
