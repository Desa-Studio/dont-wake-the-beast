# 010 · P La cama de los sueños, la parte del corral

Rama `p1-corral`. Fichas H25 y H30. Las reglas, el guardado y la ventana son de J3; esto es la cama y lo que se ve en ella.

## Qué se quería

Que en cada corral haya una sola cama, mullida y reconocible desde fuera, donde duerma una bestia con lo que le falta escrito encima, y que
despertar crecida merezca su momento.

## Cómo es

- Una cama de bloques con tacos, morada y crema, con una luna encendida sobre el cabecero y la manta del color de la parcela.
- Está detrás de la valla del fondo, en el talud, y se ve por encima. No quita huecos, no tapa la placa y nadie llega a ella: no hay rincones.
- Vacía, la manta está abierta y la tuya dice `Tuck a beast in!`. Con alguien, la manta lo tapa hasta los hombros, salen tres «Z» y el cartel cuenta.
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
| P-D05 | El cartel se lee a 60 % de tamaño, el tuyo desde 90 studs y los demás desde 70 | Desde la puerta de tu corral ya sabes lo que falta | `OwnSignStuds` y `SignStuds` |
| P-D06 | Con pocos efectos, o si se pidió menos movimiento, no hay escena: la bestia aparece en el corral | Como al renacer (P1 de la 007) | `greet` en `BedView` |

## Evidencia

- Pruebas: cama vacía, dormida, en pie y su despertar; el relevo con el corral, fotograma a fotograma; que las 25 especies, también `BIG`, quepan; que
  la cama no cruce la valla (`BedRules.spec`, `BedView.spec`).
- Studio en PC, con los seis aspectos de corral, escribiendo los atributos a mano: dormir, despertar y salir al corral. Empujando y saltando hacia la
  cama desde dentro, la valla te para y se vuelve andando.
- En iPhone 7 simulado, mirada con su cartel. No medido el coste en un teléfono de verdad: es una cama de unos 30 bloques por parcela.
- Revisión con contexto limpio: nada bloqueante. Corregido: la bestia desaparecía un cuarto de segundo al aterrizar; otra que llegara entonces salía
  también de la cama; la tuya se quedaba flotando de lejos; y ahora se dibuja una por vistazo al entrar.
- Imagen: `D:\desa-studio-trabajo\autonomo\galeria\p-cama.png`.

## Qué queda

- Verla con las reglas y la ventana de J3 puestas.
- En el corral de madera nueva (renacimientos 1 y 2), dos banderines tapan a ratos la luna y las «Z». A la bestia, no.
- En el teléfono, durante el tutorial, el cartel puede quedar pegado al mensaje de arriba según la cámara.
