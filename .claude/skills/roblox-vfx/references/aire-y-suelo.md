# Vaho, polvo, ola y clima

Lo que no brilla: aire, tierra y agua. Todo esto **ya está en el juego** (G1, W1 y A1). Aquí va por qué es así y
qué copiar para el siguiente; los números mandan donde están.

| Efecto | Está en | Visto |
|---|---|---|
| Vaho de una nariz | `GiantView/Blows`, `GiantLooks.Steam` | en PC, en fotos |
| Polvo grande de un golpe | `GiantView/Blows`, `GiantLooks.Dust` | sin ver |
| Polvo de las patas y vapor de una rabieta | `Effects/Tantrum`, `Tantrums.Dust` | sin ver |
| Ola que cruza el mapa | `GiantView/Wave`, `GiantLooks.Waves` | en PC, en fotos |
| Lluvia, chubasco, arena, ventisca y ceniza | `WeatherView`, `WeatherLooks` | en PC, los cinco; arena y ventisca, en un iPhone 7 simulado |

## La regla de todos

- **Mezcla normal:** `LightEmission` de 0 a 0,3. El humo que brilla parece niebla mágica.
- **Dos tonos de la misma tierra**, el claro al nacer y el oscuro al morir. El color sale del suelo que pisa.
- **Empieza rápido, frena y sube un poco:** `Drag` de 1,5 a 5 y `Acceleration` hacia arriba si es humo, hacia abajo
  si son terrones.
- **Crece mientras se apaga.** El humo que solo se apaga parece una pegatina.
- **Bloques para lo sólido, humo para el aire.** `SquareParticle` son terrones, hojas, nieve y ceniza; así encaja
  con un mapa de bloques. `smoke_main`, solo para lo que es aire.

## Vaho y polvo

| | Vaho (nariz) | Polvo grande (golpe) | Polvo de patas |
|---|---|---|---|
| Textura | humo | humo | cuadrados |
| Sale | un chorro estrecho, 14° | todo alrededor, 60° | todo alrededor, pegado al suelo, 80° |
| `Speed` / `Drag` | 12 a 20 / 1,5 | 4 a 9 / — | 12 a 20 / 5 |
| Vive | 1,8 s | 1,6 s | 0,35 a 0,6 s |
| Tamaño | 7, creciendo | 6, creciendo | 0,5 → 1,1 → 0 |
| Cuánto | 14/s durante 0,9 s | 26/s durante 0,5 s | 9 por golpe, según su fuerza |

Las cifras de vaho y polvo grande son para un gigante. Para una bestia, parte del vapor de `Effects/Tantrum`. **El polvo sale en el fotograma en que el pie toca el suelo:** va atado al golpe de la animación
(`Beats`), no a un temporizador propio.

## Ola por el suelo

- **Cerca (hasta 90 studs):** `Rings`, la receta 3. Dice hasta dónde llegó un golpe.
- **Todo el mapa:** dos `Beam` como los de la noche, una franja tumbada (60 a 90 studs de fondo) y un velo de pie, a 420 o
  520 studs/s. Al pasar por el jugador cambian su luz y vuela algo a su alrededor (hojas, chispas) durante 1,5 s.
- **El velo cruza la cámara de todos:** 0,4 de opacidad como mucho (`Veil` 0,6 o más), el tope de `Flash`.
- La luz del sitio cambia **después** de que pase la franja, no a la vez en todo el mapa.

## Clima

- **Una caja alrededor de la cámara, a 20 studs por delante,** y otra a 95 para lo lejano. No se llena el mapa.
- **Nada nace junto a la cámara:** una hoja de 0,8 studs a un paso de ella tapa un octavo de la pantalla (visto en el
  estornudo del Gigante).
- **El viento cruza la pantalla, nunca viene de frente:** una raya que pasa junto a la cámara la tapa entera (visto
  por W1).
- **Raya = cuadrado estirado:** `Squash` negativo y `VelocityParallel`. Vive de 0,2 a 0,4 s y va a 50 a 95 studs/s.
- **Dos cosas a la vez:** lo que cae y lo que hace al llegar (el aro de la gota, la brasa que sube). Sin lo segundo, la
  lluvia está pegada a la pantalla.
- **Copos claros sobre nieve no se ven:** los salva el fondo, así que la ventisca oscurece el aire. Sobre arena, granos
  oscuros entre los claros.
- **Tope:** 100 por segundo y emisor, que es lo que da un teléfono; para más, dos emisores. 120 vivas en total.
- **Con una bestia en brazos, la mitad.** El jugador está mirando las barras.
- **`Low`:** la luz y un cuarto de las gotas. **Menos movimiento:** solo la luz.
- Entra y sale en 2 s, y la luz va por `AmbienceView.setLayer("weather", …)`.
