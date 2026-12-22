--!strict
-- CreatureView: how the client draws the creatures that have a model of their own (spec 002).
-- Lengths are studs. The switch and the cap are starting values, not measured on a phone yet
-- (decisions D67 and D68 of spec 002).

export type CreatureViewConfig = {
	-- Nearer than this to the camera a creature shows its pieces and moves; farther, one mesh in
	-- a still pose.
	read SwitchStuds: number,
	-- A creature changes level only once it is this far past the switch, so that one standing on
	-- it does not flicker.
	read SwitchMargin: number,
	-- How many creatures move at once: the nearest ones. The rest hold their pose.
	read MaxAnimated: number,
	-- How long a creature takes to melt from one clip into the next.
	read BlendSeconds: number,
	-- How far the height of a sleeping body moves before its new size is written: writing one is
	-- what a breath costs. It cannot be seen: the height shown is never further than this from that
	-- of the breath, about a thirtieth of a pixel at 12 studs on a screen 1080 pixels high. Only the
	-- height is watched: a body much longer than tall is off by more in its length.
	read BreathStep: number,
	-- The material of the pieces that do not glow.
	read Material: Enum.Material,
	read BubbleColor: Color3,
	-- How far over the snout the middle of the snore bubble floats, as a share of its radius.
	read BubbleLift: number,
}

local CreatureView: CreatureViewConfig = table.freeze({
	SwitchStuds = 60,
	SwitchMargin = 5,
	MaxAnimated = 40,
	BlendSeconds = 0.2,
	BreathStep = 0.0005,
	Material = Enum.Material.SmoothPlastic,
	BubbleColor = Color3.fromRGB(214, 238, 255),
	BubbleLift = 0.6,
})

return CreatureView
