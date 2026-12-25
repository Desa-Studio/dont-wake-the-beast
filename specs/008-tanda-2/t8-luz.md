# 008 · T8 Luz de día para caras lisas

El usuario eligió las bestias lisas, sin textura: el volumen lo tiene que dar la luz.

## Qué se quería

La cara al sol, de 1,5 a 2,5 veces más clara que la de sombra, y la sombra con color, no gris. Son reglas a ojo de LihFolk Vault V2 (CC BY 4.0), notas
[«Lighting Untextured Art in Roblox»](https://github.com/lihfolk-cy/v2-vault/blob/HEAD/LihFolk%20Vault%20V2/54%20Untextured%20Stylised%20Modelling/Lighting%20Untextured%20Art%20in%20Roblox.md)
y «Colour Scripts and Value Structure for Untextured Art», de la misma carpeta.

## Qué se midió

Un cubo blanco y otro gris medio de `SmoothPlastic` en cada sitio, en Studio, con el juego en Play. Se compara lo claro que se ve cada cara en la pantalla.

| Sitio | Sol / sombra, blanco: antes → A | Gris medio: antes → A | Color de la sombra (saturación): antes → A |
|---|---|---|---|
| Plaza | 1,48 → 1,55 | 2,09 → 2,30 | 0,16 → 0,29, azul |
| `Meadow` | 1,47 → 1,57 | 2,15 → 2,39 | 0,14 → 0,30, azul |
| `Swamp` | 1,57 → 1,58 | 2,26 → 2,46 | 0,30 → 0,30, de verde a turquesa |
| `Canyon` | 1,72 → 1,62 | 2,79 → 2,65 | 0,14 → 0,23, de gris rosado a violeta |
| `Frost` | 1,58 → 1,67 | 2,04 → 2,34 (cara de arriba) | 0,36 → 0,39, azul |
| `Volcano` | 1,44 → 1,65 | 2,05 → 2,61 | 0,24 → 0,33, de rojo a magenta |

- La proporción ya estaba casi en el rango. Lo que faltaba era color: sombra casi gris en la plaza, `Meadow` y `Canyon`, y un sol neutro en todas partes.
- `Shift` (`ColorShift_Top`) por debajo de 0,1 no se nota; hace falta 0,2 o más.
- Nada quemado: 0 % de la imagen con los tres canales por encima de 250, en `High` y en `Low`.
- En `Low` no hay sombras en el suelo, pero la proporción y el color de las caras son los mismos.
- Antes de Studio, sobre capturas viejas y a ojo de zona: entre 1,2 y 1,7. Mezclan materiales y bruma; valen solo como primera pista.

## Decisiones

- **T8-D01 · Opción A en la rama:** sol más cálido y algo más fuerte, sombra con color. Solo cambian `Brightness`, `Ambient`, `OutdoorAmbient` y `Shift` de las
  cinco filas de `Config/Ambience` y de la plaza (`default.project.json`, que cambia los números de D115). Deshacerla: revertir el commit.
- **T8-D02 · La hora no se toca** (D60): el sol está entre 31 y 50 grados, donde lo piden las notas.
- **T8-D03 · Nada global.** `EnvironmentDiffuseScale`, `LightingStyle` y la exposición también cambiarían la noche y la Luna Dorada.
- **T8-D04 · La noche, su aviso, la Luna Dorada, el Gigante, el presagio y los cinco climas conservan sus números.** `Sneezed`, `Shower` y `Ashfall` heredaban
  parte de la luz del día: ahora la llevan escrita. Lo vigila `tests/shared/Config/Ambience.spec.luau`. Mientras una de esas luces entra, sale o cubre
  solo una parte (el Gigante, el 65 o el 75 %), el resto es el día nuevo.
- **T8-D05 · `BiomeLooks` no se toca:** solo tiene los bordes de los baches y las piezas de los obstáculos.
- **Opción B, para que elija el usuario:** los números de A con `Brightness` × 1,55, `Ambient` y `OutdoorAmbient` × 1,14 y `Shift` × 1,15. Las bestias se ven bastante
  más claras y no se quema nada, pero la proporción baja (de 1,49 a 1,59) y los suelos claros de la plaza y de `Frost` palidecen.

## Qué falta

- Que el usuario elija entre lo de hoy, A y B: `galeria/luz-antes-despues.png` y `luz-antes-despues-low.png`. Hasta entonces no se une.
- Un teléfono de verdad, y ver en movimiento un clima y al Gigante sobre el día nuevo. Los climas se miraron con su luz puesta a mano y sin partículas.
- Las bestias son oscuras por ficha, y las fichas no se tocan: a contraluz siguen leyéndose sobre todo por la silueta.
