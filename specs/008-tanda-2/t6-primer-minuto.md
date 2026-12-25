# 008 · T6 El primer minuto de un jugador nuevo

Aprobada por el usuario el 2026-12-25 con la tanda 2. Pasa por nuestro juego las quejas del probador de Oddblock
(`desa-studio/docs/oddblock-2026-12-24/resumen.md`, punto 4), desde que se entra hasta la primera entrega.

## Qué se quería

Saber cuándo entiende el jugador qué tiene que hacer, cuándo pasa lo primero divertido y cuánto espera sin nada. Arreglar lo pequeño
y proponer lo grande.

## Criterios

1. En el primer viaje, la frase que dice qué hacer no la tapa ninguna noticia de otro bioma. Hablan antes que ella solo el peligro, el
   viaje, el Gigante cuatro segundos y el nombre del bioma.
2. Las flechas del suelo nunca atraviesan una pared: quien se mete detrás de un puesto del mercado encuentra por dónde salir.
3. Tocar `Capture` en vez de mantenerlo, o alejarse a medias, dice qué ha faltado.
4. El HUD aparece entero cuando llegan los datos del jugador, sin botones que salen y se van.
5. Lejos de la primera bestia, la frase dice que siga las flechas; cerca, qué pulsar.

## Decisiones

| Id | Regla | Motivo | Deshacerla |
|---|---|---|---|
| T6-D01 | Hasta la primera entrega callan el rótulo de noticias (`Legendary` y noche) y el de `Crystal`, `Shadow` y estrella. Lo que se calló no se dice tarde | En la partida del teléfono taparon la instrucción 13 s seguidos con bestias de `Swamp` y `Volcano`, donde un jugador nuevo no puede entrar. El reloj de la noche sigue a la vista | `NEWS` en `Hud/Speech` |
| T6-D02 | El aviso del Gigante se queda: cuatro segundos | Lo decidió G1: el suelo tiembla y hay que decir por qué | — |
| T6-D03 | Donde no cabe el camino con 2,5 studs de margen se busca con 1, lo que ocupa medio personaje, y se guarda hasta que el jugador lo deje | Sin camino salía la línea recta, que cruzaba el muro. Además se repetía la búsqueda cada segundo | `LeastRoom` en `Config/Tutorial` |
| T6-D04 | Soltar antes de tiempo usa el aviso que ya había para el servidor, `Hold it a little longer!`, con su sonido | Dice justo lo que falta, sin texto nuevo | `letGo` en `Controllers/Carry` |
| T6-D05 | El HUD espera a la clave `coins`, que llega con el perfil | Se dibujaba unos 3 s con `Sprint`, `Shop` e `Index`, que se iban al llegar los datos | `showHud` en `UI/App` |
| T6-D06 | `Follow the arrows to a beast!` a más de 30 studs; de cerca, `Hold E by the beast!` | Desde la parcela no se ve ninguna bestia y la tecla no hace nada | `FAR_STUDS` en `Hud/TutorialHint` |
| T6-D07 | El servidor manda la clave `tutorial` al cargar el perfil, sin esperar a que el jugador vea el juego. El tutorial empieza y se mide cuando siempre | En Studio la clave llegaba 4 s después que las monedas, y en ese hueco salían `Shop` e `Index` | `announce` en `CrossCutting/Tutorial` |
| T6-D08 | `T6-D06` va en el último commit y no se une hasta que el usuario lo vea | Cambia lo que se lee en pantalla | No unir ese commit |

## Qué pasa en cada momento

Un perfil nuevo en Studio, PC, siguiendo las flechas sin parar. Los segundos cuentan desde que se ve el juego.

| Segundo | Qué ve | Qué se le pide |
|---|---|---|
| 0 | Llano gris, la caminadora de bloques y el HUD | `Hold E by the beast!` |
| 2 a 4 | La parcela y la plaza salen de golpe | Lo mismo; no se ve ninguna bestia |
| 5 a 15 | Flechas en el suelo por la plaza | Andar |
| 15 a 18 | `Meadow` en grande sobre la frase | Nada escrito |
| 21 | La bestia, `Easy` y el botón `Capture` | Mantener la tecla 2 s |
| 25 | La bestia en brazos: **lo primero divertido** | `Carry it home before it wakes!` |
| 25 a 44 | La barra baja del 100 al 35 % | Volver a casa |
| 45 | Primera entrega: confeti y `+1/s` 1,6 s | `Step on the gold plate!` |

La frase deja claro qué hacer desde el segundo 21, cuando la bestia está delante; las flechas, desde el 5. El camino a la primera bestia
midió entre 210 y 260 studs en las cuatro partidas en que se midió: de 13 a 16 s andando.

## Evidencia

- Jugado en Studio el 2026-12-25, en PC y en Galaxy A06 simulado (800 × 360). En PC, hasta la entrega, antes y después. En el teléfono, el
  arreglo llega con la bestia hasta la plaza, delante de su parcela; la entrega con el dedo no se vio.
- En el hueco tras el puesto de (-124, -59), las flechas salen entre los dos puestos y se llega al prado siguiéndolas.
- En 34 de 43 puntos de esa franja no había camino con 2,5 studs; con 1, en ninguno falta. Buscarlo costaba unos 45 ms fuera de Roblox y
  se repetía cada segundo; ahora se busca una vez.
- Lámina: `D:\desa-studio-trabajo\tanda1\galeria\primer-minuto.png`. Informe: `D:\desa-studio-trabajo\tanda1\informes\t6.md`.

## Qué falta

- Medir la carga en un teléfono de verdad y con su red: en Studio las piezas ya estaban guardadas.
- Las propuestas grandes, en el informe. Las tres primeras: fiesta en la primera entrega, portada mientras carga y la primera bestia más
  cerca.
