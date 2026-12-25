# Cómo se hace en nuestro código

- [Lo que ya existe](#lo-que-ya-existe)
- [Dónde va cada cosa](#dónde-va-cada-cosa)
- [Un estallido nuevo](#un-estallido-nuevo)
- [Efectos que se quedan](#efectos-que-se-quedan)
- [Efectos que se ven de lejos](#efectos-que-se-ven-de-lejos)
- [Lo que el motor hace y no se espera](#lo-que-el-motor-hace-y-no-se-espera)
- [Texturas](#texturas)
- [Pruebas](#pruebas)

## Lo que ya existe

Busca aquí antes de construir. Todo en `Controllers/Effects/`, con sus números en `Config/WonderLooks`
salvo lo que se dice:

| Módulo | Qué da |
|---|---|
| `Ribbons` | Un haz de luz hecho de cintas `Beam`, del borde oscuro al corazón: `build`, `draw`, `hide`. `seen` y `growth` lo acercan y lo ensanchan para que se vea de lejos |
| `Rings` | El anillo que se rompe: `build`, `wear`, `draw`; y el que se cierra: `close` |
| `Specks` | Un emisor a partir de una fila de números, ya con `Surface`, `ZOffset` y `LightInfluence` 0 |
| `Sheets` | Viste un emisor con una textura propia de `Config/ParticleSheets` (`wear`); las trae todas al empezar y dice si han llegado (`isHere`) |
| `PaintedRing` | El anillo pintado que corre por el suelo: `build`, `play`, `clear`. Lo lanza la figura `Wave` |
| `Crowns` | La forma de cada mutación a los pies: sol, esquirlas o charco. Vale en `Low`. Números en `Config/CrownLooks` |
| `Arrivals` | Cómo llega una `Crystal`: anillo que se cierra, un instante vacío y el golpe |
| `Pillars` | La columna de cada bestia rara hasta que la capturan; `hold` la retrasa si la trae un rayo |
| `Omen` | La escena de una `Shadow`: cielo, anillo que se cierra, rayo y onda |
| `FallingStar` | La estrella fugaz, con su estela y su bola |
| `Gleams`, `Trails`, `Auras` | Los destellos de la que duerme cerca, la estela de quien la lleva y el aura en el corral |
| `Beacons` | La marca sobre cada bestia suelta. Números en `EffectLooks` |
| `Effects.burst(mutación, lugar)` | El estallido de su color. Filas `GoldenBurst`, `CrystalBurst` y `ShadowBurst` de `EffectLooks` |
| `NightView` (fuera de `Effects`) | La franja, las luciérnagas, las estrellas, el brillo de las dormidas (`Glows`), la bestia perdida (`StrayMarks`) y la lluvia de oro de quien trae una `Legendary` (`Shower`). Números en `NightLooks` |
| `Tantrum` | El vapor y el polvo de una bestia que se escapa. Números en `Config/Tantrums` |

Fuera de `Effects`, con su propio bucle: `GateView` (el portón que se abre), `GiantView`, `WeatherView`, `PenView` y
`CartView`. Busca el momento por su nombre en `Controllers/` antes de dar por hecho que no tiene efecto.

**Dónde está lo raro** lo manda el servidor por la clave de estado `wonders`, y la estrella, por `star`
(`Types/Wonder`). En el cliente se leen con `ctx.WonderControls.all()` y `.star()`; los momentos son
`WonderAppeared`, `StarCalled` y `StarFell`, en `ctx.Moments`.

## Dónde va cada cosa

| Necesitas | Va en |
|---|---|
| Números, colores y curvas | `Config/EffectLooks` si es un estallido; `Config/WonderLooks` o un `<Nombre>Looks` si se queda. Congelados y con su tipo |
| Partículas de una vez, de menos de 2 s | Una fila de `EffectLooks.Bursts`; se juega con `Bursts.play` |
| Una pieza que se mueve durante el estallido | Una figura de `Controllers/Effects/Figures`, con su nombre en `FigureName` |
| Aclarar la pantalla | `Flash.play()`. Es el único destello del juego: guarda el tope y la espera |
| Mover la cámara | `CameraShake.start(humanoid, { Seconds, Studs })`, en veces el bache normal |
| Algo que dura mientras algo es cierto | Un módulo de `Controllers/Effects/` con `mount` y `step`, como `Beacons`, y `setDetail`, como `Tantrum` |
| Cielo, sol, niebla, color de la imagen | `ctx.AmbienceView.setLayer(capa, luz, parte)`, con la luz en `Config`: `Ambience` o la suya, como `OmenLight` |
| Un aviso con texto | `Hud/WonderNotice` ya anuncia `Crystal`, `Shadow` y la estrella; `Hud/Announcement`, la `Legendary` y la noche. Uno a la vez; el texto, en `Config/Copy`, en inglés |
| Un sonido | Nada: lo pone otra persona. Mira en `Audio/Cues` si ya suena algo: tu golpe cae a la vez que ese sonido. Si no, deja el nombre del momento en `Moments` |
| Decidir si pasa, dónde y cuándo | El servidor, por una señal. El cliente solo dibuja |

`Effects/init.luau` tiene el único bucle: cada parte nueva se suma a `step`, a `start` (con
`mount`) y a `setDetail`.

## Un estallido nuevo

`Bursts` es para lo que dura menos de 2 s y se ve de cerca. **Nacer una bestia rara no es un
estallido:** es un efecto que se queda, con su columna (`Pillars`).

Es una fila de `EffectLooks.Bursts`. Copia la que más se parezca: `CrystalBurst` si lleva partículas y
anillo, `Glow` si solo lleva partículas.

`Particles` no tiene todavía `Orientation`, `Squash`, `ShapeStyle`, `ZOffset` ni `Brightness`. Si tu
receta los pide (las esquirlas, las auras), añade el campo al tipo y a `buildEmitter`.

`Bursts` ya resuelve el resto: reserva de cuatro, espera entre dos, `Low` y volver a la reserva.
**Con anticipación no basta una fila:** `Bursts` suelta todo en el segundo 0. Hace falta un módulo pequeño de
`Effects` que cuente el tiempo en su `step`: `Rings.close` hasta 0,1 s antes, nada, y entonces `Bursts.play`. `Omen` lo
hace así.

Límites suyos que se notan:

- La reserva es **por nombre**. El quinto a la vez no se ve. Para algo que les pasa a muchas
  bestias a la vez, haz un solo efecto que las abarque.
- `color` solo tiñe las partículas con `Tinted = true`, y duplica la cantidad (`RichFactor`).
- El anillo de la receta 3 es la figura `Wave`, que usa `Rings`.

Una figura se construye una vez y se mueve en `step(done, place, goal)`, con `done` de 0 a 1.
Dentro de `step` se escriben propiedades de lo que ya existe: ni `Instance.new`, ni tablas nuevas,
ni `NumberSequence.new` por fotograma. Para variar la transparencia de un `Beam` en el tiempo, una
lista de secuencias hecha al cargar y se elige una.

## Efectos que se quedan

La columna y las auras ya están (`Pillars`, `Auras`). Para otro, copia la forma de `Pillars` y dibuja con
`Ribbons`, `Rings` y `Specks`:

1. Una reserva propia con su tope, en su configuración (hoy, 8 columnas y 12 auras). Al llegar al tope
   debería ganar lo recién nacido (3 s), después lo más raro y después lo más cercano; `Pillars` hoy mira
   solo lo cercano. A quien pierde el sitio se le juega su salida.
2. **Mirar** quién lo lleva, cada `BeastLook.ViewCheckSeconds` (0,25 s), no en cada fotograma.
3. **Entrar, reposar y salir** son tres estados con su tiempo. La salida se anima: algo que
   desaparece de un fotograma a otro parece un fallo.
4. En reposo casi nada se escribe. Si respira, basta una propiedad y a 10 veces por segundo.
5. **Todo es función del tiempo:** `t = serverTime() - hitAt`. Quien recibe tarde la noticia entra en
   el punto que toque, sin empezar de cero. Quien entra en el servidor ve el reposo.
6. Sus números, en `Config/<Nombre>Looks`, como `WonderLooks`. `EffectLooks` es para los estallidos.

El cliente recibe por `ctx.deps`, y todo puede faltar en una prueba: `serverTime`, `cameraPosition`,
`ownPosition`, `frame`, `worldRoot`, `lighting`, `userId` (el propio) y `rootOf(userId)` (el cuerpo de otro jugador). No leas `Workspace.CurrentCamera` ni el reloj.

## Efectos que se ven de lejos

**El lugar tiene `StreamingEnabled`.** Solo las bestias `Carried` y `Loose` llegan a todos
(`Beasts/Models.luau`). El modelo de una **dormida** a 600 studs puede no existir en el cliente: un
efecto que espera a su `Body` o a su etiqueta de `CollectionService` no sale para quien está en la
plaza, que es justo para quien se hizo.

Por eso el servidor manda **el lugar** a todos. Para las bestias raras ya lo hace `Services/Wonders`: cada
una lleva `id`, `species`, `kind`, `biome`, `x`, `z`, `at` (cuándo nació, en la hora del servidor) y `fell`
(si la hizo la estrella). Una `Golden` no se cuenta a nadie. Quien entra tarde recibe la misma lista.

Si lo tuyo es otra cosa que pasa en un sitio, necesita su propia clave en `Infra/StateKeys` y su prueba de
servidor: acuérdala antes de dibujar. Si tiene anticipación, manda la hora del **golpe** y no la de ahora,
con 0,6 s de margen, o la red se la come.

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

De la documentación de Roblox y de otros equipos, en diciembre de 2026. Lo marcado «visto» se comprobó en
nuestro laboratorio; lo marcado «otros», no lo hemos comprobado.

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
  suelo. `Speed` 0 la deja sin dirección. Tumbada, su `Size` va **del centro al borde**: para un anillo de radio 12,
  12 y no 24. No hay tope hasta 71 studs (visto).
- **Una textura que no ha cargado** convierte un `Beam` en una cinta lisa opaca. Precarga.
- **`Segments` de un `Beam`:** al menos los puntos de color o transparencia menos uno.
- **Un `Trail` que se enciende** une el lugar donde se apagó con el de ahora: `Clear()` antes.
- **`Highlight`:** 255 como mucho, y uno apagado sigue ocupando sitio. En un teléfono cuesta más
  cuanta más pantalla cubre. Ya lo usan `Beacons`: ninguna aura lleva uno.
- **Destruir o sacar del mundo un emisor** borra sus partículas vivas: vuelve a la reserva después
  de su `Lifetime` más larga.
- **Un `Beam` sin `FaceCamera` va por el eje X de sus `Attachment` y se ensancha por el Y** (visto por G1; corregido en la franja de la noche de J1). Con el
  eje cambiado, una franja que debía cruzar el mapa corre a lo largo de él.
- **`ZOffset` en un `Beam` lo agranda** (en una partícula, no): déjalo a menos de 1 (otros).
- **El humo a ras de suelo** sale cortado en línea recta: levántalo con `Acceleration` hacia arriba (otros).
- **`SmoothPlastic` recibe la luz;** un `HandleAdornment` y una partícula con `LightInfluence` 0, no.
  Para `Low` de noche, adornos (visto).
- **`Rotation`** es el ángulo al **morir** la partícula, no al nacer, si además gira (lo midió otro
  equipo; sin comprobar aquí).
- **`AlphaErosion`, `Detail` y `Warp`** son beta de Studio desde el 2026-12-04: en un juego publicado
  no se ven. No los uses.
- **Neon translúcido** brilla menos cuanto más transparente. Dos piezas, un corazón casi opaco y
  un cuerpo muy claro, brillan más que una a medias.

## Texturas

Hay cuatro propias, en hoja de 16 fotogramas, con su identificador solo en `Config/ParticleSheets`:
`Star` (`Golden`), `Shard` (`Crystal`), `Smoke` (`Shadow`) y `Ring` (la onda). Se usan con
`Sheet = ParticleSheets.Star` en la fila del efecto, **además** de su `Texture`: esa, de las que trae
Roblox (`rbxasset://textures/particles/…`), es la que se ve si falta el identificador. Para lo que no
es de una mutación bastan las de Roblox. Una nueva sale del guion de `docs/vfx/texturas.md` y se sube
solo con el permiso del usuario.

Lo que **quita** algo para poner una textura en su lugar pregunta antes `Sheets.isHere`.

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
