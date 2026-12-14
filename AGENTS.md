# Don't Wake the Beast!

Juego de Roblox en Luau estricto, sincronizado con Rojo. Estas instrucciones valen para cualquier
agente y para las personas que lo dirigen.

## Norma

`docs/guia-de-ingenieria.md` manda sobre el código, los informes de `docs/research/` y lo que
recuerdes de Roblox. Léela antes de la primera tarea de cada sesión. El contrato del lanzamiento es
`specs/001-lanzamiento/spec.md` y sus decisiones, `specs/001-lanzamiento/decisions.md`.

## Puerta

`lune run tools/check` decide si una tarea está terminada: formato, linter, tipos, arquitectura,
pruebas y construcción. Se lee su salida entera; «debería pasar» no cuenta.

| Necesitas | Comando |
|---|---|
| La puerta completa | `lune run tools/check` |
| Solo formato y linter | `lune run tools/check -- --fast` |
| Una prueba por nombre | `jest-roblox -t "<nombre>"` |
| Un archivo de pruebas | `jest-roblox --testPathPattern <ruta>` |
| Las reglas de arquitectura | `lune run tools/arch` |
| Arreglar el formato | `stylua src tests tools` |

Las pruebas abren Roblox Studio oculto: Studio tiene que estar instalado y con la sesión iniciada.

Un clon o un worktree nuevo necesita antes `rokit install`, `wally install` y, una vez por máquina,
`lune setup`.

## Mapa

| Ruta | Qué va ahí | Capa |
|---|---|---|
| `src/shared/Types/` | Tipos compartidos | 0 |
| `src/shared/Config/` | Contenido y balance, congelados | 1 |
| `src/shared/Rules/` | Reglas puras: sin reloj, sin azar propio, sin motor | 2 |
| `src/shared/Infra/` | Red, estado hacia el cliente, registro, utilidades | 3 |
| `src/server/Services/` | Servicios de dominio | 4 |
| `src/client/Controllers/`, `State/`, `UI/` | Entrada, estado de solo lectura e interfaz | 4 |
| `src/server/CrossCutting/` | Tutorial y analítica, que solo escuchan | 5 |
| `tests/` | Espejo de `src/`, con dobles en `tests/fakes/` | — |
| `tools/` | Scripts de Lune: `check`, `arch` | — |
| `docs/plantillas/` | Punto de partida de cada tipo de módulo | — |

Una capa importa solo capas de número menor. Un servicio recibe a los demás por `ctx`. Todo
`require` usa una ruta estática a un archivo del repositorio o a un paquete, `src/` no importa
`tests/` ni `DevPackages`, y todo archivo de `src/` vive en una de estas carpetas.

## Flujo de una tarea

1. Lee su ficha en `specs/001-lanzamiento/plan.md` o `plan-s<N>.md`: archivos, interfaces y pasos.
2. Trabaja en una rama propia, cortada de `main`.
3. Busca una función existente antes de escribir una nueva. Parte de la plantilla de
   `docs/plantillas/` que corresponda: copia lo que la tarea pide, resuelve cada línea `-- Decide:`
   y bórrala. El archivo se llama como lo que exporta (`SleepRules.luau`) y su prueba va en la
   misma ruta bajo `tests/` (`tests/shared/Rules/SleepRules.spec.luau`).
4. Escribe la prueba y mírala fallar por el motivo esperado.
5. Escribe el código mínimo que la hace pasar.
6. Corre `lune run tools/check` hasta que pase completo.
7. Pide revisión a un agente con contexto limpio, con la lista de revisión de la guía.
8. Cierra con un commit de solo los archivos de la tarea y una nota con la salida real de los
   comandos. Si tocó el motor, la nota dice qué se jugó y qué pasó.

Si la ficha contradice la guía o la spec, anótalo y pregunta antes de seguir.

## Skills por situación

| Situación | Skill |
|---|---|
| Planificar un sprint o una funcionalidad | `superpowers:writing-plans` |
| Escribir código con comportamiento | `superpowers:test-driven-development` |
| Un fallo, una regresión o algo lento | `superpowers:systematic-debugging` |
| Antes de decir «hecho» | `superpowers:verification-before-completion` |
| Pedir revisión | `superpowers:requesting-code-review` |
| Cualquier API de Roblox | Las skills del MCP de Studio (`list_roblox_skills`) y su documentación, antes que la memoria |
| Pedir, generar, corregir o subir una criatura | `creature-generator`, en `.claude/skills/creature-generator/SKILL.md`: léela entera aunque tu herramienta no cargue skills |

## Tipos y tablas congeladas

La puerta usa el analizador de tipos nuevo de Luau. Dos formas que acepta para la configuración
congelada:

```luau
-- Registro de campos fijos: los campos del tipo llevan `read`.
export type GameConfig = { read Title: string, read MaxPlayers: number }
local Game: GameConfig = table.freeze({ Title = "Don't Wake the Beast!", MaxPlayers = 8 })

-- Diccionario: se declara con su tipo y se congela en una sentencia aparte.
local PRICES: { [string]: number } = { Feeder = 50 }
table.freeze(PRICES)
```

## Límites

- Los mensajes de commit y los PR van sin atribución a asistentes.
- Push, merge, PR y borrado de ramas, cuando el desarrollador lo pide para esa ejecución.
- Los revisores leen con `git diff` y `git show`: un checkout cambia lo que Rojo sirve a Studio.
- Ninguna clave en el repositorio, en el chat ni en la salida de un comando. Se nombra la variable.
- Idiomas: documentación en español; código y comentarios en inglés; texto del jugador en inglés
  de EE. UU.
- `kit-folk/` queda fuera de git y nada de ahí se ejecuta sin leerlo antes. Su Luau es referencia:
  lo que entra a `src/` se reescribe en estricto y pasa la puerta.
