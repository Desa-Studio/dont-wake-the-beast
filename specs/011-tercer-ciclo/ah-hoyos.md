# 011 · AH Los hoyos se ven y se nombran

Rama `w1-hoyos`, cortada de `tanda-1`. Sale del problema 1 de `af-una-hora.md`: un jugador nuevo vio `-8` toda la hora y le echó la culpa a una pared, a la
fuente y a «algo invisible». Los hoyos parecían bancales sembrados y ningún texto los nombraba.

Lámina: `D:\desa-studio-trabajo\autonomo\galeria\ah-hoyos.png`.

## Qué cambia

- **Se leen como hoyos, en los cinco biomas.** Fondo casi negro que no refleja el cielo, pared de tierra oscura, borde de tierra removida que no va recto y
  tres terrones encima. Los colores de cada bioma están en `Config/BiomeLooks` (`Hole`); la forma, en `BiomeView/Pits`.
- **Se dice una vez en la vida,** la primera que alguien se mete en cada cosa con una bestia: `Watch the holes!` y `Watch the rocks!`, con `They wake your
  beast!`; y `Watch the mud!`, con `It slows you down!`. Lo decide el servidor (`CrossCutting/HazardTips`) y lo guarda el perfil (`metHazards`).
- **Al perder la bestia,** `3 holes on the way` o `2 rocks on the way`, no `3 bumps`.
- La ventana de biomas dice `Holes` en vez de `Potholes`: el mismo nombre en todas partes.

El barro y las rocas se miraron en los biomas y ya se entendían: no se tocan.

## Lo que no cambia

Cuántos hay, dónde están y cuánto quitan. El servidor sigue midiendo las mismas zonas (`Hazards`), y lo que se dibuja no choca. El barro avisa por una señal
propia (`Hazards.Waded`) porque no quita sueño: no es un golpe.

## Decisiones

| Id | Regla | Motivo | Deshacerla |
|---|---|---|---|
| AH-D01 | El fondo es neón casi negro | Con plástico, el sol y el cielo le sacaban brillo y parecía un charco | `unlit` en `BiomeView/Pits` |
| AH-D02 | El aviso espera hasta 20 s a poder salir; los demás, 8 | Solo se dice una vez, y los hoyos están donde la barra ya pide `Calm`, que habla antes | `Late` en `ThemeHud`, tono `watch` |
| AH-D03 | Cualquier otra noticia del viaje pasa delante, y el aviso se repite entero después | La mamá no puede esperar 2,6 s | `TripWords.queue` |
| AH-D04 | Si la bestia despierta por eso mismo, el aviso se quita: la causa ya lo nombra | Serían dos frases iguales seguidas | `ABOUT` en `TripWords` |
| AH-D05 | Hoyos y rocas cuentan aparte al buscar la culpa. El umbral que separa «golpes» de «lento» no cambia | Con nombre propio no se pueden sumar. En un viaje mezclado puede salir otra causa que antes: la que más quitó por sí sola | `CAUSES` en `TripEndRules` |
| AH-D06 | El hoyo que corta un muro lleva menos tierra | Una rendija de un stud se dibujaba como un hoyo grande | `WHOLE` en `Pits` |
| AH-D07 | `metHazards` no sube la versión del perfil, como `metMom` | Sin él, o si no es una lista, se empieza de cero: como mucho se vuelve a decir | — |

## Evidencia

- **Pruebas:** en rojo primero. Tras unir `tanda-1`, 513 de 514 en la pantalla de juego y `BiomeView`, y 117 de 118 en lo tocado. Antes de unirla corrió
  todo lo de servidor, reglas y paneles. Tipos, formato y arquitectura, limpios. La puerta entera no se ha corrido.
- **Dos fallos que llegan con `tanda-1`,** en archivos que esta línea no toca: `TrainingGoal.spec` («counts with the one that waits for them») y `Layouts`
  («Bed closed» a 11 px en el botón de `Pen`).
- **Studio, iPhone 7 simulado:** el primer hoyo da el aviso junto al `-8`; el segundo, no; con la barra a punto de acabar habla antes `Stop! Use Calm!`; la
  bestia se pierde con `4 holes on the way`; el primer barro avisa. Los cinco biomas, mirados con los mismos encuadres. Sin errores nuevos en la consola.
- **Studio, PC:** solo `Meadow`, mirado.
- **Coste,** en el prado y mirando todos los hoyos, con el teléfono simulado: 81 órdenes de dibujo antes y después, y un 2 % más de triángulos. Son 1.580
  piezas quietas en todo el mapa, contando los bordes que ya había (unas 315).
- **Revisión con contexto limpio:** nada bloqueante. Corregido: el aviso podía perderse sin verse o retrasar a la mamá, y los hoyos cortados.

## No comprobado

- Un teléfono de verdad, ni si un niño los reconoce: lo dirá la próxima hora jugada desde cero.
- `Watch the rocks!` jugado: solo en pruebas. Los avisos en español y portugués no se han visto en pantalla.
- El aviso en el primer viaje del tutorial, jugado.
- En `Volcano` el barro es ceniza y el aviso diría `mud`, como ya hace la ventana de biomas.
