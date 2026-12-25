# AA · Pantalla limpia en teléfono

Ciclo 3 (spec 011). Rama `aa-pantalla`, desde `tanda-1` (`177d3349`).

El usuario lo pidió el 2026-12-23: «el diseño de los botones actual no es malo pero todo se ve sobrecargado en los
dispositivos» (D04 de la [spec 005](../005-caminadoras-y-gui/decisions.md)).

## Cuánto había y cuánto hay

Una **pieza** es lo que el jugador distingue: un botón, un contador, una fila de barras, una frase. La **parte tapada** es
la de la pantalla entera, con cada punto contado una vez; de un texto suelto cuentan solo sus letras. No cuentan la
barra de Roblox, su palanca, su botón de salto ni los rótulos del mundo. Lo mide `tests/client/ScreenCount.luau` con la
interfaz real montada.

| Momento | Teléfono 640 × 360, antes | Teléfono, ahora | PC 1920 × 1080, antes | PC, ahora |
|---|---|---|---|---|
| Plaza | 9 · 18,0 % | 7 · 14,4 % | 9 · 5,7 % | 9 · 5,9 % |
| Corral | 8 · 16,8 % | 7 · 14,5 % | 8 · 4,8 % | 8 · 5,1 % |
| Junto a la caminadora | 8 · 18,8 % | 7 · 16,5 % | 10 · 6,5 % | 10 · 6,8 % |
| Entrenando | 11 · 30,8 % | 7 · 20,2 % | 11 · 8,3 % | 10 · 6,9 % |
| Bioma, sin nada | 9 · 18,0 % | 3 · 3,8 % | 9 · 5,7 % | 9 · 5,9 % |
| Junto a una bestia | 10 · 20,7 % | 4 · 6,8 % | 10 · 6,5 % | 10 · 6,8 % |
| Con una bestia en brazos | 4 · 9,3 % | 3 · 5,7 % | 4 · 3,2 % | 4 · 3,2 % |
| Con la carreta y cuatro bestias | 5 · 11,9 % | 4 · 8,3 % | 5 · 3,9 % | 5 · 3,9 % |
| De noche, en el bioma | 9 · 18,0 % | 4 · 7,5 % | 9 · 5,7 % | 9 · 5,9 % |
| Con el Gigante | 10 · 20,4 % | 4 · 9,6 % | 10 · 6,4 % | 10 · 6,4 % |
| Con la mamá detrás | 5 · 17,0 % | 4 · 13,3 % | 5 · 7,5 % | 5 · 7,5 % |

El objetivo de prueba del «antes» estaba por cobrar y el del «ahora», por hacer, que lleva barra: por eso el PC sube unas
décimas donde no cambia nada. Las cifras del PC son de antes de poner nombre al menú (AA-D08), que allí mide 148 × 54 en vez de 56 × 56:
cuentan de menos esa diferencia, unas tres décimas.

### Las referencias

Medidas a mano sobre las capturas, con el mismo criterio y sin la barra de objetos de Roblox. **Todas son de PC**: de sus
teléfonos no tenemos ninguna captura, así que su porcentaje se compara con el nuestro de PC y su número de piezas, con los dos.

| Juego y momento | Piezas | Parte tapada | Captura |
|---|---|---|---|
| Steal An Egg, andando | 10 | 6,0 % | `egg-11` |
| Steal An Egg, con su jefe | 11 | 9,6 % | `egg-40` |
| Steal An Egg, entrenando | 8 o más | 7,2 % o más | `05-entrenando`; una ventana tapa parte de la derecha |
| Speed up and Steal an Egg, huyendo | 13 o más | 10,5 % o más | `12-huyendo`; lo mismo |
| Chop a Tree, en casa | 14 | 15,2 % | `chop-12` |
| Chop a Tree, entrenando | 7 | 7,9 % | `chop-11` |
| Chop a Tree, cargando | 13 | 13,2 % | `chop-13` |
| Grow a Garden, en su huerto | 15 | 9,6 % | `gag-06` |

La más limpia en cada momento: 10 piezas al andar y 7 al entrenar. En teléfono quedamos por debajo al andar (3 a 7) e
iguales al entrenar. En el bioma, también en parte tapada: 3,8 % frente a 6,0 %.

### Avisos encima

No cambian. Arriba al centro habla uno solo a la vez, por este orden: peligro, final del viaje y mamá, anuncio, `Crystal` o
`Shadow`, Gigante, nombre del bioma, tutorial, invitar y objetivo. Un aviso corto (`Toast`), una ventana y la `Second
Chance` los callan a todos (`Hud/Speech`). Los del viaje ya comparten sitio: no hizo falta juntar nada.

## Decisiones, provisionales

| Id | Regla | Motivo | Se deshace en |
|---|---|---|---|
| AA-D01 | En teléfono y dentro de un bioma no salen `Shop`, `Index`, las monedas ni la `Speed`. El menú pasa al primer sitio | Allí no se gastan: lo que se puede cargar lo dice la marca de cada bestia, y el precio de un bioma, su candado. Vuelven en la plaza y las parcelas | `Moment.isOut`: la raya tiene 4 studs de margen a cada lado, para no parpadear |
| AA-D02 | El menú abre también `Shop` e `Index`, en dos filas de cuatro | Con D01, nada queda a más de un toque, y el menú lleva la marca `!` del `Index` mientras su botón no está. Van en el orden de sus teclas. Los botones son los mismos, más anchos y más bajos: es lo que cabe en 360 px de alto | `Panels/MorePanel`, `ThemeMore` |
| AA-D03 | En teléfono, la barra de renacer sale solo en la parcela propia, y no al entrenar ni con la carreta sacada | El renacer está allí. Cuando se puede renacer, lo dice el objetivo en cualquier sitio | `Hud/PhoneCorner` |
| AA-D04 | En teléfono, el reloj de la noche sale del último minuto al amanecer, y sube a la esquina si no hay contadores. Cambia el «siempre a la vista» de J1 | Antes de ese minuto no cambia lo que se hace. En PC sigue siempre | `Hud/NightClock` |
| AA-D05 | Al entrenar calla el objetivo que se hace en otro sitio, en todos los aparatos. Siguen los de la caminadora, lo que se cobra y `Ready to rebirth!` | Pulsarlo solo contestaba que hay que bajarse, y la tarjeta ya dice para qué se entrena | `serves` en `Hud/GoalFace` |
| AA-D06 | En teléfono, `Index` no sale al entrenar | Con `Stop` son tres botones, el límite de la spec 005 | `TreadmillPrompt`, `ThirdSeat` |
| AA-D08 | El botón de los cuatro cuadros dice `Menu`, en teléfono y en PC, y su ventana también. En PC mide lo mismo que `Shop` e `Index` | Era el único sin nombre y guarda casi todo: en la hora jugada de la línea AF, J4 tardó 48 minutos en abrirlo | `Hud/PanelButtons`, `Copy/Panels` |
| AA-D09 | En teléfono y dentro de un bioma, el objetivo se pliega a una ficha junto al menú, con su dibujo y la cuenta (`1/4`, `50%` o `Goal`). Tocarla lo dice entero y enciende las flechas, menos la de ayudar a otro jugador, que manda a buscar su señal. Sale entero, arriba al centro, si hay algo que cobrar y los 5 s primeros en que se puede leer uno nuevo. `Ready to rebirth!` también se pliega (`Ready!`). Junto al Gigante no sale | En 360 px de alto ese sitio es el horizonte, donde se ven las bestias y sus carteles. Más arriba no cabe: está la barra de Roblox. Y un botón no puede bajar de 44 px | `teller` en `Hud/GoalLine`, `Hud/GoalTile` |
| AA-D07 | En PC no se quita nada más | Ya tapa lo mismo que la más limpia, y la queja es de los dispositivos | — |

## Pruebas

- `CleanScreen.spec` monta los once momentos en teléfono y PC y exige **la lista exacta** de piezas: quien añada una tiene
  que decir dónde sirve, en `ScreenStates/Clean`.
- Las láminas (`Layouts`) cazaron un fallo de esta línea: al recolocar el reloj perdía su alto y la luna pisaba la barra de renacer.
- Revisado con contexto limpio (`177d3349..89bb98de`): nada grave; ocho puntos, todos atendidos. La ficha y el nombre del menú,
  aparte: nada grave; siete, todos atendidos.

## Jugado en Studio (2026-12-25)

En un iPhone 7 simulado, con la versión de antes y la de ahora: plaza, corral, caminadora, entrenando, bioma, junto a una
bestia, captura de verdad, con la bestia en brazos, último minuto antes de la noche, noche y Gigante; `Index` abierto desde
el menú. En PC, el bioma y el menú. Lámina: `aa-pantalla.png`, en la galería.

Entrenando con la versión de antes, pulsar el objetivo solo contestó `Step off the treadmill first.`: es el motivo de AA-D05.

La ficha del objetivo y `Menu`, en otra partida: el objetivo nuevo entero y luego plegado, tocarlo, y el PC. Al plegarse se vio
el cartel `Easy` de una bestia justo donde estaba el objetivo.

## Qué falta

- Lo corregido tras la revisión (margen de la raya, marca del menú, sitio de la bebida, `Ready to rebirth!` plegado, los 5 s) solo ha pasado
  pruebas; no se ha vuelto a jugar.
- En Studio no se vio: la mamá, la carreta, la entrega, el chat abierto ni una bebida en marcha.
- 640 × 360 sale de la interfaz real montada en las pruebas, no de un teléfono de verdad.
- La comparación con los teléfonos de otros juegos, cuando la línea AG traiga capturas.
- El entrenamiento sigue siendo el momento más cargado (20,2 %): la tarjeta, `Stop` y la bebida ocupan la mitad. Quitar más
  sería tocar la compra de la bebida o la meta.
