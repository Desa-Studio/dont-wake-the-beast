--!strict
-- Beasts: owns the beasts of the world: where each one is and where it is in its life. Every
-- change of state goes through Rules/BeastFsm. Each beast has a model in the world (Models) for
-- the client to draw. One check, every Config/Movement.CheckSeconds, keeps the notices of Sprint
-- and the loose beasts (Loose) and refills Meadow and drops old records (Population).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Species = require(ReplicatedStorage.Shared.Config.Beasts)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local BeastFsm = require(ReplicatedStorage.Shared.Rules.BeastFsm)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Loose = require(script.Loose)
local Models = require(script.Models)
local Population = require(script.Population)

type ServerContext = Context.ServerContext
type Record = Beast.Record

local SCOPE = "Beasts"
local ID_PREFIX = "beast-"
local GROUND_HEIGHT = Models.GROUND_HEIGHT

local Beasts = {}

Beasts.name = "Beasts"

local ctx: ServerContext
-- Every instance of the module goes into a trove when it is made.
local connections = Trove.new()
-- The beasts by id, in the order they were made. No other module writes them.
local records: { [string]: Record } = {}
local order: { string } = {}
local made = 0
local lastCheck = 0

local function known(speciesId: string): boolean
	for _, species in Species do
		if species.id == speciesId then
			return true
		end
	end
	return false
end

local function copyOf(record: Record): Record
	return table.clone(record)
end

-- Makes a sleeping beast of a species that exists at `position`, with `mutation` if any, and
-- returns its id.
local function create(speciesId: string, position: Vector3, mutation: Beast.Mutation?): string
	made += 1
	local id = ID_PREFIX .. made
	local record: Record = {
		id = id,
		species = speciesId,
		mutation = mutation,
		state = "Sleeping",
		position = position,
	}
	records[id] = record
	table.insert(order, id)
	Models.build(record)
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
	}, rng)
	Population.init(context, {
		spawn = function(
			speciesId: string,
			point: WorldLayout.Point,
			mutation: Beast.Mutation?
		): string
			return create(speciesId, Vector3.new(point.x, GROUND_HEIGHT, point.z), mutation)
		end,
		drop = drop,
	}, rng)
end

-- Makes the folder of the beasts' models, where the server has a world, fills Meadow and starts
-- the check.
function Beasts.start()
	local root = ctx.deps.worldRoot
	if root then
		Models.start(root, connections)
	end
	Population.start()
	lastCheck = ctx.deps.clock()
	connections:Connect(ctx.deps.frame, check)
end

-- Makes a sleeping beast of `speciesId` at `position` and returns its id. It has `mutation` when
-- one is given and rolls none itself (decision D67). Throws for a species that Config/Beasts does
-- not have.
function Beasts.spawn(speciesId: string, position: Vector3, mutation: Beast.Mutation?): string
	if not known(speciesId) then
		error(`Beasts.spawn: the species "{speciesId}" is not in Config/Beasts`, 2)
	end
	return create(speciesId, position, mutation)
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
	record.state = state
	if state ~= "Carried" then
		record.carrier = nil
	end
	if state ~= "Loose" then
		record.lostBy = nil
		record.awake = nil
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
	return true
end

-- Puts a beast down at `position`, on the ground: only where it is on the map counts, not the
-- height of whoever was carrying it. It faces `facing`, a direction on the ground, when given.
function Beasts.moveTo(beastId: string, position: Vector3, facing: Vector3?)
	local record = records[beastId]
	if record then
		local onGround = Vector3.new(position.X, GROUND_HEIGHT, position.Z)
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
	Models.show(record)
end

-- Lets the carried beast `beastId` go on the ground at `position`: Loose, lost by `lostBy` and
-- running if `awake`. It lands facing `facing`, when given, and runs off that way. Returns false,
-- and changes nothing, when it is not Carried.
function Beasts.release(
	beastId: string,
	position: Vector3,
	lostBy: number?,
	awake: boolean,
	facing: Vector3?
): boolean
	local record = records[beastId]
	if record == nil or BeastFsm.next(record.state, "Escaped") == nil then
		return false
	end
	Beasts.moveTo(beastId, position, facing)
	Beasts.apply(beastId, "Escaped")
	record.lostBy = lostBy
	record.awake = awake
	Loose.track(beastId, ctx.deps.clock(), awake, facing)
	Models.show(record)
	return true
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
