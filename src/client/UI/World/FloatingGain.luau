--!strict
-- FloatingGain: lines that float over a thing of the world, the name of a beast over what it makes each second and,
-- for a delivery, what a new species paid:
-- over the pen, for a delivery (DeliveryTag), and over the beast, for a catch (CatchTag).
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

local LOOK = Theme.Guide.Gain

-- What it hangs from, its texts, the last one only where it was asked for, and the colors of the name.
export type Label = {
	read anchor: Part,
	read gui: BillboardGui,
	read name: Layers.Text,
	read number: Layers.Text,
	read found: Layers.Text?,
	read nameFill: UIGradient,
}

local FloatingGain = {}

-- A line named `name`, `size` tall and `top` from the top, of a label `tall` px tall.
local function buildText(
	gui: BillboardGui,
	name: string,
	size: number,
	top: number,
	tall: number
): Layers.Text
	local text = Layers.text(gui, {
		name = name,
		text = "",
		font = Theme.Fonts.Heavy,
		size = size,
		stroke = LOOK.Stroke,
		tint = Theme.Colors.StrokeDark,
		extruded = true,
		fill = LOOK.Fill,
	})
	text.box.Position = UDim2.fromScale(0, top / tall)
	text.box.Size = UDim2.fromScale(1, size / tall)
	return text
end

-- A new label named `name`, hidden and without a size: its billboard in `holder` and what it hangs from, which the
-- caller destroys, in `worldRoot`. With `hasFound` it has a third line.
function FloatingGain.new(
	holder: ScreenGui,
	worldRoot: Instance,
	name: string,
	hasFound: boolean?
): Label
	local anchor = Instance.new("Part")
	anchor.Name = name
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.CastShadow = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	local gui = Instance.new("BillboardGui")
	gui.Name = name
	gui.LightInfluence = 0
	-- Not AlwaysOnTop: it is a thing of the world, and what is before it covers it. The capture of Studio leaves
	-- those out, though the game draws them (spec 008, T10).
	gui.Enabled = false
	gui.Adornee = anchor
	local two = LOOK.Name + LOOK.Number
	local tall = if hasFound then two + LOOK.Found else two
	local nameText = buildText(gui, "Name", LOOK.Name, 0, tall)
	local number = buildText(gui, "Number", LOOK.Number, LOOK.Name, tall)
	local found = if hasFound then buildText(gui, "Found", LOOK.Found, two, tall) else nil
	local fill = assert(nameText.front:FindFirstChildOfClass("UIGradient"), "expected a gradient")
	gui.Parent = holder
	anchor.Parent = worldRoot
	return {
		anchor = anchor,
		gui = gui,
		name = nameText,
		number = number,
		found = found,
		nameFill = fill,
	}
end

-- Has the name of `label`, one of two lines, take all of it, for one that has no number, or only its line.
function FloatingGain.alone(label: Label, isAlone: boolean)
	label.name.box.Size =
		UDim2.fromScale(1, if isAlone then 1 else LOOK.Name / (LOOK.Name + LOOK.Number))
end

-- Lets `fade` of the texts of `label` through, from 0 to 1.
function FloatingGain.fade(label: Label, fade: number)
	local texts = { label.name, label.number }
	if label.found then
		table.insert(texts, label.found)
	end
	for _, text in texts do
		text.front.TextTransparency = fade
		if text.shadow then
			text.shadow.TextTransparency = fade
		end
		for _, outline in text.outlines do
			outline.Transparency = fade
		end
	end
end

return FloatingGain
