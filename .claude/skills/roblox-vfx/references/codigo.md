# Cómo se hace en nuestro código

- [Dónde va cada cosa](#dónde-va-cada-cosa)
- [Un estallido nuevo](#un-estallido-nuevo)
- [Efectos que se quedan](#efectos-que-se-quedan)
- [Efectos que se ven de lejos](#efectos-que-se-ven-de-lejos)
- [Lo que el motor hace y no se espera](#lo-que-el-motor-hace-y-no-se-espera)
- [Texturas](#texturas)
- [Pruebas](#pruebas)

## Dónde va cada cosa

| Necesitas | Va en |
|---|---|
| Números, colores y curvas | `Config/EffectLooks`, congelados y con su tipo |
| Partículas de una vez, de menos de 2 s | Una fila de `EffectLooks.Bursts`; se juega con `Bursts.play` |
| Una pieza que se mueve durante el estallido | Una figura de `Controllers/Effects/Figures`, con su nombre en `FigureName` |
| Aclarar la pantalla | `Flash.play()`. Es el único destello del juego: guarda el tope y la espera |
| Mover la cámara | `CameraShake.start(humanoid, { Seconds, Studs })`, en veces el bache normal |
| Algo que dura mientras algo es cierto | Un módulo de `Controllers/Effects/` con `mount` y `step`, como `Beacons`, y `setDetail`, como `Tantrum` |
| Cielo, sol, niebla, color de la imagen | `AmbienceView` y `Config/Ambience`. Nadie más escribe en `Lighting` |
| Un aviso con texto | Peldaño 3, un `Toast` (`Hud/TopToasts`). Peldaño 4, un cartel como `Hud/Announcement`, que hoy es solo de la `Legendary`. Uno a la vez; el texto, en `Config/Copy`, en inglés |
| Un sonido | Nada: lo pone otra persona. Deja el nombre del momento en `Moments` |
| Decidir si pasa, dónde y cuándo | El servidor, por una señal. El cliente solo dibuja |

`Effects/init.luau` tiene el único bucle: cada parte nueva se suma a `step`, a `start` (con
`mount`) y a `setDetail`.

## Un estallido nuevo

`Bursts` es para lo que dura menos de 2 s y se ve de cerca. **Nacer una bestia rara no es un
estallido:** es un efecto que se queda (más abajo), con su columna. Un estallido es, por ejemplo,
capturar una mutada:

```luau
MutationCatch = table.freeze({
	Seconds = 0.6,
	EmitSeconds = 0.05,
	GapSeconds = 0,
	Area = Vector3.new(4, 2, 4),
	Particles = table.freeze({
		-- Half of what is wanted: with a colour, Bursts lets out twice as many (RichFactor).
		table.freeze({
			Texture = SPARKLE,
			Burst = 9,
			Rate = 0,
			Color = ColorSequence.new(WHITE),
			Tinted = true,
			Lifetime = NumberRange.new(0.4, 0.6),
			Size = sequence(0, 1.8, 0),
			Speed = NumberRange.new(14, 22),
			Spread = 180,
			Drag = 3,
			LightEmission = 0.5,
			LightInfluence = 0,
		}),
	}),
	ShowsInLow = false,
}),
```

`Particles` no tiene todavía `Orientation`, `Squash`, `ShapeStyle`, `ZOffset` ni `Brightness`. Si tu
receta los pide (las esquirlas, las auras), añade el campo al tipo y a `buildEmitter`.

`Bursts` ya resuelve el resto: reserva de cuatro, espera entre dos, `Low` y volver a la reserva.
Tres límites suyos que se notan:

- La reserva es **por nombre**. El quinto a la vez no se ve. Para algo que les pasa a muchas
  bestias a la vez, haz un solo efecto que las abarque.
- `color` solo tiñe las partículas con `Tinted = true`, y duplica la cantidad (`RichFactor`).
- Las figuras no reciben el color. Si la tuya cambia con la mutación, añádelo a `Extra`.
- El anillo de la receta 3 no existe en `Figures`: hay que añadirlo, con su nombre en `FigureName`.

Una figura se construye una vez y se mueve en `step(done, place, goal)`, con `done` de 0 a 1.
Dentro de `step` se escriben propiedades de lo que ya existe: ni `Instance.new`, ni tablas nuevas,
ni `NumberSequence.new` por fotograma. Para variar la transparencia de un `Beam` en el tiempo, una
lista de secuencias hecha al cargar y se elige una.

## Efectos que se quedan

Columna, aura, haz de la `Legendary`. Copia la forma de `Beacons`:

1. Una reserva propia con su tope: 3 columnas, 12 auras. Al llegar al tope gana lo recién nacido
   (3 s), después lo más raro y después lo más cercano. A quien pierde el sitio se le juega su salida.
2. **Mirar** quién lo lleva, cada `BeastLook.ViewCheckSeconds` (0,25 s), no en cada fotograma.
3. **Entrar, reposar y salir** son tres estados con su tiempo. La salida se anima: algo que
   desaparece de un fotograma a otro parece un fallo.
4. En reposo casi nada se escribe. Si respira, basta una propiedad y a 10 veces por segundo.
5. **Todo es función del tiempo:** `t = serverTime() - hitAt`. Quien recibe tarde la noticia entra en
   el punto que toque, sin empezar de cero. Quien entra en el servidor ve el reposo.
6. Sus números, en `Config/<Nombre>Looks`, como `NightLooks`. `EffectLooks` es para los estallidos.

El cliente recibe por `ctx.deps`, y todo puede faltar en una prueba: `serverTime`, `cameraPosition`,
`ownPosition`, `frame`, `worldRoot` y `lighting`. No leas `Workspace.CurrentCamera` ni el reloj.

## Efectos que se ven de lejos

**El lugar tiene `StreamingEnabled`.** Solo las bestias `Carried` y `Loose` llegan a todos
(`Beasts/Models.luau`). El modelo de una **dormida** a 600 studs puede no existir en el cliente: un
efecto que espera a su `Body` o a su etiqueta de `CollectionService` no sale para quien está en la
plaza, que es justo para quien se hizo.

Hace falta que el servidor mande **el lugar** a todos: una clave nueva en `Infra/StateKeys` con la
lista de las que hay ahora, y cada una con esto:

| Campo | Para qué |
|---|---|
| `id`, `mutation`, `species` | Cuál es, su color y su nombre en el texto |
| `biome`, `x`, `z` | Dónde |
| `hitAt` | La hora del servidor a la que cae el golpe: la de nacer **más 0,6 s**. Así la noticia llega antes que la anticipación |

Hoy no hay nada igual: la clave `legendary` lleva solo especie y bioma. Es una tarea de servidor, con su
prueba; acuérdala antes de dibujar. La ve todo el mundo, tenga o no abierto ese bioma.

**Ninguna partícula para lo lejano.** Roblox baja el `Rate` con la distancia y con la calidad hasta
cero. `Emit` no se reduce, pero también deja de dibujarse a cierta distancia. Lo que se ve de lejos
son piezas, adornos y `Beam`.

**Cuenta los píxeles.** En un teléfono de 667 × 375 con el campo de visión normal (70°), una cosa
de `s` studs a `d` studs mide `268 * s / d` píxeles:

| Tamaño | a 40 studs | a 120 | a 400 | a 600 |
|---|---|---|---|---|
| 1 stud | 7 px | 2 px | 0,7 px | 0,4 px |
| 6 studs | 40 px | 13 px | 4 px | 3 px |
| 18 studs | 121 px | 40 px | 12 px | 8 px |

Por debajo de 4 px no se ve; para llamar la atención hacen falta 8. Un efecto lejano o es grande, o
crece con la distancia. Las partículas pequeñas se apagan a 120 studs: nadie las ve y se pagan.

El aire (`Atmosphere`) también come color con la distancia, y en `Swamp` (`Density` 0,36) más que en
`Meadow`. Se comprueba en el bioma más cargado, no en el más limpio.

## Lo que el motor hace y no se espera

Comprobado en la documentación de Roblox en diciembre de 2026, salvo lo marcado.

- **`Rate`:** 400 por segundo como mucho en un emisor, 100 en un teléfono.
- **`Emit` no se reduce** al bajar la calidad (lo cuentan varios creadores en el foro; la
  documentación calla). Lo que recorta los estallidos en un teléfono flojo es nuestro `Low`.
- **`LightInfluence`** nace en 0 con `Instance.new` y en 1 desde el menú de Studio. Escríbelo
  siempre. En 0 conserva su color de noche.
- **`LightEmission`:** 0 mezcla normal, 1 suma. Sumando, un color oscuro desaparece y sobre nieve
  no se ve nada; varias capas acaban en blanco. **No ilumina** el mundo.
- **`Drag`** frena por mitades: mucha velocidad con mucho `Drag` da un trazo corto que se clava.
- **El reposo lejano:** las columnas a más de 400 studs siguen a la cámara, en cada fotograma; el
  resto se recoloca cuatro veces por segundo. Los prototipos lo hacen siempre: son para mirar.
- **`Acceleration`** es del mundo: no gira con el emisor.
- **`Shape` `Sphere` y `Cylinder`** solo van bien en una pieza, no en un `Attachment`.
- **`Orientation = VelocityPerpendicular`** con `Speed` 0,01 hacia arriba tumba la partícula en el
  suelo. `Speed` 0 la deja sin dirección.
- **Una textura que no ha cargado** convierte un `Beam` en una cinta lisa opaca. Precarga.
- **`Segments` de un `Beam`:** al menos los puntos de color o transparencia menos uno.
- **Un `Trail` que se enciende** une el lugar donde se apagó con el de ahora: `Clear()` antes.
- **`Highlight`:** 255 como mucho, y uno apagado sigue ocupando sitio. En un teléfono cuesta más
  cuanta más pantalla cubre. Ya lo usan `Beacons`: ninguna aura lleva uno.
- **Destruir o sacar del mundo un emisor** borra sus partículas vivas: vuelve a la reserva después
  de su `Lifetime` más larga.
- **`ZOffset` en un `Beam` lo agranda** (en una partícula, no): déjalo a menos de 1.
- **El humo a ras de suelo** sale cortado en línea recta: levántalo con `Acceleration` hacia arriba.
- **`SmoothPlastic` recibe la luz;** un `HandleAdornment` y una partícula con `LightInfluence` 0, no.
  Para `Low` de noche, adornos (visto).
- **`Rotation`** es el ángulo al **morir** la partícula, no al nacer, si además gira (lo midió otro
  equipo; sin comprobar aquí).
- **`AlphaErosion`, `Detail` y `Warp`** son beta de Studio desde el 2026-12-04: en un juego publicado
  no se ven. No los uses.
- **Neon translúcido** brilla menos cuanto más transparente. Dos piezas, un corazón casi opaco y
  un cuerpo muy claro, brillan más que una a medias.

## Texturas

`Config/EffectLooks` usa las que trae Roblox (`rbxasset://textures/particles/…`): cuadrado, humo y
destello. Cubren las recetas de esta skill, y no hay que subir nada. Las propias salen del guion de
`docs/vfx/texturas.md` y solo se suben con el permiso del usuario.

Las del kit `kit-folk/` se pueden usar **dentro del juego**, subidas como privadas, pero no copiar a
este repositorio, que es público: su licencia prohíbe redistribuirlas. Sus vídeos y notas de estudio
no van en el juego.

Una imagen por forma, en blanco sobre transparente: el color lo pone `Color`. Máximo 512 px
(guía de ingeniería). Una hoja de fotogramas es cuadrada y potencia de dos, lleva aire entre celdas, y su primer fotograma tiene
que valer solo: un teléfono sin memoria apaga la animación.

## Pruebas

- La lógica (quién lo lleva, cuándo entra y sale, el tope, `Low`) va con prueba en rojo primero, en
  `tests/client/Controllers/Effects/`. `EffectSteps` trae el escenario y el reloj a mano.
- Lo mínimo por efecto: sale una vez y en su sitio; no deja nada en el mundo al acabar; no pasa de
  su reserva; en `Low` queda lo que dice su ficha; con el cambio a `Low` a mitad se apaga.
- El aspecto no se prueba con Jest: se mira en la secuencia de fotogramas.
