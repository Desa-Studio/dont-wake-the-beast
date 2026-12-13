--!strict
-- SleepBar: the Sleep bar of each carried beast, at the top center of the HUD. The client works
-- each one out with SleepRules from what the server last sent and the clock the two share
-- (decision D53), a few times per second; its tone says the beast's mood. Hidden with no cargo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = ClientContext.ClientContext

local NAME = "SleepBar"
local ICON = "Sleep"
local PLACE = Theme.Sizes.SleepBar
local BAR_SIZE = Theme.Sizes.Bar.Size
-- A bar shows its value as a percent of SleepMax, rounded up: it reads 0 only once it is empty.
local PERCENT = 100
local ROW_HEIGHT = math.max(BAR_SIZE.Y, PLACE.Icon)
-- The tone of a bar by the mood its beast shows.
local TONES: { [TripTypes.Mood]: ProgressBar.Tone } =
	{ Asleep = "calm", Restless = "warn", Awake = "danger" }
table.freeze(TONES)

-- One row on screen: a bar and the tone it shows now. Rows are made as the cargo grows and kept.
type Row = { frame: Frame, bar: ProgressBar.Handle, tone: ProgressBar.Tone }

local SleepBar = {}

-- The column the rows stack in, at the top center of the HUD.
local function buildRoot(): Frame
	local root = Layers.frame(NAME, nil)
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.Position = UDim2.new(0.5, 0, 0, PLACE.Top)
	root.Size = UDim2.fromOffset(PLACE.Icon + PLACE.Gap + BAR_SIZE.X, 0)
	root.AutomaticSize = Enum.AutomaticSize.Y
	root.Visible = false
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.Padding = UDim.new(0, PLACE.Gap)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = root
	return root
end

-- A row under `root`: the icon as a tilted sticker at the left and the bar after it.
local function buildRow(root: Frame, order: number, trove: Packages.Trove): Row
	local frame: Frame = trove:Add(Layers.frame("Row", nil))
	frame.Size = UDim2.new(1, 0, 0, ROW_HEIGHT)
	frame.LayoutOrder = order
	local icon = Icon.new(frame, { name = ICON, size = PLACE.Icon })
	icon.instance.AnchorPoint = Vector2.new(0, 0.5)
	icon.instance.Position = UDim2.fromScale(0, 0.5)
	icon.instance.Rotation = PLACE.Tilt
	icon.instance.ZIndex = Layers.Z.Sticker
	local bar = ProgressBar.new(frame, { tone = "calm" })
	Layers.own(trove, bar)
	bar.instance.AnchorPoint = Vector2.new(1, 0.5)
	bar.instance.Position = UDim2.fromScale(1, 0.5)
	frame.Parent = root
	return { frame = frame, bar = bar, tone = "calm" }
end

-- Shows `beast`'s bar at `now` in `row`: how full, its percent and the tone of its mood.
local function paint(row: Row, beast: TripTypes.TripBeast, now: number)
	local meter = SleepRules.meterAt(beast, now)
	row.bar.setValue(meter / TripConfig.SleepMax)
	row.bar.setText(`Sleep {math.ceil(meter * PERCENT / TripConfig.SleepMax)}%`)
	local tone = TONES[SleepRules.stateOf(meter)]
	if tone ~= row.tone then
		row.tone = tone
		row.bar.setTone(tone)
	end
end

-- Builds the bars under `parent`, the root of the HUD, and returns the screen's handle.
function SleepBar.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(buildRoot())
	local rows: { Row } = {}
	local sinceCheck = 0
	local function update()
		local cargo = ctx.TripControls.cargo()
		local serverTime = ctx.deps.serverTime
		local now = if serverTime then serverTime() else 0
		while #rows < #cargo do
			table.insert(rows, buildRow(root, #rows + 1, trove))
		end
		for index, row in rows do
			local beast = cargo[index]
			row.frame.Visible = beast ~= nil
			if beast then
				paint(row, beast, now)
			end
		end
		root.Visible = #cargo > 0
	end
	trove:Connect(ctx.TripControls.CargoChanged, update)
	local frame = ctx.deps.frame
	if frame then
		trove:Connect(frame, function(seconds: number)
			sinceCheck += seconds
			if sinceCheck >= BeastLook.ViewCheckSeconds then
				sinceCheck = 0
				update()
			end
		end)
	end
	update()
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return SleepBar
