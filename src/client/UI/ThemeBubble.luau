--!strict
-- ThemeBubble: the bubble beside who trains (UI/Hud/TrainBubble): glass `Size` px wide in a square of `Touch`
-- px that takes the finger. It goes up, `Side` px off the middle of the screen, from `From` to `To` of its
-- height, swaying `Sway` px; it comes in `In` seconds and goes in `Out`. Popped, what it gave goes up
-- `GainedRise` px and its rim opens in a ring. The golden one is `Grow` times as large and swells and shrinks
-- by `Wobble` of that, `Pace` radians per second; it pops in papers of `Papers`. It is a part of Theme: a
-- screen requires Theme.
return table.freeze({
	Size = 88,
	Touch = 100,
	-- On a bigger one, under the Energy Drink, which is as far in on the narrowest.
	Big = table.freeze({ Side = 250, From = 0.66, To = 0.5 }),
	-- On a phone, over the card of what the player trains for and left of the clock.
	Compact = table.freeze({ Side = 152, From = 0.45, To = 0.36 }),
	Sway = 8,
	SwayPace = 2.4,
	In = 0.35,
	Out = 0.45,
	Face = ColorSequence.new(Color3.fromHex("BDF3FF"), Color3.fromHex("3D8BFF")),
	FaceFade = NumberSequence.new(0.45, 0.1),
	Rim = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("FFFFFF")),
		ColorSequenceKeypoint.new(0.35, Color3.fromHex("9CF6FF")),
		ColorSequenceKeypoint.new(0.65, Color3.fromHex("FFB3F1")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("FFF3A0")),
	}),
	RimTurn = 60,
	Stroke = 4,
	Glint = Vector2.new(26, 13),
	GlintSmall = Vector2.new(10, 7),
	GlintTilt = -35,
	GlintFade = 0.1,
	Icon = 46,
	IconAt = 0.38,
	Text = 28,
	TextAt = 0.73,
	TextBox = 32,
	TextStroke = 3,
	Key = 0,
	Gained = 44,
	GainedWidth = 180,
	GainedSeconds = 0.8,
	GainedRise = 46,
	RingSeconds = 0.3,
	RingGrowth = 0.7,
	Golden = table.freeze({
		Grow = 1.15,
		Wobble = 0.05,
		Pace = 10,
		-- Fuller than the others: seen through, gold turns beige.
		Face = ColorSequence.new(Color3.fromHex("FFEE70"), Color3.fromHex("FFB000")),
		FaceFade = NumberSequence.new(0.15, 0),
		Rim = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("FFFFFF")),
			ColorSequenceKeypoint.new(0.5, Color3.fromHex("FFD23F")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("FFF3A0")),
		}),
		Papers = Color3.fromHex("FFD23F"),
	}),
})
