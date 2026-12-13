--!strict
-- Beasts: owns the beasts of the world: where each one is and where it is in its life. Every
-- change of state goes through Rules/BeastFsm. Each beast has a model in the world, tagged
-- `Beast`, with its id, species and state as attributes, for the client to draw; a carried one
-- also has `Carrier`, the UserId of whoever carries it.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Species = require(ReplicatedStorage.Shared.Config.Beasts)
local BeastFsm = require(ReplicatedStorage.Shared.Rules.BeastFsm)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

type ServerContext = Context.ServerContext
type Record = Beast.Record

local TAG = "Beast"
local FOLDER_NAME = "Beasts"
local ID_PREFIX = "beast-"
-- The species of sprint 1 and where its six beasts sleep: across the strip and along it, as
-- shares of the strip's width (from its middle) and of its length (from the plaza).
local START_SPECIES = "meadow_common"
local START_SPOTS: { { across: number, along: number } } = {
	{ across = -0.3, along = 0.1 },
	{ across = 0.25, along = 0.2 },
	{ across = -0.1, along = 0.35 },
	{ across = 0.3, along = 0.5 },
	{ across = -0.25, along = 0.7 },
	{ across = 0.1, along = 0.85 },
}
-- The grey stand-in of a beast, until the client draws the real one.
local BODY_SIZE = Vector3.new(3, 2, 4)
local BODY_COLOR = Color3.fromRGB(120, 170, 120)
-- A beast rests on the ground: its middle is half its height up.
local GROUND_HEIGHT = BODY_SIZE.Y / 2
-- Which states have the beast lying in the world, where its model shows.
local IN_WORLD: { [Beast.State]: boolean } = { Sleeping = true, Loose = true }
-- A carried beast keeps its model in the world, so every client can draw it in its carrier's arms.
local VISIBLE: { [Beast.State]: boolean } = { Sleeping = true, Loose = true, Carried = true }

local Beasts = {}

Beasts.name = "Beasts"

local ctx: ServerContext
-- Every instance of the module goes into a trove when it is made.
local connections = Trove.new()
-- The beasts by id, in the order they were made. No other module writes them.
local records: { [string]: Record } = {}
local order: { string } = {}
local models: { [string]: Model } = {}
local folder: Folder? = nil
local made = 0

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

-- Builds the model of `record` in the world, where the server has one.
local function buildModel(record: Record)
	if folder == nil then
		return
	end
	local model = Instance.new("Model")
	model.Name = record.id
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.Size = BODY_SIZE
	body.Color = BODY_COLOR
	body.Position = record.position
	body.Parent = model
	model.PrimaryPart = body
	model:SetAttribute("BeastId", record.id)
	model:SetAttribute("Species", record.species)
	model:SetAttribute("State", record.state)
	CollectionService:AddTag(model, TAG)
	model.Parent = folder
	models[record.id] = model
end

-- Shows on the model of `record` what the record says now.
local function showState(record: Record)
	local model = models[record.id]
	if model == nil then
		return
	end
	model:SetAttribute("State", record.state)
	model:SetAttribute("Carrier", record.carrier)
	model:SetAttribute("LostBy", record.lostBy)
	model:SetAttribute("Awake", record.awake)
	if record.state ~= "Carried" then
		model:SetAttribute("Mood", nil)
	end
	-- The stand-in of a beast in somebody's arms stays where it was caught: nothing may bump
	-- into it, touch it or hit it there.
	local body = model.PrimaryPart
	if body then
		local lying = IN_WORLD[record.state] == true
		body.CanCollide = lying
		body.CanTouch = lying
		body.CanQuery = lying
	end
	-- A carried beast's model stays where it was caught, so the world would stream it out for
	-- its own carrier as they walk away: it goes to every client while it is carried.
	model.ModelStreamingMode = if record.state == "Carried"
		then Enum.ModelStreamingMode.Persistent
		else Enum.ModelStreamingMode.Default
	-- A beast in a pen is not in the world any more.
	model.Parent = if VISIBLE[record.state] then folder else nil
end

-- Stores dependencies and creates state. Must not yield.
function Beasts.init(context: ServerContext)
	ctx = context
end

-- Makes the folder of the beasts' models, where the server has a world, and the first beasts.
function Beasts.start()
	local root = ctx.deps.worldRoot
	if root then
		local beastsFolder = Instance.new("Folder")
		beastsFolder.Name = FOLDER_NAME
		beastsFolder.Parent = root
		connections:Add(beastsFolder)
		folder = beastsFolder
	end
	local meadow = WorldLayout.biome("Meadow")
	for _, spot in START_SPOTS do
		local x = meadow.width * spot.across
		local z = -(meadow.start + meadow.length * spot.along)
		Beasts.spawn(START_SPECIES, Vector3.new(x, GROUND_HEIGHT, z))
	end
end

-- Makes a sleeping beast of `speciesId` at `position` and returns its id. Throws for a species
-- that Config/Beasts does not have.
function Beasts.spawn(speciesId: string, position: Vector3): string
	if not known(speciesId) then
		error(`Beasts.spawn: the species "{speciesId}" is not in Config/Beasts`, 2)
	end
	made += 1
	local id = ID_PREFIX .. made
	local record: Record = {
		id = id,
		species = speciesId,
		state = "Sleeping",
		position = position,
	}
	records[id] = record
	table.insert(order, id)
	buildModel(record)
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
	record.state = state
	if state ~= "Carried" then
		record.carrier = nil
	end
	if state ~= "Loose" then
		record.lostBy = nil
		record.awake = nil
	end
	showState(record)
	return true
end

-- Puts a beast down at `position`, on the ground: only where it is on the map counts, not the
-- height of whoever was carrying it.
function Beasts.moveTo(beastId: string, position: Vector3)
	local record = records[beastId]
	if record then
		local onGround = Vector3.new(position.X, GROUND_HEIGHT, position.Z)
		record.position = onGround
		local model = models[beastId]
		if model then
			model:PivotTo(CFrame.new(onGround))
		end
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
	showState(record)
end

-- Lets the carried beast `beastId` go on the ground at `position`: Loose, lost by `lostBy` and
-- running if `awake`. Returns false, and changes nothing, when it is not Carried.
function Beasts.release(
	beastId: string,
	position: Vector3,
	lostBy: number?,
	awake: boolean
): boolean
	local record = records[beastId]
	if record == nil or BeastFsm.next(record.state, "Escaped") == nil then
		return false
	end
	Beasts.moveTo(beastId, position)
	Beasts.apply(beastId, "Escaped")
	record.lostBy = lostBy
	record.awake = awake
	showState(record)
	return true
end

-- Until when, on the server's clock, the player `userId` has noticed `beastId`; nil when they
-- have not. Stub: R001-T028 keeps the notices.
function Beasts.noticedUntil(_beastId: string, _userId: number): number?
	return nil
end

-- Shows `mood` on the model of the carried beast `beastId`. Does nothing for a beast that is not
-- Carried: only a carried beast has a mood.
function Beasts.setMood(beastId: string, mood: TripTypes.Mood)
	local record = records[beastId]
	local model = models[beastId]
	if record and model and record.state == "Carried" then
		model:SetAttribute("Mood", mood)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.BeastsService = Beasts

return service
