# Ensayo P1 · Tacos sobre una pieza y sobre el suelo

Tarea R003-T002. Estado: **a medias.** Las piezas están hechas; falta subirlas a Roblox, que espera el
permiso del usuario, y contestar las preguntas 1 a 4 y la segunda mitad de la 5.

## Cómo se hacen las piezas

```powershell
py specs/003-mapa-voxel/trials/P1-tacos/pieces.py <carpeta de salida>
```

`pieces.py` crea un roble y un tejado con cubos de 1 stud, une las caras del mismo color y plano, y
`bpy_pieces.py` los exporta desde Blender. Los tacos van solo en las caras de arriba; las demás apuntan
a un punto liso de la textura. La textura es propia: 8 × 8 tacos en 512 píxeles.

## Lo medido el 2026-12-22, sin Roblox

| Roble de 22 × 28 × 21 studs, 2.497 cubos | Triángulos |
|---|---|
| Un tono al azar por cubo | 2.106 |
| Tonos al azar en bloques de 3 | 1.742 |
| Tonos por altura (el elegido) | 1.572 |

- Los tres caben en el techo de 4.000. El tejado son 120 triángulos.
- El volumen con signo de cada malla es igual a sus cubos: está cerrada y sus caras miran hacia fuera.
- El `.glb` pesa 147 KB y lleva posición, normal, UV, color de vértice y una imagen.

## Preguntas

| Pregunta | Respuesta |
|---|---|
| 1. ¿Los tacos se repiten bien con UV mayores que 1? | Pendiente de Roblox |
| 2. ¿Se alinean con los del suelo, también girada? | Pendiente de Roblox |
| 3. ¿Qué forma de suelo conserva el color y se ve igual? | Pendiente de Roblox |
| 4. ¿El tejado cambia de color y conserva sus tacos? | Pendiente de Roblox |
| 5. ¿Cabe en 4.000 triángulos y 120 copias comparten llamadas de dibujo? | Lo primero, sí; lo segundo, pendiente |
