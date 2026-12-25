--!strict
-- GuardRules: how the mother of a beast runs after who took it (Config/Guards): where she gets up, how
-- fast she goes, by where and when she has had enough. She goes the way the player went, so she walks
-- through nothing they walked round.
local Config = require(script.Parent.Parent.Config.Guards)
local Movement = require(script.Parent.Parent.Config.Movement)
local Trip = require(script.Parent.Parent.Config.Trip)
local Beast = require(script.Parent.Parent.Types.Beast)
local MovementRules = require(script.Parent.MovementRules)
local PatrolRules = require(script.Parent.PatrolRules)
local WorldLayout = require(script.Parent.WorldLayout)

type Point = WorldLayout.Point

-- Getting up, running, sitting after a bite and going back to sleep, which is the end.
export type State = "Rise" | "Run" | "Sit" | "Leave"

export type Guard = {
	at: Point,
	state: State,
	-- When she gets up or stops sitting, and when she has had enough.
	stateEndsAt: number,
	read tiredAt: number,
	bites: number,
	-- Up to where she runs after them: how far from the front of the row the biome starts.
	read gate: number,
	-- Where the player went by, and the next of those she goes to.
	read trail: { Point },
	nextStep: number,
}

-- The way home of who took a beast: their Speed, what they carry, how fast its bar falls and how far.
export type Way = {
	read speed: number,
	read weight: number,
	read drain: number,
	read distance: number,
}

-- How far from the edges of the strip she gets up, at least.
local EDGE_STUDS = 4

local GuardRules = {}

-- Whether a beast of `rarity` has a mother who minds.
function GuardRules.wakes(rarity: Beast.Rarity): boolean
	local least = table.find(Beast.Rarities, Config.LeastRarity) or math.huge
	local rank = table.find(Beast.Rarities, rarity) or 0
	return rank >= least
end

-- Whether `way` is easy enough for her: walked with a bite on it, the beast still gets home asleep (the mark
-- Easy, which does not count potholes). Who can hardly get it home has enough with that.
function GuardRules.hasRoom(way: Way): boolean
	local sleep = MovementRules.estimateSleep(way.speed, way.weight, way.drain, way.distance)
	return sleep - Trip.Bumps.guard > Trip.RestlessAt
end

-- The studs per second she runs at after a player with `speed` who carries `weight`.
function GuardRules.speedFor(speed: number, weight: number): number
	local function paceOf(sprinting: boolean): number
		return Movement.BaseWalkSpeed
			* MovementRules.walkFactor({
				speed = speed,
				weight = weight,
				sprinting = sprinting,
				restless = false,
			})
	end
	return math.min(paceOf(false) * Config.PaceShare, paceOf(true) * Config.SprintShare)
end

-- The guard that wakes up at `now` behind a player at `player`, in `biome`: on the side away from the
-- plaza or, where the strip has no room there, as far as it goes and the rest towards its middle.
function GuardRules.wake(player: Point, biome: string, now: number): Guard
	local strip = WorldLayout.biome(biome)
	local far = -(strip.start + strip.length) + EDGE_STUDS
	local z = math.max(player.z - Config.StartStuds, math.min(far, player.z))
	local missing = Config.StartStuds - (player.z - z)
	local x = player.x + (if player.x > 0 then -missing else missing)
	return {
		at = { x = x, z = z },
		state = "Rise",
		stateEndsAt = now + Config.RiseSeconds,
		tiredAt = now + Config.TiredSeconds,
		bites = 0,
		gate = strip.start,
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

-- Remembers that the player went by `player`.
local function remember(guard: Guard, player: Point)
	local last = guard.trail[#guard.trail]
	if not PatrolRules.inReach(last, player, Config.TrailStuds) then
		table.insert(guard.trail, { x = player.x, z = player.z })
	end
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
	follow(guard, player, pace * seconds)
	if not PatrolRules.inReach(guard.at, player, Config.ReachStuds) then
		return nil
	end
	guard.bites += 1
	guard.state = if guard.bites >= Config.MostBites then "Leave" else "Sit"
	guard.stateEndsAt = now + Config.SitSeconds
	return "bite"
end

return GuardRules
