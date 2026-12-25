# 009 · A Objetivos que no se acaban

Línea A del primer ciclo (2026-12-25). Punto 1 de los candidatos: la línea de «siguiente paso» (spec 006) desaparecía al abrir `Canyon`,
hacia la hora y media, y quedaban nueve horas de juego sin que nadie propusiera nada.

## Qué se quería

1. Tras `Canyon` siempre hay un siguiente paso a la vista, y agotados todos, encargos que vuelven.
2. Lo grande está: `Frost`, `Volcano`, la primera mutada, la primera `Legendary`, los renacimientos 3 a 10, calmar al Gigante, llenar el
   corral y los tramos del índice.
3. El ritmo de la simulación no cambia más de un 5 %.

## Cómo funciona

- **La lista de trece no cambia** (`Config/Goals.List`), ni su orden ni sus premios.
- **Metas grandes** (`Big`, 21). No van en fila: cada una se paga cuando ocurre, en el orden que sea. La línea pide la primera que se
  pueda hacer ahora.
- **Encargos** (`Errands`, 8, por turnos y sin fin). Cuentan desde que toca `Canyon`. La línea los enseña mientras la meta grande
  queda lejos. Uno de traer bestias y otro de otra cosa:

| Turno | Texto | Se cumple con |
|---|---|---|
| 1 | `Bring home 5 beasts` | 5 entregas |
| 2 | `Train for 1 minute` | 60 s en la caminadora, seguidos o no |
| 3 | `Bring home 3 Rares` | 3 entregas `Rare` o mejores |
| 4 | `Visit the Dragon!` | Pasar a menos de 60 studs de un Gigante dormido; cada vez, otro de los que tiene abiertos |
| 5 | `Bring 3 from Swamp` | 3 entregas de `Swamp` |
| 6 | `Buy an upgrade` | Comprar cualquier mejora |
| 7 | `Bring home 2 Epics` | 2 entregas `Epic` o mejores |
| 8 | `Visit the Dragon!` | Como el 4 |

- **Lo que tarda se pide cerca del final:** un bioma o un renacimiento, desde el 80 %; un tramo del índice, cuando faltan una o dos.
- **Orden de la línea:** cobrar, `Ready to rebirth!`, meta grande que se puede hacer, encargo.
- Un bioma por abrir enseña sus monedas (`12K/40K`), también el de `Swamp`, que antes no llevaba barra.

| Meta grande | Texto | Cuándo se pide |
|---|---|---|
| `legendary` | `Bring home a Legendary` | Solo mientras duerme una en un bioma abierto y su marca no es `Heavy` |
| `giant` | `Calm the Giant` | Nunca por la línea: ya lo pide la barra del Gigante. Se paga después de calmarlo |
| `rebirth3` a `rebirth10` | `Rebirth 4: a new cart!`, `Rebirth 5: more Speed!` | Con el 80 % de lo que pide |
| `canyonBeast`, `frostBeast`, `volcanoBeast` | `Haul a Frost one home` | Con el bioma abierto y la `Speed` para traer una `Common` |
| `mutant` | `Get a Golden or better` | Solo con una a la vista que pueda traer |
| `fullPen` | `Fill up your pen` | Enseguida |
| `species8`, `12`, `16`, `20` | `Find 12 kinds of beasts` | Cuando falta una; las de 16 y 20 no se piden, se cobran al cumplirse (AJ-D08) |
| `frost`, `volcano` | `Unlock Frost` | Con el 80 % de sus monedas |

## Decisiones

| Id | Regla | Motivo | Deshacerla |
|---|---|---|---|
| A-D01 | Las metas grandes no van en fila | Una `Legendary`, una mutada o el Gigante dependen de la suerte y del reloj: en fila, una sola paraba todo lo demás durante horas | Pasarlas a `List` |
| A-D02 | Los encargos van en paralelo, no solo al final | Del 3.º al 10.º, un renacimiento tarda de 40 a 130 minutos: con la meta sola, la línea diría lo mismo una hora entera | `ErrandsFrom` |
| A-D03 | Empiezan cuando toca `Canyon`, no después | Sus 750.000 monedas son 45 minutos con la misma frase, y es el primer hueco largo del juego | `ErrandsFrom = 13` |
| A-D04 | Un encargo paga lo que hace el corral en 10 s, con 50 monedas como mínimo; una meta grande, 30 s, como las de la lista | Vuelve una y otra vez | `ErrandSeconds` |
| A-D05 | Nada pide que haya suerte sin salida: los encargos se hacen con `Meadow` y `Swamp`, y las `Rare` y `Epic` que piden siempre las hay en el mapa. `2 BIG beasts` se quitó: una de cada diez sale grande | Quien acaba de renacer tiene 0 de `Speed` | `Errands` |
| A-D06 | La flecha de un encargo va solo a bestias `Easy`; la de la `Legendary`, a la que duerme si no es `Heavy` | No se manda a nadie a perder una bestia | `TutorialView/Lead` |
| A-D07 | «3 Rares» cuenta también `Epic` y `Legendary` | Traer algo mejor no puede valer menos | `GoalRules.counts` |
| A-D08 | El perfil pasa a la versión 9 con un campo, `goalTally`. Roto, empieza de cero y no deja fuera a nadie | Lo que ya se hizo se paga al volver: son unas pocas monedas | — |
| A-D09 | `ClaimGoal` sigue siendo una acción con un número: 1 a 13 la lista, 14 a 36 las grandes, 37 a 44 los encargos (con las dos de la spec 010, R) | El servidor comprueba cada uno. Una segunda pulsación que llega tarde pide el encargo que ya pasó, y se le niega | — |
| A-D10 | Todo se paga con monedas del juego; nada con Robux, y nada caduca | Reglas del ciclo y D26 (sin misiones diarias) | — |
| A-D11 | Los viajes que prueba `Hauls.spec` salen de una partida sin encargos | El jugador simulado los cobra sin moverse y hace algún viaje menos con una carreta. Esa prueba mira la carreta, no el ritmo | `HaulTrips` |
| A-D12 | `mutant` se pide solo mientras duerme una cerca que el jugador pueda traer; si no, sale un encargo. Se paga cuando ocurra | Al principio se pedía siempre. En Chop a Tree, un objetivo de pura suerte a solas atascó 38 minutos a quien lo probó (`docs/referencias-juegos-2026-12-25/bitacora-chop-a-tree.md`, en la carpeta contenedora) | `isAsked` en `GoalRules` |
| A-D13 | El encargo de mejorar sale solo si hay una mejora que el jugador puede pagar y que cuesta un 2 % o menos de lo que ahorra (el renacimiento o el bioma siguiente, el más barato). Si no, pasa al turno siguiente | No se le pide gastar lo que guarda para su meta grande. Quien lo tiene todo comprado no se atasca | `SpareShare` |
| A-D14 | Una visita sale solo si se llega andando desde la plaza en 45 s, como el aviso del Gigante. Se vuelve a mirar al renacer | Recién renacido, el de `Volcano` está a dos minutos | `canStart` en `ErrandRules` |
| A-D15 | El Gigante de la plaza (`Tortoise`) no entra en las visitas | Se cumpliría sin querer al salir de casa | `Visits` |
| A-D16 | El turno guardado se lee con el resto de dividir por los que haya: siempre cae en uno que existe. La cuenta a medias se conserva, aunque sea de otro encargo | Alargar la lista no necesita otra versión del perfil. Una vez, como mucho, un encargo se cobra de más o se empieza de nuevo: unas monedas | — |
| A-D17 | En teléfono, mientras se ve `Train` o `Stop`, nada de lo que dice el juego baja al centro de abajo: se queda bajo la barra de la carreta | Con la carreta fuera, la línea caía encima de `Train` y tocarlo llevaba a una bestia. Pasa unos 8 px de la altura que se había fijado para no tapar al personaje | `isShown(layer, PROMPT)` en `HudLayout` |

## Comprobado

- **Reglas, servidor y cliente:** `GoalRulesNext`, `GoalsForever`, `GoalControlsForever`, `ProfileRulesV9`, `Errands` y tres ataques nuevos
  (`security/Attacks/Goals`).
- **Ritmo:** como mucho un 2,2 % antes, con cada encargo gratis a los 30, 60 o 180 s ([balance](../../docs/balance.md#los-que-no-se-acaban-spec-009-a)).
- **Jugado en Studio, en PC:** encargo a la vista, la flecha al tocarlo, una bestia capturada y entregada, cobro, encargo siguiente,
  `Unlock Canyon` con sus monedas, `Canyon` comprado, la primera de `Canyon` y `Bring home a Legendary` con una dormida en `Swamp`.
  Para no jugar hora y media, el perfil empezaba en el objetivo 13, y las monedas, la `Speed` y los traslados se dieron a mano.
- **Los encargos nuevos, en Studio:** la flecha a la caminadora, el minuto contado segundo a segundo, la flecha al `Bull` y su visita, y una
  mejora comprada desde la línea. El límite de distancia de las visitas (A-D14) es posterior y solo tiene pruebas.
- **En teléfono simulado, a 640 × 360:** la línea cabe, con su barra y con el texto más largo.

## Sin comprobar

- Un teléfono de verdad y un mando.
- El español y el portugués en pantalla: se miró la anchura de cada texto, no el juego en otro idioma.
- Calmar al Gigante y cobrar su meta en Studio: solo en las pruebas del servidor.
- Cuánto tarda un niño en hacer un encargo. Los 180 s son una estimación.
