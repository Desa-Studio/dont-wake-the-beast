--!strict
-- Models: the model of each beast in the world, tagged `Beast`, with its id, species, mutation and
-- size (if it has them) and state as attributes for the client to draw. A carried one also has
-- `Carrier`; a loose one, `LostBy` and `Awake`; a carried one, `Mood`, and `CartSlot` while it
-- rides in a cart; one out of its biome, `Stray`, the biome it wandered into; one that sleeps for one player
-- alone, `LaidFor`, their UserId.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Births = require(ReplicatedStorage.Shared.Config.Births)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

type Record = Beast.Record

local TAG = "Beast"
local FOLDER_NAME = "Beasts"
-- The grey stand-in of a normal beast, until the client draws the real one.
local BODY_SIZE = Vector3.new(3, 2, 4)
local BODY_COLOR = Color3.fromRGB(120, 170, 120)
-- Which states have the beast lying in the world, where its model shows.
local IN_WORLD: { [Beast.State]: boolean } = { Sleeping = true, Loose = true }
-- A carried beast keeps its model in the world, so every client can draw it in its carrier's arms.
local VISIBLE: { [Beast.State]: boolean } = { Sleeping = true, Loose = true, Carried = true }
-- Which states have the model streamed to every client.
local PERSISTENT: { [Beast.State]: boolean } = { Carried = true, Loose = true }

local Models = {}

local models: { [string]: Model } = {}
local folder: Folder? = nil

-- How high the middle of a beast of `size` that rests on the ground is: half its height up.
function Models.groundHeight(size: Beast.Size?): number
	return BODY_SIZE.Y / 2 * SizeRules.scale(size)
end

-- Makes the folder of the beasts' models under `root`; the trove takes it away.
function Models.start(root: Instance, trove: Packages.Trove)
	local beastsFolder = Instance.new("Folder")
	beastsFolder.Name = FOLDER_NAME
	beastsFolder.Parent = root
	trove:Add(beastsFolder)
	folder = beastsFolder
end

-- Builds the model of `record`, born at `now` in the time all the clients share, in the world, where the
-- server has one.
function Models.build(record: Record, now: number)
	if folder == nil then
		return
	end
	local model = Instance.new("Model")
	model.Name = record.id
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.Size = BODY_SIZE * SizeRules.scale(record.size)
	body.Color = BODY_COLOR
	body.Position = record.position
	-- It blocks nobody until Newborns says so.
	body.CanCollide = false
	body.CollisionGroup = WorldConfig.BeastGroup
	body.Parent = model
	model.PrimaryPart = body
	model:SetAttribute("BeastId", record.id)
	model:SetAttribute("Species", record.species)
	-- Born with the beast: they go wherever the beast goes (decisions D67, D96). Its size never
	-- changes; its mutation, only while it sleeps: a star falls on it (spec 007, J4) or a Golden Moon comes and goes.
	model:SetAttribute("Mutation", record.mutation)
	model:SetAttribute(CreatureView.SizeAttribute, record.size)
	model:SetAttribute("LaidFor", record.laidFor)
	model:SetAttribute("Stray", record.stray)
	model:SetAttribute("State", record.state)
	-- A client that sees it come has it grow (Config/Births).
	model:SetAttribute(Births.Attribute, now)
	CollectionService:AddTag(model, TAG)
	model.Parent = folder
	models[record.id] = model
end

-- Shows on the model of `record` what the record says now.
function Models.show(record: Record)
	local model = models[record.id]
	if model == nil then
		return
	end
	model:SetAttribute("State", record.state)
	model:SetAttribute("Carrier", record.carrier)
	model:SetAttribute("LostBy", record.lostBy)
	model:SetAttribute("Awake", record.awake)
	model:SetAttribute("Stray", record.stray)
	if record.state ~= "Carried" then
		model:SetAttribute("Mood", nil)
		model:SetAttribute("CartSlot", nil)
	end
	-- The stand-in of a beast in somebody's arms stays where it was caught: nothing may bump
	-- into it, touch it or hit it there.
	local body = model.PrimaryPart
	if body then
		local lying = IN_WORLD[record.state] == true
		-- Only one that sleeps where it was born blocks the way. A loose one lands next to whoever lost it
		-- and runs through a crowd.
		body.CanCollide = body.CanCollide and record.state == "Sleeping"
		body.CanTouch = lying
		body.CanQuery = lying
	end
	-- A carried beast's model stays where it was caught, so the world would stream it out for
	-- its own carrier as they walk away; a loose one runs where nobody streamed it in. Both go to
	-- every client.
	model.ModelStreamingMode = if PERSISTENT[record.state]
		then Enum.ModelStreamingMode.Persistent
		else Enum.ModelStreamingMode.Default
	-- A beast in a pen is not in the world any more.
	model.Parent = if VISIBLE[record.state] then folder else nil
end

-- Has the model of `beastId` block the way from now on, until it leaves where it sleeps.
function Models.harden(beastId: string)
	local model = models[beastId]
	local body = model and model.PrimaryPart
	if body then
		body.CanCollide = true
	end
end

-- Moves the model of `beastId` to `position`, facing `facing`, a direction on the ground, or the
-- way it already did.
function Models.place(beastId: string, position: Vector3, facing: Vector3?)
	local model = models[beastId]
	if model then
		model:PivotTo(
			if facing
				then CFrame.lookAlong(position, facing)
				else model:GetPivot().Rotation + position
		)
	end
end

-- Destroys the model of `beastId`, if it has one.
function Models.remove(beastId: string)
	local model = models[beastId]
	if model then
		models[beastId] = nil
		model:Destroy()
	end
end

-- Shows on the model of `beastId` the `mutation` it changed into, or none.
function Models.setMutation(beastId: string, mutation: Beast.Mutation?)
	local model = models[beastId]
	if model then
		model:SetAttribute("Mutation", mutation)
	end
end

-- Shows `mood` on the model of `beastId`.
function Models.setMood(beastId: string, mood: TripTypes.Mood)
	local model = models[beastId]
	if model then
		model:SetAttribute("Mood", mood)
	end
end

-- Shows on the model of `beastId` the slot of the cart it rides in, or none with nil.
function Models.setSlot(beastId: string, slot: number?)
	local model = models[beastId]
	if model then
		model:SetAttribute("CartSlot", slot)
	end
end

return Models
