--!strict
-- Attacks on the trip: capturing, calming and choosing what goes into a full pen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Trip)
local Scene = require(ReplicatedStorage.Tests.security.Scene)
local AttackTypes = require(ReplicatedStorage.Tests.security.Attacks.AttackTypes)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local EscapeSteps = require(ReplicatedStorage.Tests.server.Services.Trip.EscapeSteps)

type Attack = AttackTypes.Attack
type Scene = Scene.Scene

local START, FINISH = "CaptureStart", "CaptureFinish"
-- Long enough for the bar of a Common to be below its top.
local DRAIN_SECONDS = 3

-- Things that happen to a beast between the hold and the end of a capture, or before it.
local function vanish(scene: Scene, beastId: string)
	assert(scene.h.ctx.Beasts.apply(beastId, "Vanished"), "expected it to vanish")
end

local function taken(scene: Scene, beastId: string)
	assert(scene.h.ctx.Beasts.apply(beastId, "Captured"), "expected it to be taken")
	scene.h.ctx.Beasts.setCarrier(beastId, scene.neighbour.userId)
end

-- The attacker had it and lost it, where it lies.
local function lose(scene: Scene, beastId: string)
	local beasts = scene.h.ctx.Beasts
	local at = assert(beasts.get(beastId), "expected the beast").position
	assert(beasts.apply(beastId, "Captured"), "expected it to be taken")
	assert(beasts.release(beastId, at, scene.session.userId), "expected it to be loose")
end

-- The attacker sprints beside it, which wakes its attention.
local function sprintBy(scene: Scene, _beastId: string)
	Scene.must(scene, "SprintSet", { on = true })
	ServerHarness.run(scene.h, 0.4)
end

local function walkAway(scene: Scene, _beastId: string)
	Scene.put(scene, { x = 200, z = -200 })
end

-- A capture of a sleeping beast beside the attacker, after `spoil` happened to it.
local function startAfter(spoil: (scene: Scene, beastId: string) -> (), species: string?)
	return function(scene: Scene): Scene.Args
		local beastId = Scene.sleeper(scene, species)
		spoil(scene, beastId)
		return { beastId = beastId }
	end
end

-- The end of a hold that lasted `seconds`, with `spoil` just before it.
local function finishAfter(spoil: (scene: Scene, beastId: string) -> (), seconds: number?)
	return function(scene: Scene): Scene.Args
		local beastId = Scene.sleeper(scene)
		Scene.must(scene, START, { beastId = beastId })
		scene.h.clock:advance(seconds or Config.CaptureHoldSeconds)
		spoil(scene, beastId)
		return { beastId = beastId }
	end
end

local function nothing() end

local function invented(): Scene.Args
	return { beastId = "nobody" }
end

local function withFullArms(scene: Scene): Scene.Args
	CartSteps.capture(scene.h, scene.session)
	return { beastId = Scene.sleeper(scene) }
end

local function anotherBeast(scene: Scene): Scene.Args
	Scene.must(scene, START, { beastId = Scene.sleeper(scene) })
	scene.h.clock:advance(Config.CaptureHoldSeconds)
	return { beastId = Scene.sleeper(scene) }
end

-- The Swamp was open when the hold began and is not when it ends.
local function closedMeanwhile(scene: Scene): Scene.Args
	local beastId = Scene.sleeper(scene, "swamp_common")
	Scene.must(scene, START, { beastId = beastId })
	scene.h.clock:advance(Config.CaptureHoldSeconds)
	table.clear(assert(scene.session.profile, "expected a profile").biomes)
	return { beastId = beastId }
end

-- The escape window opens over the cart while the attacker holds next to another beast.
local function inTheWindow(scene: Scene): Scene.Args
	CartSteps.capture(scene.h, scene.session, EscapeSteps.RARE)
	CartSteps.untilAwake(scene.h, scene.session, 1)
	local beastId = Scene.sleeper(scene)
	Scene.must(scene, START, { beastId = beastId })
	EscapeSteps.emptyCage(scene.h, scene.session)
	assert(EscapeSteps.view(scene.h, scene.player), "expected an escape window")
	return { beastId = beastId }
end

local captures: { Attack } = {
	{
		name = "a capture of a beast nobody has",
		action = START,
		code = "not_available",
		arrange = invented,
	},
	{
		name = "a capture of what the neighbour carries",
		action = START,
		code = "not_available",
		arrange = startAfter(taken),
	},
	{
		name = "a capture in a closed biome",
		action = START,
		code = "locked",
		arrange = startAfter(nothing, "swamp_common"),
	},
	{
		name = "a capture from afar",
		action = START,
		code = "too_far",
		arrange = startAfter(walkAway),
	},
	{
		name = "a capture with full arms",
		action = START,
		code = "no_room",
		arrange = withFullArms,
	},
	{
		name = "a capture of a beast that is gone",
		action = START,
		code = "vanished",
		arrange = startAfter(vanish),
	},
	{
		name = "a capture of a beast that noticed them",
		action = START,
		code = "noticed",
		arrange = startAfter(sprintBy),
	},
	{
		name = "a capture of the beast they lost",
		action = START,
		code = "lost_it",
		arrange = startAfter(lose),
	},
}

local finishes: { Attack } = {
	{
		name = "the end of a hold that never began",
		action = FINISH,
		code = "no_capture",
		arrange = function(scene: Scene): Scene.Args
			return { beastId = Scene.sleeper(scene) }
		end,
	},
	{
		name = "the end of a hold on another beast",
		action = FINISH,
		code = "no_capture",
		arrange = anotherBeast,
	},
	{
		name = "the end of a hold half way",
		action = FINISH,
		code = "too_soon",
		arrange = finishAfter(nothing, Config.CaptureHoldSeconds / 2),
	},
	{
		name = "the end of a hold on a beast the neighbour took",
		action = FINISH,
		code = "not_available",
		arrange = finishAfter(taken),
	},
	{
		name = "the end of a hold in a biome that closed",
		action = FINISH,
		code = "locked",
		saved = { biomes = { "Swamp" } },
		arrange = closedMeanwhile,
	},
	{
		name = "the end of a hold from afar",
		action = FINISH,
		code = "too_far",
		arrange = finishAfter(walkAway),
	},
	{
		name = "the end of a hold in the escape window",
		action = FINISH,
		code = "no_room",
		saved = { rebirths = 2 },
		before = function(h: ServerHarness.Harness)
			h.marketplace:sell("SecondChance")
		end,
		arrange = inTheWindow,
	},
	{
		name = "the end of a hold on a beast that is gone",
		action = FINISH,
		code = "vanished",
		arrange = finishAfter(vanish),
	},
	{
		name = "the end of a hold on a beast that noticed them",
		action = FINISH,
		code = "noticed",
		arrange = finishAfter(sprintBy),
	},
	{
		name = "the end of a hold on the beast they lost",
		action = FINISH,
		code = "lost_it",
		arrange = finishAfter(lose),
	},
}

-- The attacker carries a beast whose bar already fell a little.
local function carrying(scene: Scene)
	CartSteps.capture(scene.h, scene.session)
	ServerHarness.run(scene.h, DRAIN_SECONDS)
end

local function neighbourCarries(scene: Scene): Scene.Args
	CartSteps.capture(scene.h, scene.neighbour)
	ServerHarness.run(scene.h, DRAIN_SECONDS)
	return { targetUserId = scene.neighbour.userId }
end

local function calmAgain(scene: Scene): Scene.Args
	carrying(scene)
	Scene.must(scene, "CalmStart")
	return {}
end

local function withoutCharges(scene: Scene): Scene.Args
	carrying(scene)
	while scene.h.ctx.Trip.calmChargesOf(scene.session) > 0 do
		Scene.must(scene, "CalmStart")
		ServerHarness.run(scene.h, Config.CalmSeconds + DRAIN_SECONDS)
	end
	return {}
end

local calms: { Attack } = {
	{
		name = "a Calm on oneself by another name",
		action = "CalmStart",
		code = "not_available",
		arrange = function(scene: Scene): Scene.Args
			carrying(scene)
			return { targetUserId = scene.session.userId }
		end,
	},
	{
		name = "a Calm of a dead player",
		action = "CalmStart",
		code = "not_available",
		arrange = function(scene: Scene): Scene.Args
			ServerHarness.die(scene.h, scene.player)
			return {}
		end,
	},
	{ name = "a second Calm at once", action = "CalmStart", code = "busy", arrange = calmAgain },
	{
		name = "a Calm without charges",
		action = "CalmStart",
		code = "no_charges",
		arrange = withoutCharges,
	},
	{
		name = "a Calm with empty arms",
		action = "CalmStart",
		code = "nothing_to_calm",
		arrange = function(): Scene.Args
			return {}
		end,
	},
	{
		name = "a Calm on the neighbour from afar",
		action = "CalmStart",
		code = "too_far",
		arrange = neighbourCarries,
	},
}

-- The attacker in their own zone with a Common that does not fit in their pen.
local function waiting(scene: Scene)
	PenSteps.carryHome(scene.h, scene.player, scene.session)
	assert(#scene.h.ctx.Trip.cargoOf(scene.session) == 1, "expected a beast that waits")
end

local function resolving(args: Scene.Args): (scene: Scene) -> Scene.Args
	return function(scene: Scene): Scene.Args
		waiting(scene)
		return args
	end
end

local FULL: PenSteps.Saved = { beasts = PenSteps.beasts(10, "meadow_common") }
local RESOLVE = "ResolveFullPen"
local resolves: { Attack } = {
	{
		name = "a choice for the full pen from afar",
		action = RESOLVE,
		code = "too_far",
		saved = FULL,
		arrange = function(scene: Scene): Scene.Args
			waiting(scene)
			Scene.toMeadow(scene)
			return { index = 0, species = "meadow_common" }
		end,
	},
	{
		name = "a choice for the full pen with empty arms",
		action = RESOLVE,
		code = "nothing_waiting",
		saved = FULL,
		arrange = function(scene: Scene): Scene.Args
			PenSteps.home(scene.h, scene.player, scene.session)
			return { index = 1, species = "meadow_common" }
		end,
	},
	{
		name = "a sale of a dearer beast than the one that waits",
		action = RESOLVE,
		code = "no_such_beast",
		saved = FULL,
		arrange = resolving({ index = 0, species = "canyon_epic" }),
	},
	{
		name = "a sale of a dearer beast than the one in the full pen",
		action = RESOLVE,
		code = "no_such_beast",
		saved = FULL,
		arrange = resolving({ index = 1, species = "meadow_common", mutation = "Golden" }),
	},
	{
		name = "a swap in a pen above its capacity",
		action = RESOLVE,
		code = "still_full",
		saved = { beasts = PenSteps.beasts(12, "meadow_common") },
		arrange = resolving({ index = 1, species = "meadow_common" }),
	},
}

local lists: { { Attack } } = { captures, finishes, calms, resolves }

return lists
