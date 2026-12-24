--!strict
-- ThemeGifts: the sizes of the panel of the gifts (codes and friends), of its text field and of the offer
-- to invite a friend (spec 007, I1). It is a part of Theme, which hands it on as Theme.Gifts: a screen
-- requires Theme. Pixels on the reference screen.

local frozen = table.freeze

return frozen({
	-- The window is as tall as its two cards. On a phone the first one, where the code goes, stays over the
	-- keyboard of the screen.
	Window = Vector2.new(640, 372),
	Gap = 8,
	-- A card: a tilted sticker at the left, a title, and under it what the card is for. `Side` is how wide
	-- the button at the right is.
	Card = frozen({
		Code = 132,
		Friend = 104,
		Icon = 72,
		Column = 96,
		Padding = 12,
		Title = 34,
		Note = 24,
		Side = 160,
		Button = 56,
	}),
	-- The box where a code goes. It shakes `Shakes` times, `ShakePixels` to a side.
	Field = frozen({
		Corner = 10,
		Stroke = 3,
		Padding = 12,
		Text = 26,
		TextStroke = 2.4,
		Shade = 0.4,
		Placeholder = Color3.fromHex("9FB0D8"),
		ShakePixels = 9,
		ShakeSeconds = 0.05,
		Shakes = 3,
	}),
	-- The offer to invite a friend: a button with a line under it, where the game speaks.
	Offer = frozen({ Size = Vector2.new(340, 84), Button = 56, Note = 26 }),
	-- What the sticker of a card does when its gift comes.
	IconPop = 1.35,
	Pop = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
})
