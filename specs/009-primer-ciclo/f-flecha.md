# 009 · F Flecha a la bestia que no ves

Punto 8 de los candidatos del primer ciclo y diseño 4 de `specs/008-tanda-2/t10-sonido.md`.

## Qué se quería

Acabado el tutorial, quien llega a un bioma con las manos libres y no ve ninguna bestia gira la cámara a ciegas. Una
flecha en el borde de la pantalla le dice hacia dónde ir.

## Qué verá el jugador

Tras 3 segundos sin ver ninguna bestia que pueda cargar, sale en el borde una chapa rosa con una huella y una punta que
señala a la dormida más cercana que sí puede. Se mueve con la cámara. Se va en cuanto la ve, coge algo o abre una ventana.

## Criterios

1. Sale a los 3 s seguidos sin ver ninguna, dentro de un bioma y con las manos libres. Volver a ver una empieza la cuenta.
2. Señala la dormida más cercana que no es `Too heavy` y está en un bioma abierto. Entre dos parecidas no salta.
3. A la derecha, señala a la derecha; detrás, abajo, que es «date la vuelta».
4. Se quita al verla, si se ve una suelta que puede coger, al cargar algo, con una ventana abierta, en el tutorial y mientras la flecha del mundo ya guía.
5. No tapa ningún botón, barra ni contador, ni los mandos táctiles, en los cuatro aparatos de `Layouts`.
6. Con menos movimiento no se mece; sigue saliendo.
7. Cabe en el presupuesto de un bucle del cliente, 0,3 ms por fotograma de media (`docs/rendimiento.md`). La primera
   meta era 0,05 y no se cumple: ver «Coste».

## Enfoques

| Enfoque | Por qué sí o no |
|---|---|
| **Chapa en el borde del HUD (elegido)** | Se ve sin girar la cámara, que es el problema. Hay que apartarla de los botones |
| Reusar la flecha del mundo y su rastro (`TutorialView/Lead`) | Ya existe, pero si no miras hacia allí no la ves, y el rastro busca camino |
| Brillo en el lado de la pantalla | Sutil: un niño no sabe qué quiere decir, y se confunde con el borde rojo de peligro |

## Decisiones

- **F-D01 · Solo cuenta como «vista» la que puedes cargar.** Con una `Too heavy` delante la flecha sale igual: es cuando más
  falta hace. Cambia la letra del encargo («ninguna bestia a la vista»). Deshacerla: una condición en `BeastFinder`.
- **F-D02 · «A la vista» es dentro de la pantalla y a menos de 90 studs del jugador.** Más lejos es un punto en un teléfono;
  si está en pantalla pero más lejos, la chapa se pone encima y señala abajo. No se comprueba si la tapa un árbol: una
  tapada cuenta como vista.
- **F-D03 · Rosa, como todo lo que guía** (`ThemeGuide`), y sin texto: nada que traducir.
- **F-D04 · Nunca dos guías.** Calla mientras el tutorial o quien pidió el camino tienen la flecha del mundo.
- **F-D05 · Los mandos táctiles se esquivan por zonas:** la esquina del botón de saltar, medida, y su espejo para la
  palanca, que Roblox no dice dónde está.
- **F-D06 · La chapa no cuenta como pieza del HUD** para las marcas de peso ni los rótulos de la parcela: si contara, al
  pasar por encima los haría desaparecer.
- **F-D07 · Calla mientras despierta un Gigante,** cuya barra tiene flecha propia, y no señala a una bestia que acaba de
  oír al jugador: el servidor no le dejaría cogerla.
- **F-D08 · Con la meta «Get a Golden or better» solo cuentan las que tienen mutación,** si hay alguna que pueda cargar: ver
  una normal no quita la flecha. Si no queda ninguna, vuelve a valer cualquiera.

## Coste

Medido con `lune run tools/clocked` en Studio, en PC y `Meadow`, un jugador, veinte segundos con la chapa puesta y quince sin ella.

| Versión | Puesta | Sin ella | Condiciones |
|---|---|---|---|
| Primera | 0,120 ms | 0,020 | 88 fotogramas por segundo |
| Sin medir el HUD en cada fotograma ni ordenar las bestias | 0,073 | 0,015 | 95 |
| La misma, con `Sprint` en medio | 0,164 | — | 50, con otros dos Studios jugando |
| Final, sin nada en medio | 0,100 | 0,027 | 56, con otros dos Studios jugando |

Las escenas no son idénticas: cada partida reparte las bestias a su manera. Buscar hueco con un botón en medio bajó de
38 a 25 µs, medido aparte. Lo que queda es sobre todo mover la chapa y, cuatro veces por segundo, mirar las bestias.
Con más bestias que las de un servidor de un jugador no se ha medido, ni en un teléfono de verdad.

## Evidencia

- Jugado en Studio en PC y en un teléfono simulado de 640 × 360: detrás, a un lado, lejos delante, con bestias a la vista y
  cogiendo una. Lámina: `D:\desa-studio-trabajo\autonomo\galeria\f-flecha.jpg`.
- Pruebas: `BeastArrow.spec`, `EdgePlace.spec`, `WeightUnderHud.spec` y cinco estados `Hud.Lost…` en `Layouts` en los cuatro
  aparatos.
- Una revisión con contexto limpio halló seis fallos; los seis están corregidos, cada uno que se podía probar con su prueba.

## Qué falta

- Verla con mando y con menos movimiento encendido: lo segundo lo dice el código, no se ha visto.
- Que un niño la entienda sin que se la expliquen.
