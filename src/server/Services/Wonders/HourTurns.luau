--!strict
-- HourTurns: has the beasts that sleep already as a Golden Hour begins turn into mutated ones, one by one and each
-- time in the next biome, until each one has its share (Rules/HourTurnRules; spec 012, AS). It begins again whenever
-- the server finds the hour on, also in the middle of it, and never goes near a player, who may have picked that one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.GoldenHour)
local HourTurnRules = require(ReplicatedStorage.Shared.Rules.HourTurnRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type ServerContext = Context.ServerContext
type Record = Beast.Record

-- What HourTurns asks of Wonders: whether a star is on its way to a beast, and to tell of one that turned.
export type Hooks = {
	read hasStar: (beastId: string) -> boolean,
	read turned: (record: Record) -> (),
}

local TURNS = Config.Turns
local FLAT = Vector3.new(1, 0, 1)

local HourTurns = {}

local ctx: ServerContext
local hooks: Hooks
-- Its own, so that the hour changes no other roll.
local rng: Random
-- When the hour that is on was found, nil without one; when the next one turns, and in which biome.
local since: number? = nil
local nextAt = 0
local place = 1

-- Whether `record` may turn: no star comes for it, nobody holds next to it and every player is far from it.
local function canTurn(record: Record): boolean
	if hooks.hasStar(record.id) or ctx.Trip.isCapturing(record.id) then
		return false
	end
	for _, session in ctx.PlayerSession.all() do
		local at = ctx.Movement.positionOf(session)
		if at and ((at - record.position) * FLAT).Magnitude <= TURNS.ClearStuds then
			return false
		end
	end
	return true
end

-- Turns one, in the first biome that lacks some from the one after the last.
local function turnOne()
	local records, biomes = ctx.Beasts.all(), WorldLayout.biomes()
	for _ = 1, #biomes do
		local biome = biomes[place]
		place = place % #biomes + 1
		local record = HourTurnRules.next(records, biome, rng:NextNumber(), canTurn)
		if record then
			ctx.Beasts.mutate(record.id, HourTurnRules.mutationFor(rng:NextNumber()))
			local turned = ctx.Beasts.get(record.id)
			if turned then
				hooks.turned(turned)
			end
			return
		end
	end
end

-- Stores the context and what HourTurns asks of Wonders. Must not yield.
function HourTurns.init(context: ServerContext, wonderHooks: Hooks)
	ctx, hooks = context, wonderHooks
	rng = SpawnRules.rngFor(SpawnRules.seedOf(context.deps), WorldLayout.biomes()[1], "turns")
end

-- Moves on, up to `now`.
function HourTurns.step(now: number)
	if not ctx.Night.isHour() then
		since = nil
		return
	end
	if since == nil then
		since, nextAt = now, now + TURNS.FirstSeconds
	end
	if now >= nextAt and now - (since :: number) <= TURNS.ForSeconds then
		nextAt = now + TURNS.EverySeconds
		turnOne()
	end
end

return HourTurns
