# AU · Tu personaje pone caras

En el vídeo de la página el protagonista se asusta, se alegra y se duerme. En el juego nadie cambia la cara.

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
