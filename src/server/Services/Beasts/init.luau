--!strict
-- Beasts: owns the beasts of the world: where each one is and where it is in its life. Every
-- change of state goes through Rules/BeastFsm. Each beast has a model in the world (Models) for
-- the client to draw. One check, every Config/Movement.CheckSeconds, keeps the notices of Sprint
-- and the loose beasts (Loose), turns the newborn ones solid (Newborns) and refills Meadow and
-- drops old records (Population).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local BeastFsm = require(ReplicatedStorage.Shared.Rules.BeastFsm)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Loose = require(script.Loose)
local Models = require(script.Models)
local Newborns = require(script.Newborns)
local Population = require(script.Population)
local Strays = require(script.Strays)

type ServerContext = Context.ServerContext
type Record = Beast.Record

local SCOPE = "Beasts"
-- A stray is a young beast.
local STRAY_SIZE: Beast.Size = "Small"
local ID_PREFIX = "beast-"

local born: Packages.Signal<Record> = Signal.new()
local sleepEnded: Packages.Signal<string> = Signal.new()
local heard: Packages.Signal<Context.Session> = Signal.new()

local Beasts = {}

Beasts.name = "Beasts"

-- Fires with a copy of the record of a beast that has just come to sleep in the world.
Beasts.Born = born
-- Fires with the id of a beast that slept in the world and does not any more.
Beasts.SleepEnded = sleepEnded
-- Fires with the session of a player that a sleeping beast has just heard sprint.
Beasts.Heard = heard

local ctx: ServerContext
-- Every instance of the module goes into a trove when it is made.
local connections = Trove.new()
-- The beasts by id, in the order they were made. No other module writes them.
local records: { [string]: Record } = {}
local order: { string } = {}
local made = 0
local lastCheck = 0

local function copyOf(record: Record): Record
	return table.clone(record)
end

-- The biome that one of `speciesId` at `position` wandered into; nil in its own.
local function strayedTo(speciesId: string, position: Vector3): string?
	local biome = WorldLayout.biomeAt(position.Z)
	return if biome ~= BeastRegistry.get(speciesId).biome then biome else nil
end

-- Makes a sleeping beast of a species that exists at `position`, with `mutation` and `size` if any, for the
-- player `laidFor` alone if it is said, and returns its id.
local function create(
	speciesId: string,
	position: Vector3,
	mutation: Beast.Mutation?,
	size: Beast.Size?,
	laidFor: number?
): string
	made += 1
	local id = ID_PREFIX .. made
	local record: Record = {
		id = id,
		species = speciesId,
		mutation = mutation,
		size = size,
		state = "Sleeping",
		position = position,
		stray = if laidFor then strayedTo(speciesId, position) else nil,
		laidFor = laidFor,
	}
	records[id] = record
	table.insert(order, id)
	local serverTime = ctx.deps.serverTime
	Models.build(record, if serverTime then serverTime() else ctx.deps.clock())
	-- One that the others do not see never blocks the way.
	if laidFor == nil then
		Newborns.track(id, ctx.deps.clock())
	end
	born:Fire(copyOf(record))
	return id
end

-- Takes the beast `beastId` out of the server: its record, its model and its notices.
local function drop(beastId: string)
	records[beastId] = nil
	local index = table.find(order, beastId)
	if index then
		table.remove(order, index)
	end
	Models.remove(beastId)
	Loose.drop(beastId)
end

-- The one check of the module: loose beasts expire every frame, the rest a few times per second.
local function check()
	local now = ctx.deps.clock()
	Loose.expire(now)
	if now - lastCheck < MovementConfig.CheckSeconds then
		return
	end
	lastCheck = now
	debug.profilebegin(SCOPE)
	Loose.check(now)
	Newborns.check(ctx, records, now)
	Population.check(now)
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function Beasts.init(context: ServerContext)
	ctx = context
	local rng = Random.new(SpawnRules.seedOf(context.deps))
	Loose.init(context, {
		records = function()
			return records
		end,
		moveTo = function(beastId: string, position: Vector3, facing: Vector3)
			Beasts.moveTo(beastId, position, facing)
		end,
		expire = function(beastId: string)
			Beasts.apply(beastId, "Expired")
		end,
		heard = function(session: Context.Session)
			heard:Fire(session)
		end,
	}, rng)
	Population.init(context, {
		spawn = function(
			speciesId: string,
			point: WorldLayout.Point,
			mutation: Beast.Mutation?,
			size: Beast.Size?
		): string
			local position = Vector3.new(point.x, Models.groundHeight(size), point.z)
			return create(speciesId, position, mutation, size)
		end,
		drop = drop,
	}, rng)
	Strays.init(context, {
		spawn = function(speciesId: string, point: WorldLayout.Point, biome: string): string
			local position = Vector3.new(point.x, Models.groundHeight(STRAY_SIZE), point.z)
			local id = create(speciesId, position, nil, STRAY_SIZE)
			records[id].stray = biome
			Models.show(records[id])
			return id
		end,
		vanish = function(beastId: string)
			Beasts.apply(beastId, "Vanished")
		end,
	})
end

-- Makes the folder of the beasts' models, where the server has a world, fills Meadow and starts
-- the check.
function Beasts.start()
	local root = ctx.deps.worldRoot
	if root then
		Models.start(root, connections)
	end
	Population.start()
	Strays.start(connections)
	lastCheck = ctx.deps.clock()
	local movement: Context.MovementService? = ctx.Movement
	if movement then
		connections:Connect(movement.Teleported, Loose.moved)
		connections:Connect(movement.PutBack, Loose.moved)
	end
	connections:Connect(ctx.PlayerSession.SessionClosing, function(session: Context.Session)
		Population.forget(session.userId)
	end)
	connections:Connect(ctx.deps.frame, check)
end

-- Makes a sleeping beast of `speciesId` at `position` and returns its id. It has the `mutation`
-- and the `size` it is given and rolls neither itself (decisions D67 and D96). Throws for a species
-- the game does not have.
function Beasts.spawn(
	speciesId: string,
	position: Vector3,
	mutation: Beast.Mutation?,
	size: Beast.Size?
): string
	if not BeastRegistry.has(speciesId) then
		error(`Beasts.spawn: the game has no species "{speciesId}"`, 2)
	end
	return create(speciesId, position, mutation, size)
end

-- Makes a sleeping beast of `speciesId` on the ground at `position` for the player `userId`, with what `form` says of
-- it, and returns its id. Nobody else sees it but in their arms, wakes it or takes it. One of another biome wandered
-- into that one, which has to be open. Throws as Beasts.spawn.
function Beasts.layFor(
	userId: number,
	speciesId: string,
	position: Vector3,
	form: Beast.LaidForm?
): string
	if not BeastRegistry.has(speciesId) then
		error(`Beasts.layFor: the game has no species "{speciesId}"`, 2)
	end
	local has: Beast.LaidForm = form or {}
	local onGround = Vector3.new(position.X, Models.groundHeight(has.size), position.Z)
	local id = create(speciesId, onGround, has.mutation, has.size, userId)
	records[id].mother = has.mother
	return id
end

-- A copy of the record of `beastId`, or nil for an id no beast has.
function Beasts.get(beastId: string): Record?
	local record = records[beastId]
	return if record then copyOf(record) else nil
end

-- A copy of the record of every beast, in the order they were made.
function Beasts.all(): { Record }
	local all = {}
	for _, id in order do
		table.insert(all, copyOf(records[id]))
	end
	return all
end

-- Moves the beast along `event` if Rules/BeastFsm allows it from its state. Returns false, and
-- changes nothing, when it does not or when no beast has that id.
function Beasts.apply(beastId: string, event: Beast.Event): boolean
	local record = records[beastId]
	if record == nil then
		return false
	end
	local nextState: Beast.State? = BeastFsm.next(record.state, event)
	if nextState == nil then
		return false
	end
	local state: Beast.State = nextState
	local slept = record.state == "Sleeping"
	record.state = state
	if state ~= "Carried" then
		record.carrier = nil
	end
	if state ~= "Loose" then
		record.lostBy = nil
		record.awake = nil
		record.sleep = nil
		Loose.forget(beastId)
	end
	local now = ctx.deps.clock()
	if event == "Captured" then
		Population.captured(beastId, now)
	end
	if state == "Penned" or state == "Gone" then
		Population.settled(beastId, now)
	end
	Models.show(record)
	if slept then
		sleepEnded:Fire(beastId)
	end
	return true
end

-- Gives the sleeping beast `beastId` a `mutation`, which every client sees it change into, or takes its own away with
-- nil. Returns false, and changes nothing, for one that does not sleep or that has one already.
function Beasts.mutate(beastId: string, mutation: Beast.Mutation?): boolean
	local record = records[beastId]
	if record == nil or record.state ~= "Sleeping" or (record.mutation and mutation) then
		return false
	end
	record.mutation = mutation
	Models.setMutation(beastId, mutation)
	return true
end

-- Puts a beast down at `position`, on the ground: only where it is on the map counts, not the
-- height of whoever was carrying it. It faces `facing`, a direction on the ground, when given.
function Beasts.moveTo(beastId: string, position: Vector3, facing: Vector3?)
	local record = records[beastId]
	if record then
		local onGround = Vector3.new(position.X, Models.groundHeight(record.size), position.Z)
		record.position = onGround
		Models.place(beastId, onGround, facing)
	end
end

-- Names `userId` as the carrier of a Carried beast, or clears it with nil. Does nothing for a
-- beast that is not Carried, since only a carried beast has a carrier.
function Beasts.setCarrier(beastId: string, userId: number?)
	local record = records[beastId]
	if record == nil or record.state ~= "Carried" then
		return
	end
	record.carrier = userId
	if userId then
		Population.carried(record, userId, ctx.deps.clock())
	end
	Models.show(record)
end

-- Lets the carried beast `beastId` go on the ground at `position`: Loose, lost by `lostBy` and
-- awake and running if it has a `flight`, asleep without one. Returns false, and changes nothing,
-- when it is not Carried.
function Beasts.release(
	beastId: string,
	position: Vector3,
	lostBy: number?,
	flight: Beast.Flight?
): boolean
	local record = records[beastId]
	if record == nil or BeastFsm.next(record.state, "Escaped") == nil then
		return false
	end
	Beasts.moveTo(beastId, position, if flight then flight.facing else nil)
	Beasts.apply(beastId, "Escaped")
	record.lostBy = lostBy
	record.awake = flight ~= nil
	Loose.track(beastId, ctx.deps.clock(), flight)
	Models.show(record)
	return true
end

-- Notes that the bar of the loose beast `beastId`, which lies asleep, will hold `sleep` when somebody
-- takes it up. Does nothing for any other: catching it, or its end, clears it.
function Beasts.keepSleep(beastId: string, sleep: number)
	local record = records[beastId]
	if record and record.state == "Loose" and not record.awake then
		record.sleep = sleep
	end
end

-- Until when, on the server's clock, the player `userId` has noticed `beastId`; nil when they
-- have not.
function Beasts.noticedUntil(beastId: string, userId: number): number?
	return Loose.noticedUntil(beastId, userId)
end

-- Shows `mood` on the model of the carried beast `beastId`. Does nothing for a beast that is not
-- Carried: only a carried beast has a mood.
function Beasts.setMood(beastId: string, mood: TripTypes.Mood)
	local record = records[beastId]
	if record and record.state == "Carried" then
		Models.setMood(beastId, mood)
	end
end

-- Shows on the model of the carried beast `beastId` the slot of the cart it rides in, or none
-- with nil. Does nothing for a beast that is not Carried: leaving that state clears it.
function Beasts.setSlot(beastId: string, slot: number?)
	local record = records[beastId]
	if record and record.state == "Carried" then
		Models.setSlot(beastId, slot)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.BeastsService = Beasts

return service
