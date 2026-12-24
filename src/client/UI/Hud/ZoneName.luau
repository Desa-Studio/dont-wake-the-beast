--!strict
-- ZoneName: the name of the biome the player walks into, large and without a panel, over as many paws as
-- it is hard, out of all there are; it leaves on its own. Who comes home with a beast is told nothing:
-- they know the way.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)
local Moment = require(script.Parent.Moment)
local Speech = require(script.Parent.Speech)

type ClientContext = ClientContext.ClientContext

local NAME = "ZoneName"
local ICON = "Paw"
local PLACE = Theme.Hud.Zone
local TIMING = Theme.Motion
local CENTER = Vector2.new(0.5, 0.5)

-- What changes when a name is shown.
type View = { root: Frame, text: Layers.Text, fill: UIGradient, paws: { Frame }, pop: UIScale }

local ZoneName = {}

local function buildText(body: Frame): (Layers.Text, UIGradient)
	local text = Layers.text(body, {
		name = "Name",
		text = "",
		font = Theme.Fonts.Heavy,
		size = PLACE.Text,
		stroke = PLACE.Stroke,
		tint = Theme.Colors.StrokeDark,
		extruded = true,
		fill = Theme.Colors.TextFill,
	})
	text.box.Size = UDim2.new(1, 0, 0, PLACE.Name)
	local fill = text.front:FindFirstChildOfClass("UIGradient")
	assert(fill, "ZoneName: the name has no gradient")
	return text, fill
end

-- One paw per biome under the name, in a row.
local function buildPaws(body: Frame, count: number, trove: Packages.Trove): { Frame }
	local row = Layers.frame("Paws", body)
	row.Position = UDim2.fromOffset(0, PLACE.Name)
	row.Size = UDim2.new(1, 0, 0, PLACE.Paw)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, PLACE.Gap)
	layout.Parent = row
	local paws: { Frame } = {}
	for index = 1, count do
		local paw = Icon.new(row, { name = ICON, size = PLACE.Paw })
		Layers.own(trove, paw)
		paw.instance.LayoutOrder = index
		table.insert(paws, paw.instance)
	end
	return paws
end

local function build(
	parent: Instance,
	count: number,
	trove: Packages.Trove
): (View, (times: number) -> ())
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.Visible = false
	local grower, grow = HudLayout.grower(root)
	local body = Layers.frame("Body", grower)
	body.AnchorPoint = CENTER
	body.Position = UDim2.fromScale(0.5, 0.5)
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Parent = body
	local text, fill = buildText(body)
	root.Parent = parent
	return {
		root = root,
		text = text,
		fill = fill,
		paws = buildPaws(body, count, trove),
		pop = pop,
	},
		grow
end

-- Paints the first `hard` paws and leaves the rest dark.
local function paintPaws(paws: { Frame }, hard: number)
	for index, paw in paws do
		local image = paw:FindFirstChildWhichIsA("ImageLabel", true)
		if image then
			image.ImageColor3 = if index <= hard then PLACE.Lit else PLACE.Dark
			image.ImageTransparency = if index <= hard then 0 else PLACE.Unlit
		end
	end
end

-- The functions that show the biome `index` and take its name away.
local function showerOf(
	view: View,
	order: { string },
	trove: Packages.Trove
): ((number) -> (), () -> ())
	local popIn: Tween = trove:Add(TweenService:Create(view.pop, TIMING.ToastIn, { Scale = 1 }))
	local popOut: Tween =
		trove:Add(TweenService:Create(view.pop, TIMING.ToastOut, { Scale = TIMING.Toast.OutScale }))
	trove:Connect(popOut.Completed, function(playback: Enum.PlaybackState)
		if playback == Enum.PlaybackState.Completed then
			view.root.Visible = false
		end
	end)
	return function(index: number)
		Layers.write(view.text, order[index])
		view.fill.Color = Theme.Biomes.Scenes[order[index]]
		paintPaws(view.paws, index)
		view.root.Visible = true
		view.pop.Scale = TIMING.Toast.InScale
		popIn:Play()
	end, function()
		if view.root.Visible then
			popOut:Play()
		end
	end
end

-- The place of the biome the player stands in among all of them, or nil out of them.
local function indexOf(ctx: ClientContext, order: { string }): number?
	local here = OwnPlot.standing(ctx)
	local biome = if here then WorldLayout.biomeAt(here.z) else nil
	return if biome then table.find(order, biome) else nil
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function ZoneName.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local order = WorldLayout.biomes()
	local view, grow = build(parent, #order, trove)
	local root = view.root
	local show, hide = showerOf(view, order, trove)
	local clock = ctx.deps.clock or os.clock
	local current, leavesAt = nil :: number?, nil :: number?
	local voice: Speech.Voice
	-- What goes first takes the name away for good: it is no news once that is gone.
	voice = Speech.join(parent, ctx, "Zone", trove, function()
		if root.Visible and not voice.may() then
			leavesAt = nil
			root.Visible = false
		end
	end)
	trove:Connect(root:GetPropertyChangedSignal("Visible"), function()
		voice.want(root.Visible)
	end)
	Moment.follow(ctx, trove, function()
		local index = indexOf(ctx, order)
		local isNew = index ~= current
		current = index
		if isNew and index and #ctx.TripControls.cargo() == 0 and voice.may() then
			leavesAt = clock() + PLACE.Seconds
			show(index)
		elseif isNew or (leavesAt and clock() >= leavesAt) then
			leavesAt = nil
			hide()
		end
	end)
	local size = Vector2.new(PLACE.Width, PLACE.Name + PLACE.Paw)
	HudLayout.followSpeech(root, parent, ctx, size, trove, grow)
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return ZoneName
