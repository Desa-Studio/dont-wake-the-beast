# 006 · Plan

**Meta:** que el jugador vea siempre su siguiente paso y cuánto le falta para renacer.
**Forma:** una regla pura compartida (`GoalRules`), un módulo de servidor que solo cobra, un controlador que la lee y dos piezas del HUD.
**Spec:** [spec.md](spec.md) · **Decisiones:** [decisions.md](decisions.md)

## Contratos

```luau
-- Types/Goal
export type Kind = "beasts" | "speed" | "upgrades" | "cart" | "epic" | "biome" | "beastOf" | "rebirths"
export type Place = "Beast" | "Treadmill" | "Upgrades" | "Rebirth" | "Biomes"
export type Goal = { Id, Kind, Need: number, Biome: string?, Place: Place, PassedAt: number? }
export type Facts = { beasts, speed, rebirths: number, upgrades: UpgradeLevels, biomes: { string }, collection: Obtained }
-- Rules/GoalRules
have(goal, facts): number          -- nunca más que Need
isMet(goal, facts): boolean        -- have >= Need, o rebirths >= PassedAt
at(done: number): Goal?            -- el que toca; nil cuando no queda ninguno
reward(rate: number): number       -- entero, 50 como mínimo
-- Rules/RebirthRules
progress(rebirths, speed, coins): number?   -- 0..1, la peor parte; nil tras el último
-- Acción ClaimGoal { goal: number }: "not_ready" | "wrong_goal" | "incomplete"
-- Clave de estado `goals`: cuántos cobrados; vacía hasta acabar el tutorial
-- TutorialView.leadTo(place, wanted: { biome: string?, epic: boolean? }?)
```

## Tareas

- **R006-T001.** `Types/Goal`, `Config/Goals` con su validación, `Rules/GoalRules`, `RebirthRules.progress`, perfil versión 7 con
  migración, fixture y arreglo de un `goalsDone` roto.
- **R006-T002.** `CrossCutting/Goals`: publica `goals` al acabar el tutorial o al entrar quien ya lo acabó, y cobra `ClaimGoal`. Motivo de
  monedas `goal` con su fila en la analítica. Ataques en `tests/security`.
- **R006-T003.** `Controllers/GoalControls` y `TutorialView.leadTo`.
- **R006-T004.** `UI/Hud/GoalLine` y `UI/Hud/RebirthMeter`, registradas en `App`, con sus estados en `Layouts`.
- **R006-T005.** Partida en Studio (PC y teléfono), revisión con contexto limpio y puerta completa.

## Lo que más puede morder

- Dos pulsaciones seguidas en `Claim`: la segunda no cobra el objetivo siguiente sin querer.
- Renacer con un objetivo cumplido y sin cobrar: sigue cumplido.
- Vender bestias tras cumplir el 1 o el 6, antes de cobrarlo: vuelve a faltar, y se puede volver a cumplir.
- Una lista más corta en otra versión: quien va más allá no ve ningún objetivo y no se rompe nada.
- La guía sigue encendida al abrir la ventana del puesto o al subir a la caminadora: se apaga.

## Linear

Sin subir. El 2026-12-24 Linear rechazó R006-T001 por el límite de issues del plan gratuito del workspace; no se creó el hito
`006·S1 Siguiente paso y barra de renacer` para no dejarlo vacío. Quedan por subir R006-T001 a T005.
