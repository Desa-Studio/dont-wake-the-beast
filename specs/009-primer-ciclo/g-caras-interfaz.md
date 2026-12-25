# G · Caras también en la interfaz

Rama `a1-despertares`, sobre `5322cafc`.

## Qué se quería

En el mundo cada bestia lleva su cara nueva (spec 008, T11), pero dentro de una ventana o de una película salía con los ojos de su malla. Lo vio J3 en la fiesta de la primera entrega.

## Qué se hizo

- Todas las bestias de la interfaz salen del mismo sitio: `BeastView.buildDrawing` sin clip, una bestia dormida y quieta. Ahora ese dibujo lleva la cara dormida, con los colores de su mutación.
- Con eso la tienen la colección (`Index`), la película de una entrega, la ficha del corral (`Pen`) y el retrato de la meta de la caminadora.
- El código está en `BeastView/Expressions.shut`; las pruebas, en `BeastView/Stills.spec.luau`.

## Decisiones

- **G-D01 · Solo la cara dormida.** Ningún sitio de la interfaz dibuja hoy una bestia de pie. Si algún día lo hace con un clip, dentro de una ventana la cara no le llegará sola: habrá que ponérsela aquí.
- **G-D02 · Las piezas van puestas en su sitio, sin soldar.** En un `ViewportFrame` no hay física y una soldadura no coloca nada.
- **G-D03 · La cara espera a la malla de su cuerpo.** Una mutación nueva puede tardar segundos en bajar, y se veían unos ojos flotando solos. La dependencia `bringMesh` avisa cuando está; si no llega, no hay cara.
- **G-D04 · Se pone una cara por fotograma.** Todas a la vez añadían de 3 a 6 ms al fotograma en que se abre una pestaña. La sombra que va detrás de cada bestia no lleva cara: es una silueta.

