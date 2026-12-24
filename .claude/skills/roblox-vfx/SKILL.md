---
name: roblox-vfx
description: Use when creating, changing or reviewing any visual effect of the game - partículas, estallido, humo, polvo, vaho, lluvia, nieve, clima, columna o haz de luz, rayo, anillo u onda, estrella fugaz, estela, aura de mutación, destello, temblor de cámara, noche o amanecer, ParticleEmitter, Beam, Trail, Highlight, EffectLooks, Bursts, Figures - or when an effect looks flat, washed out, cluttered or invisible from far, at night, on a phone or in Low.
---

# VFX del juego

Un efecto es información con forma: dice **qué** pasó, **dónde** y **cuánto importa**, a un niño con
un teléfono, en menos de un segundo. Primero se decide eso; las partículas vienen después.

- [references/recetas.md](references/recetas.md): columna, rayo, anillo, estrella, aura y noche,
  con tiempos y números. **Si tu efecto se parece a una, empieza por ella.**
- [references/aire-y-suelo.md](references/aire-y-suelo.md): vaho, polvo, ola que cruza el mapa, lluvia, ventisca,
  arena y ceniza.
- [references/codigo.md](references/codigo.md): dónde va cada cosa en nuestro código, qué hace el
  motor que no se espera, texturas y pruebas. Léela antes de escribir Luau.
- [docs/vfx/referencias.md](../../../docs/vfx/referencias.md): de dónde sale todo esto, con vídeos mirados por
  fotogramas y hilos del foro. Para inspirarte en un momento de otro juego.

## 1. La ficha, antes del código

Todo efecto empieza por esta ficha, rellena entera, en la spec o en el informe. Si un campo no se
puede rellenar, el efecto no está pensado todavía.

```markdown
**Efecto:** <nombre>
**El jugador siente / hace después:** <una emoción> / <una acción>
**Cada cuánto pasa en un servidor de 8:** <…>   **Peldaño:** <1 a 4>
**Se ve desde:** <studs> → <px en el teléfono: 268 × studs de tamaño ÷ distancia>
**Cómo se entera quien está lejos:** <señal del servidor con el lugar; no depende del modelo>
**Silueta en gris:** <qué forma se reconoce sin color>
**Claro / cuerpo / oscuro:** <tres colores>

| t (s) | Fase | Capa | Con qué | Números |
|---|---|---|---|---|
| … | Anticipación | | | |
| 0 | Golpe | | | |
| … | Resto | | | |
| … | Salida | | | |

**Texto:** <en inglés, dónde sale, o «ninguno»>   **Momento para el sonido:** <nombre>
**En `Low`:** <lo que queda>   **Con menos movimiento:** <lo que queda>
**Coste en el peor fotograma:** <partículas vivas, piezas, luces, capas grandes>
```

**Peldaño**, según lo raro que es. Si todo grita, nada importa:

| | Pasa | Tiene |
|---|---|---|
| 1 | Todo el rato | 1 capa, sin luz, menos de 0,6 s. Nadie más se entera |
| 2 | Cada pocos minutos (`Golden`) | 2 capas; se ve a 60 studs |
| 3 | Cada 10 minutos, más o menos (`Crystal`) | 3 o 4 capas y algo que se queda; se ve desde la plaza |
| 4 | Una vez por hora (`Shadow`, `Legendary`) | Todo: cielo, golpe, cámara y algo que se queda |

**Dos públicos.** Si a uno le pasa algo y los demás solo lo ven (abrir un bioma, entregar, renacer), son dos
peldaños: el suyo, según cada cuánto le pasa **a esa persona**; el de los demás, según cada cuánto pasa **en el
servidor**, sin temblor, texto ni destello. La ficha lleva las dos filas.

**Si nace de un panel** (una compra), espera a que se cierre: `ctx.PanelControls.current() == nil`. Detrás de un
panel no lo ve nadie.

## 2. Las cuatro fases

| Fase | Dura | Regla |
|---|---|---|
| Anticipación | 0,3 a 1 s; hasta 3 en el peldaño 4 | Algo se junta, baja o se cierra **hacia** el punto. Es lo que hace mirar, así que va donde ya se mira: en el suelo, no en el cielo. **Acaba en un vacío de 0,1 s:** todo se recoge y no queda nada justo antes del golpe |
| Golpe | 0,05 a 0,15 s | Lo más claro y a su tamaño casi de golpe. Un solo golpe por efecto |
| Resto | 0,4 a 1,2 s | Frenando: el 80 % del camino en el primer tercio |
| Salida | 0,2 a 0,4 s | Se estrecha o se apaga. La luz primero y el humo después. Nada desaparece de un fotograma a otro |

Lo que se queda (columna, aura) tiene además un reposo lento: ciclos de 3 s o más.

Si parece largo, recórtalo a la mitad, no un poco.

## 3. Valor antes que color

- Diséñalo en gris. Si en gris no se lee, el color no lo arregla.
- Tres valores en el golpe: claro y fino en el centro, cuerpo saturado, y una capa **oscura del
  mismo tono** donde el efecto toca el suelo. Sobre nieve, la oscura es la que se lee.
- Si dos cosas se distinguen solo por el color, falta forma: cada mutación lleva su silueta.
- El blanco es una línea, no una mancha. Dos capas grandes con `LightEmission` 1 encimadas ya son
  una mancha.
- Nada de círculos perfectos que crecen y se desvanecen: el anillo se rompe (receta 3).
- Cada capa hace algo que ninguna otra hace. Para añadir una, quita o encoge otra.
- La bestia y el jugador se ven siempre: lo grande y translúcido va encima o alrededor, no delante.

## 4. Topes

| | Tope |
|---|---|
| Partículas vivas, un efecto de peldaño 1 o 2 | 40 |
| Partículas vivas, un efecto de peldaño 3 o 4 | 80 |
| Partículas vivas a la vista, entre todos | 300 |
| Emisores por efecto | 3 |
| Capas translúcidas encimadas que tapan más de un cuarto del ancho de la pantalla | 2 |
| `PointLight` por efecto / a la vez | 1 / 2, `Shadows = false`, y nunca en algo que se queda |
| Tiempo medio de la etiqueta `Effects` | 0,1 ms en PC |

**Luz sensible.** Hay jugadores a los que un destello les hace daño:

- Aclarar la pantalla se hace solo con `Flash.play()`: opacidad 0,4 como mucho, subida de 0,12 s o
  más, y 2 s entre dos. No se sube ninguno de esos números.
- Cuenta como destello todo lo que aclara la pantalla de golpe: también un cielo oscuro que se ilumina
  con el rayo, o un velo claro que cruza la cámara. Mismo tope, y nada de eso en `Low`.
- Nada parpadea. Un rayo tiene una sola bajada de luz; un reposo no va más rápido que cada 3 s.
- Los cambios de cielo duran 1 s o más.

**`Low`** no es el efecto roto: es el mismo mensaje con lo mínimo. Quedan la forma que dice dónde
(un adorno, que no se apaga de noche), los anillos y el texto. Se van las partículas, el Neon, el
destello, las luces y las capas translúcidas de más.

**Menos movimiento** (`CameraShot.isStill()`; dentro de `Effects` llega ya como `Low` por `setDetail`):
sin temblor, barridos, giros, respiración ni cosas que caen. La forma aparece quieta, fundiéndose en
0,3 s, y se va igual. Queda el texto.

## 5. Reglas del código

- El servidor decide y manda lugar, hora y semilla. El cliente dibuja.
- Todo sale de una reserva y vuelve a ella. En un bucle no hay `Instance.new`, tablas ni secuencias.
- Un bucle: el de `Effects`. Ningún efecto abre el suyo ni usa `task.delay`.
- Cada pieza: `Anchored`, y `CanCollide`, `CanTouch`, `CanQuery` y `CastShadow` en `false`.
- Números en `Config/EffectLooks` si es un estallido y en `Config/<Nombre>Looks` si se queda. El cielo,
  por `AmbienceView`.

## 6. Verlo antes de enseñarlo

El laboratorio (`vfxlab/`, instrucciones en `docs/vfx/laboratorio.md`) para el reloj del efecto en
cada momento y saca la hoja de fotogramas. Un efecto está hecho cuando has mirado, con Read:

1. **La secuencia:** 8 fotogramas a −0,3, 0, 0,1, 0,2, 0,4, 0,8, 1,5 y 3 s, desde la altura de la
   cámara del jugador.
2. **La distancia:** en el golpe y en reposo a 10, 40 y 120 studs, y desde donde dice la ficha.
3. **El fondo:** sobre `Frost` y sobre `Swamp`, de día y de noche.
4. **`Low`**, de día y de noche.
5. **En gris**, el golpe.

Pregúntate en cada una: ¿se entiende qué pasó y dónde sin leer nada? ¿Se ve la bestia? Describe lo
que ves como si no conocieras el código: esa frase es la lista de fallos. Arregla el mayor y repite.

Lo que no hayas visto se entrega como «sin ver», con esas palabras.

## Cuando algo no va

| Se ve | Suele ser | Prueba |
|---|---|---|
| Una mancha blanca | Capas sumando | `LightEmission` 0,3 en el cuerpo, corazón más fino, añade la capa oscura |
| Lavado sobre nieve | Solo capas claras | Borde o segundo anillo en el oscuro |
| Nada de lejos | Pocos píxeles, o espera a un modelo que no llegó | La cuenta de píxeles; el lugar, en la señal |
| Confuso | Demasiadas capas a la vez | Quita la que no echarías de menos en gris |
| Flojo | Sin anticipación, partículas lentas, o crece a ritmo constante | 0,3 s antes del golpe y un vacío; más `Speed` con más `Drag`; crecer frenando |
| Lento | Resto largo | A la mitad |
| Partículas que no están | Nacen dentro del cuerpo, o el `Rate` se apagó de lejos | `ShapeStyle` `Surface` y `ZOffset`; piezas para lo lejano |
| Un tubo oscuro en `Low` | `SmoothPlastic` a la sombra | Un `HandleAdornment` |
| Una pegatina en el suelo | El anillo nace a su tamaño | Que nazca pequeño y gordo, y se rompa |
| Suelo negro al oscurecer | `Brightness` del `ColorCorrectionEffect` resta | Oscurece con `TintColor`; mira `Swamp` |
| Falta en algunos | Reserva de cuatro por nombre | Un efecto que los abarque a todos |
| Negro de noche | `LightInfluence` 1 | 0, escrito siempre |
