--!strict
-- Effects: the cosmetic effects of the trip on this client. A beast that gets away awake throws
-- a tantrum (puffs and a shaking drawing), a bump shakes the local camera, and every loose beast
-- the player can catch carries a beacon seen from afar. Every effect comes from a reserve and goes
-- back to it: nothing is made twice.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

type ClientContext = ClientContext.ClientContext

-- The puffs of one tantrum, and how long it has left; 0 while it waits in the reserve.
type Tantrum = { spot: Part, emitter: ParticleEmitter, left: number }
-- The outline of a loose beast and the `!` above it.
type Beacon = { highlight: Highlight, mark: BillboardGui }
-- The shake of the local camera: the Humanoid it moves and how long it has left.
type CameraShake = { humanoid: Humanoid?, left: number }

local FOLDER_NAME = "Effects"
local BEACON_TEXT = "!"

local Effects = {}

Effects.name = "Effects"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local folder: Folder? = nil
local tantrums: { Tantrum } = {}
local beacons: { Beacon } = {}
-- The beacon each marked beast holds, until it is not catchable any more.
local marked: { [Model]: Beacon } = {}
local cameraShake: CameraShake = { humanoid = nil, left = 0 }
-- Seconds since the last look at which beasts carry a beacon; the clock of the beacons' bob.
local sinceCheck = 0
local bobPhase = 0
-- What the settings asked for. Nothing reads it until R001-T117.
local _detail: Creature.Detail = "High"

local function buildTantrum(parent: Folder): Tantrum
	local spot = Instance.new("Part")
	spot.Name = "Tantrum"
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanTouch = false
	spot.CanQuery = false
	spot.Transparency = 1
	spot.Size = Vector3.one
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Rate = BeastLook.TantrumRate
	emitter.Lifetime = NumberRange.new(BeastLook.TantrumLifetime)
	emitter.Speed = NumberRange.new(BeastLook.TantrumSpeed)
	emitter.SpreadAngle = Vector2.new(BeastLook.TantrumSpread, BeastLook.TantrumSpread)
	emitter.Size = NumberSequence.new(BeastLook.TantrumSize, 0)
	emitter.Color = ColorSequence.new(BeastLook.TantrumColor)
	emitter.Parent = spot
	spot.Parent = parent
	return { spot = spot, emitter = emitter, left = 0 }
end

-- A tantrum from the reserve, or a new one when every one in it is playing.
local function freeTantrum(parent: Folder): Tantrum
	for _, tantrum in tantrums do
		if tantrum.left <= 0 then
			return tantrum
		end
	end
	local tantrum = buildTantrum(parent)
	table.insert(tantrums, tantrum)
	return tantrum
end

-- Plays the tantrum of `model`, a beast that just got away awake, where its body is.
local function throwTantrum(model: Model)
	local body, parent = model.PrimaryPart, folder
	if body == nil or parent == nil then
		return
	end
	local tantrum = freeTantrum(parent)
	tantrum.spot.CFrame = body.CFrame
	tantrum.left = BeastLook.TantrumSeconds
	tantrum.emitter.Enabled = true
	ctx.BeastView.shake(model, BeastLook.TantrumSeconds)
end

-- Starts the shake of the local camera, through the CameraOffset of the local Humanoid.
local function shakeCamera(notice: TripTypes.Notice)
	if notice.kind ~= "bump" then
		return
	end
	local rootOf, userId = ctx.deps.rootOf, ctx.deps.userId
	local root = if rootOf and userId then rootOf(userId) else nil
	local character = root and root.Parent
	cameraShake.humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	cameraShake.left = BeastLook.ShakeSeconds
end

-- Moves the camera shake on by `seconds`, back to no offset once it is over.
local function stepCamera(seconds: number)
	local humanoid = cameraShake.humanoid
	if humanoid == nil then
		return
	end
	cameraShake.left -= seconds
	if cameraShake.left <= 0 then
		humanoid.CameraOffset = Vector3.zero
		cameraShake.humanoid = nil
		return
	end
	local phase = (BeastLook.ShakeSeconds - cameraShake.left) * BeastLook.ShakeSpeed
	local size = BeastLook.ShakeStuds * cameraShake.left / BeastLook.ShakeSeconds
	humanoid.CameraOffset = Vector3.new(math.sin(phase), math.cos(phase), 0) * size
end

-- Ends the tantrums whose time is over, which go back to the reserve.
local function stepTantrums(seconds: number)
	for _, tantrum in tantrums do
		if tantrum.left > 0 then
			tantrum.left -= seconds
			tantrum.emitter.Enabled = tantrum.left > 0
		end
	end
end

local function buildBeacon(parent: Folder): Beacon
	local highlight = Instance.new("Highlight")
	highlight.Name = "BeaconGlow"
	highlight.Enabled = false
	highlight.OutlineColor = BeastLook.BeaconColor
	-- An outline only: a fill would hide which beast it is, and its mutation (decision D101).
	highlight.FillTransparency = 1
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = parent
	local mark = Instance.new("BillboardGui")
	mark.Name = "BeaconMark"
	mark.Enabled = false
	mark.AlwaysOnTop = true
	mark.Size = UDim2.fromOffset(BeastLook.BeaconSize.X, BeastLook.BeaconSize.Y)
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Text = BEACON_TEXT
	label.TextScaled = true
	label.FontFace = BeastLook.LabelFont
	label.TextColor3 = BeastLook.BeaconColor
	local stroke = Instance.new("UIStroke")
	stroke.Color = BeastLook.LabelStroke
	stroke.Thickness = BeastLook.LabelStrokeThickness
	stroke.Parent = label
	label.Parent = mark
	mark.Parent = parent
	return { highlight = highlight, mark = mark }
end

-- A beacon from the reserve that marks no beast, or a new one.
local function freeBeacon(parent: Folder): Beacon
	for _, beacon in beacons do
		if not beacon.mark.Enabled then
			return beacon
		end
	end
	local beacon = buildBeacon(parent)
	table.insert(beacons, beacon)
	return beacon
end

-- Puts `beacon` on the drawing of a beast, which glides while the server's body goes in steps, or
-- on that `body` while there is none.
local function showBeacon(beacon: Beacon, drawing: Model?, body: BasePart)
	beacon.highlight.Adornee = drawing or body
	beacon.highlight.Enabled = true
	beacon.mark.Adornee = if drawing and drawing.PrimaryPart then drawing.PrimaryPart else body
	beacon.mark.Enabled = true
end

local function hideBeacon(beacon: Beacon)
	beacon.highlight.Enabled = false
	beacon.mark.Enabled = false
end

-- Gives a beacon to every loose beast the player can catch and takes it back from the others.
local function checkBeacons(parent: Folder)
	local catchable = ctx.BeastView.catchable()
	for model, beacon in marked do
		if catchable[model] == nil then
			marked[model] = nil
			hideBeacon(beacon)
		end
	end
	for model, body in catchable do
		local beacon = marked[model] or freeBeacon(parent)
		marked[model] = beacon
		showBeacon(beacon, ctx.BeastView.drawingOf(model), body)
	end
end

-- Bobs the `!` of every beacon that shows.
local function bobBeacons(seconds: number)
	bobPhase += seconds * BeastLook.BeaconBobSpeed
	local lift = BeastLook.BeaconHeight + BeastLook.BeaconBobStuds * math.sin(bobPhase)
	for _, beacon in marked do
		beacon.mark.StudsOffset = Vector3.new(0, lift, 0)
	end
end

-- The one loop of the module: the shakes, tantrums and bob every frame, the beacons a few times
-- per second.
local function step(seconds: number)
	debug.profilebegin("Effects")
	stepCamera(seconds)
	stepTantrums(seconds)
	sinceCheck += seconds
	local parent = folder
	if parent and sinceCheck >= BeastLook.ViewCheckSeconds then
		sinceCheck = 0
		checkBeacons(parent)
	end
	bobBeacons(seconds)
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function Effects.init(context: ClientContext)
	ctx = context
end

-- Makes the folder of the effects and follows escapes, bumps and frames.
function Effects.start()
	local worldRoot = ctx.deps.worldRoot
	if worldRoot then
		local effects: Folder = connections:Add(Instance.new("Folder"))
		effects.Name = FOLDER_NAME
		effects.Parent = worldRoot
		folder = effects
	end
	connections:Connect(ctx.BeastView.Escaped, throwTantrum)
	connections:Connect(ctx.NetClient.Noticed, shakeCamera)
	local frame = ctx.deps.frame
	if frame then
		connections:Connect(frame, step)
	end
end

-- How many effects show from now on (decision D98): kept, and nothing else until R001-T117.
function Effects.setDetail(detail: Creature.Detail)
	_detail = detail
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.EffectsController = Effects

return controller
