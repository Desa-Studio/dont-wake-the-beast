# Ensayo P2 · El camino a Roblox

Prueba P2 de la [spec 002](../spec.md): un modelo de prueba de piezas rígidas llega a Roblox, se
anima desde el cliente y se mide. Tareas R002-T004 y R002-T005 del [plan](../plan.md).

## Estado

**Hecho el 2026-12-13.** El camino funciona de principio a fin. Las decisiones que salen de aquí
están en [decisions.md](../decisions.md) (D66 a D72). Pendiente: repetir la medición en un teléfono
real cuando el equipo lo elija.

## Dónde se hizo

Experiencia privada «DWTB Creature Lab» (universo `10787202801`, lugar `78915383306116`), creada
por el usuario para esta prueba a partir de una copia del juego. En sus «MCP Permissions» están
concedidos `asset:read` y `asset:write` y aprobada la carpeta de subida
`C:\Users\xkodi\desa-studio\dont-wake-the-beast\creatures\out\upload`. La experiencia es del grupo
`592844336`.

## Lo que se subió

`probe.glb`, generado con `py -m gen.probe` (R002-T003): 23 KB, siete mallas, un material con la
textura de taco incrustada y el color en los vértices.

| Malla | Triángulos | Tamaño en studs |
|---|---|---|
| `Body` | 12 | 3 × 2 × 4 |
| `Head` | 20 | 2 × 2 × 2 |
| `LegFL`, `LegFR`, `LegBL`, `LegBR` | 12 cada una | 1 × 1,5 × 1 |
| `Whole` (el modelo entero en una pieza) | 76 | 3 × 3,5 × 6 |

## R002-T004 · La subida y la llegada a Studio

Se siguió la skill `rbx-import-asset` del MCP de Studio.

| Paso | Qué pasó |
|---|---|
| Sondeo de permisos | Sin conceder al principio; el usuario los activó en el laboratorio |
| Subida con `creator.userId` (la cuenta de los iconos) | **403 «User not authenticated»**, dos veces. Explicación probable, sin comprobar: el permiso del MCP actúa por el dueño del lugar |
| Subida con `creator.groupId = 592844336` | Aceptada |
| Moderación | `Approved` en unos 10 s, las dos veces |
| Primera subida, recurso `84606596261560` | Llegó, con dos defectos (abajo) |
| Segunda subida, recurso `78291615357014` | Llegó bien |

Lo comprobado en Studio con la segunda subida:

- **Piezas:** llegan las siete, con su nombre, cada una dentro de un `Model` llamado
  `<Nombre>_Node`. El conjunto entra como paquete (`PackageLink`).
- **Tamaño:** una unidad del archivo es un stud. El cuerpo mide 3 × 2 × 4, como la rejilla.
- **Color de los vértices:** se ve.
- **Textura de taco:** llega como `TextureID` (una imagen para las siete piezas,
  `rbxassetid://71088668027415`) y se multiplica por el color de los vértices.
- **Orientación:** la cabeza queda en −z del cuerpo y la pata `LegFL` en −x: el frente es
  `LookVector`.
- **Sin anclar:** las piezas llegan con `Anchored = false` y hay que anclarlas.

Los dos defectos de la primera subida, ya corregidos en `gen/bpy_export.py` y fijados con la prueba
`test_the_export_arrives_right_in_roblox`:

1. **Colores oscuros.** Roblox enseña el color de los vértices tal como está guardado, sin pasarlo
   por la curva de gamma. El exportador de Blender lo guardaba ya convertido, y el verde
   (104, 124, 84) se veía mucho más oscuro. Ahora se guardan los bytes de la paleta.
2. **Medio giro.** El importador gira un `.glb` media vuelta alrededor del eje vertical. Ahora el
   modelo se exporta ya girado.

## R002-T005 · 120 copias movidas desde el cliente

Guion: [spikes/creatures/Crowd.client.luau](../../../spikes/creatures/Crowd.client.luau). 120
copias en cuatro grupos de 30, entre 20 y 100 studs de la cámara. En las variantes con piezas,
cinco piezas por copia giran ±20° en cada fotograma, con `Workspace:BulkMoveTo` sobre piezas
ancladas. Play en Studio, con el visor en el tamaño del Galaxy A06 (705 × 338), 30 s por variante.

| Variante | Copias en piezas | Llamadas de dibujo | Triángulos | Paso de animación por fotograma |
|---|---|---|---|---|
| `none` (escenario vacío) | 0 | 3 | 28 | 0,006 ms |
| `pieces` | 120 | 9 | 7.901 | 1,20 ms |
| `levels`, cambio a 60 studs | 50 | 10 | 8.504 | 0,51 ms |
| `whole` | 0 | 4 | 9.148 | 0,007 ms |

Lo que dicen los números:

- **Las llamadas de dibujo no crecen con las copias.** 720 piezas son 9 llamadas: Roblox dibuja
  junta cada malla repetida. Cuentan las mallas distintas a la vista, no las criaturas.
- **El paso de animación sí crece con las piezas movidas.** 600 piezas son 1,2 ms por fotograma
  en el PC de desarrollo: unos 2 µs por pieza. Es lo único medido que crece con las copias.
- **Los dos niveles reducen ese paso** en proporción a las copias que dejan de moverse (de 1,20 a
  0,51 ms con el cambio a 60 studs).
- **Teñir piezas o ponerlas en `Neon` no añadió llamadas.** Comprobado a mano desde la consola,
  en Play y en la variante `pieces`, fuera del guion guardado: 9 llamadas antes, 9 con tres
  tintes repartidos por tres cuartos de las 720 piezas, y 9 con el 10 % en `Neon`.

### Lo que no se midió

- **El coste en un teléfono.** Ni el del paso de animación ni el de dibujar.
- **Lo que le cuesta al motor** recolocar las piezas y dibujarlas: el paso de animación es solo el
  tiempo del guion.
- **Un modelo de tamaño real.** El de prueba tiene 6 piezas y 80 triángulos. La prueba no dice
  cuántos triángulos ni cuántas piezas aguanta una criatura.
- **Otros materiales.** Las piezas tenían `Color` blanco y material `SmoothPlastic`.

### Límite de esta medición

El simulador de dispositivo de Studio solo cambia el tamaño del visor. No imita la potencia del
teléfono: los fotogramas por segundo que salieron (entre 41 y 59) son los del PC y no dependieron de
la variante, así que no se usan. El criterio de D35 no se puede cumplir tal como estaba escrito; lo
sustituye D70.

### Tinte de una mutación

Probado en una copia, con capturas:

| Cómo se tiñe | Resultado |
|---|---|
| `MeshPart.Color` con la textura puesta | No cambia nada: con textura, el color de la pieza no actúa |
| `SurfaceAppearance` con la textura y su `Color` | Tiñe y conserva los tacos, pero **borra el color de los vértices**: toda la criatura queda de un solo color |
| `MeshPart.Color` sin textura | Tiñe sobre el color de los vértices, pero sin tacos |
| Pieza extra en `Neon` | Se ve y brilla |

Ningún tinte hecho en el cliente cambia la paleta conservando los tacos y las marcas. Lo decide D69.

### Pata doblada

Una pata girada 60° y la cabeza levantada 35°, con piezas rígidas: las piezas se cruzan en la
articulación y no se abre un hueco hacia dentro, pero se ve la esquina de una caja asomando. Con
cajas tan simples no se puede juzgar más. Lo decide D66.

## Capturas

Enviadas al usuario el 2026-12-13: la llegada del modelo junto a una figura de tamaño de
personaje, las 120 copias, la pata doblada y los tintes.

## Comprobaciones del 2026-12-14 (R002-T016, pasos 1 y 2)

Hechas en Studio antes de escribir el dibujante del juego.

**En el lugar de pruebas del juego** (`139512560352785`, abierto en modo edición y cerrado sin
guardar ni jugar, para no tocar los perfiles del ensayo D64):

- El lugar es del grupo `592844336`, el mismo dueño que las mallas. La duda de D71 queda resuelta.
- `AssetService:CreateMeshPartAsync` crea la pieza con su tamaño (2 × 2 × 2 la cabeza de prueba).
  Nace en `Plastic`, con `Color` gris y sin desplazamiento de pivote: su origen es el centro de
  su caja. Por eso los datos de cada pieza llevan dónde queda ese centro respecto al pivote de su
  hueso.

Ocho copias de la cabeza de prueba, una al lado de otra, con captura:

| Pieza | Se ve |
|---|---|
| Con textura, `Color` gris de nacimiento | Verde de la paleta, con tacos |
| Con textura, `Color` blanco | Igual |
| Con textura, `Color` rojo | Igual: con textura, `Color` no actúa |
| Sin textura, `Color` blanco | Verde de la paleta, sin tacos |
| Sin textura, `Color` rojo | Rojo oscuro: sin textura, `Color` multiplica el color de los vértices |
| Con textura, material `Neon` | Verde normal: con textura, `Neon` no brilla |
| Sin textura, `Neon`, `Color` blanco | Brilla con el color de sus vértices |
| Sin textura, `Neon`, `Color` ámbar | Brilla con el color de los vértices teñido |

**En una copia local del juego**, en Play:

- Un `LocalScript` puede llamar a `CreateMeshPartAsync`: tardó 1,6 s la primera vez.
- Una pieza creada en el servidor y dejada en `ReplicatedStorage` llega al cliente, y el cliente
  la clona con su malla.

Lo que no se probó: un servidor publicado. Queda para cuando se publique la primera criatura.

