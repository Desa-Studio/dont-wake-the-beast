--!strict
-- A small game for the cases of tools/launch: the same documents and tables, with fewer rows.
local LaunchPlan = require("../lib/LaunchPlan")

local LaunchFixture = {}

LaunchFixture.SHOP = [[
local PRODUCTS: { [string]: Product } = {
	SpeedX2 = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "x2 Speed",
	}),
	SpeedX256 = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "x256 Speed",
	}),
}
local PASSES: { [string]: Product } = {
	Vip = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "VIP",
	}),
}
]]

LaunchFixture.BADGES = "local IDS = {\n\tFirstBeast = 0,\n\tFullPen = 0,\n}\n"

LaunchFixture.ENVIRONMENT = table.concat({
	"| Qué | Valor |",
	"|---|---|",
	"| Grupo | Desa Studio, `592` |",
	"| Cuenta del ensayo | `148` |",
	"| Universo de pruebas | `111` |",
	"| Lugar de pruebas | `222` |",
	"| Universo de producción | `333` |",
	"| Lugar de producción | `444` |",
	"",
	"| Almacén | Tipo | Clave | Qué guarda |",
	"|---|---|---|---|",
	"| `PlayerProfiles` | Normal, por ProfileStore (D41) | `Player_<UserId>` | El perfil |",
	"| `BestSpeed` | Ordenado (D140) | `Player_<UserId>` | La marca |",
}, "\n")

local PRICES = [[
| Clave | Nombre | Tipo | Robux | Por qué |
|---|---|---|---|---|
| `SpeedX2` | `x2 Speed` | Producto | 5 | Fácil |
| `SpeedX256` | `x256 Speed` | Producto | 299 | Igual |
| `Vip` | `VIP` | Pase | 199 | Dos |
]]

local BADGE_LIST = [[
| Día | Clave | Name | Description | Cómo se gana |
|---|---|---|---|---|
| 1 | `FirstBeast` | First Catch! | Bring your first sleeping beast home. | La primera |
| 2 | `FullPen` | Full House | Fill your pen with beasts. | El corral lleno |
]]

local PAGE = [[
## Nombre

**`Carry a Sleeping Beast`** Lo eligió el usuario.

## Descripción

### Inglés (la principal)

```text
Sneak up!

🤫 SNEAK: Walk.
```

### Español de Latinoamérica

Nombre: `Carga una bestia dormida`

```text
¡Acércate!
```

### Portugués de Brasil

Nombre: `Carregue uma fera dormindo`

```text
Chegue de fininho!
```
]]

local TEXTS =
	'Key,Context,Example,Source,es,pt\r\nshop,,shop,Shop,Tienda,Loja\r\nhi,,hi,"Hi, you",Hola,Oi\r\nbye,,bye,Bye,Chao,Tchau\r\n'

local function product(name: string, text: string, icon: string, robux: number): LaunchPlan.Sold
	return {
		TestId = 0,
		LiveId = 0,
		DisplayName = name,
		EffectText = text,
		Icon = icon,
		PlannedRobux = robux,
	}
end

-- What tools/launch reads, for the small game. Each call gives new tables: a case may change them.
function LaunchFixture.sources(): LaunchPlan.Sources
	return {
		environment = LaunchFixture.ENVIRONMENT,
		prices = PRICES,
		badges = BADGE_LIST,
		page = PAGE,
		texts = TEXTS,
		products = {
			SpeedX2 = product("x2 Speed", "Train 2x faster", "SpeedX2", 5),
			SpeedX256 = product("x256 Speed", "Train 256x faster", "SpeedX256", 299),
		},
		passes = { Vip = product("VIP", "[VIP] tag", "Vip", 199) },
		badgeIds = { FirstBeast = 0, FullPen = 0 },
		title = "Carry a Sleeping Beast",
		seats = 8,
		exists = function(_: string): boolean
			return true
		end,
	}
end

return LaunchFixture
