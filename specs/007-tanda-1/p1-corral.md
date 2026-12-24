# 007 · P1 El corral que crece

Lo quinto de la lista que aprobó el usuario el 2026-12-24: que se note desde la plaza quién lleva diez renacimientos y quién acaba de llegar.

## Qué verá el jugador

| Aspecto | Renacimientos | Valla | Sobre la puerta | Detrás del corral |
|---|---|---|---|---|
| 1 | 0 | La de hoy | Lo de hoy | Nada |
| 2 · Madera nueva | 1 | Madera clara con pasamanos | Escudo con cuernos | Dos mástiles con banderolas del color de la parcela |
| 3 · Hueso | 2 y 3 | Hueso, con costillas que se cierran por encima | Cráneo de mamut | Costillar de mamut |
| 4 · Hueso tallado | 4 y 5 | Muro bajo con signos que brillan y tótems | Fósil en espiral | Cráneo gigante de tres cuernos |
| 5 · Cristal | 6, 7 y 8 | Piedra violeta con cristales en los postes | Cristales | Dos grupos de agujas tan altas como árboles |
| 6 · Oro | 9 y 10 | Oro, con brasas en los postes y colmillos anillados | Cráneo dorado | Alas abiertas de pterosaurio, doradas |

- Al renacer, el corral se levanta otra vez de delante atrás, en dos segundos, tras una línea de polvo. Lo ven todos.
- En el corral propio flota, apagada, una pieza del aspecto que viene, con `New pen at Rebirth 4`.
- No se compra y no da ventaja.

## Criterios

**T1 · Reglas y dato público**
1. Cada número de renacimientos, de 0 a 10, da el aspecto de la tabla. Sin dato, el primero.
2. La parcela lleva `Rebirths`, de su dueño, en el servidor; una libre no lleva nada.
3. El aspecto de 0 renacimientos no añade ninguna pieza al corral de hoy.

**T2 · Los seis aspectos**
1. Lo que choca (`World/Solids`) y las medidas de la parcela no cambian. Nada que parezca sólido queda por debajo de la cabeza
   fuera de lo que ya lo era.
2. Cada corral añade 70 piezas como mucho, y con el corral de siempre no pasa de 4.000 triángulos.
3. Se distinguen por la silueta desde la plaza, de día y de noche.

**T3 · La reconstrucción**
1. Un renacimiento más del mismo dueño la dispara. Entrar al servidor, cargar el perfil o cambiar de dueño, no.
2. El corral propio espera a `ctx.PlotView.grow()`; si nadie lo llama, se levanta solo a los 5 s.
3. Con `Beast effects` en `Low` o con menos movimiento pedido en Roblox, cambia de golpe.

## Decisiones

- **P1-D01 · Los aspectos van encima del corral de siempre, que no se quita.** La valla, el suelo y los colmillos son una sola malla
  (`Pen`); las piezas nuevas la cubren. Así el aspecto 1 es el de hoy por construcción. Deshacerla: con las mallas de la lámina, cada
  aspecto trae su corral entero y se quita la de debajo.
- **P1-D02 · Las piezas grandes van detrás del corral, sobre el talud,** donde nadie llega. No tapan a las bestias ni chocan.
- **P1-D03 · Lo grande va en bloques y solo tres piezas del mapa se reutilizan:** el fósil (a 0,42), los cristales (a 0,6) y las agujas de
  hielo (a su tamaño). Los cráneos y las alas que ya existen pesan de 4.506 a 9.858 triángulos y el tope es 4.000 por corral. Las dos piezas
  encogidas se saltan la regla de un taco por stud (D20 de la 003); lo arregla la lámina.
- **P1-D04 · También se reconstruye cuando el renacimiento no cambia de aspecto** (el 3, el 5, el 7, el 8 y el 10): renacer siempre se ve.
- **P1-D05 · Un renacimiento es «uno más y el mismo dueño».** El servidor no manda ninguna señal nueva. Quien entra con 1 renacimiento
  puede ver una vez su corral levantarse al cargar; no estorba.
- **P1-D06 · Los faroles van a los lados del tablero, no debajo.** Debajo llenaban de amarillo las esquinas al aparecer en el corral propio,
  porque la cámara pasa por ahí. Visto en el iPhone 7 simulado. Deshacerla: una línea de `Config/PlotLooks/Kit`.

## Si el usuario aprueba las mallas

Preparado y **sin ejecutar**: nada de esto se hace hasta su sí. Las mallas están en `mapgen/pieces/plots.py`, fuera de todo conjunto.

1. **Cortar cada corral en cuatro tramos** (z de −8 a 3, a 26, a 50 y a 72: puerta, media valla, la otra media y lo de detrás). Una malla entera
   subiría de golpe y se perdería la obra pieza a pieza. Medido: 3.118, 4.064, 3.614, 3.090 y 3.826 triángulos con el tinte. **El de hueso
   se pasa por 64:** hay que rebajar sus costillas antes de la lámina definitiva.
2. **Registrar el conjunto:** `SETS["plots"]` en `mapgen/pieces/__init__.py` y `mapgen/scenes/plots.py`, con `landmarks()` vacío y todas en
   `BY_GAME`, porque las pone el juego. Son 21 piezas y 34 mallas, con lo que brilla aparte.
3. **Lámina y visto bueno:** `py -m mapgen sheet plots`, comprobar que se ve como la aprobada y `py -m mapgen approve plots`.
4. **Subir:** `py -m mapgen export plots` da tres archivos `.glb`; se suben al grupo y `py -m mapgen ids plots <modelos…>` escribe
   `Config/MapPieces/Plots.luau`, que se añade a `Config/MapPieces/init.luau`. `Config/Landmarks/Plots.luau` sale vacío y no se registra.
5. **En el juego:** `Pen` deja de dibujarlo `LandmarkView` y pasa a ser la pieza del primer aspecto en `Config/PlotLooks`; los otros cinco
   llevan sus cuatro tramos en `(0; 0,02; 0)` en lugar de los bloques. `PenTint` y `World/Solids` no se tocan. Las banderolas, teñidas con el
   color de la parcela. `PlotView` y `Growth` ya admiten piezas: suben por tramos sin cambios.
6. **Pruebas que cambian:** `Config/PlotLooks.spec` (triángulos de cada pieza, 10 piezas como mucho) y `LandmarkView.spec`, que hoy espera ocho `Pen`.

Se ahorran unas 60 piezas sueltas por corral. Volver atrás es recuperar los cinco archivos de `Config/PlotLooks`.

## Evidencia

Studio, 2026-12-24 de 17:21 a 17:33, partida de un jugador; los otros siete dueños se fingen con los atributos que manda el servidor.
Capturas en `D:\desa-studio-trabajo\tanda1\capturas\p1\` (`conjunto.png` las reúne).

| Qué | Resultado |
|---|---|
| Los seis aspectos juntos, de día y de noche | se distinguen desde la plaza y desde Meadow; de noche, por lo que brilla |
| A la altura del jugador, en la plaza | lo de detrás de un corral no tapa el rótulo ni la puerta del vecino. De lado, el de delante tapa parte del siguiente, como ya hacían los colmillos |
| iPhone 7 simulado (667 × 375) | se ven los seis; el corral propio queda despejado al aparecer, tras P1-D06 |
| Renacer de verdad, con el atajo de desarrollo | espera 4,9 s sin escena, se levanta en 2 y la pieza apagada pasa a prometer `Rebirth 4` |
| La obra | delante lo nuevo mientras detrás sigue lo viejo (`obra-a-medias.jpg`, `obra.mp4`) |
| Efectos en `Low` | cambia de golpe. Con `Auto`, este PC cargado bajó solo a `Low` |

**Los faroles, tras la partida de Q1** (18:08 a 18:20, sobre `7957a7b6`). Calculado con la cámara del juego en 6.324 posturas por el frente
del corral, a la distancia normal de 12,5 studs: un farol ocupa como mucho el 9 % del alto; donde estaban antes, pasaba del 20 % en 294 y
llegaba a taparlo entero. Con la cámara alejada a 20 aún pasa en 94. Visto al entrenar en PC y en iPhone 7, y al pie de la caminadora en iPhone 7.

**El rótulo «Your pen» queda detrás del adorno de la puerta.** Pendiente en `PlotLabels`, de J3: flota sobre el fondo del corral, así que
de cerca lo tapa hasta el tablero, también sin renacer. Colgado bajo el tablero (`SizeOffset` 0, -0,5; a 10,4 de alto y 1,5 delante) se
lee entero entre unos 28 y 45 studs; desde lejos lo tapan los puestos, y allí conviene el sitio de hoy.

**Coste con los ocho corrales** (1, 2, 3, 4, 5, 6, 6 y 3; 430 piezas de P1, vista de 1218 × 791), encendiendo y apagando lo de P1 por turnos:

| Vista | Triángulos | Llamadas de dibujo |
|---|---|---|
| Plaza, sin y con P1 | 133.878 → 138.712 | 37 → 42 |
| Entre los corrales 4 y 5, sin y con P1 | 70.366 → 72.386 | 22 → 25 |

Fotograma mediano en ocho rondas alternas de 4 s: de 10,6 a 12,3 ms con P1 y de 10,7 a 12,2 sin él; no se nota diferencia. El PC estaba al
100 % por otras sesiones: los milisegundos solo sirven para comparar una cosa con la otra. Referencia de `docs/rendimiento.md`: 229.503
triángulos y 54 llamadas al aparecer.

**Pruebas** sobre `a150ed96`: 58 de 58 en la nube (reglas, aspectos, `PlotView`, `PenShow`, `LandmarkView` y textos); tipos y `tools/arch`,
limpios.

**Sin comprobar:** un teléfono de verdad; ocho jugadores reales; la escena de renacer de J3 con la obra detrás; y el último retoque de tamaño
de dos piezas apagadas (fósil y cristal), hecho después de cerrar Studio.
