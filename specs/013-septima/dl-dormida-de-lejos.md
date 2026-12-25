# 013 · DL De lejos se ve que la bestia duerme

Línea de A1, rama `a1-duerme-lejos`, desde `tanda-1` (`e641759d`). 25-12.

## Qué se quería

A más de 60 studs, 30 en `Low`, la dormida es una sola malla quieta y sin burbuja. La postura dice que duerme, pero parece una piedra.

## Qué se hizo

- **De 30 o 60 studs a 120, cada dormida suelta una burbuja azul sobre el lomo.** Crece y sube durante 3 s, revienta, y al segundo empieza otra. Es la misma burbuja que ya
  llevaba escondida: no se crea ninguna pieza.
- **Las que se dibujan o se duermen a la vez ya no respiran a la vez**, ni de cerca ni de lejos. Vale para los corrales de noche.
- Las despiertas, las que duermen inquietas y las que están a más de 120 studs no la llevan.

El código está en `BeastView/FarSnore` y los números, en `CreatureView.FarBubble`.

## Decisiones

- **DL-D01 · Nada de letras.** Una `Z` se leería mejor, pero el usuario pidió quitar el «Zzz» (D30 de la 002 y D101 de la 001).
- **DL-D02 · Sobre el lomo, no en el morro.** Las bestias duermen mirando al fondo del bioma: a quien llega, su propio cuerpo le tapa el morro. Visto en Studio con las tres `Epic`.
- **DL-D03 · Más opaca y más azul que la de cerca.** Con la de cerca, a 40 studs ya no se distinguía del suelo; blanca, se perdía en la nieve de `Frost`.
- **DL-D04 · Se ve igual de grande a cualquier distancia**, hasta 2 studs de radio.
- **DL-D05 · Ocho tamaños por respiración**, no uno por fotograma. Cada bestia apunta cuándo le toca el siguiente; en los demás fotogramas solo se compara un número.
- **DL-D06 · El desfase sale del orden en que se dibujan**, no del sitio: las de un corral están en fila y se parecerían.
- **DL-D07 · De lejos no respira.** Con el 2,5 % de D122, la `Meadow Snoozer` sube 0,05 studs: a 40 studs, en un teléfono de 640 × 360, un tercio de píxel. Subir más cambia D122, que
  aprobó el usuario: abajo está lo que hay para enseñarle.

## Coste

55 dormidas a la vista entre 37 y 100 studs, seis parejas de 7 s con y sin burbuja, en orden alterno y en la misma partida. Milisegundos por fotograma.

| Dónde | Lejanas | `BeastView` sin | `BeastView` con | Dibujar, CPU sin → con | Llamadas de dibujo |
|---|---|---|---|---|---|
| PC, `High` | 41 | 0,95 | 0,84 | 14,7 → 14,9 | 154 → 154 |
| PC, `Low` | 55 | 0,22 | 0,31 | 14,9 → 14,6 | 121 → 124 |
| `samsung_galaxy_a06` simulado, calidad 3, `Low` | 55 | 0,17 | 0,21 | 7,7 → 7,5 | 88 → 91 |

- **Cuesta de 0,04 a 0,08 ms por fotograma** con las 55 lejanas. En `High` no se distingue del ruido, ni el dibujo en ningún caso.
- Una primera medida, con el PC cargado y 79 bestias, daba 1,5 ms más de dibujo en `Low`. Con el orden alternado no se repitió.
- Se midió antes de moverle el color y la opacidad. El simulador imita la pantalla y la calidad, no el procesador: falta un teléfono.
- No se midió la memoria de usar y tirar. Por el código, lo nuevo son unas dos escrituras por fotograma entre las 55.

## Por dónde va (pausa del 25-12, 18:50)

- El último commit es provisional: el color, la opacidad y el sitio de la burbuja tienen tipos y arquitectura limpios, pero la prueba del color no se ha corrido.
- Falta: esa prueba y el alcance (`client/Controllers/(BeastView|Carry|PenView|Effects|BedView|CompanionView|GuardView)`), las capturas de antes y después a 40, 60 y 80 studs
  con la copia ya hecha (`D:\desa-studio-trabajo\tanda1\a1\perf\lejos3.rbxl`), el gif de la respiración para el usuario (vídeo en `a1\lejos\respira.mp4`: 8,5 s con la de hoy,
  8,5 s con 0,12 studs y 8,5 s con 0,25) y que un revisor lea lo cambiado desde `894c191c`.
- El prototipo de respiración solo existe en la copia de medida: respirar seis lejanas a 12 veces por segundo sumó 0,01 ms.
