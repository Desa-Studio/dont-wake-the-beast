--!strict
-- Beacons: the outline and the bobbing `!` over every loose beast the player can catch, seen from
-- afar, from a reserve. An outline never shows without its beast: without an adornee the engine
-- lights its parent instead, which here is every effect at once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type BeastView = ClientContext.BeastViewController

-- The outline of a loose beast and the `!` above it.
type Beacon = { highlight: Highlight, mark: BillboardGui }

local BEACON_TEXT = "!"

local Beacons = {}

local parent: Instance? = nil
local reserve: { Beacon } = {}
-- The beacon each marked beast holds, until it is not catchable any more.
local marked: { [Model]: Beacon } = {}
-- Seconds since the last look at which beasts carry a beacon; the clock of the bob.
local sinceCheck = 0
local bobPhase = 0

local function buildMark(): BillboardGui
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
	return mark
end

-- A new beacon whose outline is born round `adornee`.
local function build(folder: Instance, adornee: Instance): Beacon
	local highlight = Instance.new("Highlight")
	highlight.Name = "BeaconGlow"
	highlight.Enabled = false
	highlight.Adornee = adornee
	highlight.OutlineColor = BeastLook.BeaconColor
	-- An outline only: a fill would hide which beast it is, and its mutation (decision D101).
	highlight.FillTransparency = 1
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = folder
	local mark = buildMark()
	mark.Parent = folder
	return { highlight = highlight, mark = mark }
end

-- A beacon from the reserve that marks no beast, or a new one.
local function free(folder: Instance, adornee: Instance): Beacon
	for _, beacon in reserve do
		if not beacon.mark.Enabled then
			return beacon
		end
	end
	local beacon = build(folder, adornee)
	table.insert(reserve, beacon)
	return beacon
end

local function hide(beacon: Beacon)
	beacon.highlight.Enabled = false
	beacon.mark.Enabled = false
end

-- Marks `model` on its `drawing`, which glides while the server's body goes in steps, or on that
-- `body` while there is none.
local function show(folder: Instance, model: Model, drawing: Model?, body: BasePart)
	local adornee: Instance = drawing or body
	local beacon = marked[model] or free(folder, adornee)
	marked[model] = beacon
	beacon.highlight.Adornee = adornee
	beacon.highlight.Enabled = true
	beacon.mark.Adornee = if drawing and drawing.PrimaryPart then drawing.PrimaryPart else body
	beacon.mark.Enabled = true
end

-- Gives a beacon to every loose beast the player can catch and takes it back from the others.
local function check(folder: Instance, view: BeastView)
	local catchable = view.catchable()
	for model, beacon in marked do
		if catchable[model] == nil then
			marked[model] = nil
			hide(beacon)
		end
	end
	for model, body in catchable do
		show(folder, model, view.drawingOf(model), body)
	end
end

-- Whether the drawing some beacon adorns left the world since the last look.
local function hasLost(): boolean
	for _, beacon in marked do
		local adornee = beacon.highlight.Adornee
		if adornee == nil or adornee.Parent == nil then
			return true
		end
	end
	return false
end

-- Says where the beacons go in the world.
function Beacons.mount(folder: Instance)
	parent = folder
end

-- Looks a few times per second at which beasts carry a beacon, or at once when one lost what it
-- adorns, and bobs the `!` of those that show.
function Beacons.step(seconds: number, view: BeastView)
	sinceCheck += seconds
	local folder = parent
	if folder and (sinceCheck >= BeastLook.ViewCheckSeconds or hasLost()) then
		sinceCheck = 0
		check(folder, view)
	end
	bobPhase += seconds * BeastLook.BeaconBobSpeed
	local lift = BeastLook.BeaconHeight + BeastLook.BeaconBobStuds * math.sin(bobPhase)
	for _, beacon in marked do
		beacon.mark.StudsOffset = Vector3.new(0, lift, 0)
	end
end

return Beacons
