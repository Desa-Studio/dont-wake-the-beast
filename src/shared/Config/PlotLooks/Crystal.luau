--!strict
-- PlotLooks/Crystal: the pen from the sixth rebirth: violet stone that crystals break out of, on every
-- post, over the gate and, as tall as trees, behind it.
local PlotLook = require(script.Parent.Parent.Parent.Types.PlotLook)
local BlockKit = require(script.Parent.Parent.BlockKit)
local Kit = require(script.Parent.Kit)

local STONE = Color3.fromRGB(86, 66, 138)
local DEEP = Color3.fromRGB(56, 42, 96)
local VIOLET = Color3.fromRGB(112, 58, 176)
local AQUA = Color3.fromRGB(28, 132, 168)
local PALE = Color3.fromRGB(206, 178, 255)

local block, glow, turned = BlockKit.block, BlockKit.glow, BlockKit.turned

-- One of the crystals as tall as trees, `high` studs, that lean out of the slope at `at`.
local function needle(at: Vector3, high: number, lean: number, color: Color3): PlotLook.Block
	local middle = at + Vector3.new(-math.sin(math.rad(lean)) * high / 2, high / 2, 0)
	return turned(block("Needle", Vector3.new(3.4, high, 3.4), middle, color), 0, 0, lean)
end

local Crystal: PlotLook.Look = table.freeze({
	From = 6,
	Pen = Kit.set(
		Kit.join({
			Kit.rail({ Up = 1.5, Thick = 1.3, Tall = 1.3, Color = STONE }),
			Kit.rail({ Up = 3.5, Thick = 1.3, Tall = 1.3, Color = STONE }),
			Kit.rail({ Up = 2.5, Thick = 0.6, Tall = 0.7, Color = AQUA, Glows = true }),
			Kit.posts("odd", function()
				return { block("Post", Vector3.new(1.7, 5.4, 1.7), Vector3.new(0, 2.7, 0), DEEP) }
			end),
			Kit.posts("odd", function()
				return {
					turned(
						glow(
							block(
								"Crystal",
								Vector3.new(1.5, 6.4, 1.5),
								Vector3.new(0, 8.8, 0),
								VIOLET
							)
						),
						0,
						45,
						-10
					),
				}
			end),
			Kit.posts("even", function()
				return {
					turned(
						glow(block("Shard", Vector3.new(1.1, 3, 1.1), Vector3.new(0, 6.6, 0), AQUA)),
						0,
						45,
						14
					),
				}
			end),
			Kit.edge(DEEP),
			Kit.lamps(DEEP, VIOLET),
			{
				needle(Vector3.new(10, 3, 57), 27, -6, STONE),
				glow(needle(Vector3.new(14, 3, 55), 18, -13, VIOLET)),
				needle(Vector3.new(6, 3, 55), 16, 10, PALE),
				glow(needle(Vector3.new(16, 3, 59), 11, -20, AQUA)),
			},
		}),
		{},
		{
			Kit.piece("IceSpires", Vector3.new(-11, 3, 59), 1, 0, { Tint = PALE, Glow = VIOLET }),
			Kit.piece("IceCrystals", Vector3.new(0, 14.8, 0.5), 0.6, 0, { Tint = PALE }),
		}
	),
	Token = Kit.set({}, {}, { Kit.piece("IceCrystals", Vector3.zero, 0.25, 0) }),
})

return Crystal
