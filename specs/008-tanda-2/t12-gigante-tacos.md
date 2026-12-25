# 008 · T12 Un Gigante con tacos en relieve

## Qué se quería

Saber si el Toro de `Meadow`, con tacos en relieve, se parece más a nuestro mundo o solo hace ruido. Dos versiones:
**A**, en todas las caras que miran arriba; **B**, solo en lomo y cabeza. Lo decide el usuario por lo que ve.

## Lo que ya había

El Toro no es liso: desde que se hizo lleva **un taco pintado en cada cubo** que mira arriba (`mapgen/stud.py`, decisión D25
de la spec 003), del mismo tamaño que los del suelo. Lo que se prueba es darles volumen.

## Qué se hizo

- Una prueba en un Studio local, con la malla del juego y encima una caja de 0,5 × 0,2 × 0,5 studs en cada taco, hecha
  allí mismo con `EditableMesh`. **Nada subido y nada cambiado en `src/`.** En B, el resto conserva los tacos pintados.
- Bajo los ojos no hay tacos: atravesaban el ojo abierto. Son 265.
- Capturas iguales de las tres en `High` y en `Low`, con el Toro quieto y a la misma hora:
  `D:\desa-studio-trabajo\tanda1\galeria\gigante-tacos.png`. Los guiones, en `D:\desa-studio-trabajo\tanda1\g1\tacos\`.

## Qué se ve

- Desde la salida de la plaza, de cerca y con los ojos abiertos no se distinguen, ni en `High` ni en `Low`.
- Pegado a la pata se nota, y **al revés de lo esperado**: el taco en relieve se ve menos que el pintado. El pintado lleva
  un borde oscuro, como los del suelo; el de relieve es del color de su cubo y lo tapa.

## Lo que cuesta

Medido con `Stats` en la misma toma; la diferencia sale igual en las tres distancias y en `High` y `Low`.

| | Hoy | A | B |
|---|---|---|---|
| Triángulos del Toro | 19.758 | 88.298 (+68.540) | 75.258 (+55.500) |
| Llamadas de dibujo | 1 | 5 | 4 |
| Mallas que subir | ninguna | 4 nuevas | 3 nuevas |

En los seis gigantes, A pasaría de unos 101.000 triángulos a unos 510.000. El techo es 20.000 por gigante y 250.000 a la vista (D26).

**Con un mapa de relieve, sin triángulos,** que es lo que hace `roblox-studded-textures`: la malla de hoy no lo admite. Al
ponerle un `SurfaceAppearance` pierde los colores de sus vértices y el Toro sale blanco; pasa igual con uno ya subido
(`PieceTint`). Pediría rehacer las mallas con el color en la textura y volver a subirlas.

## Decisiones

- **T12-D01 · Se recomienda dejarlo como está.** A y B cuestan cuatro veces más y no se ven, o se ven menos. Pendiente del usuario.
- **T12-D02 · Si se quisiera notar más el taco,** lo barato es oscurecer su borde en la textura: una imagen, ni un
  triángulo más. Cambiaría todas las piezas del mapa, que la comparten. No se ha probado.

## Qué falta

- Que el usuario mire la lámina y decida.
- Sin medir: fotogramas por segundo y teléfonos.
