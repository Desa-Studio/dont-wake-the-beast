--!strict
-- CrownLooks: the shape at the feet of a mutated beast in its pen, which tells its mutation without its
-- color (spec 007, J4): a sun under a Golden, shards of ice that float round a Crystal and a pool of dark
-- under a Shadow. Of a beast whose body is `Reach` studs from its middle; a smaller one has a smaller one.

-- One of its pieces, `At` from the ground under the middle of the beast. A ring lies on the ground, `Band`
-- studs wide and `Angle` degrees long; a cone has its base there and points along its -Z.
export type Piece = {
	read Shape: "Ring" | "Cone",
	read At: CFrame,
	read Radius: number,
	-- Of a ring, how wide its band is; of a cone, how long it is.
	read Long: number,
	read Angle: number,
	read Color: Color3,
	read Clear: number,
}

export type CrownLook = {
	read Pieces: { Piece },
	-- How far it goes up and down, and how long it takes.
	read Floats: number,
	read FloatSeconds: number,
}

local rgb = Color3.fromRGB
local frozen = table.freeze
local FLAT = CFrame.Angles(math.pi / 2, 0, 0)
-- How far out the shapes stand.
local OUT = 4.9
-- The dark one is what is seen on grass, which is as light as the gold, and on snow.
local GOLD = frozen({ Body = rgb(255, 160, 20), Dark = rgb(150, 84, 10) })
local ICE = frozen({ Light = rgb(232, 252, 255), Dark = rgb(24, 92, 150) })
local VIOLET = frozen({ Body = rgb(130, 60, 210), Dark = rgb(26, 10, 48) })

-- `size` is its radius and how wide its band is.
local function ring(
	up: number,
	size: { number },
	color: Color3,
	arc: { read Start: number, read Angle: number, read Clear: number }?
): Piece
	local start = if arc then arc.Start else 0
	return frozen({
		Shape = "Ring" :: "Ring",
		At = CFrame.new(0, up, 0) * CFrame.Angles(0, start, 0) * FLAT,
		Radius = size[1],
		Long = size[2],
		Angle = if arc then arc.Angle else 360,
		Color = color,
		Clear = if arc then arc.Clear else 0,
	})
end

local function cone(at: CFrame, radius: number, long: number, color: Color3): Piece
	return frozen({
		Shape = "Cone" :: "Cone",
		At = at,
		Radius = radius,
		Long = long,
		Angle = 360,
		Color = color,
		Clear = 0,
	})
end

-- A long ray and a short one, in turns.
local function sun(): { Piece }
	local pieces = { ring(0.12, { OUT, 1.1 }, GOLD.Dark), ring(0.2, { 4.5, 0.4 }, GOLD.Body) }
	for index = 1, 12 do
		local turn = CFrame.new(0, 0.2, 0) * CFrame.Angles(0, index * math.pi / 6, 0)
		local isLong = index % 2 == 0
		local color = if isLong then GOLD.Dark else GOLD.Body
		table.insert(
			pieces,
			cone(turn * CFrame.new(0, 0, -OUT), 0.6, if isLong then 2.4 else 1.3, color)
		)
	end
	return pieces
end

-- Each shard is two cones back to back, the one that looks down the short one.
local function shards(): { Piece }
	local pieces = {}
	for index = 1, 5 do
		local isHigh = index % 2 == 0
		local size = if isHigh then 0.8 else 1.15
		local at = CFrame.Angles(0, index * math.pi * 2 / 5, 0)
			* CFrame.new(0, if isHigh then 3.6 else 2, -OUT)
			* CFrame.Angles(math.rad(-14), 0, 0)
		local up, down =
			at * CFrame.Angles(math.pi / 2, 0, 0), at * CFrame.Angles(-math.pi / 2, 0, 0)
		table.insert(pieces, cone(up, 0.55 * size, 1.9 * size, ICE.Light))
		table.insert(pieces, cone(down, 0.55 * size, 1.1 * size, ICE.Dark))
	end
	return pieces
end

local function pool(): { Piece }
	local pieces =
		{ ring(0.12, { 5.4, 5.35 }, VIOLET.Dark, { Start = 0, Angle = 360, Clear = 0.25 }) }
	for index, share in { 0.3, 0.24, 0.2 } do
		local arc = { Start = index * 2.2, Angle = 360 * share, Clear = 0 }
		table.insert(pieces, ring(0.2, { 6.2 - index * 0.25, 0.4 }, VIOLET.Body, arc))
	end
	return pieces
end

local LOOKS: { [string]: CrownLook } = {
	Golden = frozen({ Pieces = frozen(sun()), Floats = 0, FloatSeconds = 3 }),
	Crystal = frozen({ Pieces = frozen(shards()), Floats = 0.18, FloatSeconds = 3 }),
	Shadow = frozen({ Pieces = frozen(pool()), Floats = 0, FloatSeconds = 3 }),
}
frozen(LOOKS)

return frozen({
	Looks = LOOKS,
	-- How far from its middle the body these are drawn for reaches, and how much of its size the crown of a
	-- small beast and of a huge one is at least and at most.
	Reach = 4,
	Least = 0.5,
	Most = 1.4,
	-- How big it is under who carries one in their arms, as if they were a beast that reaches this far, and how
	-- near the camera they must be to have it.
	CarriedReach = 2.6,
	CarriedStuds = 120,
	-- How near the camera a pen must be for its beasts to have theirs and their light.
	PenStuds = 260,
	-- How fast it turns, in degrees per second.
	Turn = 22,
})
