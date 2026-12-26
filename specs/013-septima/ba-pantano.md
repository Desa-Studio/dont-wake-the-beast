# BA · La escena de la Legendary, con su suelo

Línea de J4, rama `ba-pantano`. Q1 vio la escena de Hushhydra con el pantano pelado: suelo liso, sin árboles ni agua.

## Qué pasaba

No era un caso suelto, ni el teléfono, ni el streaming. `MapPieceView/Reach` solo deja en el mundo las piezas que se distinguen desde donde está **el
jugador**: las de su etapa y la de al lado. La escena se ve siempre desde casa y la cámara se va a otro bioma. Salían peladas las cinco, siempre.
El barro también: el cliente esconde el del servidor y pone su pieza, que no estaba.

## Qué cambia

1. **El suelo, antes que la cámara.** Al encontrar a la bestia, la escena pide al mapa que muestre también lo que se ve desde allí
   (`MapPieceView.visit`) y espera a que esté (`isDressed`). Las piezas entran de 12 en 12 por fotograma, como al cruzar una barrera. Al acabar, se van.
2. **Que nada tape a la bestia.** Con el suelo puesto, un cono de lava tapaba a Eruption King en 4 de 5 escenas. `FilmWay` gira el recorrido de la
   cámara, lo menos posible, hasta un lado desde el que ninguna pieza cruce la vista; si no lo hay, al que menos.

## Decisiones

| Id | Decisión | Por qué | Cómo se deshace |
|---|---|---|---|
| BA-D01 | La escena espera a su suelo, como mucho 1,5 s desde que encuentra a la bestia | Con el plazo de buscarla, una bestia que llegaba tarde por la red volvía a salir pelada | `Scene.DressSeconds` |
| BA-D02 | Lo de casa no se quita mientras tanto | Al volver la cámara, el corral estaría vacío | `isSeen` en `Reach` |
| BA-D03 | Se mira la caja de cada pieza, no su forma | Es barato y falla hacia el lado bueno: gira de más. Un arco cuenta como lleno | `FilmWay` |
| BA-D04 | La luz sigue siendo la de casa y no hay niebla ni auroras del bioma | Siguen al jugador. El cambio de luz tarda dos segundos, media escena | `AmbienceView`, `SceneryView` |
| BA-D05 | Quien pidió menos movimiento lee el cartel al momento, y la escena no prepara nada | Nunca la verá, y su cartel salía hasta 3,5 s tarde | `Film.isStill` en `LegendaryScene` |
| BA-D06 | Si la escena se corta antes de contar nada, el cartel tiene otra vez sus 6 s | Su reloj corría mientras la escena buscaba y esperaba: podía quedarle uno | `renew` en `NewsReel` |

## Medido en Studio (iPhone 7 simulado, 666 × 374)

| Piezas a menos de 170 studs de la bestia | Antes | Después |
|---|---|---|
| `Meadow` | 69 | 143–159 |
| `Swamp` | 1–2 | 112–125 |
| `Canyon` | 0 | 142–147 |
| `Frost` | 1 | 151–155 |
| `Volcano` | 1 | 77–89 |

- **Espera:** la escena empieza 0,2 a 0,6 s después de la noticia. Las piezas del principio son las mismas a los 1,7 s: nada aparece a la vista.
- **Tirón:** el de 484 ms, visto una vez con `ff5c77f7`, no ha vuelto en 35 escenas. Con el PC cargado hubo rachas de 80 a 414 ms sin ninguna escena
  en marcha, y dos fotogramas de 438 y 355 ms al llegar una noticia, dentro de una de esas rachas. Con el PC tranquilo y el código final: 15 escenas,
  ningún fotograma de más de 80 ms, el peor de 41; media de 10,9 ms en escena y 12,4 fuera.
- **Elegir el lado:** 0,3 a 5 ms, en un solo fotograma. Medido antes de que dejara de contar los lados peores que el mejor: ahora hace menos.
- **Tapada:** en 35 escenas, una pieza rozó un borde de la bestia en dos (un muñeco de nieve y un arco). El centro, nunca.

## Sin comprobar

- Un teléfono de verdad: ni la espera ni el coste de elegir el lado.
- Una red lenta en la que la bestia llegue tarde: lo cubre una prueba, no una partida.
- Otras bestias delante: solo se miran las piezas del mapa.
