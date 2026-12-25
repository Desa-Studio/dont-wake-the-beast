# 008 · T9 Iconos de los botones

## Qué se quería

Cambiar los iconos de `Shop`, `Index` y `Sprint`, hoy blancos y planos, por dibujos con volumen, textura y vida. Dos ideas distintas por icono,
comparadas con las de hoy en su botón, para que elija el usuario. **Es aspecto: no se une ni se sube nada hasta que lo vea.**

## Qué hay

La lámina: `D:\desa-studio-trabajo\tanda1\galeria\iconos-botones.png`. Los dibujos, en SVG, en `assets/ui/vector/`.

| Botón | Hoy | Opción 1 | Opción 2 |
|---|---|---|---|
| `Shop` | Bolsa plana | `shop-1`: un puesto del mercado de la plaza | `shop-2`: una bolsa con una moneda y un regalo |
| `Index` | Libro plano | `index-1`: un álbum con una bestia dormida en la tapa | `index-2`: una carta con una bestia y otra con `?` |
| `Sprint` | Rayo plano | `sprint-1`: la zapatilla de conejo del protagonista | `sprint-2`: un rayo grueso, con sus cantos |

**Recomendación:** el puesto, el álbum y el rayo: son los que se entendieron con más seguridad (abajo).

## Comprobado

- **Tamaños de verdad**, calculados con `Theme` y `App`: en PC, `Shop` e `Index` miden 45 px y `Sprint`, 55, en una ventana de 1.218 × 791; en un teléfono de
  667 × 375, 32 y 35 px. La lámina los enseña así, sobre césped y nieve, y además a 64 y a 32 px.
- **El botón de la lámina es una réplica** hecha con las medidas y colores de `Button`, `Face`, `Glyph` y `KeyHint`. Puesta junto a una captura real del
  juego coincide en tamaño, colores y sitio. Los iconos nuevos **no se han visto dentro de Studio**.
- **Dos personas ajenas** (subagentes sin contexto, haciendo de niño de 10 años) dijeron qué hace cada botón sin ver su palabra. En la segunda vuelta, ya
  corregidos, acertaron los seis. Seguridad, de 0 a 10: puesto 9, rayo 9, álbum 8, bolsa 8, zapatilla 8, cartas 6.
- **La bolsa de hoy se leyó como un candado**: «algo bloqueado o VIP», 5 de 10.
- Después de esa vuelta cambiaron tres cosas que nadie ha vuelto a juzgar: el marco de la carta, que parecía un móvil; el fondo del puesto; y el morro de la bestia.

## Decisiones

- **T9-D01 · El dibujo es código** (`make.py`), sin programas nuevos: escribe el SVG, y Edge, que viene con Windows, lo convierte en imagen (`measure.py`).
- **T9-D02 · Lo importante va fuera de la esquina superior izquierda:** en PC la tapa la tecla del botón. Por eso el `?` de las cartas está a la derecha.
- **T9-D03 · `Sprint` sirve en azul y en naranja,** porque el botón cambia de color al pulsarlo.
- **T9-D04 · La zapatilla va vacía:** con la pierna del pijama parecía la chistera de un mago.
- **T9-D05 · Nada copiado.** Un juego de referencia usa para su índice un libro rojo con una huella, y otro, una zapatilla azul para la velocidad: el nuestro es
  amarillo con una de nuestras bestias, y la zapatilla, la del protagonista de la página.

## Qué falta

1. Que el usuario elija; puede mezclar opciones.
2. Subir las tres imágenes a Roblox, a 256 × 256, y poner sus identificadores en `src/client/UI/Assets.luau`. Son tres líneas.
3. Verlos en Studio, también en la cabecera de las ventanas, que usa los mismos iconos más grandes.
4. Quedarían dos estilos en la misma pantalla: `More`, `Calm`, la huella y los demás siguen blancos y planos. Si gustan, conviene dibujar el resto igual.

## Cómo se rehacen

```powershell
py -X utf8 assets/ui/vector/make.py
```
