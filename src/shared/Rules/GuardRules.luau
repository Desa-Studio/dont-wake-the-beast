--!strict
-- GuardRules: how the mother of a beast runs after who took it (Config/Guards): where she gets up, how
-- fast she goes, by where, when she has had enough and what getting away from her pays. She goes the way the player went, so she walks
-- through nothing they walked round.
local Config = require(script.Parent.Parent.Config.Guards)
local Movement = require(script.Parent.Parent.Config.Movement)
local Trip = require(script.Parent.Parent.Config.Trip)
local Beast = require(script.Parent.Parent.Types.Beast)
local Economy = require(script.Parent.Parent.Types.Economy)
local EconomyRules = require(script.Parent.EconomyRules)
local MovementRules = require(script.Parent.MovementRules)
local PatrolRules = require(script.Parent.PatrolRules)
local WorldLayout = require(script.Parent.WorldLayout)
local ZoneRules = require(script.Parent.ZoneRules)

type Point = WorldLayout.Point
type Zone = WorldLayout.Zone

-- Getting up, running, sitting after a bite and going back to sleep, which is the end.
export type State = "Rise" | "Run" | "Sit" | "Leave"

export type Guard = {
	at: Point,
	state: State,
	-- When she gets up or stops sitting, and when she has had enough.
	stateEndsAt: number,
	tiredAt: number,
	bites: number,
	-- How many she gives at the most.
	read most: number,
	-- Whether she still rushes to get near, and for how long she has run.
	rushes: boolean,
	ran: number,
	-- Up to where she runs after them: how far that is from the front of the row.
	read gate: number,
	-- Where the player went by, and the next of those she goes to.
	read trail: { Point },
	nextStep: number,
}

-- The way home of a beast somebody carries: their Speed, what its bar holds now, how much they carry in all,
-- how fast that bar falls and how far it is.
export type Way = {
	read speed: number,
	read sleep: number,
	read weight: number,
	read drain: number,
	read distance: number,
}

-- How far from the edges of the strip she gets up, at least.
local EDGE_STUDS = 4
-- How far round the player she looks for a place clear of what is solid, and how much at a time, in degrees.
local MOST_TURN, TURN_STEP = 90, 10

local GuardRules = {}

-- Whether a beast of `rarity` has a mother who minds.
function GuardRules.wakes(rarity: Beast.Rarity): boolean
	local least = table.find(Beast.Rarities, Config.LeastRarity) or math.huge
	local rank = table.find(Beast.Rarities, rarity) or 0
	return rank >= least
end

-- Whether the mother of a beast of `biome` comes after a player who `met` one already or not, by `roll`, a
-- number from 0 to 1: the first one always does and only in the first biome, where it teaches; the next
-- ones, `chance` of the times (that of the config).
function GuardRules.comes(biome: string, met: boolean, roll: number, chance: number?): boolean
	if not met then
		return biome == WorldLayout.biomes()[1]
	end
	return roll < (chance or Config.Chance)
end

-- Whether `way` is easy enough for her: walked with a bite on it, the beast still gets home asleep (the mark
-- Easy, which does not count potholes). Who can hardly get it home has enough with that.
function GuardRules.hasRoom(way: Way): boolean
	local sleep = MovementRules.estimateSleep(way.speed, way.weight, way.drain, way.distance)
	-- That is for a full bar, and until RestlessAt all of them fall alike.
	local missing = Trip.SleepMax - way.sleep
	return sleep - missing - Trip.Bumps.guard > Trip.RestlessAt
end

-- The studs per second she runs at after a player with `speed` who carries `weight`; less when she is the
-- first one they meet (`gentle`).
function GuardRules.speedFor(speed: number, weight: number, gentle: boolean?): number
	local function paceOf(sprinting: boolean): number
		return Movement.BaseWalkSpeed
			* MovementRules.walkFactor({
				speed = speed,
				weight = weight,
				sprinting = sprinting,
				restless = false,
			})
	end
	local walking = paceOf(false)
	local close = if gentle then Config.FirstCloseStuds else Config.CloseStuds
	return math.min((walking + paceOf(true)) / 2, walking + close)
end

-- Up to where the mothers of `biome` run: its gate or, past the first biome, where players are fast, the
-- gate before that one.
local function gateOf(biome: string): number
	local order = WorldLayout.biomes()
	local index = table.find(order, biome) or 1
	return WorldLayout.biome(order[math.max(index - 1, 1)]).start
end

-- Where she gets up behind a player at `player`: on the side away from the plaza or, where `strip` has no
-- room there, as far as it goes and the rest towards its middle.
local function behind(player: Point, strip: WorldLayout.Biome): Point
	local far = -(strip.start + strip.length) + EDGE_STUDS
	local z = math.max(player.z - Config.StartStuds, math.min(far, player.z))
	local missing = Config.StartStuds - (player.z - z)
	return { x = player.x + (if player.x > 0 then -missing else missing), z = z }
end

-- That place or, with something of `solids` there or on her way to them, the nearest to it as far from the
-- player where she has room; with none, that place all the same.
local function clearBehind(player: Point, strip: WorldLayout.Biome, solids: { Zone }): Point
	local usual, wide = behind(player, strip), ZoneRules.grown(solids, Config.RoomStuds)
	local function isGood(at: Point): boolean
		return ZoneRules.isClear(at, wide) and #ZoneRules.entered(at, player, solids) == 0
	end
	if isGood(usual) then
		return usual
	end
	local far = -(strip.start + strip.length) + EDGE_STUDS
	local side = strip.width / 2 - Config.RoomStuds
	for turn = TURN_STEP, MOST_TURN, TURN_STEP do
		local x = Config.StartStuds * math.sin(math.rad(turn))
		local z = player.z - Config.StartStuds * math.cos(math.rad(turn))
		z = math.max(z, math.min(far, player.z))
		for _, way in { -1, 1 } do
			-- First towards the middle of the strip.
			local at = { x = player.x + (if player.x > 0 then x else -x) * way, z = z }
			if math.abs(at.x) <= side and isGood(at) then
				return at
			end
		end
	end
	return usual
end

-- The guard that wakes up at `now` behind a player at `player`, in `biome`, who walks at `pace`, clear of
-- `solids`. `gentle` is the first one they meet.
function GuardRules.wake(
	player: Point,
	biome: string,
	now: number,
	pace: number,
	gentle: boolean?,
	solids: { Zone }?
): Guard
	local rise = Config.RiseSeconds * Movement.BaseWalkSpeed / math.max(pace, 1)
	return {
		at = clearBehind(player, WorldLayout.biome(biome), solids or {}),
		state = "Rise",
		stateEndsAt = now + math.clamp(rise, Config.LeastRiseSeconds, Config.RiseSeconds),
		tiredAt = now + Config.TiredSeconds,
		bites = 0,
		most = if gentle then 1 else Config.MostBites,
		rushes = true,
		ran = 0,
		gate = gateOf(biome),
		trail = { player },
		nextStep = 1,
	}
end

-- Moves `guard` `studs` along the way of the player, who is at `player`.
local function follow(guard: Guard, player: Point, studs: number)
	local left = studs
	while left > 0 do
		local target = guard.trail[guard.nextStep] or player
		local x, z = target.x - guard.at.x, target.z - guard.at.z
		local distance = math.sqrt(x * x + z * z)
		if distance > left then
			guard.at =
				{ x = guard.at.x + x * left / distance, z = guard.at.z + z * left / distance }
			return
		end
		guard.at, left = { x = target.x, z = target.z }, left - distance
		if guard.trail[guard.nextStep] == nil then
			return
		end
		guard.nextStep += 1
	end
end

-- Moves `guard` on by `seconds` after the player, who is at `player`, at `pace`: rushing until she is near,
-- and never nearer than that in a rush. At top Speed one check of it goes over what is left.
local function run(guard: Guard, player: Point, pace: number, seconds: number)
	local studs = pace * seconds
	if guard.rushes then
		local x, z = player.x - guard.at.x, player.z - guard.at.z
		local far = math.sqrt(x * x + z * z) - Config.NearStuds
		guard.rushes = far > studs * Config.RushTimes
		if far > 0 then
			studs = math.min(studs * Config.RushTimes, far)
		end
	end
	follow(guard, player, studs)
end

-- Remembers that the player went by `player`.
local function remember(guard: Guard, player: Point)
	local last = guard.trail[#guard.trail]
	if not PatrolRules.inReach(last, player, Config.TrailStuds) then
		table.insert(guard.trail, { x = player.x, z = player.z })
	end
end

-- `guard` waits for `seconds`: they do not count for her.
function GuardRules.hold(guard: Guard, seconds: number)
	guard.stateEndsAt += seconds
	guard.tiredAt += seconds
end

-- Moves `guard` on by `seconds`, up to `now`, after a player at `player`, at `pace` studs per second.
-- Returns "bite" when she catches them now; `guard.state` says when she leaves them alone for good.
function GuardRules.step(
	guard: Guard,
	player: Point,
	pace: number,
	now: number,
	seconds: number
): "bite"?
	if guard.state == "Leave" then
		return nil
	elseif -player.z < guard.gate or now >= guard.tiredAt then
		guard.state = "Leave"
		return nil
	end
	remember(guard, player)
	if guard.state ~= "Run" then
		if now >= guard.stateEndsAt then
			guard.state = "Run"
		end
		return nil
	end
	guard.ran += seconds
	run(guard, player, pace, seconds)
	if not PatrolRules.inReach(guard.at, player, Config.ReachStuds) then
		return nil
	end
	guard.bites += 1
	guard.rushes = true
	guard.state = if guard.bites >= guard.most then "Leave" else "Sit"
	guard.stateEndsAt = now + Config.SitSeconds
	return "bite"
end

-- Whether who `guard` ran after, and lets go of now, got away clean. `isSent` is for who a goal sent to her: they get
-- to the gate before CleanSeconds the better they do it.
function GuardRules.isClean(guard: Guard, isSent: boolean?): boolean
	return guard.bites == 0 and (isSent == true or guard.ran >= Config.CleanSeconds)
end

-- The coins that getting away clean with `entry` pays.
function GuardRules.coins(entry: Economy.PenEntry): number
	return math.floor(EconomyRules.beastRate(entry) * Config.CleanCoinSeconds)
end

return GuardRules
