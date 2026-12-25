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
3. El aspecto de 0 renacimientos es el corral de hoy, sin nada más.

**T2 · Los seis aspectos**
1. Lo que choca (`World/Solids`) y las medidas de la parcela no cambian. Nada que parezca sólido queda por debajo de la cabeza
   fuera de lo que ya lo era.
2. Cada corral tiene cinco piezas del mapa como mucho y, con su tinte, no pasa de 4.000 triángulos.
3. Se distinguen por la silueta desde la plaza, de día y de noche.

**T3 · La reconstrucción**
1. Un renacimiento más del mismo dueño la dispara. Entrar al servidor, cargar el perfil o cambiar de dueño, no.
2. El corral propio espera a `ctx.PlotView.grow()`; si nadie lo llama, se levanta solo a los 5 s.
3. Con `Beast effects` en `Low` o con menos movimiento pedido en Roblox, cambia de golpe.

## Decisiones

- **P1-D01 · (Sustituida por las mallas, `f14239ca`.) Los aspectos van encima del corral de siempre, que no se quita.** La valla, el suelo y los colmillos son una sola malla
  (`Pen`); las piezas nuevas la cubren. Así el aspecto 1 es el de hoy por construcción. Deshacerla: con las mallas de la lámina, cada
  aspecto trae su corral entero y se quita la de debajo.
- **P1-D02 · Las piezas grandes van detrás del corral, sobre el talud,** donde nadie llega. No tapan a las bestias ni chocan.
- **P1-D03 · (Sustituida por las mallas, `f14239ca`.) Lo grande va en bloques y solo tres piezas del mapa se reutilizan:** el fósil (a 0,42), los cristales (a 0,6) y las agujas de
  hielo (a su tamaño). Los cráneos y las alas que ya existen pesan de 4.506 a 9.858 triángulos y el tope es 4.000 por corral. Las dos piezas
  encogidas se saltan la regla de un taco por stud (D20 de la 003); lo arregla la lámina.
- **P1-D04 · También se reconstruye cuando el renacimiento no cambia de aspecto** (el 3, el 5, el 7, el 8 y el 10): renacer siempre se ve.
- **P1-D05 · Un renacimiento es «uno más y el mismo dueño».** El servidor no manda ninguna señal nueva. Quien entra con 1 renacimiento
  puede ver una vez su corral levantarse al cargar; no estorba.
- **P1-D06 · Los faroles van a los lados del tablero, no debajo.** Debajo llenaban de amarillo las esquinas al aparecer en el corral propio,
  porque la cámara pasa por ahí. Visto en el iPhone 7 simulado. Deshacerla: una línea de `Config/PlotLooks/Kit`.
- **P1-D07 · Lo que para la cámara en la ladera son cajas que no se dibujan** (`Config/CameraStops`, escritas por `py -m mapgen.stops`), medio stud
  más altas que el césped. No probé a hacer chocar la malla de 500 studs: con la altura justa del césped la cámara mira por encima del borde. No llevan
  grupo de colisión propio: están detrás del muro que cierra el mapa y nadie las alcanza. Deshacerla: quitar `fill` de `LandmarkView`.

## Las mallas, aprobadas

El usuario las aprobó el 2026-12-24 con la lámina `galeria/corral.png`: «subo […] las 34 mallas de los corrales, como privadas». Las subió el
orquestador. Desde `f14239ca` sustituyen a los bloques.

1. **Cortadas, hecho:** cada corral en cuatro tramos (`Gate`, `Front`, `Back`, `Slope`; z de −8 a 5, a 26, a 48 y a 72), para que se levante
   por partes sin partir ningún cráneo ni mástil. Con el tinte pesan 3.154, 3.964, 3.664, 3.098 y 3.814 triángulos.
2. **Registradas, hecho:** el conjunto `plots`, 21 piezas y 34 mallas. No llevan sólidos: los de la parcela siguen siendo los de `Pen`.
3. **Dos cambios frente a lo aprobado:** los faroles pasan a los lados del tablero, donde ya están los de bloques (P1-D06), y los dos arcos
   del fondo del corral de hueso son un poco más finos, para bajar de 4.000. Comparación en `galeria/corral-comparacion.png`.
   Lámina definitiva en `mapgen/approved/plots/`.
4. **Subidas, hecho:** modelos 76002071589752, 124960441170666 y 118079808936243, no públicos. Los tamaños que dio Roblox son los de las mallas.
   Los faroles de madera y de hueso son la misma malla y comparten identificador.
5. **En el juego, hecho** (`f14239ca`; `git revert` devuelve los bloques): cada aspecto es sus cuatro piezas y `PlotView` dibuja también `Pen`, el
   del primero. `PenTint` y `World/Solids` no se tocan. Las piezas apagadas que prometen el siguiente siguen siendo las de antes.
6. **La obra con mallas:** las piezas crecen desde el suelo, la valla se desenrolla y la que había se hunde justo antes.

**Visto en Studio** (19:53 a 19:57, efectos en alto): los seis en PC de día, y la plaza de noche en iPhone 7 simulado; una obra de 0 a 1 y otra de 1 a 2. Imágenes
`mallas-conjunto.png` y `mallas-obra.png`. **Se ve un choque:** hay árboles de la ladera que atraviesan las alas del corral de oro en las parcelas 6
y 7; son de la base del mapa. **Sin ver:** el corral propio con mallas por dentro en teléfono, y la escena de J3 con ellas.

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

**El rótulo «Your pen» detrás del adorno:** lo arregló J3 con estas medidas (`4d97b81e`).

**La ladera que tapaba la vista al fondo del corral** (lo vio Q1). La cámara no entraba en la ladera: quedaba encima del primer escalón, más
alto que el jugador, y el borde lo tapaba. Roblox solo aparta la cámara de lo que es opaco y choca, y las mallas del mapa no chocan. Studio,
19:07 a 19:14, jugador a 1 stud de la valla del fondo:

| Inclinación de la cámara | 0° | 10° | 20° | 30° | 40° |
|---|---|---|---|---|---|
| Distancia antes, en studs | sin medir | 12,5 | 12,5 | 12,5 | sin medir |
| Distancia ahora | 3,1 | 3,1 | 3,2 | 12,5 | 12,4 |

Con el jugador 6 studs más adelante, la cámara ya no se acerca desde 10°. Cuesta 42 piezas quietas y una llamada de dibujo; el fotograma, igual
(10,9 a 12,7 ms con ellas y 10,7 a 11,8 sin ellas, en tres rondas). Ningún código del juego lanza rayos, así que los clics no cambian. Sin ver en
teléfono.

**Coste con los ocho corrales, con las mallas** (PC, vista de 1218 × 791, dos rondas alternas; «hoy» son los ocho sin renacer):

| Vista | Triángulos | Llamadas de dibujo | Fotograma mediano |
|---|---|---|---|
| Plaza, hoy → con aspectos | 135.218 → 142.348 | 66 → 97 | 14,5 y 15,8 ms → 14,9 y 15,1 ms |
| Entre los corrales 4 y 5 | 70.582 → 72.420 | 38 → 57 | 14,8 y 15,4 ms → 14,6 y 16,3 ms |

Suben las llamadas, no el fotograma: es el peor caso, con casi todos los corrales distintos, y cada malla distinta es una llamada. Con bloques eran
5 más en la plaza, a cambio de 430 piezas sueltas en lugar de 57. **Los milisegundos que se dieron con bloques no valen:** se medía
sacando la carpeta del mundo, y `MapPieceView` destruye lo que sale de él.

**Pruebas** sobre `a150ed96`: 58 de 58 en la nube (reglas, aspectos, `PlotView`, `PenShow`, `LandmarkView` y textos); tipos y `tools/arch`,
limpios.

**Sin comprobar:** un teléfono de verdad; ocho jugadores reales; la escena de renacer de J3 con la obra detrás; y el último retoque de tamaño
de dos piezas apagadas (fósil y cristal), hecho después de cerrar Studio.
