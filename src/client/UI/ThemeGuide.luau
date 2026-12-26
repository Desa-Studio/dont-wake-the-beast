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
	-- where the middle of its KeyHint goes from its top left corner, clear of its label. On a phone it
	-- goes `Bottom` px off the bottom edge, between the thumbs and under Calm: at the top it would cover
	-- the Sleep bars or the character.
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
		Glass = hex(0x15110F),
		Bottom = 8,
		Ready = 0.4,
		Key = Vector2.new(8, -2),
	}),
	-- On a tall layer, that of a PC, the offer and the sentence of the tutorial are `Scale` times as big:
	-- the layer grows less than the screen does.
	Tall = frozen({ Height = 800, Scale = 1.3 }),
	-- The ring that fills around the Capture button over the hold, `Gap` px out of it, with `Edge` px of
	-- dark at each side.
	Hold = frozen({
		Gap = 7,
		Corner = 12,
		Stroke = 7,
		Edge = 2,
		Color = ColorSequence.new(hex(0xFFF27A), hex(0xFFB300)),
	}),
	-- The finger that shows that the Capture button is held (Hud/CaptureGesture): a picture of `Picture` px drawn
	-- `Size` px large, whose tip is at `Tip` of it and goes `OnButton` or, with no finger to press it, `OnKey`, the foot
	-- of its key. It comes `Down` in so many seconds from `Lift` times larger, stays for `Hold`, with the bar full in
	-- the last `Full`, and goes `Up`. Still, the bar is at `Still`.
	Finger = frozen({
		Picture = Vector2.new(25, 31),
		Size = Vector2.new(50, 62),
		Tip = Vector2.new(0.71, 0.14),
		OnButton = UDim2.new(0, 20, 0.5, 0),
		OnKey = UDim2.fromOffset(4, 22),
		-- On the button of a window that it taps, from over it: on its upper edge. A touch on the hand counts from there
		-- up, in a box of `Touch` px.
		OnTile = UDim2.new(0.6, 0, 0, 5),
		Touch = Vector2.new(84, 72),
		Edge = 2,
		Color = ColorSequence.new(hex(0xFFFFFF), hex(0xD9E4FF)),
		Down = 0.35,
		Hold = 1.6,
		Full = 0.25,
		Up = 0.55,
		Lift = 0.35,
		Still = 0.6,
	}),
	-- What is in danger shakes (Motion/Tremble): up to `Turn` degrees, at `Speed` radians per second.
	Tremble = frozen({ Turn = 1.6, Speed = 38 }),
	-- A bump shakes the Sleep bars for `Seconds`, less and less: up to `Turn` degrees for each point of Sleep it
	-- takes, and never more than `Most`, or they would cover the row under them. They say what it took for `Says`
	-- seconds. The bump and what it took reach the client apart, `Together` seconds at most.
	Jolt = frozen({ Turn = 0.3, Most = 6, Seconds = 0.6, Says = 1, Together = 0.5 }),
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
	-- The labels over the player's own plot: a pill of `Size` real px, `Compact` times that on a phone,
	-- `Lift` studs over the ground, under the tip of the arrow; that of the pen goes over the arch of the
	-- plot, which would hide it from the plaza. They show from less than `Near` studs, and that of the pen
	-- from `Far`, the whole row of plots: from the plaza it says which one is the player's.
	Plot = frozen({
		Size = Vector2.new(216, 42),
		Compact = 0.6,
		Icon = 38,
		Tilt = -8,
		Corner = 12,
		Stroke = 3,
		Padding = 8,
		Text = 21,
		TextStroke = 2.4,
		Lift = 2.4,
		PenLift = 24,
		-- For a camera from `Near` to `Far` studs in front of the gate, that of the pen hangs under the board:
		-- its top `Lift` studs over the ground and `Ahead` of the edge of the plot. `Slack`, the studs more
		-- that a place lasts once it has it.
		Gate = frozen({ Lift = 10.4, Ahead = 1.5, Near = 28, Far = 60, Slack = 2 }),
		-- The line under the name of the pen, `Gap` px from it.
		Away = frozen({ Size = Vector2.new(330, 34), Gap = 4 }),
		Near = 55,
		Far = 260,
		Delivery = ColorSequence.new(hex(0x8CF04A), hex(0x2FA51B)),
		Plate = ColorSequence.new(hex(0xFFD84D), hex(0xF09A12)),
		Pen = ColorSequence.new(hex(0x6CC8FF), hex(0x2374D8)),
		Cart = ColorSequence.new(hex(0x9FB4CC), hex(0x4E6580)),
	}),
	-- What a delivery adds, over the own pen (UI/World/DeliveryTag): a box of `Size` real px, `Compact` times
	-- that on a phone, that starts `Lift` studs over the ground, rises `Rise` more and fades in the last
	-- `Fade` of its time: `Seconds`, or `Rich` for one with a name over the number.
	Gain = frozen({
		Size = Vector2.new(330, 140),
		Compact = 0.7,
		Name = 40,
		Number = 60,
		Found = 36,
		Stroke = 4,
		Lift = 9,
		-- With what a new species paid under it, lower: it is in the tutorial, whose sentence is over it.
		FoundLift = 5,
		Rise = 4,
		Seconds = 1.6,
		Rich = 2.2,
		Count = 0.5,
		Fade = 0.35,
		Fill = ColorSequence.new(hex(0xDCFFB0), hex(0x6BE22A)),
	}),
	-- What a catch is (UI/World/CatchTag), in the same letters: `Seconds` in sight, within `Wait` of the catch, in a
	-- box of `Size` px or, for New!, of `New`, and smaller on a phone as that one. It is `Near` studs from the middle of the beast to the camera, as the
	-- player stands between them. Where the HUD has something it goes lower, by `Step` of its own height at a time and
	-- `Drop` heights at most, and then `Aside` widths to the left, until it is `Gap` px clear; it pops from `From` of
	-- its size in `PopSeconds`, rises `Rise` studs and fades in the last `Fade` of its time. `Bright` has its colors as
	-- those of the HUD, which the light of the world does not dull.
	Catch = frozen({
		Size = Vector2.new(330, 104),
		New = Vector2.new(150, 56),
		Seconds = 1.5,
		Wait = 5,
		Near = 3,
		Step = 0.25,
		Drop = 2,
		Aside = 0.5,
		Gap = 6,
		From = 0.5,
		PopSeconds = 0.22,
		Rise = 0.4,
		Fade = 0.2,
		Bright = 1.6,
	}),
	-- The trail of arrows on the ground.
	Ring = frozen({ Color = BRIGHT }),
	-- The arrow: a head and a shaft `Thick` studs thick, its tip `Lift` studs over what it points at,
	-- clear of a player who stands there, or `BeastLift`, clear of the mark over a beast. It bobs,
	-- comes down from `Drop` studs higher when it appears and gets to a new target at `Speed`, the
	-- share of the way per second. From `FullSize` studs away it grows with the distance, up to `Most`
	-- times, so a phone still shows it. For who carries a beast it hangs lower, `CargoLift`, and grows
	-- less, up to `CargoMost` times: over the horizon it would go under the Sleep bars.
	Arrow = frozen({
		Head = Vector2.new(4.2, 2.6),
		Shaft = Vector2.new(1.8, 2.4),
		Thick = 1,
		Lift = 7,
		BeastLift = 9.5,
		CargoLift = 4.5,
		CargoMost = 1.8,
		Drop = 8,
		Bob = 0.5,
		BobSpeed = 4,
		Speed = 7,
		FullSize = 45,
		Most = 3,
		Color = DEEP,
		Outline = DARK,
	}),
	-- The pin at the edge of the screen that points at a beast out of sight (Hud/BeastArrow), after `Wait`
	-- seconds without one within `Seen` studs. One must be `Keep` studs nearer to take the place of another.
	-- A disc of `Size` px, its paw and its ring in shares of it, over a corner of `Tip` shares whose middle is
	-- `TipOut` from that of the disc. Its middle stays `Margin` px from
	-- the edges and, over a beast that is on the screen, `Lift` px over it; it sways `Bob` px and goes to its place at `Speed`, the share of the way per second.
	Finder = frozen({
		Wait = 3,
		Seen = 90,
		Keep = 15,
		Size = 58,
		Icon = 0.74,
		Ring = 0.86,
		RingFade = 0.45,
		Tip = 0.68,
		TipOut = 0.42,
		TipCorner = 4,
		Stroke = 3,
		Bob = 6,
		BobSpeed = 6,
		Speed = 14,
		Margin = 64,
		Lift = 66,
		Color = ColorSequence.new(BRIGHT, DEEP),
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
