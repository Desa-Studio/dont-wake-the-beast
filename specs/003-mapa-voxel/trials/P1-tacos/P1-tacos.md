# Ensayo P1 · Tacos sobre una pieza y sobre el suelo

Tarea R003-T002. Estado: **hecho el 2026-12-22. Las cinco respuestas son «sí».**

## Cómo se hacen las piezas

```powershell
py specs/003-mapa-voxel/trials/P1-tacos/pieces.py <carpeta de salida>
```

`pieces.py` crea un roble y un tejado con cubos de 1 stud, une las caras del mismo color y plano, y
`bpy_pieces.py` los exporta desde Blender. Los tacos van solo en las caras de arriba; las demás apuntan
a un punto liso de la textura. La textura es propia: 8 × 8 tacos en 512 píxeles.

| Roble de 22 × 28 × 21 studs, 2.497 cubos | Triángulos |
|---|---|
| Un tono al azar por cubo | 2.106 |
| Tonos al azar en bloques de 3 | 1.742 |
| Tonos por altura (el elegido) | 1.572 |

El tejado son 120 triángulos. El volumen con signo de cada malla es igual a sus cubos: está cerrada y sus
caras miran hacia fuera.

## La subida

Con la skill `rbx-import-asset`, en «DWTB Creature Lab» y a nombre del grupo `592844336`, con el permiso
del usuario (D24). Una subida, aprobada por la moderación en menos de 10 s.

| Recurso | Identificador |
|---|---|
| Modelo | `114663748061351` |
| Malla del roble | `80941544135458` |
| Malla del tejado | `108656408454694` |
| Textura de tacos | `124088243012343` |

Las piezas llegaron con su tamaño exacto: una unidad del archivo es un stud.

## Preguntas

| Pregunta | Respuesta |
|---|---|
| 1. ¿Los tacos se repiten bien con UV mayores que 1? | **Sí,** sin estirarse ([captura](tejados-y-suelos.jpg)) |
| 2. ¿Se alinean con los del suelo, también girada? | **Sí,** con la pieza girada 90° ([captura](roble-girado.jpg)). Una pieza de lado impar lleva su centro a medio stud |
| 3. ¿Qué forma de suelo conserva el color y se ve igual? | **`MaterialVariant`** con `StudsPerTile = 8` y la textura en `ColorMap`: el color del bloque tiñe los tacos. `Texture` tapa el color del bloque de blanco |
| 4. ¿El tejado cambia de color y conserva sus tacos? | **Sí,** con `SurfaceAppearance` (`ColorMap` = la textura) y su `Color`. Tarda un momento en cargar y mientras se ve gris |
| 5. ¿Cabe en 4.000 triángulos y las copias comparten llamadas de dibujo? | **Sí:** 1.572 triángulos, y las 98 copias que entraban en pantalla, de 120, se dibujaron en **una** llamada ([captura](120-robles.jpg)) |

Coste de esas 98 copias, 154.056 triángulos, en el PC de desarrollo con otros programas abiertos: el
fotograma pasó de 7,9 a 9,4 ms. No dice nada del teléfono.

## Qué cambia en el plan

- R003-T013 usa un `MaterialVariant` para el suelo. `MaterialVariant` pinta también los lados del bloque.
- R003-T015 tiñe los tejados de cada dueño con `SurfaceAppearance.Color`.
- El generador colorea por altura o por zonas, no por cubo al azar: une más caras.
- Lo que cuenta es el número de modelos distintos y de triángulos; repetir una pieza sale casi gratis en
  llamadas de dibujo.

El laboratorio quedó como estaba. Las capturas llevan encima botones de una copia vieja del juego que
hay en ese lugar.
