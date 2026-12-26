--!strict
-- HourTurns: has the beasts that sleep already as a Golden Hour begins turn into mutated ones, one by one and each
-- time in the next biome, until each one has its share (Rules/HourTurnRules; spec 012, AS), and as a Golden Moon falls,
-- into Golden ones, which turn back one by one when it ends (spec 017, LU). It begins again whenever the server finds one of them
-- on, also in the middle of it, and never goes near a player, who may have picked that one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.GoldenHour)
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
-- one turns, or turns back, and in which biome.
local cause: number? = nil
local since = 0
local nextAt = 0
local place = 1
-- The biome of each one that the Golden Moon of tonight turned, or that sleeps golden since another one, by its id,
-- until they turn back.
local moonlit: { [string]: string } = {}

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

-- The one of `records` that turns next in `biome` for what has them turn now, and into what.
local function nextIn(records: { Record }, biome: string): (Record?, Beast.Mutation)
	if cause == HOUR then
		return HourTurnRules.next(records, biome, rng:NextNumber(), canTurn),
			HourTurnRules.mutationFor(rng:NextNumber())
	end
	return HourTurnRules.nextMoonlit(records, biome, rng:NextNumber(), canTurn, moonlit), "Golden"
end

-- Turns one, in the first biome that lacks some from the one after the last.
local function turnOne()
	local records, biomes = ctx.Beasts.all(), WorldLayout.biomes()
	for _ = 1, #biomes do
		local biome = biomes[place]
		place = place % #biomes + 1
		local record, mutation = nextIn(records, biome)
		if record then
			ctx.Beasts.mutate(record.id, mutation)
			moonlit[record.id] = if cause == HOUR then nil else biome
			local turned = ctx.Beasts.get(record.id)
			if turned then
				hooks.turned(turned)
			end
			return
		end
	end
end

-- Another Golden Moon follows: of those of the last one, the ones that somebody took are missing now.
local function forgetTaken()
	for id in moonlit do
		local record = ctx.Beasts.get(id)
		if record == nil or record.state ~= "Sleeping" then
			moonlit[id] = nil
		end
	end
end

-- The Golden Moon is over: one of those it turned that still sleep is as it was. The ones that somebody is near, or
-- has, stay as they are for good.
local function turnOneBack()
	for id in moonlit do
		moonlit[id] = nil
		local record = ctx.Beasts.get(id)
		if record and record.state == "Sleeping" and canTurn(record) then
			ctx.Beasts.mutate(id, nil)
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
	local found = if ctx.Night.isHour() then HOUR else NightRules.moonOf(ctx.Night.now())
	if found ~= cause then
		cause, since = found, now
		nextAt = if found then now + TURNS.FirstSeconds else now
		forgetTaken()
	end
	if cause == nil then
		if now >= nextAt and next(moonlit) then
			nextAt = now + TURNS.BackSeconds
			turnOneBack()
		end
	elseif now >= nextAt and now - since <= TURNS.ForSeconds then
		nextAt = now + TURNS.EverySeconds
		turnOne()
	end
end

return HourTurns
