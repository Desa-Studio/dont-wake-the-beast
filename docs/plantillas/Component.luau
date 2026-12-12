--!strict
-- ExampleBadge: <one line saying what the player sees and when>.
-- Template for an interface piece in src/client/UI/Primitives/<Name>.luau. A piece is created
-- once and updated through its handle; updating never rebuilds it.

-- Decide: what the caller sets at creation. Sizes, colors and fonts come from UI/Theme.
export type Props = {
	read text: string,
	read layoutOrder: number?,
}

-- Decide: one update function per datum that changes, plus destroy.
export type Handle = {
	read instance: Frame,
	read setText: (text: string) -> (),
	read destroy: () -> (),
}

local ExampleBadge = {}

-- Builds the instances. Parent is assigned by `new`, last.
local function build(props: Props): (Frame, TextLabel)
	local frame = Instance.new("Frame")
	frame.Name = "ExampleBadge"
	frame.LayoutOrder = props.layoutOrder or 0

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Text = props.text
	label.Parent = frame

	return frame, label
end

-- Creates the piece under `parent` and returns its handle.
function ExampleBadge.new(parent: Instance, props: Props): Handle
	local frame, label = build(props)
	frame.Parent = parent

	-- Decide: an interactive piece also needs rest, pressed and focus states, a touch area of
	-- 44 px or more, and gamepad selection. Anything that spins or pulses registers in UI/Motion.
	return table.freeze({
		instance = frame,
		setText = function(text: string)
			label.Text = text
		end,
		destroy = function()
			frame:Destroy()
		end,
	})
end

return ExampleBadge
