--!strict
-- PanelMarks: which panels have something new for the player, and the mark that says so on the buttons
-- that lead to them: a red disc with a "!" that pops in and pulses. A button that leads to several
-- panels, like More, has the mark while any of them does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

type PanelName = ClientContext.PanelName

local NAME = "Mark"
local TEXT = "!"
local PLACE = Theme.More.Mark
local COLORS = Theme.Colors
local RED = Theme.ButtonThemes.red
local TIMING = Theme.Motion

-- One mark: the panels it speaks for, its frame, what pulses and what pops.
type Mark = {
	panels: { PanelName },
	frame: Frame,
	pulse: UIScale,
	pop: UIScale,
	popIn: Tween,
	stopPulse: (() -> ())?,
}

local PanelMarks = {}

local lit: { [PanelName]: boolean } = {}
local marks: { Mark } = {}

local function build(button: GuiObject, panels: { PanelName }, trove: Packages.Trove): Mark
	local frame: Frame = trove:Add(Layers.frame(NAME, nil))
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.new(1, -PLACE.Inset, 0, PLACE.Inset)
	frame.Size = UDim2.fromOffset(PLACE.Size, PLACE.Size)
	frame.Visible = false
	frame.ZIndex = Layers.Z.Sticker
	local pulse = Instance.new("UIScale")
	pulse.Name = "Pulse"
	pulse.Parent = frame
	local disc = Layers.frame("Disc", frame)
	disc.AnchorPoint = Vector2.new(0.5, 0.5)
	disc.Position = UDim2.fromScale(0.5, 0.5)
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Parent = disc
	Layers.corner(disc, PLACE.Size / 2)
	Layers.paint(disc, RED.Face)
	Layers.stroke(disc, COLORS.White, PLACE.Stroke)
	Layers.text(disc, {
		name = "Text",
		text = TEXT,
		font = Theme.Fonts.Heavy,
		size = PLACE.Text,
		stroke = PLACE.TextStroke,
		tint = RED.Text,
		extruded = false,
	})
	frame.Parent = button
	return {
		panels = panels,
		frame = frame,
		pulse = pulse,
		pop = pop,
		popIn = trove:Add(TweenService:Create(pop, TIMING.ToastIn, { Scale = 1 })),
		stopPulse = nil,
	}
end

-- Shows or hides `mark` as its panels say.
local function refresh(mark: Mark)
	local on = false
	for _, panel in mark.panels do
		on = on or lit[panel] == true
	end
	if on and not mark.frame.Visible then
		mark.pop.Scale = TIMING.Toast.InScale
		mark.popIn:Play()
	end
	mark.frame.Visible = on
	Pulse.toggle(mark, mark.pulse, on, Pulse.Turns.Mark)
end

-- Gives `button`, which leads to `panels`, its mark, owned by `trove`; returns what has it speak for others.
function PanelMarks.attach(
	button: GuiObject,
	panels: { PanelName },
	trove: Packages.Trove
): (panels: { PanelName }) -> ()
	local mark = build(button, panels, trove)
	table.insert(marks, mark)
	trove:Add(function()
		Pulse.toggle(mark, mark.pulse, false)
		local index = table.find(marks, mark)
		if index then
			table.remove(marks, index)
		end
	end)
	refresh(mark)
	return function(others: { PanelName })
		mark.panels = others
		refresh(mark)
	end
end

-- Says whether `panel` has something new for the player.
function PanelMarks.set(panel: PanelName, on: boolean)
	lit[panel] = on
	for _, mark in marks do
		refresh(mark)
	end
end

return PanelMarks
