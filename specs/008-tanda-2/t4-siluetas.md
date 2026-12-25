# 008 · T4 Qué bestias se confunden de lejos

Solo medir y enseñar: ninguna ficha cambia. Lámina: `D:\desa-studio-trabajo\tanda1\galeria\siluetas.png`.

## Respuesta

- **Con su color, ninguna se confunde.** A 60 studs, un agente que no las conocía, con una lámina de referencia al lado, acertó 50 de 50.
- **En negro acertó 81 de 100** (44 de 50 a 96 px, 37 de 50 a 48 px). Los 19 fallos fueron entre biomas distintos; ninguno, entre una `common` y una `epic`.
- **Lo que se pierde es la dirección.** A 60 studs no supo adónde miran dormidas Meadow Snoozer, Mudnapper, Mossy Mumbler, Dustdozer y Ember Napper,
  ni el Dustdozer de pie visto algo de espaldas. A 20 studs, de pie, la cara se lee en las 25.

## Las diez parejas más parecidas

Solape de las dos siluetas a su escala real, de pie y dormida; entre paréntesis, con la peor combinación de `Small` y `Large`.
La mediana de las 300 parejas es 41 % de pie y 47 % dormidas.

| # | Pareja | De pie | Dormidas | Riesgo |
|---|---|---|---|---|
| 1 | Glacier Grump y Snowdrift Snorer | 73 (74) | 74 (74) | Medio: pardas, con blanco en el lomo |
| 2 | Snowdrift Snorer y Blizzard Dozer | 57 (74) | 68 (81) | Bajo |
| 3 | Bogsnore y Mossy Mumbler | 62 (70) | 67 (80) | Medio: mismo verde y mismo turquesa |
| 4 | Cinder Slumber y Magma Mumbler | 61 (72) | 65 (80) | Bajo |
| 5 | Meadow Snoozer y Dandy Dozer | 61 (62) | 76 (79) | Medio: dos ovillos del mismo tamaño |
| 6 | Meadow Snoozer y Dustdozer | 76 (80) | 77 (78) | Bajo: otro bioma |
| 7 | Glacier Grump y Blizzard Dozer | 56 (72) | 68 (75) | Bajo |
| 8 | Mossy Mumbler y Gloomgator | 70 (71) | 62 (67) | Bajo |
| 9 | Magma Mumbler y Obsidian Dreamer | 66 (66) | 68 (69) | Bajo |
| 10 | Mossy Mumbler y Cinder Slumber | 73 (73) | 80 (81) | Bajo: otro bioma |

`common` con `epic` o `legendary`: la peor es Frosty Flopper con Gloomgator, 41 % (71 % si salen `Large` y `Small`).

## Propuestas, por si se retocan

Probadas con volúmenes sueltos sobre la malla de lejos, no con el generador.

1. **Dandy Dozer dormida, con los penachos por encima del ovillo.** Con Meadow Snoozer baja de 76 a 67 %; con Ember Napper, de 75 a 61 %.
2. **Glacier Grump, con la astilla del lomo más alta y abierta.** Con Snowdrift Snorer baja poco: de 73 a 70 % de pie y de 74 a 70 % dormida. Pide subir la altura de su ficha.

Descartada: dos sacos a los lados del Bogsnore. Se parecería más a la Mossy Mumbler (de 65 a 73 %).

## Decisiones

- **T4-D01 · Se mide con la malla de lejos** (`far_stand`, `far_sleep`), la que el juego enseña a partir de 60 studs. La de cerca solo se usa para la cara a 20.
- **T4-D02 · El número compara doce lados de cada una,** a 15 grados de altura: por cada lado de A, el lado de B que mejor la tapa, y al revés. Así no depende de cómo estén giradas.
- **T4-D03 · Orden de la lista:** media del solape a tamaño normal y con `Small` y `Large`, más 10 puntos si son del mismo bioma y otros 10 si son `common` con `epic` o `legendary`.
- **T4-D04 · 96 y 48 px son el marco común de las 25:** equivalen a unos 140 y 280 studs en una pantalla de 1.080 con campo de visión de 70 grados.

## Qué falta

- Verlo de noche, con niebla y en el juego. Todo está dibujado con numpy, a pleno día.
- La prueba a ciegas es de un solo agente y una sola pasada. En color vio cada bestia desde un lado, nunca de frente ni de espaldas del todo.
- El riesgo de la tabla es un juicio mío.
