--!strict
-- SettingsPanel: the sound, the music and the effects (decision D98): a row each, with a switch or with
-- a button per choice and a line that says what the choice does. All of it shows without scrolling
-- on a phone; on a lower screen the rows scroll.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Settings = require(ReplicatedStorage.Shared.Types.Settings)
local Button = require(script.Parent.Parent.Primitives.Button)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Switch = require(script.Parent.Parent.Primitives.Switch)
local Theme = require(script.Parent.Parent.Theme)
local PanelWindow = require(script.Parent.PanelWindow)

type ClientContext = ClientContext.ClientContext

local NAME = "SettingsPanel"
local PANEL: ClientContext.PanelName = "Settings"
local TEXTS = Copy.Settings
local SIZES = Theme.Sizes
local COLORS = Theme.Colors
local PLACE = Theme.Settings
local ROW = PLACE.Row
local EFFECTS = PLACE.Effects
-- The theme of the chosen button of the effects, and of the others.
local CHOSEN, OTHER = "green", "blue"
-- Reason: both have a text per choice of Types/Settings; read here by the choice.
local CHOICES = (TEXTS.Choices :: any) :: { [Settings.EffectsChoice]: string }
local HINTS = (TEXTS.Hints :: any) :: { [Settings.EffectsChoice]: string }

type Row = { frame: Frame, pop: () -> (), setLit: (lit: boolean) -> () }
type Choice = { button: Button.Handle, check: Frame }

local SettingsPanel = {}

-- The sticker of a row, `name` of Assets.Icons, in a group that fades as one; returns what makes it
-- pop and what fades it.
local function buildSticker(
	frame: Frame,
	name: string,
	trove: Packages.Trove
): (() -> (), (lit: boolean) -> ())
	local group = Instance.new("CanvasGroup")
	group.Name = "Sticker"
	group.BackgroundTransparency = 1
	group.AnchorPoint = Vector2.new(0, 0.5)
	-- As tall as a row and as wide, so that the pop and the tilt are never cut.
	group.Position = UDim2.fromOffset(0, ROW.Height / 2)
	group.Size = UDim2.fromOffset(ROW.Height, ROW.Height)
	group.ZIndex = Layers.Z.Icon
	local icon = Icon.new(group, { name = name, size = ROW.Icon })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.instance.Position = UDim2.fromScale(0.5, 0.5)
	icon.instance.Rotation = SIZES.WindowIcon.Tilt
	local scale = Instance.new("UIScale")
	scale.Parent = icon.instance
	local settle: Tween = trove:Add(TweenService:Create(scale, PLACE.Pop, { Scale = 1 }))
	group.Parent = frame
	return function()
		scale.Scale = PLACE.IconPop
		settle:Play()
	end, function(lit: boolean)
		group.GroupTransparency = if lit then 0 else PLACE.IconOff
	end
end

-- A row of `list` at `order`, `height` px tall, with its icon and its name.
local function buildRow(
	list: Instance,
	order: number,
	look: { read name: string, read icon: string, read height: number },
	trove: Packages.Trove
): Row
	local frame = Layers.frame(`{look.icon}Row`, nil)
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1, 0, 0, look.height)
	frame.BackgroundTransparency = SIZES.Slot.Fade
	frame.BackgroundColor3 = COLORS.Slot
	Layers.corner(frame, SIZES.Window.Corner)
	Layers.stroke(frame, COLORS.SlotStroke, SIZES.Outline)
	Layers.studs(frame, true)
	Layers.line(frame, SIZES.Outline, COLORS.SlotLine, SIZES.Slot.LineFade)
	local pop, setLit = buildSticker(frame, look.icon, trove)
	local title = Label.new(frame, { text = look.name, size = "body", align = "left" })
	Layers.own(trove, title)
	title.instance.AnchorPoint = Vector2.new(0, 0.5)
	title.instance.Position = UDim2.fromOffset(ROW.Height, ROW.Height / 2)
	title.instance.ZIndex = Layers.Z.Text
	frame.Parent = list
	return { frame = frame, pop = pop, setLit = setLit }
end

-- Puts `piece`, `width` px wide, at the right of `row`, and gives its name the rest.
local function placeRight(row: Row, piece: GuiObject, width: number)
	piece.AnchorPoint = Vector2.new(1, 0.5)
	piece.Position = UDim2.new(1, -ROW.Padding, 0, ROW.Height / 2)
	piece.ZIndex = Layers.Z.Text
	local title = row.frame:FindFirstChild("Label")
	if title and title:IsA("GuiObject") then
		local taken = ROW.Height + width + 2 * ROW.Padding
		title.Size = UDim2.new(1, -taken, 0, SIZES.Text.body.Height)
	end
end

-- A row with a switch; returns what shows a value in it.
local function buildSwitchRow(
	list: Instance,
	order: number,
	look: {
		read name: string,
		read icon: string,
		read set: (on: boolean) -> (),
	},
	trove: Packages.Trove
): (on: boolean) -> ()
	local row =
		buildRow(list, order, { name = look.name, icon = look.icon, height = ROW.Height }, trove)
	local switch = Switch.new(row.frame, {
		on = true,
		onChanged = function(on: boolean)
			look.set(on)
			row.pop()
		end,
	})
	Layers.own(trove, switch)
	switch.instance.Name = `{look.icon}Switch`
	placeRight(row, switch.instance, PLACE.Switch.Size.X)
	return function(on: boolean)
		switch.setOn(on)
		row.setLit(on)
	end
end

-- The button of `choice` in `holder`, at `index` from the left, with the check of the chosen one.
local function buildChoice(
	holder: Frame,
	index: number,
	props: { read choice: Settings.EffectsChoice, read onActivated: () -> () },
	trove: Packages.Trove
): Choice
	local button = Button.new(holder, {
		text = CHOICES[props.choice],
		theme = OTHER,
		style = "Stud",
		onActivated = props.onActivated,
	})
	Layers.own(trove, button)
	button.instance.Name = `{props.choice}Button`
	button.instance.Size = UDim2.fromOffset(EFFECTS.Button.X, EFFECTS.Button.Y)
	button.instance.Position = UDim2.fromOffset((index - 1) * (EFFECTS.Button.X + EFFECTS.Gap), 0)
	local check = Icon.new(button.instance, { name = "Check", size = EFFECTS.Check })
	Layers.own(trove, check)
	check.instance.Name = "ChosenCheck"
	check.instance.AnchorPoint = Vector2.new(0.5, 0.5)
	check.instance.Position = UDim2.new(1, -EFFECTS.CheckInset, 0, EFFECTS.CheckInset)
	check.instance.ZIndex = Layers.Z.Sticker
	return { button = button, check = check.instance }
end

-- The row of the effects; returns what lights a choice and writes the line under the buttons.
local function buildEffectsRow(
	list: Instance,
	order: number,
	ctx: ClientContext,
	trove: Packages.Trove
): (choice: Settings.EffectsChoice, hint: string) -> ()
	local look = { name = TEXTS.Effects, icon = "Sparkles", height = EFFECTS.Height }
	local row = buildRow(list, order, look, trove)
	local count = #Settings.EffectsChoices
	local width = count * EFFECTS.Button.X + (count - 1) * EFFECTS.Gap
	local holder = Layers.frame("Choices", row.frame)
	holder.Size = UDim2.fromOffset(width, EFFECTS.Button.Y)
	placeRight(row, holder, width)
	local choices: { [Settings.EffectsChoice]: Choice } = {}
	for index, choice in Settings.EffectsChoices do
		local function onActivated()
			ctx.SettingsControls.setEffects(choice)
			row.pop()
		end
		choices[choice] =
			buildChoice(holder, index, { choice = choice, onActivated = onActivated }, trove)
	end
	local hint = Label.new(row.frame, { text = "", size = "small", align = "right" })
	Layers.own(trove, hint)
	hint.instance.Name = "Hint"
	hint.instance.AnchorPoint = Vector2.new(0, 1)
	hint.instance.Position = UDim2.new(0, ROW.Height, 1, -SIZES.Outline)
	hint.instance.Size = UDim2.new(1, -(ROW.Height + ROW.Padding), 0, EFFECTS.Hint)
	hint.instance.ZIndex = Layers.Z.Text
	return function(chosen: Settings.EffectsChoice, text: string)
		for name, choice in choices do
			choice.button.setTheme(if name == chosen then CHOSEN else OTHER)
			choice.check.Visible = name == chosen
		end
		hint.setText(text)
	end
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function SettingsPanel.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local window = PanelWindow.new(root, ctx, {
		title = Copy.Panels.Settings,
		header = "blue",
		icon = "Settings",
		panel = PANEL,
		size = PLACE.Window,
	}, trove)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, PLACE.Gap)
	local list = PanelWindow.scroller(PanelWindow.glass(window.body), "Rows", layout, PLACE.Gap)
	list.ZIndex = Layers.Z.Text
	local settings = ctx.SettingsControls
	local sound = { name = TEXTS.Sound, icon = "Sound", set = settings.setSound }
	local music = { name = TEXTS.Music, icon = "Music", set = settings.setMusic }
	local showSound = buildSwitchRow(list, 1, sound, trove)
	local showMusic = buildSwitchRow(list, 2, music, trove)
	local showEffects = buildEffectsRow(list, 3, ctx, trove)
	local isSlow = false
	local function refresh()
		local now = settings.get()
		showSound(now.sound)
		showMusic(now.music)
		local hint = HINTS[now.effects]
		if not settings.isLoaded() then
			-- The controls work before the saved settings arrive: the line says that they are coming.
			hint = if isSlow then Copy.Panels.Slow else Copy.Panels.Loading
		elseif now.effects == "Auto" and settings.detail() == "Low" then
			hint = TEXTS.AutoLow
		end
		showEffects(now.effects, hint)
	end
	trove:Add(task.delay(Theme.Panels.Waiting.SlowSeconds, function()
		isSlow = true
		refresh()
	end))
	trove:Connect(settings.Changed, refresh)
	refresh()
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return SettingsPanel
