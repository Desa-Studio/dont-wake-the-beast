--!strict
-- PenSteps: the steps the specs of the pen share: a returning player with a saved profile, a step
-- onto the own collect plate, a beast carried home and what the client was told about the coins.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CaptureConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

type Harness = ServerHarness.Harness
type Session = Context.Session

-- Reason: saved data is plain tables; each test writes only the fields it cares about.
export type Saved = { [string]: any }

-- Where a player stands before walking home: far from every plot, in Meadow.
local MEADOW = Vector3.new(0, 3, -200)
-- The height of a character on the ground.
local GROUND = 3
-- When the seeded profiles were created, in Unix time: long before the harness's wall clock.
local CREATED_AT = 1700000000

local PenSteps = {}

-- The key the store keeps the profile of `userId` under.
function PenSteps.keyOf(userId: number): string
	return `Player_{userId}`
end

-- A full profile of version 2 with the fields of `fields` in place of the template's.
function PenSteps.profile(fields: Saved): Saved
	-- Reason: the template is read as plain data, to lay the test's fields over it.
	local data: Saved = ProfileRules.template() :: any
	data.createdAt = CREATED_AT
	for field, value in fields do
		data[field] = value
	end
	return data
end

-- `count` beasts of `species`, as a pen keeps them.
function PenSteps.beasts(count: number, species: string, mutation: string?): { Saved }
	local list: { Saved } = {}
	for _ = 1, count do
		local entry: Saved = { species = species, mutation = mutation }
		table.insert(list, entry)
	end
	return list
end

-- The plot of the player of `session`.
local function plotOf(h: Harness, session: Session): WorldLayout.Plot
	return WorldLayout.plot(assert(h.ctx.World.plotOf(session), "expected a plot"))
end

local function at(point: WorldLayout.Point): Vector3
	return Vector3.new(point.x, GROUND, point.z)
end

-- Runs one frame without moving the clock: what the services published on load reaches the client.
function PenSteps.flush(h: Harness)
	ServerHarness.step(h, 0)
end

-- A player whose saved profile is `fields` over the template enters and stands in their plot,
-- off the plate and out of the delivery zone; what loading published reaches the client.
function PenSteps.seeded(h: Harness, userId: number, fields: Saved): (Player, Session)
	h.store:seed(PenSteps.keyOf(userId), PenSteps.profile(fields))
	local player, session = ServerHarness.enter(h, userId, MEADOW)
	ServerHarness.moveTo(h, player, at(plotOf(h, session).spawn))
	PenSteps.flush(h)
	return player, session
end

-- Puts `player` on the centre of their own collect plate, without letting any time pass.
function PenSteps.toPlate(h: Harness, player: Player)
	local session = assert(h.ctx.PlayerSession.get(player), "expected a session")
	ServerHarness.moveTo(h, player, at(plotOf(h, session).plate.center))
end

-- Puts `player` on the centre of their own collect plate and lets one check of the pen pass.
function PenSteps.onPlate(h: Harness, player: Player)
	PenSteps.toPlate(h, player)
	ServerHarness.run(h, 0.2)
end

-- Puts `player` on the plate of plot `index`, whoever owns it, and lets one check pass.
function PenSteps.onPlateOf(h: Harness, player: Player, index: number)
	ServerHarness.moveTo(h, player, at(WorldLayout.plot(index).plate.center))
	ServerHarness.run(h, 0.2)
end

-- A new Common sleeps next to `player` in Meadow, and the player captures it. Returns its id.
function PenSteps.carry(h: Harness, player: Player, session: Session): string
	-- One check with empty arms, so that the watch of Movement takes Meadow as where the player is.
	ServerHarness.moveTo(h, player, MEADOW)
	ServerHarness.run(h, 0.2)
	local beastId = h.ctx.Beasts.spawn("meadow_common", MEADOW + Vector3.new(0, 0, 2))
	assert(ServerHarness.act(h, session, "CaptureStart", { beastId = beastId }).ok, "capture")
	h.clock:advance(CaptureConfig.CaptureHoldSeconds)
	assert(ServerHarness.act(h, session, "CaptureFinish", { beastId = beastId }).ok, "capture")
	return beastId
end

-- Puts `player` in the centre of their own delivery zone and lets one check of Trip pass.
function PenSteps.home(h: Harness, player: Player, session: Session)
	ServerHarness.moveTo(h, player, at(plotOf(h, session).delivery.center))
	ServerHarness.run(h, 0.2)
end

-- A new Common is captured by `player` and carried into their own delivery zone. Returns its id.
function PenSteps.carryHome(h: Harness, player: Player, session: Session): string
	local beastId = PenSteps.carry(h, player, session)
	PenSteps.home(h, player, session)
	return beastId
end

-- The last coins on the pen that reached the client of `player`.
function PenSteps.uncollected(h: Harness, player: Player): Economy.Uncollected
	-- Reason: Pen publishes an Economy.Uncollected under this key.
	local value = ServerHarness.lastState(h, player, "uncollected") :: Economy.Uncollected?
	return assert(value, "expected the coins on the pen")
end

-- What the store saved last for `userId`.
function PenSteps.saved(h: Harness, userId: number): Saved
	return assert(h.store:saved(PenSteps.keyOf(userId)), "expected a saved profile")
end

return PenSteps
