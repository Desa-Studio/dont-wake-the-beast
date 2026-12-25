# 009 · O Restos de mando y teléfono

Tres cosas que J2 dejó apuntadas. Dos seguían pasando y están arregladas; la tercera es a propósito. Lámina: `D:\desa-studio-trabajo\autonomo\galeria\o-restos.png`.

| Qué | ¿Sigue pasando? | Qué se hizo |
|---|---|---|
| Con una bestia encima, `Menu` no hace nada | Sí: lleva el foco a los botones de la izquierda, y con una bestia no están | Abre el menú (`More`) directamente; `Back` lo cierra y devuelve el juego |
| En teléfono, junto a la caminadora no sale el botón de la carreta | Sí, y es a propósito | Nada (O-D02) |
| El tiempo de la bebida es un número suelto | Sí, lejos de la caminadora | Lleva al lado el dibujo de la lata |

## Decisiones

- **O-D01 · `Menu` abre el menú en vez de traer los botones.** Con una bestia encima la pantalla se limpia a propósito (007, J2), y en teclado los números ya abrían los paneles. Vale para mando y teclado.
  Con la oferta de salvar a la bestia en pantalla no lo abre: dura 5 s y el menú la taparía. Lo vio el revisor.
- **O-D02 · La carreta se queda como está.** La [005](../005-caminadoras-y-gui/spec.md) pone tres botones como máximo en casa en un teléfono, y `Train` es el tercero.
  No se pierde nada: entrenar ya aparca la carreta y la devuelve cuando te alejas unos pasos, y a más de 2 studs de la caminadora `Park` vuelve a salir. `ThirdSeat.spec` lo vigila.
- **O-D03 · El dibujo va del lado del borde,** como en los contadores: a la izquierda en PC y a la derecha en teléfono. Junto a la caminadora no sale, porque el botón de comprar ya lo lleva.
- **O-D04 · En teléfono mide 24 px y baja 5.** Más grande o más alto pisaba el cartel de invitar a un amigo. Lo dijo `Layouts` y se midió.

## Comprobado

- Cinco pruebas vistas en rojo antes. Después, en la nube, las del foco, las de la bebida y las de `Layouts` en las cuatro pantallas.
- En Studio, en PC y en un iPhone 7 simulado: la lata con y sin bestia. El menú con una bestia, en PC y con su tecla de teclado (`\`).

- Un revisor con contexto limpio: sin fallos que impidan entregar.

## Sin comprobar

- El menú con un mando de verdad: Studio no deja simularlo desde aquí. Es la misma acción, y las pruebas la miran con mando.
