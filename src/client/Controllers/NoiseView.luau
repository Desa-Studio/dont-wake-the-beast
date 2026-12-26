--!strict
-- NoiseView: shows a player who runs near a sleeping beast how far they are heard: a wave on the ground from
-- their feet to Config/Trip.NoticeDistance, whole while nobody hears and broken once somebody does. It goes with
-- them, as their noise does. Nothing for who has no room for another beast: that they are heard changes
-- nothing for them, and on the way home there are other things to see. With less motion the line stays still.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Noise)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local NoiseRules = require(ReplicatedStorage.Shared.Rules.NoiseRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type Level = NoiseRules.Level
-- A part of the drawing of a wave: its line, or the border at the outer or the inner side of it.
type Side = "Line" | "Outer" | "Inner"
type Piece = { item: CylinderHandleAdornment, side: Side }
type Pieces = { Piece }

local NAME, EDGE_NAME = "Noise", "NoiseEdge"
local THICK = 0.1
-- A piece lies on the ground.
local FLAT = CFrame.Angles(math.pi / 2, 0, 0)
local LOOKS: { [Level]: Config.WaveLook } = { Quiet = Config.Quiet, Heard = Config.Heard }
table.freeze(LOOKS)

local NoiseView = {}

NoiseView.name = "NoiseView"

local ctx: ClientContext.ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
-- What the waves go around, and the pieces of each kind. Nothing without a world.
local spot: BasePart? = nil
local waves: { [Level]: Pieces } = {}
-- How well the player is heard now, which wave shows and for how long it has.
local level: Level? = nil
local showing: Level? = nil
local seconds = 0
local sinceCheck = 0

-- The pieces of a wave that looks like `look` around `at`, out of sight.
local function build(look: Config.WaveLook, at: BasePart): Pieces
	local pieces: Pieces = {}
	local part = 360 / look.Pieces
	local function add(index: number, name: string, color: Color3, side: Side)
		local item = Instance.new("CylinderHandleAdornment")
		item.Name = name
		item.Color3 = color
		item.Height = THICK
		item.Angle = part * look.Share
		item.CFrame = FLAT * CFrame.Angles(0, 0, math.rad(part * index))
		item.Visible = false
		item.Adornee = at
		item.Parent = at
		table.insert(pieces, { item = item, side = side })
	end
	for index = 1, look.Pieces do
		add(index, NAME, look.Color, "Line")
		if look.HasEdge then
			add(index, EDGE_NAME, Config.EdgeColor, "Outer")
			add(index, EDGE_NAME, Config.EdgeColor, "Inner")
		end
	end
	return pieces
end

local function hide()
	local pieces = if showing then waves[showing] else nil
	showing = nil
	for _, piece in pieces or {} do
		piece.item.Visible = false
	end
end

-- Shows the wave of `wanted` from its start.
local function begin(wanted: Level)
	if showing ~= wanted then
		hide()
		showing = wanted
	end
	seconds = 0
end

-- Where a piece at `side` of a line `width` wide that ends at `radius` ends and starts, with borders of `edge`.
local function spanOf(side: Side, radius: number, width: number, edge: number): (number, number)
	if side == "Outer" then
		return radius + edge, radius
	elseif side == "Inner" then
		return radius - width, radius - width - edge
	end
	return radius, radius - width
end

-- Draws the wave that shows, with `share` of its size and `faded` that much, from 0 to 1.
local function draw(share: number, faded: number)
	local kind = showing
	if kind == nil then
		return
	end
	local look, radius = LOOKS[kind], TripConfig.NoticeDistance * share
	local transparency = look.Through + (1 - look.Through) * faded
	-- Asked every time: the window of a computer changes size.
	local camera = Workspace.CurrentCamera
	local edge = NoiseRules.edgeOn(if camera then camera.ViewportSize.Y else 0)
	for _, piece in waves[kind] or {} do
		local item = piece.item
		local ends, starts = spanOf(piece.side, radius, look.Width, edge)
		item.Radius = math.max(ends, 0)
		item.InnerRadius = math.max(starts, 0)
		item.Transparency = transparency
		item.Visible = true
	end
end

-- How well the local player is heard where they are, `here`: nothing for who walks.
local function listen(here: Vector3?): Level?
	if here == nil or not ctx.TripControls.sprinting() or ctx.Carry.freeSlots() < 1 then
		return nil
	end
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	local reach = NoiseRules.reachFrom(camera or here, here)
	return NoiseRules.levelOf(here, ctx.BeastView.sleepingNear(reach))
end

-- Moves the wave that shows on by `passed`, and begins the next one while the noise lasts. One that nobody
-- heard gives way at once to that of who does.
local function play(passed: number)
	seconds += passed
	if CameraShot.isStill() then
		if level then
			begin(level)
			draw(1, 0)
		else
			hide()
		end
		return
	end
	local isOver = showing == nil or seconds >= Config.EverySeconds
	if level and (isOver or (level == "Heard" and showing == "Quiet")) then
		begin(level)
	elseif isOver then
		hide()
	end
	draw(NoiseRules.wave(seconds))
end

-- The one loop of the module. While nobody runs near a beast it only asks, a few times per second.
local function step(passed: number)
	local ownPosition, at = ctx.deps.ownPosition, spot
	local here = if ownPosition then ownPosition() else nil
	sinceCheck += passed
	if sinceCheck >= Config.CheckSeconds then
		sinceCheck = 0
		level = listen(here)
	end
	if at == nil or (level == nil and showing == nil) then
		return
	end
	debug.profilebegin(NoiseView.name)
	if here then
		at.Position = Vector3.new(here.X, Config.Lift, here.Z)
	end
	play(passed)
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function NoiseView.init(context: ClientContext.ClientContext)
	ctx = context
end

-- Makes the waves, out of sight, and follows the frames.
function NoiseView.start()
	local worldRoot, frame = ctx.deps.worldRoot, ctx.deps.frame
	if worldRoot == nil or frame == nil then
		return
	end
	local at: Part = connections:Add(Instance.new("Part"))
	at.Name = NoiseView.name
	at.Anchored, at.CanCollide, at.CanTouch, at.CanQuery = true, false, false, false
	at.CastShadow = false
	at.Transparency = 1
	at.Size = Vector3.one
	for kind, look in LOOKS do
		waves[kind] = build(look, at)
	end
	at.Parent = worldRoot
	spot = at
	connections:Connect(frame, step)
end

return NoiseView
