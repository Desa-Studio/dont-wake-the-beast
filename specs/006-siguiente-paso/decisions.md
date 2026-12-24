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
| D08 | Premio: 30 s de corral, con 50 monedas como mínimo. | Sirve para decidir, no para enriquecerse: adelanta el primer renacimiento unos 35 s de 15 min (`docs/balance.md`) |
| D09 | El módulo que cobra vive en `CrossCutting`, junto al tutorial, aunque paga monedas. | Necesita saber cuándo acaba el tutorial, y ningún servicio puede leerlo. Paga por `Wallet.change`, como todos |
| D10 | La guía hacia algo de casa dura 60 s y se apaga al abrir una ventana, al entrenar o al cargar una bestia. Desde la caminadora, la línea pide bajarse antes. | Volver de un bioma lleva más de 30 s, y nadie sigue una flecha sin poder andar |
| D11 | Tras abrir `Swamp`, un objetivo de 800 de `Speed` antes de pedir una bestia de allí. Son trece. | El renacimiento deja la `Speed` a 0, y `swamp_common` es `heavy` por debajo de unos 600 a 700: es el mismo error que evita D04. Salió en la revisión |
| D12 | La línea abre la ventana del puesto a quien ya está a menos de 8 studs o lleva la carreta enganchada. | A esa distancia no se pinta ninguna flecha, y con la carreta fuera el círculo no abre (D13 de la 005): el toque no hacía nada |
| D13 | Una `Legendary` cuenta para el objetivo de la `Epic`, pero la guía no lleva a ella. | Con 1.000 de `Speed` se despierta por el camino |
| D14 | El botón `Claim` sale con la `Speed` que el servidor ya acreditó, y la barra sigue con la del momento. | El servidor acredita una vez por segundo: antes de eso rechazaba el cobro |
