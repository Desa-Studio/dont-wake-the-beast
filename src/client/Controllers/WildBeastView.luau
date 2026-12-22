--!strict
-- WildBeastView: draws each wild beast the server tags `WildBeast` pacing across its strip
-- (decision D80). The server never moves them: its model only says where each one patrols, and
-- every frame this puts a drawing of the species where Rules/PatrolRules says it is by the clock
-- both share. The drawing faces the way it goes, turns round at the ends and gallops on four legs
-- (Config/WildLook) that a sleeping beast does not show.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local WildLook = require(ReplicatedStorage.Shared.Config.WildLook)
local PatrolRules = require(ReplicatedStorage.Shared.Rules.PatrolRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type ClientContext = ClientContext.ClientContext

-- One leg: its part, where it hangs from the middle of the body, and which way it swings first.
type Leg = { part: BasePart, hip: CFrame, side: number }

-- One wild beast and what this client draws for it.
type Wild = {
	center: WorldLayout.Point,
	length: number,
	seconds: number,
	phase: number,
	drawing: Model,
	legs: { Leg },
	-- How high the middle of its body is when it stands.
	height: number,
	-- Which way it faces along x, from -1 to 1 through the turn, and how far its gallop has gone,
	-- in radians.
	facing: number,
	gallop: number,
}

local TAG = "WildBeast"
local FOLDER_NAME = "WildBeastViews"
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

-- Puts the drawing of `wild` where its patrol is at `now`, `elapsed` seconds after the last time.
local function place(wild: Wild, now: number, elapsed: number)
	local at = PatrolRules.positionAt(wild.center, wild.length, wild.seconds, wild.phase, now)
	local way = PatrolRules.directionAt(wild.seconds, wild.phase, now)
	-- From one way to the other `facing` goes over 2.
	local turn = 2 * elapsed / WildLook.TurnSeconds
	wild.facing = math.clamp(way, wild.facing - turn, wild.facing + turn)
	wild.gallop = (wild.gallop + elapsed * WildLook.GallopSpeed) % (2 * math.pi)
	local swing = math.sin(wild.gallop)
	-- Facing 1 looks to +X, -1 to -X, and 0, halfway through the turn, to the plaza (+Z).
	local yaw = -math.pi / 2 - (1 - wild.facing) * math.pi / 2
	local body = CFrame.new(at.x, wild.height + math.abs(swing) * WildLook.BobStuds, at.z)
		* CFrame.Angles(0, yaw, 0)
		* CFrame.Angles(swing * TIP, 0, 0)
	wild.drawing:PivotTo(body)
	local reach = CFrame.new(0, -WildLook.LegSize.Y / 2, 0)
	for _, leg in wild.legs do
		local angle = leg.side * swing * SWING
		leg.part.CFrame = body * leg.hip * CFrame.Angles(angle, 0, 0) * reach
	end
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
	local drawing = ctx.BeastView.buildDrawing({ name = instance.Name, species = species })
	local body = drawing.PrimaryPart
	local wild: Wild = {
		center = { x = patrol[1], z = patrol[2] },
		length = patrol[3],
		seconds = patrol[4],
		phase = patrol[5],
		drawing = drawing,
		legs = if body then buildLegs(body, drawing) else {},
		height = WildLook.LegSize.Y + (if body then body.Size.Y / 2 else 0),
		facing = PatrolRules.directionAt(patrol[4], patrol[5], serverTime()),
		gallop = 0,
	}
	wilds[instance] = wild
	place(wild, serverTime(), 0)
	drawing.Parent = root
end

local function untrack(instance: Instance)
	local wild = if instance:IsA("Model") then wilds[instance] else nil
	if wild then
		wilds[instance :: Model] = nil
		wild.drawing:Destroy()
	end
end

-- The one loop of the module: every wild beast here, every frame.
local function step(elapsed: number)
	local serverTime = ctx.deps.serverTime
	if serverTime == nil or next(wilds) == nil then
		return
	end
	debug.profilebegin("WildBeastView")
	local now = serverTime()
	for _, wild in wilds do
		place(wild, now, elapsed)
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
