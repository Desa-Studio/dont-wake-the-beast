# 008 · T9 Iconos de la interfaz

## Qué se quería

Cambiar los iconos blancos y planos por dibujos con contorno grueso, dos tonos, brillo y volumen. Empezó con `Shop`, `Index` y `Sprint`, con dos ideas
cada uno. El usuario eligió el 2026-12-25: «Puesto, álbum, rayo. Mi consejo; dibujo igual los demás y los subo privados».

## Qué hay

- **49 iconos**, todos los que se ven en el juego: 26 de la pantalla de juego y 23 de los paneles. Los PNG de 256 × 256 y su tabla, en `assets/ui/iconos/`; los
  vectores y el código que los dibuja, en `assets/ui/vector/`.
- **Para verlos:** `D:\desa-studio-trabajo\tanda1\galeria\iconos-todos.png`, con capturas del juego. `iconos-montaje.png` enseña además cada uno sobre su fondo:
  biomas, tienda entera y avisos. Las dos ideas de los tres primeros, en `iconos-botones.png`; las descartadas (bolsa, cartas y zapatilla) están en
  `c11c1680`.
- **Subidos en privado** al grupo el 2026-12-25; los identificadores, en `src/client/UI/Assets.luau`.
- **Los contadores de monedas y velocidad ya no tiñen su icono**, que antes era blanco.

## Comprobado

- Tamaños de verdad, calculados con `Theme` y `App`: 45 y 55 px en una ventana de 1.218 × 791; 32 y 35 px en un teléfono de 667 × 375. Todos se
  miraron a 64, 46 y 32 px sobre el color de su botón.
- Tres rondas de ojos ajenos (subagentes sin contexto). La bolsa de antes se leía como un candado. De los nueve dudosos, siete se entendieron; `Canyon` parecía
  «tuberías» y `SoftGrip`, un muñeco: los dos se redibujaron, y eso no lo ha vuelto a juzgar nadie.
- La prueba de los contadores falla con el código anterior y pasa con el nuevo. Otra comprueba que todo nombre tiene su imagen y que ninguna se repite.
- **En Studio** (25 de diciembre, 01:13 a 01:18), en PC a 1.218 × 791 y en un iPhone 7 simulado: las 49 imágenes cargan y cada nombre enseña su dibujo. Se
  miraron la pantalla de juego, el viaje con una bestia, la marca `Easy`, los carteles y aros del corral, el menú, la tienda, las mejoras y los ajustes.
- **Sin ver en el juego, en su sitio:** `Risky` y `Too heavy`, la carreta y su reparación, `Energy Drink`, `Second Chance`, la medalla de la noche, el panel de
  biomas y la mitad de abajo de la tienda. Solo se vieron en la galería interna.

## Decisiones

- **T9-D01 · El dibujo es código,** sin programas nuevos: `export.py` escribe el SVG, lo encaja en su cuadro y Edge, que viene con Windows, saca el PNG.
- **T9-D02 · Lo importante va fuera de la esquina superior izquierda:** en PC la tapa la tecla del botón.
- **T9-D03 · Cada icono contrasta con el color de su fondo:** las notas de `Calm` son celestes porque van sobre verde y sobre violeta; la manopla, porque su
  tarjeta es rosa. `Sprint` sirve en azul y en naranja.
- **T9-D04 · Un significado, un dibujo:** se conserva lo que decía cada icono. `Music` lleva un disco para no parecerse a `Calm`.
- **T9-D05 · Nada copiado** de otros juegos.
- **T9-D06 · `Capture` y `Help` se quedan sin dibujo:** ningún botón los usa. Una prueba usa `Capture` como ejemplo de icono sin imagen.
- **T9-D07 · Fuera las figuras de piezas** (`Glyph` y `GlyphFigures`): solo salían en los iconos sin imagen, y ya no queda ninguno en pantalla. Están en `c3eb03ea`.

## Qué falta

1. `docs/lanzamiento.md` aún pide subir los 18 iconos blancos de la tienda: esa línea sobra.
2. Los PNG blancos (`assets/ui/icon-*.png`) y `make-icons.ps1` ya no salen en el juego. Se pueden borrar cuando se quiera.
3. Antes de publicar, comprobar que las imágenes privadas se ven en el juego publicado, y no solo en Studio.

## Cómo se rehacen

```powershell
py -X utf8 assets/ui/vector/export.py
```
