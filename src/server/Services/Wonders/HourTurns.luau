--!strict
-- HourTurns: has the beasts that sleep already as a Golden Hour begins turn into mutated ones, one by one and each
-- time in the next biome, until each one has its share (Rules/HourTurnRules; spec 012, AS), and as a Golden Moon falls,
-- into Golden ones, which turn back when it ends (spec 017, LU). It begins again whenever the server finds one of them
-- on, also in the middle of it, and never goes near a player, who may have picked that one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.GoldenHour)
local Night = require(ReplicatedStorage.Shared.Config.Night)
local HourTurnRules = require(ReplicatedStorage.Shared.Rules.HourTurnRules)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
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
-- The cause of the Golden Hour, among the numbers of the nights of the Golden Moons.
local HOUR = -1
local FLAT = Vector3.new(1, 0, 1)

local HourTurns = {}

local ctx: ServerContext
local hooks: Hooks
-- Its own, so that the hour changes no other roll.
local rng: Random
-- What has them turn now, HOUR or the night of a Golden Moon, nil without either, and when it was found; when the next
-- one turns, and in which biome.
local cause: number? = nil
local since = 0
local nextAt = 0
local place = 1
-- The ids of those a Golden Moon turned, until they turn back.
local moonlit: { [string]: boolean } = {}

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
		local isHour = cause == HOUR
		local factor = if isHour then Config.Factor else Night.GoldenFactor
		local record = HourTurnRules.next(records, biome, rng:NextNumber(), canTurn, factor)
		if record then
			local mutation: Beast.Mutation = if isHour
				then HourTurnRules.mutationFor(rng:NextNumber())
				else "Golden"
			ctx.Beasts.mutate(record.id, mutation)
			moonlit[record.id] = if isHour then nil else true
			local turned = ctx.Beasts.get(record.id)
			if turned then
				hooks.turned(turned)
			end
			return
		end
	end
end

-- The Golden Moon is over: those it turned that still sleep are as they were, but for the ones that somebody is near.
local function turnBack()
	for id in moonlit do
		local record = ctx.Beasts.get(id)
		if record and canTurn(record) then
			ctx.Beasts.mutate(id, nil)
		end
	end
	table.clear(moonlit)
end

-- Stores the context and what HourTurns asks of Wonders. Must not yield.
function HourTurns.init(context: ServerContext, wonderHooks: Hooks)
	ctx, hooks = context, wonderHooks
	rng = SpawnRules.rngFor(SpawnRules.seedOf(context.deps), WorldLayout.biomes()[1], "turns")
end

-- Moves on, up to `now`.
function HourTurns.step(now: number)
	local found = if ctx.Night.isHour() then HOUR else NightRules.moonOf(ctx.Night.now())
	if found ~= cause then
		cause, since, nextAt = found, now, now + TURNS.FirstSeconds
		if found == nil then
			turnBack()
		end
	end
	if cause and now >= nextAt and now - since <= TURNS.ForSeconds then
		nextAt = now + TURNS.EverySeconds
		turnOne()
	end
end

return HourTurns
