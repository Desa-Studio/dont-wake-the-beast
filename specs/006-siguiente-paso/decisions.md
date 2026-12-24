# 006 · Decisiones

## Del usuario

| Decisión | Regla | Origen |
|---|---|---|
| D01 | Se construyen H02 y H03, juntos. Los otros 22 hallazgos siguen sin decidir. (2026-12-24) | «Guiar tras el tutorial. Hago H02 y H03: siguiente paso a la vista y barra de renacer» |

## De constructor, por aprobar

| Decisión | Regla | Motivo |
|---|---|---|
| D02 | La línea va arriba al centro, no bajo los contadores como decía H02. Es la última voz de `Hud/Speech`: calla cuando habla otra. | Es donde el jugador leía el tutorial, y ese hueco ya se reparte sin que nada se monte |
| D03 | La línea y la barra se suman al límite de la spec 005 (tres botones y dos contadores en casa). | Son lo que el usuario pidió; nada más entra |
| D04 | La `Epic` va después de los 1.000 de `Speed`. H02 la ponía tras los 300. | `Thundernap` es `heavy` hasta unos 657 y `tight` hasta unos 1.171 (`docs/balance.md`): el jugador la perdería por hacer caso |
| D05 | La barra no se toca. Quien puede renacer lo lee en la línea, que lleva al puesto. | En teléfono un botón pide 44 px, y la barra mide menos |
| D06 | El servidor guarda cuántos objetivos se cobraron (`goalsDone`, perfil versión 7). El avance lo calculan los dos lados con la misma regla, `GoalRules`. | El cliente ya recibe todos los datos: no hace falta otro bucle ni otro mensaje por segundo |
| D07 | Un `goalsDone` roto vuelve a 0 y no deja fuera a nadie. | Como los ajustes en D97 de la 001: no es dinero ni una bestia |
| D08 | Premio: 30 s de corral, con 50 monedas como mínimo. Los doce suman 6 min de corral en toda la partida. | Sirve para decidir, no para enriquecerse |
