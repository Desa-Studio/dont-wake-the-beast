--!strict
-- Bed: the bed of dreams of each pen, where one beast sleeps until it wakes up a size bigger (spec 010, P):
-- where it stands on its plot, its blocks and how big a beast may be in it. Lengths are studs. In its own
-- space the pillow is towards +X and who looks from the pen sees it from -Z.
local Block = require(script.Parent.Parent.Types.Block)

type Block = Block.Block

-- A block that takes the colour of the plot instead of its own.
export type Cloth = Block & { read Owned: boolean? }

export type BedConfig = {
	-- From the middle of the front edge of the plot: the ground under the middle of the bed, over the fence.
	read At: Vector3,
	-- The room of the wood, without the blanket that hangs over the fence.
	read Size: Vector3,
	-- Where who uses the bed stands, inside the fence.
	read SpotZ: number,
	-- The room a BIG beast takes in it: across, tall and long. A small species is drawn up to `Times` as big as
	-- it is, so that whoever goes by sees who sleeps there.
	read Most: Vector3,
	read Times: number,
	-- How much who sleeps turns its face to who looks from the pen, in degrees.
	read Turn: number,
	-- How high the mattress is, and how deep a beast sinks into it.
	read Top: number,
	read Sink: number,
	-- Where the snout of the sleeper is along the bed.
	read Snout: number,
	read Frame: { Cloth },
	-- The blanket of the empty bed, open for who comes.
	read Blanket: { Cloth },
	-- The blanket over a sleeper: how much of its length and of its height it covers, from the tail and from the
	-- mattress, how much wider than its body it is, and how thick its white hem is.
	read Cover: {
		read Share: number,
		read Tall: number,
		read Loose: number,
		read Hem: number,
	},
	-- The letters that come out of a sleeper: how long one floats, how many there are at once, how far they
	-- rise and drift, and how big they get.
	read Letters: {
		read Seconds: number,
		read Count: number,
		read Rise: number,
		read Drift: number,
		read Size: number,
		read Color: Color3,
	},
	-- The morning: when it is as big as it will be, each jump, when it leaps into the pen and when it is over.
	read Morning: {
		read GrowFrom: number,
		read GrowSeconds: number,
		read JumpStuds: number,
		read Jumps: number,
		read LeapFrom: number,
		read Seconds: number,
	},
	-- The light of the moon on the side everybody sees, which is always in the shade: where it is from the bed.
	read Lamp: {
		read At: Vector3,
		read Color: Color3,
		read Range: number,
		read Brightness: number,
	},
	-- From how far of the camera the letters of a sleeper move and its sign is read: that of the own plot from
	-- farther.
	read NearStuds: number,
	-- From how far of the camera, at most, the player counts as seeing who waits for them there; and from how far of
	-- their character a tap on it opens the pen.
	read SeenStuds: number,
	read TapStuds: number,
	read SignStuds: number,
	read OwnSignStuds: number,
	-- Where the sign hangs from: over the bed; and for a camera nearer than `SignNear`, where the top of the screen
	-- would cover it, `SignHigh` over the ground and `SignOut` before the bed, on the side of the camera.
	-- `SignSlack`, the studs more that a place lasts.
	read SignOver: Vector3,
	read SignHigh: number,
	read SignOut: number,
	read SignNear: number,
	read SignSlack: number,
}

local NIGHT = Color3.fromRGB(92, 78, 186)
local NIGHT_DARK = Color3.fromRGB(62, 52, 138)
local NIGHT_LIGHT = Color3.fromRGB(138, 122, 226)
local CREAM = Color3.fromRGB(255, 244, 224)
local WHITE = Color3.fromRGB(255, 255, 255)
local MOON = Color3.fromRGB(255, 214, 92)
local NEON = Enum.Material.Neon

local function block(name: string, size: Vector3, offset: Vector3, color: Color3): Cloth
	return table.freeze({ Name = name, Size = size, Offset = offset, Color = color })
end

local function lit(name: string, size: Vector3, offset: Vector3): Cloth
	return table.freeze({ Name = name, Size = size, Offset = offset, Color = MOON, Material = NEON })
end

-- Of the colour of the plot.
local function cloth(name: string, size: Vector3, offset: Vector3): Cloth
	return table.freeze({ Name = name, Size = size, Offset = offset, Color = WHITE, Owned = true })
end

local function pillow(name: string, size: Vector3, offset: Vector3): Cloth
	return table.freeze({
		Name = name,
		Size = size,
		Offset = offset,
		Color = WHITE,
		Tilt = Vector3.new(0, 0, -20),
	})
end

local Bed: BedConfig = table.freeze({
	At = Vector3.new(10.5, 4, 52.1),
	Size = Vector3.new(13, 10, 6),
	SpotZ = 45.5,
	Most = Vector3.new(5.8, 5.6, 8.6),
	Times = 1.9,
	Turn = 16,
	Top = 6.4,
	Sink = 0.2,
	Snout = 3.7,
	Frame = table.freeze({
		block("Leg", Vector3.new(1.4, 5, 1.4), Vector3.new(-5.7, 1.4, -2.2), NIGHT_DARK),
		block("Leg", Vector3.new(1.4, 5, 1.4), Vector3.new(5.7, 1.4, -2.2), NIGHT_DARK),
		block("Rail", Vector3.new(12, 1.4, 5.8), Vector3.new(0, 3.8, 0), NIGHT),
		block("Footboard", Vector3.new(1, 5, 6), Vector3.new(-6, 5.1, 0), NIGHT),
		block("FootCap", Vector3.new(1.5, 0.9, 6), Vector3.new(-6, 8, 0), NIGHT_LIGHT),
		block("Headboard", Vector3.new(1, 8.4, 6), Vector3.new(6, 6.8, 0), NIGHT),
		block("HeadCap", Vector3.new(1.5, 0.9, 6), Vector3.new(6, 11.4, 0), NIGHT_LIGHT),
		block("Mattress", Vector3.new(11, 1.6, 5.6), Vector3.new(0, 5.2, 0), CREAM),
		block("Topper", Vector3.new(11, 0.5, 5), Vector3.new(0, 6.15, 0), WHITE),
		pillow("Pillow", Vector3.new(1.5, 3, 4.8), Vector3.new(4.7, 7.7, 0)),
		pillow("PillowFluff", Vector3.new(2, 2.2, 4), Vector3.new(4.6, 7.7, 0)),
		-- A moon over the head: from the plaza it says what this is.
		block("MoonPole", Vector3.new(0.5, 1.2, 0.5), Vector3.new(6, 12.4, 0), NIGHT_DARK),
		lit("Moon", Vector3.new(1, 2, 1), Vector3.new(6.5, 14.5, 0)),
		lit("Moon", Vector3.new(1.2, 1, 1), Vector3.new(5.9, 15.9, 0)),
		lit("Moon", Vector3.new(1.2, 1, 1), Vector3.new(5.9, 13.1, 0)),
		lit("Moon", Vector3.new(0.9, 0.6, 1), Vector3.new(5, 16.3, 0)),
		lit("Moon", Vector3.new(0.9, 0.6, 1), Vector3.new(5, 12.8, 0)),
	}),
	Blanket = table.freeze({
		cloth("Blanket", Vector3.new(6.6, 0.8, 6.2), Vector3.new(-2, 6.7, 0)),
		cloth("BlanketFluff", Vector3.new(5.6, 0.5, 5), Vector3.new(-2.2, 7.3, 0)),
		cloth("BlanketSide", Vector3.new(6.6, 3, 0.5), Vector3.new(-2, 5.5, -3.1)),
		block("Hem", Vector3.new(1.5, 1.1, 6.4), Vector3.new(1.9, 6.8, 0), WHITE),
		block("HemSide", Vector3.new(1.5, 3.1, 0.6), Vector3.new(1.9, 5.6, -3.15), WHITE),
		lit("Star", Vector3.new(0.9, 0.9, 0.2), Vector3.new(-4, 5.2, -3.4)),
		lit("Star", Vector3.new(0.6, 0.6, 0.2), Vector3.new(-2, 6.1, -3.4)),
		lit("Star", Vector3.new(0.8, 0.8, 0.2), Vector3.new(-0.2, 5, -3.4)),
	}),
	Cover = table.freeze({ Share = 0.42, Tall = 0.8, Loose = 0.6, Hem = 0.6 }),
	Letters = table.freeze({
		Seconds = 3.6,
		Count = 3,
		Rise = 4.6,
		Drift = 2.4,
		Size = 1.7,
		Color = Color3.fromRGB(236, 230, 255),
	}),
	Morning = table.freeze({
		GrowFrom = 0.5,
		GrowSeconds = 0.55,
		JumpStuds = 2.4,
		Jumps = 2,
		LeapFrom = 2.3,
		Seconds = 3,
	}),
	Lamp = table.freeze({
		At = Vector3.new(2, 11, -6),
		Color = Color3.fromRGB(255, 226, 150),
		Range = 13,
		Brightness = 1.6,
	}),
	NearStuds = 70,
	SeenStuds = 45,
	TapStuds = 40,
	SignStuds = 70,
	OwnSignStuds = 90,
	SignOver = Vector3.new(0, 17.8, 0),
	SignHigh = 4.1,
	SignOut = 1,
	SignNear = 42,
	SignSlack = 4,
})

return Bed
