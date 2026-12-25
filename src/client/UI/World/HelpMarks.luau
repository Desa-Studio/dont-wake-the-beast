--!strict
-- HelpMarks: "Help!" over each other player whose beast is about to wake up, seen from afar and through the
-- rocks, for who can go and calm it: with free arms, a charge of Calm and that biome open (spec 009, B). It is
-- blue and has the picture of Calm, as the button that does it (UI/Hud/CalmButton). On the first trip of a new
-- player it stays away.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local HelpConfig = require(ReplicatedStorage.Shared.Config.Help)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local HudLayout = require(script.Parent.Parent.Hud.HudLayout)
local HudPieces = require(script.Parent.Parent.Hud.HudPieces)
local Speech = require(script.Parent.Parent.Hud.Speech)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local Overhead = require(script.Parent.Overhead)

type ClientContext = ClientContext.ClientContext

local NAME = "HelpMarks"
local HOLDER_NAME = "HelpMarkHolder"
local MARK = Theme.Sizes.WeightMark
local COLORS = Theme.Colors
local TIMING = Theme.Motion
local CENTER = Vector2.new(0.5, 0.5)
local LIFT = Vector3.new(0, MARK.Lift, 0)
local BLUE = Theme.ButtonThemes.blue
-- The moods of a beast that a Calm would help.
local NEEDY: { [string]: true } = { Restless = true, Awake = true }
table.freeze(NEEDY)

-- The billboard, whom it is over now, the scale of all of it and the one that pulses.
type Mark = {
	gui: BillboardGui,
	over: BasePart?,
	size: UIScale,
	scale: UIScale,
	stopPulse: (() -> ())?,
}

local HelpMarks = {}

-- Whether the local player could go and help somebody now.
local function canHelp(ctx: ClientContext, hud: Instance): boolean
	local trip = ctx.TripControls
	return trip.calmCharges() > 0
		and #trip.cargo() == 0
		and trip.calm() == nil
		and not Speech.isFirstTrip(ctx)
		and not HudPieces.isAway(hud)
end

-- Whether the player may go to `place`: it is in no biome, or in one they have open.
local function mayGo(ctx: ClientContext, place: Vector3): boolean
	local biome = WorldLayout.biomeAt(place.Z)
	return biome == nil or ctx.BiomeControls.isOpen(biome)
end

-- The root of each other player near the local one whose beast needs a Calm, by UserId.
local function inNeed(ctx: ClientContext): { [number]: BasePart }
	local ownPosition, rootOf = ctx.deps.ownPosition, ctx.deps.rootOf
	local here = if ownPosition then ownPosition() else nil
	local found: { [number]: BasePart } = {}
	if here == nil or rootOf == nil then
		return found
	end
	for model, carrier in ctx.BeastView.carried() do
		local mood = model:GetAttribute("Mood")
		local isNeedy = type(mood) == "string" and NEEDY[mood] and carrier ~= ctx.deps.userId
		local root = if isNeedy and found[carrier] == nil then rootOf(carrier) else nil
		if root and (root.Position - here).Magnitude <= HelpConfig.SeeStuds then
			found[carrier] = if mayGo(ctx, root.Position) then root else nil
		end
	end
	return found
end

-- The blue pill of a mark, with its word and the picture of Calm as a tilted sticker at its left.
local function buildPill(body: Frame, trove: Packages.Trove)
	local panel = Layers.frame("Panel", body)
	Layers.corner(panel, MARK.Corner)
	Layers.paint(panel, BLUE.Face)
	Layers.stroke(panel, COLORS.StrokeDark, MARK.Stroke)
	Layers.studs(panel, true)
	Layers.line(panel, Theme.Sizes.Bevel.Inset, COLORS.White, Theme.Sizes.Bevel.Fade)
	local text = Layers.text(panel, {
		name = "Text",
		text = Copy.Trip.Help.Mark,
		font = Theme.Fonts.Hud,
		size = MARK.Text,
		stroke = MARK.TextStroke,
		tint = COLORS.StrokeDark,
		extruded = true,
	})
	local left = MARK.Icon + MARK.Padding
	text.box.Position = UDim2.fromOffset(left, 0)
	text.box.Size = UDim2.new(1, -(left + MARK.Padding), 1, 0)
	local icon = Icon.new(body, { name = "Calm", size = MARK.Icon })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = Vector2.new(0, 0.5)
	icon.instance.Position = UDim2.new(0, MARK.Padding / 2, 0.5, 0)
	icon.instance.Rotation = MARK.Tilt
	icon.instance.ZIndex = Layers.Z.Sticker
end

-- A mark in `holder`, hidden; `trove` owns it and takes it out of the loop of Motion.
local function newMark(holder: ScreenGui, trove: Packages.Trove): Mark
	local gui: BillboardGui = trove:Add(Instance.new("BillboardGui"))
	gui.Name = "HelpMark"
	gui.LightInfluence = 0
	-- Rocks and walls do not hide who needs help, nor do the marks of the beasts on the way.
	gui.AlwaysOnTop = true
	gui.StudsOffsetWorldSpace = LIFT
	gui.Enabled = false
	local whole = Layers.frame("Whole", gui)
	whole.AnchorPoint = CENTER
	whole.Position = UDim2.fromScale(0.5, 0.5)
	whole.Size = UDim2.fromOffset(MARK.Size.X, MARK.Size.Y)
	local size = Instance.new("UIScale")
	size.Parent = whole
	local body = Layers.frame("Body", whole)
	body.AnchorPoint = CENTER
	body.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Parent = body
	buildPill(body, trove)
	gui.Parent = holder
	local mark: Mark = { gui = gui, size = size, scale = scale }
	trove:Add(function()
		Pulse.toggle(mark, mark.scale, false)
	end)
	return mark
end

-- Puts `mark` over `root`, at `factor` times its size, popping in if it was not there; nil hides it.
local function place(mark: Mark, root: BasePart?, factor: number)
	local isNew = mark.over ~= root
	mark.over = root
	mark.gui.Enabled = root ~= nil
	Pulse.toggle(mark, mark.scale, root ~= nil)
	if root and isNew then
		mark.gui.Adornee = root
		mark.gui.Size = UDim2.fromOffset(MARK.Size.X * factor, MARK.Size.Y * factor)
		mark.size.Scale = factor * TIMING.PopScale
		TweenService:Create(mark.size, TIMING.Pop, { Scale = factor }):Play()
	end
end

-- Whether a mark over `root` would show whole: in front of the camera and not under the HUD.
local function isClear(
	ctx: ClientContext,
	root: BasePart,
	pieces: { Rect },
	factor: number
): boolean
	local toScreen = ctx.deps.toScreen
	if toScreen == nil then
		return true
	end
	local at = toScreen(root.Position + LIFT)
	return at ~= nil and not HudPieces.covers(pieces, at, MARK.Size * factor)
end

-- Builds the screen: an empty frame in the HUD, `parent`, and the holder of the marks under
-- `deps.guiRoot`. Without a guiRoot, as in the test of a controller, it shows no mark.
function HelpMarks.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local holder: ScreenGui = trove:Add(Overhead.new(HOLDER_NAME))
	-- Each player keeps the mark they had.
	local marks: { [number]: Mark } = {}
	local function look()
		local factor = if HudLayout.isCompact(parent) then MARK.Compact else 1
		local needy = if canHelp(ctx, parent) then inNeed(ctx) else {}
		local pieces = if next(needy) then HudPieces.places(parent) else {}
		for userId, over in needy do
			local mark = marks[userId] or newMark(holder, trove)
			marks[userId] = mark
			place(mark, if isClear(ctx, over, pieces, factor) then over else nil, factor)
		end
		for userId, mark in marks do
			if needy[userId] == nil then
				place(mark, nil, factor)
			end
		end
	end
	local frame, sinceCheck = ctx.deps.frame, 0
	if frame and ctx.deps.guiRoot then
		trove:Connect(frame, function(seconds: number)
			debug.profilebegin(NAME)
			sinceCheck += seconds
			if sinceCheck >= BeastLook.ViewCheckSeconds then
				sinceCheck = 0
				look()
			end
			debug.profileend()
		end)
	end
	root.Parent = parent
	holder.Parent = ctx.deps.guiRoot
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return HelpMarks
