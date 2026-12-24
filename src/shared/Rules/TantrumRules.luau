--!strict
-- TantrumRules: where the drawing of a beast that has just woken up goes while it throws its tantrum (spec
-- 007, A1). It turns, hops and lunges as a whole, so the same one fits a creature with a model and one of
-- blocks. It is always over the ground, starts and ends at rest, and is on its body in time to run.
local Tantrums = require(script.Parent.Parent.Config.Tantrums)
local BeastRegistry = require(script.Parent.BeastRegistry)

type Kind = Tantrums.Kind

-- The tantrum of one beast: how long it is and how big, 1 being that of any species but a Legendary.
export type Plan = { read kind: Kind, read seconds: number, read power: number }

-- How far a beast reaches from the middle of its body, along its axes: `low.Y` is where the ground is.
export type Box = { read low: Vector3, read high: Vector3 }

-- What a body does at one moment, in degrees and studs: its nose up, to its left, over its left side,
-- off the ground and ahead.
type Move = { pitch: number, yaw: number, roll: number, hop: number, ahead: number }

local TURN = 2 * math.pi
-- The beast the studs below are written for is this long from its middle to its nose, and the shares the
-- others may take of them.
local LENGTH, LEAST, MOST = 2.4, 0.8, 1.7
-- Its feet are not as far apart as its horns or its wings: this share of its width.
local FEET = 0.7

local TantrumRules = {}

-- 0 before `from`, 1 after `to`, and eased in between.
local function ease(at: number, from: number, to: number): number
	local share = math.clamp((at - from) / (to - from), 0, 1)
	return share * share * (3 - 2 * share)
end

-- Up over the first `edge` of the time and down over the last.
local function plateau(at: number, edge: number): number
	return ease(at, 0, edge) * (1 - ease(at, 1 - edge, 1))
end

-- Four stamps, from one side to the other.
local function stomp(at: number, move: Move)
	local step = at * 4
	local up = math.sin(math.pi * (step % 1))
	move.hop = 0.8 * up
	move.pitch = 15 * up
	move.roll = (if math.floor(step) % 2 == 0 then 12 else -12) * up
end

-- Twice, back with its head down and then ahead at once.
local function ram(at: number, move: Move)
	local part = (at * 2) % 1
	if at >= 1 then
		part = 1
	end
	local back, lunge, home = ease(part, 0, 0.42), ease(part, 0.45, 0.65), ease(part, 0.7, 1)
	move.ahead = -1.3 * back + 3.4 * lunge - 2.1 * home
	move.pitch = -11 * back + 24 * lunge - 13 * home
	move.hop = 0.5 * math.sin(math.pi * lunge)
end

-- Up in the air and flat on its belly, twice.
local function flop(at: number, move: Move)
	local part = (at * 2) % 1
	move.hop = 2.5 * math.sin(math.pi * part)
	move.pitch = 24 * math.sin(TURN * part)
end

-- From side to side about its nose, so that its tail sweeps.
local function swipe(at: number, move: Move)
	local swing = plateau(at, 0.2) * math.sin(TURN * 1.65 * (at - 0.05))
	move.yaw = 58 * swing
	move.roll = -9 * swing
end

-- Up on its hind legs, hitting to one side and the other, and down with all its weight.
local function pound(at: number, move: Move)
	local up = ease(at, 0, 0.2) * (1 - ease(at, 0.8, 0.95) ^ 2)
	move.pitch = 46 * up
	move.roll = 11 * up * math.sin(TURN * 2.5 * at)
	move.hop = 0.35 * up * math.abs(math.sin(TURN * 2.5 * at))
end

-- Off the ground, beating, and down again.
local function flap(at: number, move: Move)
	local up = plateau(at, 0.2)
	move.hop = up * (2.4 + 0.45 * math.sin(TURN * 5 * at))
	move.roll = 17 * up * math.sin(TURN * 5 * at)
	move.pitch = 12 * up
end

-- Three whole turns, leaning out.
local function spin(at: number, move: Move, power: number)
	local up = plateau(at, 0.25)
	move.yaw = 360 * math.max(1, math.round(3 * math.min(power, 1))) * ease(at, 0, 1)
	move.roll = 13 * up
	move.hop = 0.5 * up
end

-- Low and back to fill its chest, and then up and shaking.
local function roar(at: number, move: Move)
	local breath = ease(at, 0, 0.18) * (1 - ease(at, 0.2, 0.3))
	local out = ease(at, 0.2, 0.32) * (1 - ease(at, 0.82, 1))
	move.pitch = -12 * breath + 27 * out
	move.ahead = -0.8 * breath + 1 * out
	move.roll = 5 * out * math.sin(TURN * 16 * at)
end

local MOVES: { [Kind]: (at: number, move: Move, power: number) -> () } = {
	Stomp = stomp,
	Ram = ram,
	Flop = flop,
	Swipe = swipe,
	Pound = pound,
	Flap = flap,
	Spin = spin,
	Roar = roar,
}
table.freeze(MOVES)

-- The tantrum of a beast of `species`, half as big for who asked for less motion.
function TantrumRules.planOf(species: string?, lessMotion: boolean): Plan
	local kind = if species then Tantrums.Species[species] else nil
	local isLegendary = species ~= nil
		and BeastRegistry.has(species)
		and BeastRegistry.get(species).rarity == "Legendary"
	local found = kind or Tantrums.Default
	return {
		kind = found,
		seconds = if isLegendary then Tantrums.LegendarySeconds else Tantrums.Kinds[found].Seconds,
		power = (if isLegendary then Tantrums.LegendaryPower else 1)
			* (if lessMotion then Tantrums.LessMotion else 1),
	}
end

-- How deep the lowest foot of a beast of `box` goes under its middle once it is turned by `turn`.
local function depthOf(turn: CFrame, box: Box): number
	local low, high = box.low, box.high
	local left, right = low.X * FEET * turn.XVector.Y, high.X * FEET * turn.XVector.Y
	local front, back = low.Z * turn.ZVector.Y, high.Z * turn.ZVector.Y
	return low.Y * turn.YVector.Y + math.min(left, right) + math.min(front, back)
end

-- How a beast of `box` is `seconds` into `plan`, from where it stands: on its lowest foot or off the ground.
function TantrumRules.gesture(plan: Plan, seconds: number, box: Box): CFrame
	local at, power = math.clamp(seconds / plan.seconds, 0, 1), plan.power
	local move: Move = { pitch = 0, yaw = 0, roll = 0, hop = 0, ahead = 0 }
	MOVES[plan.kind](at, move, power)
	local size = power * math.clamp((box.high.Z - box.low.Z) / 2 / LENGTH, LEAST, MOST)
	-- Whole turns stay whole.
	local yaw = if plan.kind == "Spin" then move.yaw else move.yaw * power
	local turn = CFrame.Angles(0, math.rad(yaw), 0)
		* CFrame.Angles(math.rad(move.pitch * power), 0, 0)
		* CFrame.Angles(0, 0, math.rad(move.roll * power))
	-- What sweeps with its tail turns about its nose.
	local nose = Vector3.new(0, 0, box.low.Z)
	local about = if plan.kind == "Swipe" then nose - turn * nose else Vector3.zero
	local up = box.low.Y - depthOf(turn, box) + move.hop * size
	return CFrame.new(about.X, up, about.Z - move.ahead * size) * turn
end

-- `to` no farther than the leash from `body`, over the ground.
local function leashed(to: Vector3, body: Vector3): Vector3
	local way = Vector3.new(to.X - body.X, 0, to.Z - body.Z)
	if way.Magnitude <= Tantrums.LeashStuds then
		return to
	end
	local near = way.Unit * Tantrums.LeashStuds
	return Vector3.new(body.X + near.X, to.Y, body.Z + near.Z)
end

-- Where a beast that woke up at `from` stands `seconds` into `plan`, its body being at `body` now: where it
-- was, dragged along by the leash, and on its body once the tantrum is over.
function TantrumRules.follow(plan: Plan, from: CFrame, body: CFrame, seconds: number): CFrame
	local held = from.Rotation + leashed(from.Position, body.Position)
	return held:Lerp(body, ease(seconds, plan.seconds, plan.seconds + Tantrums.CatchUpSeconds))
end

-- Where its drawing goes then, with its gesture on top.
function TantrumRules.place(
	plan: Plan,
	from: CFrame,
	body: CFrame,
	seconds: number,
	box: Box
): CFrame
	local at = TantrumRules.follow(plan, from, body, seconds)
		* TantrumRules.gesture(plan, seconds, box)
	return at.Rotation + leashed(at.Position, body.Position)
end

return TantrumRules
