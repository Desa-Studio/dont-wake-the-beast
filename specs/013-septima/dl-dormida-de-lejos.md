# 013 · DL De lejos se ve que la bestia duerme

Línea de A1, rama `a1-duerme-lejos`, desde `tanda-1` (`e641759d`). 25-12.

## Qué se quería

A más de 60 studs, 30 en `Low`, la dormida es una sola malla quieta y sin burbuja. La postura dice que duerme, pero parece una piedra.

## Qué se hizo

- **De 30 o 60 studs a 120, cada dormida suelta una burbuja azul sobre el lomo.** Crece y sube durante 3 s, revienta, y al segundo empieza otra. Es la misma burbuja que ya
  llevaba escondida: no se crea ninguna pieza.
- **Las que se dibujan o se duermen a la vez ya no respiran a la vez**, ni de cerca ni de lejos. Vale para los corrales de noche. Las de bloques, que solo salen mientras
  llegan las mallas, siguen igual.
- Las despiertas, las que duermen inquietas y las que están a más de 120 studs no la llevan.

El código está en `BeastView/FarSnore` y los números, en `CreatureView.FarBubble`.

## Decisiones

- **DL-D01 · Nada de letras.** Una `Z` se leería mejor, pero el usuario pidió quitar el «Zzz» (D30 de la 002 y D101 de la 001).
- **DL-D02 · Sobre el lomo, no en el morro.** Las bestias duermen mirando al fondo del bioma: a quien llega, su propio cuerpo le tapa el morro. Visto en Studio con las tres `Epic`. El alto es el de la malla
  lejana, que en algunas lleva púas o cristales por encima del cuerpo.
- **DL-D03 · Más opaca y más azul que la de cerca.** Con la de cerca, a 40 studs ya no se distinguía del suelo; blanca, se perdía en la nieve de `Frost`.
- **DL-D04 · Se ve igual de grande a cualquier distancia**, hasta 1,4 studs de radio. Eran 2: en PC, la burbuja igualaba a su bestia. Con 1,4 se sigue viendo a 60, 80 y 100 studs, también
  en `samsung_galaxy_a06` simulado (`galeria\dl-burbuja-2-y-14.png`: a la izquierda 2, a la derecha 1,4; arriba PC, abajo teléfono).
- **DL-D05 · Ocho tamaños por respiración**, no uno por fotograma. Cada bestia apunta cuándo le toca el siguiente; en los demás fotogramas solo se compara un número.
- **DL-D06 · El desfase sale del orden en que se dibujan**, no del sitio: las de un corral están en fila y se parecerían.
- **DL-D07 · De lejos no respira.** Con el 2,5 % de D122, la `Meadow Snoozer` sube 0,05 studs: a 40 studs, en un teléfono de 640 × 360, un tercio de píxel. Subir más cambia D122, que
  aprobó el usuario: abajo está lo que hay para enseñarle.

- **DL-D08 · Una que se duerme cerca puede empezar con la burbuja a medias**: es el precio de que no vayan todas a la vez.

## Coste

55 dormidas a la vista entre 37 y 100 studs, seis parejas de 6 o 7 s sin y con burbuja, en orden alterno y en la misma partida. Milisegundos por fotograma, en dos sesiones:
la primera con la burbuja en su sitio pero sin el color ni la opacidad finales; la segunda, con ellos.

| Dónde | Lejanas | Sesión | `BeastView` sin → con | Dibujar, CPU sin → con | Llamadas de dibujo |
|---|---|---|---|---|---|
| `samsung_galaxy_a06` simulado, calidad 3, `Low` | 55 | 1 | 0,17 → 0,21 | 7,7 → 7,5 | 88 → 91 |
| | | 2 | 0,23 → 0,36 | 15,4 → 15,7 | 88 → 91 |
| PC, `Low` | 55 | 1 | 0,22 → 0,31 | 14,9 → 14,6 | 121 → 124 |
| | | 2 | 0,25 → 0,33 | 12,9 → 12,6 | 104 → 105 |
| PC, `High` | 41 | 1 | 0,95 → 0,84 | 14,7 → 14,9 | 154 → 154 |
| | | 2 | 1,44 → 1,71 | 14,2 → 14,8 | 135 → 135 |

- **Cuesta de 0,04 a 0,13 ms por fotograma en `Low`** con las 55 lejanas, y tres llamadas de dibujo como mucho. En `High` las parejas se cruzan: no se distingue del ruido.
- El simulador imita la pantalla y la calidad, no el procesador: **falta un teléfono**.
- «Sin» es este mismo código con la burbuja lejana apagada, no `tanda-1`: lo que añade apagada es comparar un número por bestia lejana.
- Descartadas: una medida con el PC cargado y 79 bestias, que daba 1,5 ms más de dibujo y no se repitió, y otra con la ventana minimizada, que no pintaba.
- No se midió la memoria de usar y tirar. Por el código, lo nuevo son unas dos escrituras por fotograma entre las 55.
- La subida del lomo a la malla lejana es posterior a las dos sesiones: cambia una cuenta, no las veces que se escribe.

## Para el usuario: ¿respira más?

`D:\desa-studio-trabajo\autonomo\galeria\dl-respirar.gif`: la respiración de hoy, un mínimo de 0,12 studs y uno de 0,25, con una bestia a unos 20 studs y otras dos a 40 y 60. En
las dos últimas respiran también las seis lejanas más cercanas, 12 veces por segundo; eso sumó 0,01 ms. **Es un prototipo: no está en el código.** Si elige una, cambia D122.

## Comprobado

- En Studio, en vídeo: `Meadow` a 40, 60 y 80 studs, antes y ahora. En captura: `Frost`, con la burbuja ya azul, y tres especies altas (`Legendary` y dos `Epic`).
- Imágenes: `galeria\dl-de-lejos.gif` y `dl-distancias.png`. En la segunda, cada recorte está ampliado unas tres veces.
- Cada prueba nueva se vio fallar antes, menos la del color, que pasó con el código ya escrito. Dos revisores leyeron el cambio: nada que bloquee.

## Qué falta

- Un teléfono de verdad: el coste y si se lee a 80 studs.
- En `Low`, entre 35 y 60 studs, el cartel de peso puede tapar la burbuja de su bestia. No se confunden, y el cartel solo sale en las más cercanas.
- La `Meadow Legendary` duerme bajo su columna de luz dorada, que puede esconder la burbuja.
