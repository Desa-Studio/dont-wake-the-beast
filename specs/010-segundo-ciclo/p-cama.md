# 010 · P La cama de los sueños, la parte del corral

Rama `p1-corral`, con la de J3 unida. Fichas H25 y H30. Las reglas, el guardado y la ventana son de J3; esto es la cama, lo que se ve en ella y lo que
escribe `World/PenShow`.

## Qué se quería

Que en cada corral haya una sola cama, mullida y reconocible desde fuera, donde duerma una bestia con lo que le falta escrito encima, y que
despertar crecida merezca su momento.

## Cómo es

- Una cama de bloques con tacos, morada y crema, con una luna encendida sobre el cabecero y la manta del color de la parcela.
- Está detrás de la valla del fondo, en el talud, y se ve por encima. No quita huecos, no tapa la placa y nadie llega a ella: no hay rincones.
- Vacía, la manta está abierta y la tuya dice `Grow BIG beasts here!`. Con alguien, la manta lo tapa hasta los hombros, salen tres «Z» y el cartel cuenta.
- Al despertar: se levanta, crece, da dos saltos con confeti y salta al corral. Tres segundos. PenView no la enseña en el corral hasta entonces.

## Lo que escribe el servidor

En el modelo `Plot`, igual que las monedas: `NapSpecies`, `NapMutation`, `NapSize` (cómo se acostó), `NapGrown` (cómo despierta; vacío es normal) y
`NapUntil` (la hora, en el reloj compartido). Quitarlos con la hora cumplida da la escena; antes de la hora, vacía la cama sin fiesta.

## Decisiones

| Id | Regla | Motivo | Deshacerla |
|---|---|---|---|
| P-D01 | La cama va fuera de la valla del fondo | Dentro, quitaría sitio a las bestias y haría un rincón. El talud no se usaba y se ve desde la plaza | `At` en `Config/Bed` |
| P-D02 | Bloques del motor, sin malla nueva | Lleva el mismo taco que el resto, toma el color de la parcela y no espera a una subida | — |
| P-D03 | En la cama, cada especie se dibuja al tamaño que la llena: las pequeñas hasta 1,9 veces más grandes, y las enormes encogidas | A su tamaño, las pequeñas no se veían entre la manta y la almohada. El factor es el mismo para `Small`, normal y `BIG`: crecer se nota siempre. Al saltar al corral vuelve a su tamaño | `Most` y `Times` en `Config/Bed` |
| P-D04 | La luna da luz a la cama con bestia y a la tuya | Ese lado está siempre en sombra y las bestias oscuras no se distinguían. Sin sombras, y apagada con pocos efectos | `Lamp` en `Config/Bed` |
| P-D05 | El cartel tuyo se lee desde 90 studs y los demás desde 70. A menos de 42 de la cámara baja al larguero de la cama | Desde la puerta de tu corral ya sabes lo que falta; de cerca, arriba lo tapaba el botón `Claim` | `Sign…` en `Config/Bed` |
| P-D07 | Quien vuelve y su bestia ya había despertado la encuentra de pie en la cama, `Good morning!`, y crece cuando la mira desde menos de 45 studs, o al minuto y medio | El sueño normal es de 8 h: casi todos se perderían la escena. Desde la puerta la caminadora puede tapar la cama (lo vio J3). Es solo de su pantalla; el servidor ya la tiene crecida | `welcome` en `BedView` |
| P-D06 | Con pocos efectos, la escena sale sin confeti, sin la luz de la luna y con las «Z» quietas. Solo quien pidió a Roblox menos movimiento se queda sin ella | Los teléfonos modestos van con pocos efectos: serían muchos los que no la verían nunca | `greet` y `welcome` en `BedView` |
| P-D08 | Tocar tu cama abre `My Pen`; la de otro no hace nada | Es donde se manda a dormir | `TapStuds` en `Config/Bed` |
| P-D09 | Los carteles de todas las camas callan en el tutorial, al entrenar y con una bestia en brazos | Lo vio Q1: el tuyo salía detrás de `Step on the gold plate!` | `isQuiet` en `BedView` |
| P-D10 | La que espera no sale en el corral hasta que la ves, aunque te vayas lejos: el minuto y medio solo corre con la cama dibujada. Si la vendes, la cama se vacía | Salía en los dos sitios, y crecía sola mientras cazabas | `await` en `BedView`, `PenView/Risers` |
| P-D11 | De cerca, el cartel cuelga por el lado de la cámara | De lado lo tapaba la propia cama | `BedRules.signUnder` |
| P-D12 | El aviso es `Meadow Snoozer is BIG!` o `… grew!` | Con `Your … woke up BIG!`, `BIG!` quedaba solo en la segunda línea. En inglés los 25 nombres caben en una; en español y portugués, los largos aún la parten | `Copy/Dreams` |

## Evidencia

- Pruebas: cama vacía, dormida, en pie y su despertar; el relevo con el corral, fotograma a fotograma; que las 25 especies, también `BIG`, quepan; que
  la cama no cruce la valla (`BedRules.spec`, `BedView.spec`).
- Studio en PC, jugado entero con las reglas y la ventana de J3 y un sueño recortado a 45 s: `Grow!` en `My Pen`, la bestia pasa a la cama, el cartel cuenta,
  despierta `BIG` con su aviso y vuelve al corral. Y el regreso tras tres horas: espera de pie, y crece al girarse.
- Los seis aspectos de corral, escribiendo los datos a mano. Empujando y saltando hacia la cama desde dentro, la valla te para.
- En iPhone 7 simulado, solo mirada, con su cartel. No medido el coste en un teléfono de verdad: es una cama de unos 30 bloques por parcela.
- Revisión con contexto limpio: nada bloqueante. Corregido: la bestia desaparecía un cuarto de segundo al aterrizar; otra que llegara entonces salía
  también de la cama; la tuya se quedaba flotando de lejos; y ahora se dibuja una por vistazo al entrar.
- Repaso de la cuarta subida: siete pruebas en rojo antes de corregir (`BedViewBack.spec`, `BedView.spec`). En Studio, en PC: al volver, cuatro en el corral y
  una en la cama; igual a 335 studs durante 100 s y al regresar; vendida desde `My Pen` mientras espera, la cama se vacía; el cartel de la vecina, de
  lado, se lee; y con un jugador nuevo no sale en el primer paso del tutorial. Segunda revisión con contexto limpio: nada bloqueante.
- Imagen: `D:\desa-studio-trabajo\autonomo\galeria\p-cama.png`.

## Qué queda

- En el teléfono, el número de monedas del montón puede tapar una parte del cartel según el ángulo.
- En el corral de madera nueva (renacimientos 1 y 2), dos banderines tapan a ratos la luna y las «Z». A la bestia, no.
