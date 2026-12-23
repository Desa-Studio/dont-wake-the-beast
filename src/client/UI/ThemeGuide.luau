--!strict
-- ThemeGuide: the sizes and the colors of the Second Chance button, the hints and the arrow of the
-- tutorial. It is a part of Theme, which hands it on as Theme.Guide: a screen requires Theme. Pixels
-- on the reference screen for what is in the interface; studs for what is in the world.

local frozen = table.freeze

local function hex(code: number): Color3
	return Color3.fromHex(string.format("%06X", code))
end

-- Everything that guides the player is of one color, which nothing in the world has: neither grass,
-- mud, sand, stone and sky, nor the plate, the gates and the beasts of a rarity.
local BRIGHT, DEEP, DARK = hex(0xFF6FC4), hex(0xF01E92), hex(0x3A0326)

return frozen({
	-- The offer to save the beast: `Bar` px of title and time left over a row with the button that
	-- buys and, as tall as it, the one that closes. `Backing` is how far the dark glass behind sticks
	-- out, and `Order` puts it all over the hints and the bars it may cover. The button that buys takes
	-- no press in the first `Ready` seconds: the panel it closes may vanish under a finger. `Key` is
	-- where the middle of its KeyHint goes from its top left corner, clear of its label.
	Chance = frozen({
		Size = Vector2.new(320, 96),
		Bar = 34,
		Gap = 6,
		Row = 56,
		Backing = 5,
		Corner = 8,
		Fade = 0.35,
		Stroke = 2,
		Order = 6,
		Ready = 0.4,
		Key = Vector2.new(8, -2),
	}),
	-- The key or the gamepad button of an action: a small keycap on the top left corner of the button
	-- it presses, `Outset` px out of it. The cap stands `Lip` px over its base and sinks when pressed;
	-- a name longer than a letter widens it by `Letter` px each.
	Key = frozen({
		Size = 28,
		Outset = 7,
		Corner = 8,
		Stroke = 2,
		Lip = 3,
		Letter = 8,
		Text = 20,
		TextStroke = 2,
		Face = DARK,
		Cap = ColorSequence.new(Color3.fromHex("6A7396"), Color3.fromHex("2B3048")),
		Gloss = 0.72,
		-- The seconds it takes to sink, there and back.
		Dip = 0.07,
	}),
	-- The sentence of the tutorial: a pill with the icon of the goal as a tilted sticker. On a phone it
	-- goes `Bottom` px off the bottom edge, between the thumbs, where the banner of a Legendary also
	-- goes: at the top it would hide the arrow, which is at the height of the horizon.
	Hint = frozen({
		Size = Vector2.new(440, 56),
		Icon = 50,
		Tilt = -8,
		Corner = 12,
		Stroke = 3,
		Padding = 8,
		Text = 21,
		TextStroke = 2.6,
		Gap = 6,
		Bottom = 24,
		Face = ColorSequence.new(BRIGHT, DEEP),
		Outline = DARK,
	}),
	-- What rings the button the tutorial asks to press.
	Ring = frozen({ Gap = 5, Stroke = 5, Color = BRIGHT }),
	-- The arrow: a head and a shaft `Thick` studs thick, its tip `Lift` studs over what it points at,
	-- clear of a player who stands there, or `BeastLift`, clear of the mark over a beast. It bobs,
	-- comes down from `Drop` studs higher when it appears and gets to a new target at `Speed`, the
	-- share of the way per second. From `FullSize` studs away it grows with the distance, up to `Most`
	-- times, so a phone still shows it.
	Arrow = frozen({
		Head = Vector2.new(4.2, 2.6),
		Shaft = Vector2.new(1.8, 2.4),
		Thick = 1,
		Lift = 7,
		BeastLift = 9.5,
		Drop = 8,
		Bob = 0.5,
		BobSpeed = 4,
		Speed = 7,
		FullSize = 45,
		Most = 3,
		Color = DEEP,
		Outline = DARK,
	}),
	-- The trail on the ground, from `Start` studs before the player to `Stop` short of the target, so
	-- it covers neither; one shorter than `Least` is not drawn. A dark edge, the color, and studs that
	-- run towards the target.
	Trail = frozen({
		Height = 0.35,
		Start = 3,
		Stop = 5,
		Least = 3,
		Width = 1.5,
		Edge = 0.7,
		Studs = 6,
		StudsSpeed = 1.2,
		Color = ColorSequence.new(BRIGHT, DEEP),
		Outline = ColorSequence.new(DARK),
	}),
})
