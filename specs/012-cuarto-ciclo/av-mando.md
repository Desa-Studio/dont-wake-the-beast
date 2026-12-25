# AV · Con mando de principio a fin

Línea de M1, rama `av-mando`. Jugado en Studio con el dispositivo `xbox` (1920×1080) y el emulador de mando, sin teclado ni ratón: una partida
desde cero con tutorial y otra ya empezada, con cuatro bestias y 200.000 monedas.

**Se puede jugar entero.** Había un punto en el que el juego parecía colgado y otro en el que se perdía el mejor momento. Los dos están
arreglados.

## Arreglado

| # | Qué pasaba | Qué pasa ahora |
|---|---|---|
| 1 | **El personaje no andaba.** Con un botón del HUD enfocado (basta con rozar la cruceta) la palanca solo movía el foco, y nada decía que se sale con B | La palanca suelta el foco y se anda |
| 2 | **La escena de renacer no salía** si se entraba por `Menu`: la ventana devolvía el foco al botón, y con algo enfocado la escena no empieza. Se perdían `REBIRTH 1!` y el pijama | Sale entera |
| 3 | **El foco no se veía**: una línea amarilla fina, invisible en los botones amarillos y en el verde de comprar | Línea blanca más gruesa con borde oscuro; ocupa lo mismo que antes |
| 4 | En el tutorial, `Menu` no decía con qué botón se entra: la pista iba en `Shop`, que ahí no está | Lleva la cruceta mientras es el único botón |

Del 1 queda medio empujón: el motor no devuelve la palanca al personaje hasta que vuelve al centro. El primer empujón suelta el foco y el
siguiente anda. Visto en `MoveAction`: vale 0 durante todo el primer empujón, y apagar y encender su contexto no lo cambia.

## Qué se jugó

| Paso | Con mando |
|---|---|
| Tutorial, capturar (X), `Calm` (Y), `Sprint` (LT), entregar, caminadora (X) | Bien. Cada botón lleva su letra |
| Mejoras, meta, tienda, ajustes, regalos y casilla del código | Bien: se entra, se recorre hasta el último botón y se sale con B |
| Corral: vender pide `Sure?`; seguir; acostar en la cama | Bien, desde `My Pen` |
| Bebida | Bien: cruceta abajo desde `Menu`, y A |
| Abrir `Swamp` | Bien |
| Renacer | Bien después del arreglo 2 |
| Carreta: guardarla | Bien |
| Sam | La ventana se abre y se recorre. Sin comprar: faltaban monedas |

## Lo que queda, de más a menos

1. **Sam no atendía con la carreta fuera y no lo decía.** Hecho después. La regla venía de los puestos del corral (005·D13), porque la carreta
   pasa por encima de sus círculos al entregar; en la plaza no se entrega y el servidor vendía igual. Ahora atiende con la carreta puesta. A quien
   lleva una bestia no le abre, porque podría despertarse detrás de la ventana, pero se lo dice al pararse: `Drop off your beast first.`. Los
   puestos del corral siguen como estaban.
2. **En la segunda cruceta hacia arriba no se vuelve al juego.** El motor se queda la cruceta mientras hay foco. Se sale con la palanca o con B,
   pero B no se anuncia fuera de las ventanas.
3. **`Shop` lleva la pista de entrar al menú**, y parece que la cruceta abre la tienda. Solo la enfoca.
4. **Una ventana abierta por un círculo no se cierra andando** con mando, porque la palanca mueve el foco. Se cierra con B, que sí se anuncia.
5. **El emparejado de `Follow me` y `Grow!` queda por encima de `Sell`**, que es donde entra el foco: hay que subir para llegar a la cama.

## Los tres restos de `candidatos.md`, punto 15

| Resto | Estado |
|---|---|
| Con bestia, `Menu` no tenía a qué botón ir | Ya estaba resuelto: abre la ventana del menú con el foco dentro |
| La bebida era un número sin dibujo | Ya estaba resuelto: lleva su lata al lado |
| En teléfono, junto a la caminadora no sale el botón de la carreta | Es a propósito (`CartHud`): ahí el hueco es de `Train`, y sale al dar unos pasos. No se ha tocado ni jugado en teléfono |

## Para volver a hacerlo

`StudioDeviceSimulatorService:SetDeviceAsync("xbox")` en modo edición y el widget `ControlsEmulator` abierto. Las teclas llegan como `Gamepad1`: `1`
a `4`, cruceta (arriba, izquierda, abajo, derecha); `7` Y, `8` X, `9` A, `0` B; `W A S D`, palanca izquierda; `E` LT; `R` RB. La cruceta arriba solo
llega con la herramienta de teclado del MCP, y `VirtualInput` no la admite.

El anillo del foco hay que **mirarlo**: de una imagen de selección el motor pinta el marco y sus trazos, y ninguno de los marcos de dentro. La
primera versión pasaba la prueba y no se veía.

## Sin comprobar

- **Ayudar a un amigo**: hacen falta dos jugadores. Su botón es el mismo Y de `Calm`.
- Un mando de verdad y una consola de verdad. El emulador empuja la palanca del todo o nada.
- Comprar a Sam, el Second Chance (RB) y la campana del tren (RB), y andar por `Swamp` ya abierto.
- El teclado en pantalla de la consola al escribir un código: la casilla recibe el foco y A la abre.
