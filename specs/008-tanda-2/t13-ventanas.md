# 008 · T13 Ventanas y avisos que se pisan

Aprobado por el usuario el 2026-12-25 con la tanda 2. Que nada se tape, se corte ni se quede ilegible con todo lo de la tanda 1 encendido a la vez,
en el teléfono más pequeño y en los tres idiomas.

## Lo que mira el revisor de fuera y nosotros no

Comparado con `guilint.lua`, de la skill `roblox-studio-tools` de [oddblock-skills](https://github.com/ralstonraphael/oddblock-skills): se leyó, no se
ejecutó ni se copió nada.

| Qué mira | Nosotros |
| --- | --- |
| Texto con el contorno en la caja y no en las letras | Todo el texto sale de `Layers/Text`, que lo pone en las letras. Ahora lo mide `Contrast` |
| Zonas de Roblox: barra, lista de jugadores, mochila | Barra y lista, ya estaban. Mochila: el juego no da herramientas |
| Dos piezas del HUD, una sobre otra | **Faltaba:** solo mirábamos botón con botón y botón sobre texto. Regla nueva |
| Fuera de la pantalla | Botones, ventanas y listas, ya estaban. **Faltaban los textos** y las películas, que ocupan la pantalla entera, bajo la barra y la muesca |
| El mismo dato dos veces | No se añade: aquí es a propósito (monedas en el HUD y en la tienda) |
| Tamaño fijo sin escala, texto sin tope | No aplica: `App` escala cada capa y todo texto lleva tope |

Textos cortados, botones de 44 px, muesca y controles del pulgar los mirábamos ya nosotros, y él no. El contraste no lo mira ninguno de los dos: regla nueva.

## Lo que mira ahora

- `Layouts.spec` (la pantalla de juego, 52 estados) y `LayoutsPanels.spec` (las ventanas, 66), con las mismas reglas: `tests/client/LayoutRules`.
- **Todo a la vez:** once estados nuevos, `ScreenStates/Together`: el reloj a punto de traer una Legendaria, el Gigante, calmar, invitar,
  `Second Chance`, la meta de entrenar, el final de un viaje, el peligro y los avisos. Lo que rinde el corral es un letrero del mundo, que ya se
  aparta del HUD (`PlotLabels`), y no entra aquí.
- **Idiomas:** cada texto, en la más larga de sus dos traducciones, en el teléfono pequeño y en la tableta. La tabla es la que se sube a Roblox
  (`assets/page/locale/game.csv`), así que una traducción que no quepa deja la puerta en rojo.
- **El teléfono más pequeño** es ahora uno de 640 × 360, el de los Android viejos, en vez del iPhone 7 (667 × 375).

## Lo que salió y cómo queda

| Qué se veía | Dónde | Arreglo |
| --- | --- | --- |
| La barra de capturar, encima del reloj de la noche | 640 × 360 | El reloj se aparta mientras dura la captura |
| Invitar, al latir, sobre el botón de la carreta y, en español, rozando el tiempo de la bebida | 640 × 360 | Donde va justo, deja sitio para el latido |
| «Conservas» con letras de 7 px, «Pierdes» de 11, en la ventana de renacer | Español, teléfonos y tableta | «Adiós» y «Queda»; en portugués, «Fica» |
| «Velocidade» y «Monedas» con 10 y 11 px en esa ventana | Teléfonos y tableta | La tira reparte su ancho de otra forma; en inglés, «Upgrades» queda en 16 px y las otras dos en 18 |
| «x1.5 más rápido» con 10 px, al lado | Teléfonos | «x1.5 más», junto al icono de velocidad |
| «Sueño profundo» con 10 px, bajo el reloj | Teléfonos | «Sueño total», también en los avisos |
| «GRANDE» con 11 px, en la pegatina de una bestia grande | Teléfonos | La pegatina, 6 px más ancha |

Con lo nuevo a la vez no se pisa nada más, en ninguno de los cuatro aparatos. El contraste está bien en todos los textos.

La lámina, con capturas de la interfaz real en Studio: `galeria/ventanas.png`, en la carpeta de trabajo de la tanda.

## Decisiones

- **T13-D01:** el mínimo sigue en 12 px de línea también traducido. Donde no cabía, se acorta la traducción antes que tocar la pantalla.
- **T13-D02:** se mide la traducción más larga y no las dos, que costaría el doble. Con las dos por separado, en los cuatro aparatos, se pasó una vez a mano.
- **T13-D03:** el reloj se aparta en vez de moverse: capturar dura un momento, y moverlo cambiaría la pantalla de todos los teléfonos.
- **T13-D04:** «Se va» medía bien y se partía en dos líneas; solo se vio en la captura. Los títulos de la tira van en una palabra.
- **T13-D05:** la regla de solapes no mira con una ventana abierta, que tapa el HUD a propósito.

## Tiempo

Antes, 84 s una sola spec. Ahora 61 y 83 s, medidas con otras dos pruebas en la nube a la vez; caen en grupos distintos de la puerta. En total es un minuto más.

## Qué falta

- Los controles de Roblox del teléfono de 640 × 360 están calculados con las distancias medidas en el iPhone 7, no medidos en él.
- En el juego traduce Roblox, no nosotros: falta verlo con la tabla subida (`docs/pagina.md`).
- Las traducciones nuevas las tiene que leer alguien que hable portugués.
