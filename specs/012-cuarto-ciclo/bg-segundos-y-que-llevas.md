# BG · La barra habla en segundos, y al coger se dice qué llevas

Salen de jugar a «Put Animal to Sleep». Solo pantalla.

## Decisiones

- **BG-D01 · Con 10 segundos o menos, la barra dice `Wakes in 7s` en vez de `Sleep 14%`.** Unas bestias pierden cuatro veces más por segundo que otras:
  el mismo tanto por ciento son 20 segundos con una y 4 con otra. La cuenta está en `Rules/WakeRules`, y los segundos, en `Config/Danger`.
- **BG-D02 · Se redondea hacia arriba,** así que el rojo de los 6 segundos empieza cuando la barra dice `6s`. El número solo sube si de verdad hay medio
  segundo más; por menos, se queda.
- **BG-D03 · Habla la que antes despierta,** que no siempre es la de la barra más baja; las demás siguen con su tanto por ciento. En el teléfono, esa se
  ve siempre entera aunque las barras se junten.
- **BG-D04 · Mientras la barra no baja no hay segundos:** durante una calma, de noche y en la entrega. Tampoco para una bestia que no puede despertar: la del
  primer viaje, la que protege el tutorial y la que salvó Second Chance. El servidor lo dice con `isKept`.
- **BG-D05 · Al coger una bestia, segundo y medio encima de ella: su nombre, con el color de su rareza, y lo que dará por segundo.** Delante van su talla
  y su mutación. El número cuenta el Feeder y los pases, así que es el mismo que saldrá al entregarla. En la carreta, solo la última que entra.
- **BG-D06 · De una especie que nunca llevaste a casa solo dice `New!`,** con el color de su rareza: cuál es se descubre en casa.
- **BG-D07 · Va sobre el cuerpo de la bestia, no sobre la cabeza,** donde están la barra, las órdenes y las flechas. Si ahí hay algo de la pantalla, baja,
  y si no cabe, se pone a su izquierda. En un teléfono de 640 × 360, `Calm` queda junto a la bestia: ahí baja.
- **BG-D08 · Si la cámara mira otra cosa, su tiempo espera,** hasta 5 segundos: al coger una `Epic`, primero se ve despertar a la mamá.
