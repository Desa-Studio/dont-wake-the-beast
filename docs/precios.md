# Precios en Robux

**Aprobados por el usuario el 2026-12-23** (R001-T072; D139 y D88). Ningún pase ni producto está creado: los crea `tools/launch`
(R001-T074) cuando el usuario lo pida, y se niega si esta tabla y el juego no dicen lo mismo.

El juego los lleva en `src/shared/Config/Shop.luau` como `PlannedRobux`. **El jugador nunca los ve en un
servidor publicado:** el panel lee el precio de Roblox. Sirven para crear los productos, para las compras
de prueba en Studio y para calcular cuántas monedas paga un producto que no sirve (D142). **Al cambiar un
precio en Roblox, cámbialo también ahí.**

| Clave | Nombre | Tipo | Robux | Por qué |
|---|---|---|---|---|
| `SpeedX2` | `x2 Speed` | Producto | 5 | La primera compra ha de ser fácil de decidir |
| `SpeedX4` | `x4 Speed` | Producto | 9 | Pedido por el usuario |
| `SpeedX8` | `x8 Speed` | Producto | 24 | Como Steal An Egg, desde aquí |
| `SpeedX16` | `x16 Speed` | Producto | 39 | Hasta aquí acorta de verdad la partida |
| `SpeedX32` | `x32 Speed` | Producto | 79 | Acorta poco: frenan las monedas |
| `SpeedX64` | `x64 Speed` | Producto | 129 | Igual |
| `SpeedX128` | `x128 Speed` | Producto | 199 | No acorta: se nota en la tabla de líderes |
| `SpeedX256` | `x256 Speed` | Producto | 299 | Igual; la escalera entera son 783 |
| `DoubleCoins` | `2x Coins` | Pase | 299 | Permanente y siempre útil |
| `AutoCollect` | `Auto Collect` | Pase | 149 | Comodidad, no poder |
| `Vip` | `VIP` | Pase | 199 | Dos +10 % y la etiqueta |
| `CoinsSmall` | `Bag of Coins` | Producto | 49 | 5 min de producción |
| `CoinsMedium` | `Chest of Coins` | Producto | 199 | 30 min |
| `CoinsLarge` | `Vault of Coins` | Producto | 399 | 2 h, con tope |
| `CalmRefill` | `Calm Refill` | Producto | 19 | Impulso a mitad de viaje |
| `InstantRepair` | `Instant Repair` | Producto | 29 | Ahorra 20 s y la vuelta a casa |
| `SecondChance` | `Second Chance` | Producto | 39 | Vale menos que la bestia que salva. El primero es gratis (D144) |

## Tope de los paquetes de monedas

Cada paquete paga lo que el corral hace en sus minutos, con un mínimo, y nunca más que una parte de lo que cuesta el siguiente
renacimiento (D88 y D105 en [decisions.md](../specs/001-lanzamiento/decisions.md)). Con los diez hechos no hay tope.

| Paquete | Producción | Mínimo | Tope, del siguiente renacimiento |
|---|---|---|---|
| `Bag of Coins` | 5 min | 1.000 | 10 % |
| `Chest of Coins` | 30 min | 8.000 | 40 % |
| `Vault of Coins` | 2 h | 40.000 | 100 % |

Comprobado con la producción simulada de cada renacimiento, también con `2x Coins` y `VIP` (R001-T089): ningún paquete paga más
que el siguiente renacimiento, y un producto que sobra nunca paga más que la `Bag`.

**Lo que se sabía al decidirlos:** un jugador activo llega casi siempre al tope. Al final de cada renacimiento, hasta el 7.º, su corral
gana lo de un `Vault` en 1,5 a 15 min, y lo que le falta es `Speed`. Tabla completa en [balance.md](balance.md#tablas-de-precios-en-monedas).
