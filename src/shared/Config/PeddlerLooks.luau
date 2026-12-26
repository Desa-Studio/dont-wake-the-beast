--!strict
-- PeddlerLooks: how the night peddler looks (spec 009, K): Snoozy Sam, a raccoon in pajamas and a nightcap who
-- sleepwalks with his arms out, a bubble at his nose, and pulls a cart with an awning and a lantern. Blocks with studs, in studs,
-- with the front, the way he comes in, towards -Z and the ground at y = 0.
local BlockTypes = require(script.Parent.Parent.Types.Block)
local BlockKit = require(script.Parent.BlockKit)

type Block = BlockTypes.Block

-- What moves as one: `Blocks` turn around `Pivot`.
export type Joint = { read Pivot: Vector3, read Blocks: { Block } }

-- The room that what covers the player takes, around him: he and his cart apart.
export type Cover = { read Middle: Vector3, read Size: Vector3 }

export type PeddlerLooksConfig = {
	-- Wagon, WheelFront, WheelBack and Lantern; Sam, his Head, his Arms, LegLeft and LegRight; and Bubble.
	read Joints: { [string]: Joint },
	-- Where the light of the lantern is and how it is.
	read Light: { read Color: Color3, read Range: number, read Brightness: number },
	-- The radius of a wheel, for it to roll as it goes.
	read WheelRadius: number,
	-- How many studs he walks in two steps, and how far his legs and his body swing, in degrees.
	read StrideStuds: number,
	read LegDegrees: number,
	read SwayDegrees: number,
	-- How long he breathes in and out, how much his head drops meanwhile, in degrees, and how small his bubble gets.
	read BreathSeconds: number,
	read NodDegrees: number,
	read BubbleLeast: number,
	-- How far the lantern swings, in degrees, and in how long.
	read LanternDegrees: number,
	read LanternSeconds: number,
	-- From farther than this, in studs, he stands still while he sells.
	read MoveReach: number,
	-- What of him gets between the player and their camera, which goes through him: Wagon and Sam. It is seen through
	-- as much as `Inside` with the camera in it and as `Between` in front of it, and changes `Fade` of it per second.
	read Covers: { [string]: Cover },
	read Inside: number,
	read Between: number,
	read Fade: number,
}

local block, turned, glow = BlockKit.block, BlockKit.turned, BlockKit.glow
local rgb, vec = Color3.fromRGB, Vector3.new

local WOOD, DARK_WOOD, PALE_WOOD = rgb(150, 94, 54), rgb(96, 58, 36), rgb(196, 138, 84)
local NIGHT, VIOLET, CREAM = rgb(58, 42, 128), rgb(126, 78, 214), rgb(255, 240, 206)
local GOLD, GLOWING = rgb(255, 200, 62), rgb(236, 150, 24)
local FUR, DARK_FUR, PALE_FUR = rgb(142, 146, 162), rgb(58, 56, 74), rgb(232, 232, 240)
local PAJAMA, STRIPE, SLIPPER = rgb(52, 178, 196), rgb(214, 246, 248), rgb(246, 116, 154)

local function joint(pivot: Vector3, blocks: { Block }): Joint
	return table.freeze({ Pivot = pivot, Blocks = table.freeze(blocks) })
end

-- `block` lying as a disc with its axis along x, as a wheel does.
local function round(made: Block): Block
	return table.freeze({
		Name = made.Name,
		Size = made.Size,
		Offset = made.Offset,
		Color = made.Color,
		Shape = Enum.PartType.Cylinder,
	})
end

local function ball(made: Block): Block
	return table.freeze({
		Name = made.Name,
		Size = made.Size,
		Offset = made.Offset,
		Color = made.Color,
		Shape = Enum.PartType.Ball,
	})
end

-- The two wheels of an axle at `z`, with a cross of spokes and a golden hub.
local function wheels(z: number): Joint
	local blocks = {}
	for _, side in { -1, 1 } do
		local x = side * 4.75
		table.insert(blocks, round(block("Tire", vec(0.6, 3, 3), vec(x, 1.5, z), DARK_WOOD)))
		table.insert(blocks, round(block("Disc", vec(0.7, 2.3, 2.3), vec(x, 1.5, z), PALE_WOOD)))
		table.insert(blocks, block("Spoke", vec(0.8, 2.3, 0.35), vec(x, 1.5, z), DARK_WOOD))
		table.insert(blocks, block("Spoke", vec(0.8, 0.35, 2.3), vec(x, 1.5, z), DARK_WOOD))
		table.insert(blocks, round(block("Hub", vec(1, 0.8, 0.8), vec(x, 1.5, z), GOLD)))
	end
	return joint(vec(0, 1.5, z), blocks)
end

-- The bed, the counter, the back, the posts and the shaft that he pulls it by.
local function wagon(): { Block }
	local blocks = {
		block("Bed", vec(9, 0.8, 5), vec(0, 2.2, 0), DARK_WOOD),
		block("Counter", vec(9, 2, 0.6), vec(0, 3.4, -2.3), WOOD),
		block("CounterTop", vec(9.8, 0.5, 1.7), vec(0, 4.6, -2.6), PALE_WOOD),
		block("Back", vec(8.6, 5.6, 0.5), vec(0, 5.2, 2.2), NIGHT),
		block("Shelf", vec(8.2, 0.35, 1.2), vec(0, 6.2, 1.5), PALE_WOOD),
		block("Beam", vec(9.6, 0.5, 0.5), vec(0, 7.7, -2.2), DARK_WOOD),
		block("Handle", vec(3.9, 0.35, 0.35), vec(2.6, 2.65, -8.75), DARK_WOOD),
	}
	for _, x in { -4.2, 4.2 } do
		table.insert(blocks, block("Post", vec(0.6, 5.4, 0.6), vec(x, 5.2, -2.2), DARK_WOOD))
		table.insert(blocks, block("Side", vec(0.5, 2, 4.4), vec(x, 3.4, 0), WOOD))
	end
	-- One at each side of him, who walks between them.
	for _, x in { 0.75, 4.45 } do
		table.insert(blocks, block("Shaft", vec(0.35, 0.35, 6.4), vec(x, 2.65, -5.6), DARK_WOOD))
	end
	for _, x in { -3, 0, 3 } do
		table.insert(blocks, block("Panel", vec(2.2, 1.2, 0.3), vec(x, 3.4, -2.65), VIOLET))
		table.insert(blocks, ball(block("Stud", vec(0.5, 0.5, 0.5), vec(x, 3.4, -2.8), GOLD)))
	end
	return blocks
end

-- The awning in stripes, which falls to the front and hangs over it, and the moon over it.
local function awning(): { Block }
	local blocks = {}
	for index = 0, 5 do
		local x, color = -4.25 + 1.7 * index, if index % 2 == 0 then VIOLET else CREAM
		local roof = block("Awning", vec(1.7, 0.45, 6.8), vec(x, 8.3, -0.3), color)
		table.insert(blocks, turned(roof, -12, 0, 0))
		table.insert(blocks, block("Fringe", vec(1.7, 1.1, 0.35), vec(x, 7.1, -3.65), color))
		table.insert(blocks, block("Tip", vec(0.9, 0.4, 0.35), vec(x, 6.4, -3.65), color))
	end
	table.insert(blocks, block("Mast", vec(0.35, 1.4, 0.35), vec(0.4, 9.2, 0.6), DARK_WOOD))
	-- A crescent, with its horns to the left.
	for _, piece in
		{
			{ 0.9, 11.2, 0.9, 1.8 },
			{ 0.4, 12.2, 1.1, 0.8 },
			{ 0.4, 10.2, 1.1, 0.8 },
			{ -0.35, 12.7, 1.1, 0.55 },
			{ -0.35, 9.7, 1.1, 0.55 },
		}
	do
		local size, at = vec(piece[3], piece[4], 0.6), vec(piece[1], piece[2], 0.6)
		table.insert(blocks, glow(block("Moon", size, at, GLOWING)))
	end
	return blocks
end

-- What he has to sell: bottles, a chest, a sleeping beast's basket and sacks.
local function wares(): { Block }
	local blocks = {
		block("Chest", vec(1.7, 1, 1.1), vec(-3, 5.35, -2.5), WOOD),
		block("Lid", vec(1.8, 0.4, 1.2), vec(-3, 6, -2.5), GOLD),
		ball(block("Egg", vec(1.1, 1.1, 1.1), vec(0.3, 5.35, -2.5), CREAM)),
		block("Basket", vec(1.6, 0.4, 1.3), vec(0.3, 5, -2.5), PALE_WOOD),
		block("Sack", vec(1.6, 1.8, 1.4), vec(-2.8, 3.5, 0.4), PALE_WOOD),
		block("Tie", vec(0.8, 0.4, 0.8), vec(-2.8, 4.6, 0.4), GOLD),
	}
	for index, color in { rgb(0, 150, 190), rgb(190, 40, 130), rgb(70, 170, 40), rgb(210, 110, 0) } do
		local x = -3.1 + 2 * (index - 1)
		table.insert(blocks, glow(block("Potion", vec(0.9, 0.9, 0.9), vec(x, 6.85, 1.4), color)))
		table.insert(blocks, block("Neck", vec(0.4, 0.4, 0.4), vec(x, 7.45, 1.4), PALE_FUR))
		table.insert(blocks, block("Cork", vec(0.5, 0.25, 0.5), vec(x, 7.7, 1.4), DARK_WOOD))
	end
	return blocks
end

local function joined(...: { Block }): { Block }
	local all = {}
	for _, blocks in { ... } do
		table.move(blocks, 1, #blocks, #all + 1, all)
	end
	return all
end

-- Where he stands, at the side of the shaft, and what he wears there.
local X, Z = 2.6, -6.2

local function at(x: number, y: number, z: number): Vector3
	return vec(X + x, y, Z + z)
end

local SAM: { Block } = {
	block("Belly", vec(2.2, 2.1, 1.7), at(0, 2.35, 0), PAJAMA),
	block("Stripe", vec(2.26, 0.35, 1.76), at(0, 1.75, 0), STRIPE),
	block("Stripe", vec(2.26, 0.35, 1.76), at(0, 2.55, 0), STRIPE),
	block("Collar", vec(1.9, 0.3, 1.5), at(0, 3.45, 0), CREAM),
	ball(block("Button", vec(0.35, 0.35, 0.35), at(0, 2.95, -0.88), GOLD)),
	ball(block("Button", vec(0.35, 0.35, 0.35), at(0, 2.15, -0.88), GOLD)),
	turned(block("Tail", vec(0.9, 0.9, 0.9), at(0, 1.9, 1.2), DARK_FUR), 25, 0, 0),
	turned(block("Tail", vec(1, 1, 0.9), at(0, 2.3, 1.95), FUR), 25, 0, 0),
	turned(block("Tail", vec(1.05, 1.05, 0.9), at(0, 2.75, 2.7), DARK_FUR), 25, 0, 0),
	turned(block("Tail", vec(0.8, 0.8, 0.8), at(0, 3.2, 3.4), FUR), 25, 0, 0),
}

local HEAD: { Block } = {
	block("Head", vec(2.7, 2, 2.1), at(0, 4.55, -0.1), FUR),
	block("Mask", vec(2.76, 0.75, 0.5), at(0, 4.7, -0.95), DARK_FUR),
	block("Snout", vec(1.2, 0.7, 0.7), at(0, 4.05, -1.35), PALE_FUR),
	block("Nose", vec(0.5, 0.35, 0.3), at(0, 4.35, -1.7), DARK_FUR),
	block("Brow", vec(0.8, 0.22, 0.3), at(-0.7, 5.2, -1.12), PALE_FUR),
	block("Brow", vec(0.8, 0.22, 0.3), at(0.7, 5.2, -1.12), PALE_FUR),
	-- Shut, as two smiles.
	block("Lid", vec(0.5, 0.17, 0.12), at(-0.7, 4.58, -1.24), PALE_FUR),
	block("Lid", vec(0.17, 0.24, 0.12), at(-1, 4.72, -1.24), PALE_FUR),
	block("Lid", vec(0.17, 0.24, 0.12), at(-0.4, 4.72, -1.24), PALE_FUR),
	block("Lid", vec(0.5, 0.17, 0.12), at(0.7, 4.58, -1.24), PALE_FUR),
	block("Lid", vec(0.17, 0.24, 0.12), at(1, 4.72, -1.24), PALE_FUR),
	block("Lid", vec(0.17, 0.24, 0.12), at(0.4, 4.72, -1.24), PALE_FUR),
	block("Ear", vec(0.7, 0.8, 0.5), at(-1.1, 5.75, 0.1), DARK_FUR),
	block("Ear", vec(0.7, 0.8, 0.5), at(1.1, 5.75, 0.1), DARK_FUR),
	block("CapBand", vec(2, 0.5, 1.9), at(0, 5.75, 0), CREAM),
	block("Cap", vec(1.8, 0.7, 1.7), at(0.05, 6.3, 0), VIOLET),
	block("Cap", vec(1.4, 0.7, 1.3), at(0.4, 6.95, 0), VIOLET),
	block("Cap", vec(1.1, 0.6, 1), at(1, 7.4, 0), VIOLET),
	turned(block("Cap", vec(0.7, 1.1, 0.7), at(1.7, 7, 0), VIOLET), 0, 0, 25),
	ball(block("PomPom", vec(0.8, 0.8, 0.8), at(1.95, 6.3, 0), CREAM)),
	ball(block("CapStar", vec(0.45, 0.45, 0.45), at(-0.3, 6.35, -0.85), GOLD)),
}

local function arms(): { Block }
	local blocks = {}
	for _, x in { -1.35, 1.35 } do
		table.insert(blocks, block("Sleeve", vec(0.8, 0.8, 1.9), at(x, 3, -1.1), PAJAMA))
		table.insert(blocks, block("Cuff", vec(0.9, 0.9, 0.35), at(x, 3, -1.95), STRIPE))
		table.insert(blocks, block("Paw", vec(0.7, 0.45, 0.6), at(x, 2.95, -2.35), DARK_FUR))
		table.insert(blocks, block("Fingers", vec(0.7, 0.5, 0.25), at(x, 2.6, -2.6), DARK_FUR))
	end
	return blocks
end

local function leg(side: number): Joint
	return joint(at(side * 0.6, 1.4, 0), {
		block("Leg", vec(0.9, 0.9, 1), at(side * 0.6, 0.95, 0), PAJAMA),
		block("Slipper", vec(1.05, 0.55, 1.6), at(side * 0.6, 0.28, -0.2), SLIPPER),
		ball(block("Fluff", vec(0.5, 0.5, 0.5), at(side * 0.6, 0.65, -0.7), CREAM)),
	})
end

local JOINTS: { [string]: Joint } = {
	Wagon = joint(Vector3.zero, joined(wagon(), awning(), wares())),
	WheelFront = wheels(-1.5),
	WheelBack = wheels(1.5),
	Lantern = joint(vec(-4.9, 7.6, -4.4), {
		block("Arm", vec(0.35, 0.35, 2.4), vec(-4.9, 7.7, -3.3), DARK_WOOD),
		block("Hook", vec(0.15, 0.7, 0.15), vec(-4.9, 7.25, -4.4), DARK_FUR),
		block("Hood", vec(1.3, 0.3, 1.3), vec(-4.9, 6.85, -4.4), DARK_FUR),
		glow(block("Flame", vec(0.95, 1.1, 0.95), vec(-4.9, 6.15, -4.4), GLOWING)),
		block("Foot", vec(1.3, 0.3, 1.3), vec(-4.9, 5.45, -4.4), DARK_FUR),
	}),
	Sam = joint(at(0, 0, 0), SAM),
	Head = joint(at(0, 3.6, 0), HEAD),
	Arms = joint(at(0, 3.1, -0.3), arms()),
	LegLeft = leg(-1),
	LegRight = leg(1),
	Bubble = joint(at(0.25, 4.15, -1.75), {
		ball(block("Bubble", vec(1, 1, 1), at(0.6, 4.2, -2.25), rgb(150, 220, 255))),
	}),
}
table.freeze(JOINTS)

-- With the awning and what hangs over the counter; he, from his tail to his fingers.
local COVERS: { [string]: Cover } = {
	Wagon = table.freeze({ Middle = vec(0, 4.75, -0.6), Size = vec(10.6, 9.5, 7.2) }),
	Sam = table.freeze({ Middle = at(0, 4, 0), Size = vec(4, 8, 6) }),
}
table.freeze(COVERS)

local PeddlerLooks: PeddlerLooksConfig = table.freeze({
	Joints = JOINTS,
	Light = table.freeze({ Color = rgb(255, 196, 110), Range = 26, Brightness = 2.2 }),
	WheelRadius = 1.5,
	StrideStuds = 5,
	LegDegrees = 32,
	SwayDegrees = 5,
	BreathSeconds = 3.2,
	NodDegrees = 7,
	BubbleLeast = 0.25,
	LanternDegrees = 9,
	LanternSeconds = 2.6,
	MoveReach = 110,
	Covers = COVERS,
	Inside = 0.95,
	Between = 0.75,
	Fade = 8,
})

return PeddlerLooks
