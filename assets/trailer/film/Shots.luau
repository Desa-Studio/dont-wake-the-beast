--!strict
-- Shots: what each shot of the trailer needs and what its camera does, by the ids of assets/trailer/shots.json.
-- Every number is a place of the map or a second since the slate, so the same shot comes out of any version of the game.
export type Beast = { species: string, at: Vector3, facing: Vector3? }

-- What the camera knows of the scene in this frame: where the player is and the beast of the shot.
export type World = { root: Vector3, beast: Vector3, home: Vector3 }

export type Shot = {
	seconds: number,
	-- Where the player stands when it begins, and which way they look.
	from: Vector3,
	facing: Vector3,
	-- Where they walk to, each from its second on; nothing, and they stay. With `home`, counted from the delivery zone of
	-- their plot, which is not the same in every server.
	walk: { { at: number, to: Vector3, home: boolean? } }?,
	-- How many studs per second they go at, at most; as fast as they can without it.
	pace: number?,
	-- The seconds between which they hold Capture and Sprint.
	capture: { number }?,
	sprint: { number }?,
	-- The beasts that sleep there: the first is the one of the shot. No other sleeps near.
	beasts: { Beast }?,
	-- The first beast is in the arms when it begins, with this much of its sleep left.
	carries: number?,
	-- Takes that much of the bar at that second.
	drops: { { at: number, loss: number } }?,
	-- How many beasts fill the pen of the player before it begins.
	pen: { string }?,
	cart: boolean?,
	-- The pieces of the HUD that stay; without them the screen is clean.
	hud: { string }?,
	camera: (t: number, world: World) -> (CFrame, number),
}

local V = Vector3.new

local function ease(t: number, from: number, to: number): number
	local x = math.clamp((t - from) / (to - from), 0, 1)
	return x * x * (3 - 2 * x)
end

local function look(from: Vector3, to: Vector3): CFrame
	return CFrame.lookAt(from, to)
end

-- From one view to another between two seconds.
local function glide(t: number, first: number, last: number, a: CFrame, b: CFrame): CFrame
	return a:Lerp(b, ease(t, first, last))
end

local Shots: { [string]: Shot } = {}

-- On tiptoe before the head of the sleeping Bull.
Shots.A1 = {
	seconds = 3.2,
	from = V(-92, 4, -268),
	facing = V(0, 0, -1),
	walk = { { at = -0.6, to = V(-92, 4, -330) } },
	pace = 9,
	camera = function(t: number): (CFrame, number)
		return glide(
			t,
			0,
			3.2,
			look(V(-48, 2.2, -272), V(-130, 20, -291)),
			look(V(-51, 2.2, -274), V(-130, 20, -291))
		),
			58
	end,
}

-- The Thundernap from up close, and somebody who comes for it.
Shots.A2 = {
	seconds = 2.8,
	from = V(24, 4, -262),
	facing = V(-1, 0, 0),
	walk = { { at = 0, to = V(16.5, 4, -262) } },
	pace = 6,
	beasts = { { species = "meadow_epic", at = V(10, 0, -262), facing = V(0.3, 0, 1) } },
	camera = function(t: number, world: World): (CFrame, number)
		local b = world.beast
		return glide(
			t,
			0,
			2.8,
			look(b + V(3, 2.4, 13), b + V(1.5, 3, 0)),
			look(b + V(2, 2, 10.5), b + V(1.2, 2.8, 0))
		),
			52
	end,
}

Shots.A3 = {
	seconds = 2.8,
	from = V(15.5, 4, -262),
	facing = V(-1, 0, 0),
	capture = { 0, 2.2 },
	beasts = { { species = "meadow_epic", at = V(10, 0, -262), facing = V(0.3, 0, 1) } },
	camera = function(t: number): (CFrame, number)
		local b = V(10, 0, -262)
		return glide(
			t,
			0,
			2.6,
			look(b + V(6, 3, 15), b + V(3, 3.4, 0)),
			look(b + V(8, 1.6, 12), b + V(4, 5, 0))
		),
			55
	end,
}

-- Home under the ribs of the mammoth, the camera ahead and going back.
Shots.A4 = {
	seconds = 4.2,
	from = V(-12, 4, -252),
	facing = V(0, 0, 1),
	walk = { { at = -0.5, to = V(-22, 4, -120) } },
	pace = 15,
	beasts = { { species = "meadow_epic", at = V(-12, 0, -258) } },
	carries = 92,
	hud = { "SleepBar" },
	camera = function(t: number, world: World): (CFrame, number)
		local r = world.root
		return look(r + V(5, 2.5, 15 - 2 * ease(t, 0, 4)), r + V(0, 3, 0)), 62
	end,
}

Shots.A5 = {
	seconds = 2.8,
	from = V(6, 4, -128),
	facing = V(0, 0, 1),
	walk = { { at = -0.5, to = V(6, 4, -40) } },
	pace = 20,
	beasts = { { species = "meadow_epic", at = V(6, 0, -132) } },
	carries = 62,
	hud = { "SleepBar" },
	camera = function(_: number, world: World): (CFrame, number)
		local r = world.root
		return look(r + V(-9, 1.2, 9), r + V(0, 2.6, 0)), 62
	end,
}

-- Silence, and its eyes open.
Shots.A6 = {
	seconds = 2.2,
	from = V(6, 4, -96),
	facing = V(0, 0, 1),
	beasts = { { species = "meadow_epic", at = V(6, 0, -100) } },
	carries = 6,
	hud = { "SleepBar" },
	camera = function(t: number, world: World): (CFrame, number)
		local r = world.root
		return glide(
			t,
			0,
			2.2,
			look(r + V(5, 4.6, 8), r + V(0, 4.4, 0)),
			look(r + V(3.4, 4.6, 6), r + V(0, 4.5, 0))
		),
			45
	end,
}

Shots.A7 = {
	seconds = 3.2,
	from = V(6, 4, -110),
	facing = V(0, 0, 1),
	beasts = { { species = "meadow_epic", at = V(6, 0, -114) } },
	carries = 3,
	drops = { { at = 0.1, loss = 50 } },
	camera = function(t: number, world: World): (CFrame, number)
		local r = V(6, 3, -110)
		return look(
			r + V(8, 1, 17),
			r + V(-2, 2.4, 0):Lerp(world.beast - r + V(0, 2, 0), 0.4 * ease(t, 1.4, 3))
		),
			62
	end,
}

-- The pen, full, from a crane.
Shots.A8 = {
	seconds = 2.8,
	from = V(-6, 4, 8),
	facing = V(0, 0, 1),
	pen = {
		"meadow_epic",
		"meadow_rare",
		"meadow_uncommon",
		"meadow_common",
		"meadow_rare",
		"meadow_epic",
		"meadow_uncommon",
		"meadow_common",
	},
	camera = function(t: number, world: World): (CFrame, number)
		local pen = world.beast
		return glide(
			t,
			0,
			2.8,
			look(pen + V(9, 4, -19), pen + V(0, 1.5, 0)),
			look(pen + V(4, 13, -20), pen + V(0, 1, 0))
		),
			60
	end,
}

-- One of the far biomes, going in.
local function biome(from: Vector3, to: Vector3): Shot
	return {
		seconds = 1.6,
		-- The player is out of sight, near enough for the map to be there.
		from = V(from.X, 4, from.Z + 14),
		facing = V(0, 0, -1),
		camera = function(t: number): (CFrame, number)
			local step = (to - from).Unit * 9
			return glide(t, -0.6, 2.2, look(from, to), look(from + step, to + step)), 66
		end,
	}
end
Shots.A9a = biome(V(8, 9, -478), V(0, 12, -600))
Shots.A9b = biome(V(14, 9, -1070), V(-30, 14, -1200))
Shots.A9c = biome(V(4, 9, -1290), V(-10, 16, -1400))
Shots.A9d = biome(V(2, 9, -1690), V(0, 22, -1800))

-- The cart with several asleep, from side to side.
Shots.A10 = {
	seconds = 2.8,
	from = V(-34, 4, -44),
	facing = V(1, 0, 0),
	walk = { { at = -0.5, to = V(60, 4, -44) } },
	pace = 18,
	beasts = {
		{ species = "meadow_epic", at = V(-36, 0, -44) },
		{ species = "meadow_rare", at = V(-38, 0, -44) },
		{ species = "meadow_uncommon", at = V(-40, 0, -44) },
	},
	carries = 95,
	cart = true,
	camera = function(_: number, world: World): (CFrame, number)
		local r = world.root
		return look(V(r.X - 2, 3.4, r.Z + 19), r + V(-6, 2, 0)), 60
	end,
}

-- The head of the Bull again, for the title.
Shots.A11 = {
	seconds = 5,
	from = V(-60, 4, -240),
	facing = V(0, 0, -1),
	camera = function(t: number): (CFrame, number)
		return glide(
			t,
			0,
			5,
			look(V(-72, 7, -283), V(-130, 18, -291)),
			look(V(-80, 8, -285), V(-130, 18, -291))
		),
			56
	end,
}

-- The clips, upright: each in one go, so that the only cuts are those of the edit.

-- Home with the bar going down, over every pothole of the way.
Shots.clip1 = {
	seconds = 15.6,
	from = V(-40, 4, -196),
	facing = V(0, 0, 1),
	walk = {
		{ at = 0.9, to = V(-52, 4, -62) },
		{ at = 8.4, to = V(0, 4, -2), home = true },
	},
	pace = 19,
	beasts = { { species = "meadow_epic", at = V(-40, 0, -200) } },
	carries = 100,
	hud = { "SleepBar" },
	camera = function(_: number, world: World): (CFrame, number)
		local r = world.root
		return look(r + V(4, 3, 15), r + V(0, 3.4, 0)), 66
	end,
}

-- Along four sleepers, each bigger, up to what looked like a hill.
Shots.clip2 = {
	seconds = 14.6,
	from = V(22, 4, -284),
	facing = V(-1, 0, 0),
	walk = { { at = 0, to = V(-78, 4, -284) } },
	pace = 7,
	beasts = {
		{ species = "meadow_common", at = V(15, 0, -290), facing = V(0.4, 0, 1) },
		{ species = "meadow_uncommon", at = V(1, 0, -290), facing = V(0.4, 0, 1) },
		{ species = "meadow_rare", at = V(-13, 0, -291), facing = V(0.4, 0, 1) },
		{ species = "meadow_epic", at = V(-28, 0, -292), facing = V(0.4, 0, 1) },
	},
	camera = function(t: number): (CFrame, number)
		local x = 15 - 7 * math.min(t, 8)
		local along = look(V(x, 3.4, -271), V(x, 2.6, -290))
		local up = look(V(-40, 3, -276), V(-104, 25, -291))
		return along:Lerp(up, ease(t, 7.6, 10)), 62 + 10 * ease(t, 7.6, 10)
	end,
}

-- The same way twice: slowly, and it never knows.
Shots.clip3a = {
	seconds = 6,
	from = V(17, 4, -262),
	facing = V(-1, 0, 0),
	walk = { { at = 0, to = V(4.5, 4, -262) } },
	pace = 5.5,
	capture = { 2.8, 5.4 },
	beasts = { { species = "meadow_rare", at = V(0, 0, -262), facing = V(0.5, 0, 1) } },
	camera = function(t: number): (CFrame, number)
		return glide(
			t,
			0,
			5,
			look(V(5, 3, -243), V(4.5, 3.4, -262)),
			look(V(5, 3, -246), V(4, 3.8, -262))
		),
			60
	end,
}

-- And running: it hears.
Shots.clip3b = {
	seconds = 5.6,
	from = V(46, 4, -262),
	facing = V(-1, 0, 0),
	walk = { { at = -0.5, to = V(4.5, 4, -262) } },
	sprint = { -0.8, 2.4 },
	capture = { 2.6, 4 },
	hud = { "Toasts" },
	beasts = { { species = "meadow_rare", at = V(0, 0, -262), facing = V(0.5, 0, 1) } },
	camera = function(t: number): (CFrame, number)
		return glide(
			t,
			1.8,
			3,
			look(V(5, 3, -243), V(4.5, 3.4, -262)),
			look(V(4, 2.4, -252), V(1, 2.2, -262))
		),
			60
	end,
}

return Shots
