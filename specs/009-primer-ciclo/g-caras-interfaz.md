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

- **G-D05 · Al llegar la malla de una mutación se quita la cara vieja.** Con varias fichas a la vez quedaban dos, una de ellas flotando. Lo encontró la revisión.

## Coste

En Studio, construir las bestias de una pestaña de la colección, 40 veces; milisegundos, mediana y p95:

| Pestaña | Sin caras | Todas a la vez | Una por fotograma |
|---|---|---|---|
| 4 de un bioma | 1,7–1,8 / 2,4–2,8 | 5,2 / 6,5 | 2,1 / 3,0 |
| 5 `Legendary` | 2,3–2,4 / 3,7–4,0 | 8,0 / 10,2 | 2,7 / 3,9 |

Cada cara cuesta después, en su fotograma, 0,9 ms en un bioma y 2,0 en las `Legendary` (4,8 la peor: la hidra lleva seis ojos). Todas están puestas en unos 50–90 ms; en el peor 5 %, en unos 0,4 s.

## Comprobado

- En Studio: las 25 en la colección, la ficha del corral, y las películas de una `Golden`, una `Crystal` y una `Shadow`. La `Golden`, también con su malla propia ya bajada; las otras dos, en la película, con la bestia base pintada.
- Las pestañas de la colección se vieron antes de repartir las caras; después, `Meadow`, la ficha del corral y la película `Golden`.
- Lámina: `D:\desa-studio-trabajo\autonomo\galeria\g-caras-interfaz.png`.

## Qué falta

- Verlo en un teléfono: ni real ni simulado.
- El retrato de la meta de la caminadora usa el mismo dibujo que la colección y pasa sus pruebas, pero no se ha mirado en Studio.
- Visto de paso, sin tocar: en la colección, el botón del premio tapa la cara de la bestia hasta que se cobra.
