--!strict
-- Shots: what each shot of the trailer needs and what its camera does, by the ids of assets/trailer/shots.json.
-- Every number is a place of the map or a second since the slate, so the same shot comes out of any version of the game.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)

export type Beast = { species: string, at: Vector3, facing: Vector3? }

-- What the camera knows of the scene in this frame: where the player is and the beast of the shot.
export type World = { root: Vector3, beast: Vector3, home: Vector3 }

export type Shot = {
	seconds: number,
	-- Where the player stands when it begins, and which way they look.
	from: Vector3,
	facing: Vector3,
	-- `from` and `beasts` are counted from the delivery zone of their plot.
	atHome: boolean?,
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
	-- Seconds before it begins at which the beast is in the arms already, for a drop that needs them.
	early: number?,
	-- How many beasts fill the pen of the player before it begins.
	pen: { string }?,
	cart: boolean?,
	-- The giant that opens its eyes in it.
	wakes: string?,
	-- By night, in its deep part.
	night: boolean?,
	-- Whether the companion of the player is in it.
	pet: boolean?,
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
	seconds = 3.4,
	from = V(-75, 4, -264),
	facing = V(0, 0, -1),
	walk = { { at = -0.4, to = V(-75, 4, -330) } },
	pace = 6,
	camera = function(t: number): (CFrame, number)
		return glide(
			t,
			0,
			3.4,
			look(V(-54, 1.5, -278), V(-110, 19, -290)),
			look(V(-57, 1.5, -279), V(-110, 19, -290))
		),
			54
	end,
}

-- The Thundernap from up close, and somebody who comes for it.
Shots.A2 = {
	seconds = 3,
	from = V(-4, 4, -276),
	facing = V(0, 0, 1),
	walk = { { at = -0.6, to = V(-5, 4, -266.5) } },
	pace = 3.2,
	beasts = { { species = "meadow_epic", at = V(-8, 0, -262), facing = V(0.9, 0, 0.45) } },
	camera = function(t: number): (CFrame, number)
		return glide(
			t,
			0,
			3,
			look(V(6, 2, -260.5), V(-7, 2.9, -264.5)),
			look(V(4.5, 1.8, -261), V(-7, 2.9, -264.5))
		),
			52
	end,
}

Shots.A3 = {
	seconds = 3,
	from = V(-5, 4, -267),
	facing = V(-0.5, 0, 1),
	-- The hold takes two seconds: the end of it is what is seen.
	capture = { -1.1, 1.8 },
	beasts = { { species = "meadow_epic", at = V(-8, 0, -262), facing = V(0.9, 0, 0.45) } },
	camera = function(t: number): (CFrame, number)
		return glide(
			t,
			0.7,
			1.6,
			look(V(5, 2.2, -261), V(-7, 2.9, -264.5)),
			look(V(2, 2.6, -262), V(-5, 3.4, -266.5))
		),
			52
	end,
}

-- Home under the ribs of the mammoth, the camera ahead and going back.
Shots.A4 = {
	seconds = 4.4,
	from = V(-12, 4, -256),
	facing = V(0, 0, 1),
	walk = { { at = -0.8, to = V(-24, 4, -120) } },
	pace = 15,
	beasts = { { species = "meadow_epic", at = V(-12, 0, -262) } },
	carries = 92,
	hud = { "SleepBar" },
	camera = function(t: number, world: World): (CFrame, number)
		local r = world.root
		return look(r + V(7.4 - ease(t, 0, 4), 0.8, 5), r + V(-0.4, 1.2, 1)), 60
	end,
}

Shots.A5 = {
	seconds = 3,
	from = V(6, 4, -138),
	facing = V(0, 0, 1),
	walk = { { at = -0.6, to = V(6, 4, -30) } },
	pace = 20,
	beasts = { { species = "meadow_epic", at = V(6, 0, -144) } },
	carries = 66,
	hud = { "SleepBar" },
	camera = function(_: number, world: World): (CFrame, number)
		local r = world.root
		return look(r + V(7, 0.2, 3.6), r + V(0, 0.8, 1)), 62
	end,
}

-- Silence, and its eyes open.
Shots.A6 = {
	seconds = 2.4,
	from = V(6, 4, -140),
	facing = V(0, 0, 1),
	beasts = { { species = "meadow_epic", at = V(6, 0, -146) } },
	carries = 9,
	hud = { "SleepBar" },
	camera = function(t: number, world: World): (CFrame, number)
		local r = world.root
		return glide(
			t,
			0,
			2.4,
			look(r + V(2.4, 1.4, 6.4), r + V(0, 0.9, 0.6)),
			look(r + V(1.6, 1.2, 4.6), r + V(0, 0.8, 0.8))
		),
			46
	end,
}

Shots.A7 = {
	seconds = 3.4,
	from = V(6, 4, -140),
	facing = V(0, 0, 1),
	beasts = { { species = "meadow_epic", at = V(6, 0, -146) } },
	carries = 6,
	-- A valuable one waits for a Second Chance before it runs: it does at 0.9.
	early = TripConfig.EscapeWindowSeconds,
	drops = { { at = 0.9 - TripConfig.EscapeWindowSeconds, loss = 50 } },
	camera = function(t: number, world: World): (CFrame, number)
		local r = V(6, 3, -140)
		-- It runs past the lens, by the left or by the right: the look goes after it a little, and comes back to who is left alone.
		local after = 0.35 * (ease(t, 0.9, 1.6) - ease(t, 1.8, 2.5))
		return look(r + V(0, 0.8, 13), r + V(0, 1.4, 0):Lerp(world.beast - r + V(0, 2, 0), after)),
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
			look(pen + V(5, 2.4, -14), pen + V(0, 1.6, 0)),
			look(pen + V(3, 9, -15), pen + V(0, 0.8, 0))
		),
			60
	end,
}

-- One of the far biomes, going in: from where its look was approved (mapgen/scenes), with the lens it had there. `walker` is where
-- the player goes in, to tell how big it all is; without it they are out of sight, near enough for the map to be there.
local function biome(from: Vector3, to: Vector3, view: number, walker: { Vector3 }?): Shot
	return {
		seconds = 1.6,
		from = if walker then walker[1] else V(from.X, 4, from.Z + 14),
		facing = V(0, 0, -1),
		walk = if walker then { { at = -0.6, to = walker[2] } } else nil,
		pace = 12,
		camera = function(t: number): (CFrame, number)
			local step = (to - from).Unit * 14
			return glide(t, -0.6, 2.2, look(from, to), look(from + step, to + step)), view
		end,
	}
end
-- The skull of the snake, the dragon, the jaw of the whale and the wings before the volcano.
Shots.A9a = biome(V(-2, 9, -634), V(18, 20, -718), 46, { V(9, 4, -673), V(17, 4, -704) })
Shots.A9b = biome(V(30, 50, -1156), V(-160, 26, -1197), 44)
Shots.A9c = biome(V(-14, 12, -1318), V(14, 19, -1418), 51, { V(-11, 4, -1356), V(-16, 4, -1390) })
Shots.A9d = biome(V(-18, 11, -1726), V(-14, 34, -1810), 54, { V(-18, 4, -1794), V(-16, 4, -1820) })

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
	pet = true,
	camera = function(_: number, world: World): (CFrame, number)
		local r = world.root
		return look(V(r.X - 3, 2.6, r.Z + 15), r + V(-5, 1, 0)), 60
	end,
}

-- The head of the Bull again, for the title.
Shots.A11 = {
	seconds = 5,
	from = V(-60, 4, -240),
	facing = V(0, 0, -1),
	wakes = "Bull",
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

-- Home with the bar going down, over every pothole of the way: they lie from z -132 to -68.
local function beside(world: World): (CFrame, number)
	-- From the sunny side, a little ahead.
	return look(world.root + V(5, 1.3, 7), world.root + V(0, 1.5, 0)), 64
end
Shots.clip1a = {
	seconds = 8.4,
	from = V(-50, 4, -196),
	facing = V(0, 0, 1),
	walk = { { at = -0.6, to = V(-50, 4, -20) } },
	pace = 19,
	beasts = { { species = "meadow_epic", at = V(-50, 0, -201) } },
	carries = 78,
	hud = { "SleepBar" },
	camera = function(_: number, world: World): (CFrame, number)
		return beside(world)
	end,
}

-- Their plot, with almost nothing left. By the right of the treadmill, which stands in the middle.
Shots.clip1b = {
	seconds = 7.4,
	from = V(8, 4, -58),
	atHome = true,
	facing = V(0, 0, 1),
	walk = { { at = -0.6, to = V(8, 4, 1), home = true } },
	pace = 19,
	beasts = { { species = "meadow_epic", at = V(8, 0, -63) } },
	carries = 13,
	hud = { "SleepBar" },
	camera = function(t: number, world: World): (CFrame, number)
		if t < 3.4 then
			return beside(world)
		end
		-- And round, to see it among the others of the pen.
		local turn = ease(t, 3.4, 5)
		local r = world.root
		local out = V(5, 1.3, 7):Lerp(V(3, 4.5, -11), turn) + V(5 * math.sin(math.pi * turn), 0, 0)
		return look(r + out, (r + V(0, 1.5, 0)):Lerp(world.home + V(2, 1.6, 13), 0.7 * turn)), 64
	end,
}

-- Along four sleepers, each bigger, up to what looked like a hill. Each is in the middle of the picture when its two seconds are half gone.
Shots.clip2 = {
	seconds = 14.4,
	from = V(8, 4, -284),
	facing = V(-1, 0, 0),
	walk = { { at = 0, to = V(-72, 4, -284) } },
	pace = 5,
	beasts = {
		{ species = "meadow_common", at = V(0, 0, -290), facing = V(0.4, 0, 1) },
		{ species = "meadow_uncommon", at = V(-10, 0, -290), facing = V(0.4, 0, 1) },
		{ species = "meadow_rare", at = V(-20, 0, -291), facing = V(0.4, 0, 1) },
		{ species = "meadow_epic", at = V(-30, 0, -292), facing = V(0.4, 0, 1) },
	},
	camera = function(t: number): (CFrame, number)
		local x = 5 - 5 * math.min(t, 8.4)
		local along = look(V(x, 3.4, -271), V(x, 2.6, -290))
		local up = look(V(-37, 3, -278), V(-104, 24, -291))
		return along:Lerp(up, ease(t, 7.8, 10)), 62 + 10 * ease(t, 7.8, 10)
	end,
}

-- Where clip3 looks from at first, both times: the sleeper on the left and whoever comes on the right.
local APART = look(V(3.4, 3, -238), V(3.2, 3.6, -262))

-- The same way twice: slowly, and it never knows.
Shots.clip3a = {
	seconds = 6,
	-- In the picture from the first frame: upright it is twelve studs wide.
	from = V(10, 4, -262),
	facing = V(-1, 0, 0),
	walk = { { at = -0.3, to = V(4.5, 4, -262) } },
	pace = 3,
	capture = { 2, 4.8 },
	beasts = { { species = "meadow_rare", at = V(0, 0, -262), facing = V(0.5, 0, 1) } },
	camera = function(t: number): (CFrame, number)
		return glide(t, 0.4, 3, APART, look(V(3, 3, -246), V(2.6, 3.4, -262))), 60
	end,
}

-- And running: it hears.
Shots.clip3b = {
	seconds = 5.6,
	from = V(32, 4, -262),
	facing = V(-1, 0, 0),
	walk = { { at = -0.5, to = V(4.5, 4, -262) } },
	sprint = { -0.8, 2.4 },
	capture = { 2.6, 4 },
	hud = { "Toasts" },
	beasts = { { species = "meadow_rare", at = V(0, 0, -262), facing = V(0.5, 0, 1) } },
	camera = function(t: number): (CFrame, number)
		return glide(t, 1.8, 3, APART, look(V(3.4, 2.6, -248), V(2.4, 2.8, -262))), 60
	end,
}

-- To look at one asleep from up close, and at its bubble: by day, on the snow and by night.
local function portrait(at: Vector3, night: boolean?): Shot
	return {
		seconds = 9,
		from = at + V(4, 4, 24),
		facing = V(0, 0, 1),
		beasts = { { species = "meadow_epic", at = at, facing = V(0.9, 0, 0.45) } },
		night = night,
		camera = function(_: number): (CFrame, number)
			return look(at + V(11, 2.6, 4), at + V(2, 1.6, 0)), 46
		end,
	}
end
Shots.day = portrait(V(-8, 0, -262))
Shots.snow = portrait(V(20, 0, -1340))
Shots.night = portrait(V(-8, 0, -262), true)

return Shots
