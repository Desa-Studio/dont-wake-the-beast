# Ensayo P4 · Uniones, caras planas y color sin textura

Prueba P4 de la [spec 002](../../spec.md), versión 3: tarea R002-T035 del
[plan](../../plan-low-poly.md), pedida por la decisión D115 de [decisions.md](../../decisions.md).
Es una prueba de usar y tirar: contesta a tres preguntas antes de reconstruir el generador (D110).

## Estado

**Hecha el 2026-12-19. Las tres respuestas son «sí».**

| Pregunta | Respuesta |
|---|---|
| 1. ¿Se ve limpia la unión entre piezas en reposo y al girar? | **Sí.** Sin huecos ni cortes planos, a 12 y a 40 studs y de cerca |
| 2. ¿Roblox respeta las caras planas y el color de los vértices sin textura? | **Sí.** Cada triángulo se ilumina con un solo tono y el color es el de la paleta |
| 3. ¿Cuánto tarda la reducción de las cuatro piezas? | **0,64 s** las cuatro; 3,3 s la llamada entera a Blender |

Lo que la prueba no cubre está en [Lo que no se probó](#lo-que-no-se-probó).

## Lo que se construyó

[pieces.py](pieces.py), sobre `styles_build.py`, `lowpoly_proposals.py` y `horn_options.py` de esta
carpeta. Se corre desde `creatures/`:

```
py ../specs/002-generador-de-criaturas/trials/P4-low-poly/pieces.py meadow_rare out/p4
```

> **Nota del 2026-12-19, tras R002-T040.** `pieces.py` y los demás guiones de exploración de esta
> carpeta ya no corren: `horn_options.py`, `lowpoly_levels.py`, `lowpoly_proposals.py` y
> `styles_build.py` importan `gen.stud`, la textura de taco, que se borró del generador, y
> `pieces.py` se apoya en ellos. Se quedan como están, de referencia de lo que el usuario eligió.

Hace lo que D110 describe, con los valores del plan:

1. Esculpe la Snorehorn de la silueta C con el cuerno de ariete (`h2`) en una rejilla de celdas de
   0,05 studs (90 × 100 × 144 celdas, 183.634 llenas), la misma de las láminas elegidas.
2. Reparte las celdas entre huesos con `gen/bones.py` (`assign` y `_hidden`). Cada pieza lleva las
   celdas de su hueso más las ocultas a `joint` studs o menos de su pivote; las que brillan no
   entran en la bola de otra pieza.
3. Saca de cada pieza una malla cerrada: una cara por cada cara de celda que da fuera de la pieza.
   Solo se mueven los vértices que tocan una cara de la piel de la criatura y están a 1,75 celdas o
   menos de la superficie lisa: 4 pasadas de `p -= f·∇f / |∇f|²`, con el paso recortado a 0,8
   celdas. Los vértices del corte interior se quedan en la rejilla.
4. Dentro de Blender 5.2.3 (`--factory-startup`, sin interfaz): modificador Smooth (factor 0,5,
   4 repeticiones), Decimate en modo COLLAPSE con `ratio = techo / triángulos` y Triangulate.
   Cada triángulo sale con sus tres vértices y un solo color, el de la paleta más cercano al de su
   primera esquina.
5. Exporta un `.glb` con el color en los vértices, guardado sin gamma, sin imagen ni UV, ya girado
   media vuelta alrededor del eje vertical (ensayo [P2](../P2-camino-a-roblox.md)).

| Pieza | Celdas | De ellas, de la bola | Triángulos antes | Techo | Triángulos después | Reducción |
|---|---|---|---|---|---|---|
| `Body` | 118.722 | 0 (es la raíz) | 54.724 | 1.400 | 1.390 | 0,48 s |
| `Head` | 17.310 | 3.472 (`joint` 0,66) | 15.492 | 500 | 494 | 0,09 s |
| `LegFL` | 12.201 | 134 (`joint` 0,52) | 9.428 | 250 | 250 | 0,05 s |
| `Horn` | 5.140 | 0 (brilla) | 5.064 | 150 | 149 | 0,02 s |
| **Total** | | | 84.708 | 2.300 | **2.283** | **0,64 s** |

La bola de la pata tiene pocas celdas ajenas porque el hombro entero ya es de la pata en la ficha:
la articulación redonda la forman casi solo sus propias celdas.

### El `.glb`, leído de vuelta antes de subirlo

236.484 bytes. Cuatro mallas, una primitiva cada una, atributos `POSITION`, `NORMAL` y `COLOR_0`;
ninguna imagen ni textura; un material sin color base propio.

| Malla | Vértices | Triángulos | Vértices compartidos | Normal de vértice · normal de su cara (mínimo) | Colores |
|---|---|---|---|---|---|
| `Body` | 4.170 | 1.390 | 0 | 1,00000 | hide, belly, dark |
| `Head` | 1.482 | 494 | 0 | 1,00000 | hide, dark, tusk |
| `LegFL` | 750 | 250 | 0 | 1,00000 | hide, belly, dark |
| `Horn` | 447 | 149 | 0 | 1,00000 | horn |

- Tres vértices por triángulo en las cuatro, y cada triángulo de un solo color.
- Los colores guardados son los bytes exactos de la paleta: (107, 86, 69), (74, 61, 51),
  (38, 33, 32), (216, 205, 180) y (240, 138, 44).
- El volumen firmado de cada malla es positivo: las caras miran hacia fuera.
- La caja de cada pieza reducida queda a menos de 0,04 studs (0,73 celdas) de la de su malla sin
  reducir.

## La subida y la llegada a Studio

Con la skill `rbx-import-asset` del MCP de Studio, en «DWTB Creature Lab» (universo
`10787202801`, lugar `78915383306116`), abierto en modo edición y cerrado sin guardar.

| Paso | Qué pasó |
|---|---|
| Permisos | `asset:read` y `asset:write` concedidos; carpeta de subida aprobada |
| Subida | **Una sola**, con `creator.groupId = 592844336`. Aceptada (200) |
| Moderación | `Approved` en menos de 15 s |
| Modelo | recurso **`100701867840467`** («P4 low poly pieces») |

Mallas que creó la importación:

| Pieza | `MeshId` |
|---|---|
| `Body` | `rbxassetid://127012004805700` |
| `Head` | `rbxassetid://71255794271156` |
| `LegFL` | `rbxassetid://132516906724454` |
| `Horn` | `rbxassetid://72909946744978` |

Lo comprobado al insertarlo:

- Llegan las cuatro piezas, cada una en su `<Nombre>_Node`, como paquete.
- `TextureID` vacío y sin `SurfaceAppearance` en las cuatro: no se creó ninguna imagen.
- Una unidad del archivo es un stud: el tamaño de cada `MeshPart` es el de su malla en el `.glb`.
- Cada pieza queda, respecto al cuerpo, donde la pone la rejilla (a menos de 0,0002 studs), con la
  cabeza en −z y la pata `LegFL` en −x: el frente es `LookVector`.
- Llegan sin anclar, en `Plastic` y con `Color` gris. Para las capturas: ancladas, `SmoothPlastic`,
  `Color` blanco, `TextureID` vacío.

El modelo, el suelo de prueba y las muestras de color se borraron del lugar antes de cerrarlo, y
la iluminación quedó como estaba.

## 1 · ¿Se ve limpia la unión entre piezas? Sí

Cada pieza se giró sobre el pivote de su hueso en la ficha (`Head` en (0, 2,6, −2,0), `LegFL` en
(−0,74, 1,95, −1,0)), con `CFrame.Angles`, como hará el cliente. El cuerno gira con la cabeza.

| Postura | Captura |
|---|---|
| En reposo | ![reposo](p4-reposo.png) |
| Pata 38° hacia delante | ![pata delante](p4-pata-delante.png) |
| Pata 38° hacia atrás | ![pata atrás](p4-pata-atras.png) |
| Cabeza 48° hacia abajo y 14° a un lado | ![cabeza](p4-cabeza.png) |
| Las uniones de cerca, desde donde más se abren | ![detalle](p4-uniones-detalle.png) |
| Con el suelo en magenta | ![sin huecos](p4-sin-huecos.png) |

Lo que se ve:

- **En reposo** la costura entre piezas no se distingue de cualquier otra arista entre caras: el
  borde del hombro y el del cuello son un cambio de plano más.
- **Al girar la pata**, el hombro gira entero como una masa redonda y lo que asoma detrás es piel
  del cuerpo. No aparece un corte plano ni un escalón de rejilla.
- **Al bajar la cabeza**, la nuca y la garganta se pliegan dentro del cuello. Las láminas claras
  que se ven en el pliegue son caras iluminadas por el sol, no fondo.
- **Ningún hueco.** Con el suelo en magenta, ninguna captura deja ver magenta ni cielo a través de
  una unión.
- **A 40 studs** la unión no se distingue en ninguna postura.

Por qué no puede haber huecos: cada pieza es una superficie cerrada, también por el corte, así que
desde fuera siempre se ve una cara de alguna pieza. Lo que la prueba tenía que decidir es si esa
cara se ve bien, y se ve como piel.

## 2 · ¿Respeta Roblox las caras planas y el color sin textura? Sí

- **Caras planas.** En todas las capturas cada triángulo tiene un solo tono y las aristas son
  duras; Roblox no alisa las normales del archivo.
- **Color.** Con luz plana (`Brightness` 0, `Ambient` blanco), la criatura junto a cinco `Part`
  con el `Color` de cada material de la paleta:

![color](p4-color.png)

| Material | Paleta | Píxel de la `Part` | Píxel de la criatura |
|---|---|---|---|
| hide | (107, 86, 69) | (106, 87, 72) | (106, 87, 72) |
| belly | (74, 61, 51) | (75, 62, 53) | (75, 62, 53) |
| dark | (38, 33, 32) | (38, 33, 30) | (38, 33, 30) |
| tusk | (216, 205, 180) | (221, 209, 183) | (219, 206, 181) |
| horn | (240, 138, 44) | (246, 139, 45) | (246, 139, 45) |

  La malla se ve del mismo color que una `Part` con ese `Color`. La diferencia con la paleta es la
  misma en las dos (el lugar tiene `ColorGrading` y `Bloom`, y la captura es un JPEG); la del
  colmillo, de 2 a 3 niveles, es de una muestra de pocos píxeles.
- **Sin textura.** `TextureID` vacío, sin `SurfaceAppearance`, y `Color` blanco no cambia el color
  de los vértices, como midió P2.

## 3 · ¿Cuánto tarda la reducción? 0,64 s

Medido dentro de Blender 5.2.3 LTS, en el PC de desarrollo, en dos corridas (0,65 s y 0,64 s):
Smooth, Decimate y Triangulate de las cuatro piezas, de 84.708 a 2.283 triángulos. Una sola pasada
de Decimate bastó en las cuatro.

| Qué | Tiempo |
|---|---|
| Reducción de las cuatro piezas | 0,64 s |
| La llamada entera a Blender (arrancar, leer, reducir, exportar) | 3,3 s y 4,2 s |
| Esculpir la rejilla de 0,05 studs, antes de Blender | 13,3 s |
| `pieces.py` de principio a fin | 22 s |

La reducción no es lo que hace lento a `check`: lo es esculpir la rejilla fina.

## Hallazgos para las tareas siguientes

- **Una malla sin reducir no siempre es «cada arista, dos caras».** Donde dos celdas de la pieza se
  tocan solo por una arista, esa arista la comparten cuatro caras: 37 aristas en `Body`, 32 en
  `Head`, 1 en `LegFL` y 2 en `Horn`. La prueba `test_a_shell_is_closed` de R002-T037 tiene que
  contar con ello (pares, no exactamente dos).
- **Decimate deja algún triángulo suelto en forma de aleta**, pegado por dos aristas y con la
  tercera libre: 10 en `Body`, 6 en `Head`, 1 en `Horn`, ninguno en `LegFL`. Miden de 0,01 a
  0,05 studs de ancho y no abren la superficie: quitándolos, cada arista la comparten dos o cuatro
  caras. No se ven en las capturas. Su origen probable son esas aristas de cuatro caras; no se
  comprobó.
- **Decimate se queda algo por debajo del techo** (1.390 de 1.400, 494 de 500, 149 de 150).
- El color guardado como atributo de tipo byte en Blender se desvía un nivel en algún canal
  ((216, 206, 181) en vez de (216, 205, 180)); guardado como flotante llega exacto.

## Lo que no se probó

- **Las demás piezas.** Solo una pata delantera y la cabeza. Las patas traseras, la cola y los ojos
  no se subieron: en las capturas el cuerpo enseña, donde faltan, su propia superficie de corte, y
  la cabeza, las cuencas vacías.
- **Giros mayores.** 38° en la pata y 48° + 14° en la cabeza; el máximo de una ficha es 75°.
- **En movimiento y en un teléfono.** Capturas fijas en modo edición, en el PC, con el visor de
  Studio a 775 × 682.
- **La postura de dormir entera** y las mallas lejanas.
