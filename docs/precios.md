# Precios en Robux

**Provisionales: falta el visto bueno del usuario (R001-T072).** Los propuso el constructor (D88): la
spec no da cifras. Ningún pase ni producto está creado; con ellos aprobados los crea R001-T074.

El juego los lleva en `src/shared/Config/Shop.luau` como `PlannedRobux`. **El jugador nunca los ve en un
servidor publicado:** el panel lee el precio de Roblox. Sirven para crear los productos y para las compras
de prueba en Studio.

| Clave | Nombre | Tipo | Robux | Por qué |
|---|---|---|---|---|
| `SpeedX2` | `x2 Speed` | Producto | 99 | La primera compra ha de ser fácil de decidir |
| `SpeedX4` | `x4 Speed` | Producto | 249 | Cada escalón dobla, y cuesta algo más del doble |
| `SpeedX8` | `x8 Speed` | Producto | 599 | Igual |
| `SpeedX16` | `x16 Speed` | Producto | 1.299 | Igual; la escalera entera son 2.246 |
| `DoubleCoins` | `2x Coins` | Pase | 299 | Permanente y siempre útil |
| `AutoCollect` | `Auto Collect` | Pase | 149 | Comodidad, no poder |
| `Vip` | `VIP` | Pase | 199 | Dos +10 % y la etiqueta |
| `CoinsSmall` | `Bag of Coins` | Producto | 49 | 5 min de producción |
| `CoinsMedium` | `Chest of Coins` | Producto | 199 | 30 min |
| `CoinsLarge` | `Vault of Coins` | Producto | 499 | 2 h |
| `CalmRefill` | `Calm Refill` | Producto | 19 | Impulso a mitad de viaje |
| `InstantRepair` | `Instant Repair` | Producto | 29 | Ahorra 20 s y la vuelta a casa |
| `SecondChance` | `Second Chance` | Producto | 39 | Vale menos que la bestia que salva |

Cada paquete de monedas tiene un mínimo y un tope: ver D88 y D105 en
[decisions.md](../specs/001-lanzamiento/decisions.md).
