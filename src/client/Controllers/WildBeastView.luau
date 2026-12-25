--!strict
-- WildBeastView: draws each wild beast the server tags `WildBeast` pacing across its strip
-- (decision D80). The server never moves them: its model only says where each one patrols, and
-- every frame this puts a drawing of the species where Rules/PatrolRules says it is by the clock
-- both share. The drawing faces the way it goes and turns round at the ends. A species with a creature
-- of its own runs with its clip; one of blocks gallops on four legs (Config/WildLook) that a sleeping
-- beast does not show, as any does until its meshes arrive.
--
-- Working out where one is costs next to nothing and writing it does, by the part: so its blocks are
-- welded to its body, which is written alone, and one far from the camera is written less or not at all.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local WildLook = require(ReplicatedStorage.Shared.Config.WildLook)
local PatrolRules = require(ReplicatedStorage.Shared.Rules.PatrolRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type ClientContext = ClientContext.ClientContext

-- One leg: its part, where it hangs from the middle of the body, and which way it swings first.
type Leg = { part: BasePart, hip: CFrame, side: number }

-- What moves of a drawing of blocks: the one the others are welded to and where it goes from the pivot
-- of the drawing, its legs, and how high the middle of its body is when it stands.
type Blocks = { body: BasePart, offset: CFrame, legs: { Leg }, height: number }

-- One wild beast and what this client draws for it.
type Wild = {
	species: string,
	center: WorldLayout.Point,
	length: number,
	seconds: number,
	phase: number,
	drawing: Model,
	-- nil once it is drawn as its creature.
	blocks: Blocks?,
	-- Which way it faces along x, from -1 to 1 through the turn, and how far its gallop has gone,
	-- in radians.
	facing: number,
	gallop: number,
	-- Whether its turn is that of the odd frames, when it moves in one of every two, and the seconds
	-- since it last moved.
	odd: boolean,
	waited: number,
}

local TAG = "WildBeast"
local FOLDER_NAME = "WildBeastViews"
-- What a creature plays while it patrols.
local CLIP = "Run"
local SWING = math.rad(WildLook.SwingDegrees)
local TIP = math.rad(WildLook.TipDegrees)
-- The legs by corner: which side of x and of z (the front is -Z) and which way each swings first.
-- The two of a diagonal swing together, as a trotting animal's do.
local CORNERS = {
	{ name = "LegFrontLeft", x = -1, z = -1, side = 1 },
	{ name = "LegFrontRight", x = 1, z = -1, side = -1 },
	{ name = "LegBackLeft", x = -1, z = 1, side = -1 },
	{ name = "LegBackRight", x = 1, z = 1, side = 1 },
}

local WildBeastView = {}

WildBeastView.name = "WildBeastView"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local wilds: { [Model]: Wild } = {}
local folder: Folder? = nil
-- Whether this frame is an odd one, and whether the next beast to come moves in those.
local oddFrame, oddNext = false, false

-- Has every block of `drawing` go with its `body`. The body stays anchored, so nothing falls.
local function weld(drawing: Model, body: BasePart)
	for _, part in drawing:GetChildren() do
		if part:IsA("BasePart") and part ~= body then
			-- A Weld and not a WeldConstraint: it says where the block goes, wherever the body was
			-- when they come into the world.
			local joint = Instance.new("Weld")
			joint.Part0, joint.Part1 = body, part
			joint.C0 = body.CFrame:ToObjectSpace(part.CFrame)
			joint.Parent = part
			part.Massless = true
			part.Anchored = false
		end
	end
end

-- Hangs four legs under the corners of `body`, in a darker tone of its colour.
local function buildLegs(body: BasePart, parent: Model): { Leg }
	local size, legs = WildLook.LegSize, {}
	for _, corner in CORNERS do
		local part = Instance.new("Part")
		part.Name = corner.name
		part.Size = size
		part.Color = body.Color:Lerp(Color3.new(), WildLook.LegShade)
		part.Material = body.Material
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Parent = parent
		local hip = CFrame.new(
			corner.x * (body.Size.X / 2 - WildLook.LegInset),
			-body.Size.Y / 2,
			corner.z * (body.Size.Z / 2 - WildLook.LegInset)
		)
		table.insert(legs, { part = part, hip = hip, side = corner.side })
	end
	return legs
end

-- A drawing of `species`, as its creature if its meshes are there, and what moves of it if they are not.
local function draw(name: string, species: string): (Model, Blocks?)
	local isCreature = ctx.BeastView.isCreature(species)
	local clip = if isCreature then CLIP else nil
	local drawing = ctx.BeastView.buildDrawing({ name = name, species = species, clip = clip })
	if isCreature then
		return drawing, nil
	end
	local body = assert(drawing.PrimaryPart, "WildBeastView: the drawing has no body")
	weld(drawing, body)
	return drawing,
		{
			body = body,
			offset = body.PivotOffset:Inverse(),
			legs = buildLegs(body, drawing),
			height = WildLook.LegSize.Y + body.Size.Y / 2,
		}
end

-- Puts the drawing of `wild` at `at`, where its patrol is at `now`, and in the step of its gallop of
-- `elapsed` seconds after the last time.
local function place(wild: Wild, at: WorldLayout.Point, now: number, elapsed: number)
	local way = PatrolRules.directionAt(wild.seconds, wild.phase, now)
	-- From one way to the other `facing` goes over 2.
	local turn = 2 * elapsed / WildLook.TurnSeconds
	wild.facing = math.clamp(way, wild.facing - turn, wild.facing + turn)
	-- Facing 1 looks to +X, -1 to -X, and 0, halfway through the turn, to the plaza (+Z).
	local turned = CFrame.Angles(0, -math.pi / 2 - (1 - wild.facing) * math.pi / 2, 0)
	local blocks = wild.blocks
	if blocks == nil then
		local pivot = CFrame.new(at.x, CreatureView.BodyHeight / 2, at.z) * turned
		ctx.BeastView.placeDrawings({ wild.drawing }, { pivot })
		return
	end
	wild.gallop = (wild.gallop + elapsed * WildLook.GallopSpeed) % (2 * math.pi)
	local swing = math.sin(wild.gallop)
	local pivot = CFrame.new(at.x, blocks.height + math.abs(swing) * WildLook.BobStuds, at.z)
		* turned
		* CFrame.Angles(swing * TIP, 0, 0)
	blocks.body.CFrame = pivot * blocks.offset
	local reach = CFrame.new(0, -WildLook.LegSize.Y / 2, 0)
	for _, leg in blocks.legs do
		local angle = leg.side * swing * SWING
		leg.part.CFrame = pivot * leg.hip * CFrame.Angles(angle, 0, 0) * reach
	end
end

-- Where the patrol of `wild` is at `now`.
local function whereIs(wild: Wild, now: number): WorldLayout.Point
	return PatrolRules.positionAt(wild.center, wild.length, wild.seconds, wild.phase, now)
end

-- Whether `wild`, that is at `at`, moves in this frame for a player who looks from `camera`.
local function isDue(wild: Wild, at: WorldLayout.Point, camera: Vector3?): boolean
	if camera == nil then
		return true
	end
	local x, z = at.x - camera.X, at.z - camera.Z
	local square = x * x + z * z
	if square > WildLook.StillStuds ^ 2 then
		return false
	end
	return square <= WildLook.EveryFrameStuds ^ 2 or wild.odd == oddFrame
end

-- The patrol of `model`, or nil when the server left out some of it.
local function patrolOf(model: Model): { number }?
	local values: { number } = {}
	for _, name in { "CenterX", "CenterZ", "Length", "Seconds", "Phase" } do
		local value = model:GetAttribute(name)
		if type(value) ~= "number" then
			return nil
		end
		table.insert(values, value)
	end
	return values
end

-- Draws `instance` from now on, if it is a wild beast with its whole patrol.
local function track(instance: Instance)
	local serverTime, root = ctx.deps.serverTime, folder
	if not instance:IsA("Model") or wilds[instance] or serverTime == nil or root == nil then
		return
	end
	local patrol, species = patrolOf(instance), instance:GetAttribute("Species")
	if patrol == nil or type(species) ~= "string" then
		return
	end
	local drawing, blocks = draw(instance.Name, species)
	local now = serverTime()
	local wild: Wild = {
		species = species,
		center = { x = patrol[1], z = patrol[2] },
		length = patrol[3],
		seconds = patrol[4],
		phase = patrol[5],
		drawing = drawing,
		blocks = blocks,
		facing = PatrolRules.directionAt(patrol[4], patrol[5], now),
		gallop = 0,
		odd = oddNext,
		waited = 0,
	}
	oddNext = not oddNext
	wilds[instance] = wild
	place(wild, whereIs(wild, now), now, 0)
	drawing.Parent = root
end

local function untrack(instance: Instance)
	local wild = if instance:IsA("Model") then wilds[instance] else nil
	if wild then
		wilds[instance :: Model] = nil
		wild.drawing:Destroy()
	end
end

-- Draws `wild` as its creature from now on, when it wears blocks and the meshes of its species are there.
local function dress(wild: Wild)
	if wild.blocks and ctx.BeastView.isCreature(wild.species) then
		local old = wild.drawing
		wild.drawing, wild.blocks = draw(old.Name, wild.species)
		wild.drawing.Parent = old.Parent
		old:Destroy()
	end
end

-- The one loop of the module: in every frame, the wild beasts that are due.
local function step(elapsed: number)
	local serverTime = ctx.deps.serverTime
	if serverTime == nil or next(wilds) == nil then
		return
	end
	debug.profilebegin("WildBeastView")
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	local now = serverTime()
	oddFrame = not oddFrame
	for _, wild in wilds do
		wild.waited += elapsed
		local at = whereIs(wild, now)
		if isDue(wild, at, camera) then
			dress(wild)
			place(wild, at, now, wild.waited)
			wild.waited = 0
		end
	end
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function WildBeastView.init(context: ClientContext)
	ctx = context
end

-- Makes the folder of the drawings, follows the tagged models and starts the loop.
function WildBeastView.start()
	local worldRoot = ctx.deps.worldRoot
	if worldRoot then
		local views: Folder = connections:Add(Instance.new("Folder"))
		views.Name = FOLDER_NAME
		views.Parent = worldRoot
		folder = views
	end
	connections:Connect(CollectionService:GetInstanceAddedSignal(TAG), track)
	connections:Connect(CollectionService:GetInstanceRemovedSignal(TAG), untrack)
	for _, instance in CollectionService:GetTagged(TAG) do
		track(instance)
	end
	local frame = ctx.deps.frame
	if frame then
		connections:Connect(frame, step)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.WildBeastViewController = WildBeastView

return controller
