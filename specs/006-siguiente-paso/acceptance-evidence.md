# 006 · Evidencia

Jugado en Studio el 2026-12-24, sobre `f42004b` y otra vez sobre `9e90803` tras la revisión, con una copia de prueba que empieza en el último paso del tutorial y un mando para sumar
monedas, `Speed` y bestias. Todo lo demás es el juego: las pulsaciones son del ratón sobre los botones. Capturas en [jugado/](jugado/).

| Criterio | Resultado | Prueba | Falta |
|---|---|---|---|
| C01 El primer objetivo sale al acabar el tutorial | Cumplido | Comprar `Feeder` con el ratón encendió la barra al momento, y la línea al cerrar la ventana (01). `GoalLine.spec` | — |
| C02 Lo que ya se tiene cuenta | Cumplido | Dos bestias de antes contaban como 2/4 (01). `Goals.spec` cobra 300 de `Speed` ya hechos | — |
| C03 Con una bestia no se ven | Cumplido | Bestia capturada en iPhone 7 (05) | — |
| C04 Sigue al volver y no paga dos veces | Cumplido en pruebas | Doble clic en `Claim 363!`: un solo pago. `Goals.spec` cambia de servidor. `tests/security` manda la petición dos veces | Verlo en un servidor publicado, con guardado real |
| C05 La peor de las dos partes, y baja al gastar | Cumplido | `RebirthMeter.spec`, con las cifras del criterio | — |
| C06 Desaparece tras el décimo | Cumplido en pruebas | `RebirthMeter.spec` | — |
| C07 La línea lleva y la guía se va al llegar | Cumplido | Flecha al prado (01, 02) y a `Rebirth` (03); al abrirse la ventana no quedó ninguna. Con la carreta enganchada (06) y de pie en el círculo ya usado, tocar la línea abrió `Upgrades` (07). `TutorialLead.spec`, `GoalControls.spec` | — |
| C08 Un perfil de la versión 6 entra entero | Cumplido en pruebas | `ProfileRulesV7.spec`, con su fixture | El ensayo con un perfil guardado de verdad (`docs/lanzamiento.md`, bloque 2) |
| C09 Los cuatro aparatos | Cumplido, simulado | `Layouts` monta cuatro estados nuevos en teléfono, teléfono con muesca, tableta y PC. Jugado en iPhone 7 simulado (04) y PC | Un teléfono de verdad y un mando |

La captura 03 enseña la barra con `Rebirth ready!`; después se acortó a `Ready!`, porque llenaba la barra de borde a borde.

## Revisión

Un agente con contexto limpio revisó `main..deab022`: nada bloqueante en dinero ni en datos, cinco hallazgos importantes y dos menores.
Los siete se corrigieron en `9e90803`, con su prueba en rojo antes, y el mismo revisor los dio por cerrados. Del quinto sale D11 (800 de
`Speed` antes de `Swamp`), que está por aprobar.

## Puerta

`lune run tools/check -- --backend open-cloud` sobre `9e90803`, el 2026-12-24: seis pasos en 503 s, 3.554 pruebas en verde y ninguna en
rojo. En la nube se saltan 32, que solo corren en Studio: las repite la puerta del push.
