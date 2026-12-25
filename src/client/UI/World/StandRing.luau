--!strict
-- StandRing: the circle of a stand on the ground: a ring in the color of its window with its icon inside. It
-- fills while the player stands in it, stays lit while the window is open and calls when somebody has to
-- find it.
local Packages = require(game:GetService("ReplicatedStorage").Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

local LOOK = Theme.Stands
local RING = LOOK.Ring
local CENTER = Vector2.new(0.5, 0.5)
-- Fuller or emptier than this is full or empty.
local NEARLY = 0.004

export type Handle = {
	-- Moves the disc towards `goal`, from 0 to 1: at once when it fills, which who stands there times, and
	-- in a moment when it empties.
	read fill: (goal: number, seconds: number) -> (),
	-- Whether the ring pulses to be found.
	read call: (on: boolean) -> (),
}

type Look = { read icon: string, read theme: string }

local StandRing = {}

local function buildGround(model: Model, at: CFrame, size: number): Part
	local part = Instance.new("Part")
	part.Name = "Circle"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(size, RING.Thick, size)
	part.CFrame = at * CFrame.new(0, RING.Height, 0)
	part.Parent = model
	return part
end

-- A round frame inside `parent`, `inset` px from its sides.
local function round(name: string, parent: Instance, inset: number): Frame
	local frame = Layers.frame(name, parent)
	frame.AnchorPoint = CENTER
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.new(1, -2 * inset, 1, -2 * inset)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	return frame
end

-- The surface over `ground` that the circle is drawn on.
local function buildGui(ground: Part): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Ring"
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = LOOK.Pixels
	gui.LightInfluence = 0
	gui.MaxDistance = LOOK.Reach
	gui.Parent = ground
	return gui
end

-- Draws the circle inside `whole` in the colors of `look` and returns the disc that fills.
local function paint(whole: Frame, look: Look): Frame
	local theme = Theme.ButtonThemes[look.theme]
	local base = round("Base", whole, 0)
	Layers.paint(base, theme.Face)
	base.BackgroundTransparency = RING.Fade
	Layers.stroke(base, RING.Dark, RING.Edge)
	local ring = round("Line", whole, 0)
	Layers.stroke(
		ring,
		theme.Face.Keypoints[1].Value:Lerp(
			theme.Face.Keypoints[#theme.Face.Keypoints].Value,
			RING.Rest
		),
		RING.Stroke
	)
	local disc = round("Fill", whole, 0)
	Layers.paint(disc, theme.Face)
	disc.BackgroundTransparency = RING.Fill
	disc.Size = UDim2.new()
	local icon = Icon.new(whole, { name = look.icon, size = RING.Icon })
	icon.instance.AnchorPoint = CENTER
	icon.instance.Position = UDim2.fromScale(0.5, 0.5)
	icon.instance.ZIndex = Layers.Z.Sticker
	return disc
end

-- Builds the circle, `size` studs wide, around `at` in `model`, with the icon and the theme of its stand.
function StandRing.new(
	model: Model,
	at: CFrame,
	size: number,
	look: Look,
	trove: Packages.Trove
): Handle
	local whole = round("Whole", buildGui(buildGround(model, at, size)), RING.Inset)
	local scale = Instance.new("UIScale")
	scale.Name = "Pulse"
	scale.Parent = whole
	local disc = paint(whole, look)

	local pulse: Pulse.Holder = {}
	trove:Add(function()
		Pulse.toggle(pulse, scale, false)
	end)
	local full = 0
	return table.freeze({
		fill = function(goal: number, seconds: number)
			if full == goal then
				return
			end
			if goal > full then
				full = goal
			else
				full += (goal - full) * (1 - math.exp(-RING.FillSpeed * seconds))
				full = if full - goal < NEARLY then goal else full
			end
			disc.Size = UDim2.fromScale(full, full)
		end,
		call = function(on: boolean)
			Pulse.toggle(pulse, scale, on)
		end,
	})
end

return StandRing
