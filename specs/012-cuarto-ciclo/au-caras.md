# AU · Tu personaje pone caras

En el vídeo de la página el protagonista se asusta, se alegra y se duerme. En el juego nadie cambia la cara.

**Decisión (2026-12-25): no se hace.** Funciona, pero jugando no se ve. No se escribió código del juego.

## Diseño, antes de tocar código

1. **Tres caras, ni una más:** susto (sale la mamá, o la bestia que llevas va a despertar), alegría (entregas) y sueño (parado de noche).
2. **Cada cliente las dibuja** en los jugadores cercanos, con lo que ya sabe de ellos. Nada nuevo por la red.
3. **Solo en cabezas con `FaceControls`.** Desde marzo de 2026 son casi todas: Roblox convirtió las clásicas. En las demás, nada cambia.
4. **Quien pidió la cara quieta la conserva.** Roblox deja apagar la animación de la cara desde el editor de avatar, y el juego lo lee en
   `HumanoidDescription.StaticFacialAnimation`. Esa elección manda.
5. **En `Low` y con menos movimiento,** ninguna cara.

| Descartado | Por qué |
|---|---|
| Cambiar el `mood` del script `Animate` | Pide una animación subida por cada cara, y Roblox la mezcla con la suya cuando quiere |
| Un emoticono sobre la cabeza | Es otra cosa: más carteles en pantalla, justo lo que el usuario pidió quitar |
| Pegar una cara dibujada encima | Rompe la cara que el jugador eligió |

## Cuándo no se hace

Se mide antes de escribir el código, en un teléfono simulado y a la distancia de juego. Se hace solo si se cumplen las dos:

- Quien mira distingue las tres caras entre sí y de la normal, sin ampliar la foto.
- La cara se ve en el momento en que ocurre, con la cámara donde la tiene el jugador. De espaldas no cuenta.

## Qué se midió

En Studio, con cuatro avatares con `FaceControls`, escribiendo las caras desde el cliente. Lámina: `autonomo/galeria/au-caras.png`.

| Criterio | Resultado |
|---|---|
| Se distinguen sin ampliar | **A medias, y solo de frente.** La sonrisa se lee; el susto es una mancha en la boca; el sueño casi es la cara normal. Con barba o gafas, ninguna |
| Se ve cuando ocurre | **No.** La cámara va detrás: huyendo de la mamá, cargando y entregando se ve la nuca. Parado de noche, también, salvo que gire la cámara |

- La cámara de juego está a 12,1 studs de la cabeza. En un iPhone 7, la cabeza mide 27 puntos de 374: unos 4 mm.
- El susto del propio jugador ya se cuenta con el cuerpo: `Poses` lo hace saltar (`fright`), y eso sí se ve de espaldas.
- Los demás jugadores a veces sí quedan de frente, pero suelen estar más lejos, y las caras que mejor se leen son las que menos importan.

**Lo aprendido de Roblox, por si vuelve:** desde el cliente se escribe `FaceControls` en cada `PreRender` y la animación de la cara no lo pisa. De los
cinco avatares R15 que se cargaron, los cinco lo traían; el R6, no.

## Lo único que sí se vería

Una sonrisa en el plano final del primer renacimiento (AL): la cámara está de frente, a 9 studs, y es la foto que el jugador puede querer guardar.
Es una sola cara en un solo sitio, respetando `StaticFacialAnimation`. Queda propuesta, sin hacer.
