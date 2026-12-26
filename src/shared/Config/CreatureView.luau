--!strict
-- CreatureView: how the client draws the beasts: the creatures that have a model of their own (spec
-- 002), and the size and the sleep of every one. Lengths are studs. The switch and the cap are starting values, not measured on a phone yet
-- (decisions D67 and D68 of spec 002).
local Creature = require(script.Parent.Parent.Types.Creature)

export type CreatureViewConfig = {
	-- How many times the size of a normal beast each other size is drawn, by the value of the
	-- attribute `SizeAttribute` of its model (decision D98 of spec 002).
	read Sizes: { [string]: number },
	read SizeAttribute: string,
	-- How tall the server's body of a normal beast is: the pivot of a drawing is its middle.
	read BodyHeight: number,
	-- Nearer than this to the camera a creature shows its pieces and moves; farther, one mesh in
	-- a still pose.
	read SwitchStuds: number,
	-- A creature changes level only once it is this far past the switch, so that one standing on
	-- it does not flicker.
	read SwitchMargin: number,
	-- Farther than this from the camera, a near creature moves in one of every two frames.
	read EveryFrameStuds: number,
	-- How many creatures move at once: those that go somewhere first, and then the nearest ones. The
	-- rest hold their pose.
	read MaxAnimated: number,
	-- The same two for a client that shows less (`Beast effects` in Low).
	read Low: { read SwitchStuds: number, read MaxAnimated: number },
	-- How many creatures make their meshes at once, species and mutations together: each one asks for a dozen, and
	-- those of the map, which the player waits for, share the way. With all of them at once the cover went up later.
	read LoadedAtOnce: number,
	-- For how long one of them may keep its place, when a mesh of it does not answer.
	read HeldSeconds: number,
	-- How many drawings change into the variant of their mutation in one frame, once its meshes
	-- arrive, the nearest ones first. Changing one took from 0.8 to 2.7 ms on a PC (Studio).
	read DressedPerFrame: number,
	-- How long the engine takes, at most, to show a mesh for the first time once it has it (0.2 to 0.35
	-- seconds in Studio), and for how long after that it still shows it at once. The face of a card and a
	-- beast that is born wait for it (BeastView/Sight).
	read FirstSeenSeconds: number,
	read SeenLastsSeconds: number,
	-- How long a creature takes to melt from one clip into the next.
	read BlendSeconds: number,
	-- How far the height of a sleeping body moves before its new size is written: writing one is
	-- what a breath costs. It cannot be seen: the height shown is never further than this from that
	-- of the breath, about an eighth of a pixel at 12 studs on a screen 1080 pixels high. Only the
	-- height is watched: a body much longer than tall is off by more in its length.
	read BreathStep: number,
	-- The same for a body of blocks, a quarter of a pixel there: it is moved too, which costs more.
	read BlockStep: number,
	-- The same for the radius and the place of the snore bubble, a third of a pixel there.
	read BubbleStep: number,
	-- The material of the pieces that do not glow.
	read Material: Enum.Material,
	-- The brightest a piece that glows is drawn, whatever its glow level: over it neon burns out
	-- to flat yellow (seen in the game, decisions D103 and D128 of spec 002).
	read GlowMax: number,
	-- How a beast drawn with blocks breathes: as the creatures do, resting on the ground
	-- (decision D122 of spec 002).
	read BlockBreath: Creature.Breath,
	-- Its snore bubble: how long it grows, up to the end of each breath, and how big it gets.
	read Bubble: { read Seconds: number, read Radius: number },
	read BubbleColor: Color3,
	-- How much of what is behind it a bubble lets through, from 0 to 1, and how much of the sky it gives
	-- back: that shine is what makes it a bubble by night and over the snow. Glass would cost a phone more.
	read BubbleThrough: number,
	read BubbleShine: number,
	-- The biggest radius it gets, however big the beast: a wider one hides the face of a Legendary asleep.
	read BubbleMost: number,
	-- How far over the snout the middle of the snore bubble floats, as a share of its radius.
	read BubbleLift: number,
	-- That of a creature too far to be animated (BeastView/FarSnore), the only thing that says it sleeps: how
	-- long a breath is and how much of it the bubble grows for, in how many sizes, and how far up it floats
	-- meanwhile. Its radius is a share of how far it is, so that it looks as big at any distance, times the
	-- scale of the creature, up to the most it gets. Farther than `Studs` there is none. A bubble as clear as
	-- a near one is lost against the ground from there, and one as pale on the snow: this lets less through
	-- and is bluer.
	read FarBubble: {
		read Seconds: number,
		read Grows: number,
		read Steps: number,
		read Rise: number,
		read Share: number,
		read Most: number,
		read Studs: number,
		read Through: number,
		read Color: Color3,
	},
}

local SIZES: { [string]: number } = { Small = 0.8, Large = 1.25 }
table.freeze(SIZES)

local CreatureView: CreatureViewConfig = table.freeze({
	Sizes = SIZES,
	SizeAttribute = "Size",
	BodyHeight = 2,
	SwitchStuds = 60,
	SwitchMargin = 5,
	EveryFrameStuds = 30,
	MaxAnimated = 40,
	Low = table.freeze({ SwitchStuds = 30, MaxAnimated = 12 }),
	LoadedAtOnce = 4,
	HeldSeconds = 10,
	DressedPerFrame = 1,
	FirstSeenSeconds = 0.5,
	SeenLastsSeconds = 30,
	BlendSeconds = 0.2,
	BreathStep = 0.002,
	BlockStep = 0.004,
	BubbleStep = 0.005,
	Material = Enum.Material.SmoothPlastic,
	GlowMax = 0.7,
	BlockBreath = table.freeze({
		Seconds = 4,
		Inhale = 1.6,
		Taller = 0.025,
		Wider = 0.015,
		-- What it blows is `Bubble`.
		Bubble = 0,
	}),
	Bubble = table.freeze({ Seconds = 3, Radius = 0.45 }),
	BubbleColor = Color3.fromRGB(214, 238, 255),
	BubbleThrough = 0.5,
	BubbleShine = 0.15,
	BubbleMost = 1,
	BubbleLift = 0.6,
	FarBubble = table.freeze({
		Seconds = 4,
		Grows = 3,
		Steps = 8,
		Rise = 1.5,
		Share = 0.024,
		-- Bigger, it looks as big as its beast on the screen of a PC.
		Most = 1.4,
		Studs = 120,
		Through = 0.25,
		Color = Color3.fromRGB(130, 195, 255),
	}),
})

return CreatureView
