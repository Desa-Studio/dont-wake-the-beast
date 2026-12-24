--!strict
-- PanelMoves: how the cards of a window move: they come in one after another each time it opens, shake
-- when something is refused, and celebrate what the player has just got: a golden glow around the card
-- that fades, a band of light that crosses it, and its pieces that spring into place. The tweens are
-- made once with the card and played again.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)

local COLORS = Theme.Colors
local TIMING = Theme.Motion
local MOVES = ThemeWindows.Moves
-- The scale of a card that comes in.
local POP = "Pop"
-- The glow: how thick it starts and ends, how far off the card it sits and how long it fades.
local GLOW = { From = 9, To = 2, Gap = 1, Time = TweenInfo.new(1.8, Enum.EasingStyle.Quad) }
table.freeze(GLOW)
local SWEEP: Theme.Shine = { Turn = 20, Bands = { 0.4, 0.5, 0.3, 0.52, 0.56, 0.5 } }
table.freeze(SWEEP)
local SWEEP_TIME = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 1)
local SWEEP_FROM, SWEEP_TO = Vector2.new(-1, 0), Vector2.new(1, 0)
-- How small what springs into place starts.
local SPRING_SCALE = 0.5

local PanelMoves = {}

-- A scale on `frame` that springs from SPRING_SCALE to 1, and the tween that does it.
local function spring(frame: Frame, trove: Packages.Trove): () -> ()
	local scale = Instance.new("UIScale")
	scale.Name = "Spring"
	scale.Parent = frame
	local tween = trove:Add(TweenService:Create(scale, TIMING.ToastIn, { Scale = 1 }))
	return function()
		scale.Scale = SPRING_SCALE
		tween:Play()
	end
end

-- The golden outline around `card`, hidden until it plays; it hides again once it has faded.
local function buildGlow(card: Frame, trove: Packages.Trove): () -> ()
	local glow = Layers.frame("MomentGlow", card)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.new(1, 2 * GLOW.Gap, 1, 2 * GLOW.Gap)
	glow.ZIndex = Layers.Z.Sticker
	glow.Visible = false
	Layers.corner(glow, Theme.Sizes.Window.Corner)
	local stroke = Layers.stroke(glow, COLORS.Highlight, GLOW.From)
	local fade =
		trove:Add(TweenService:Create(stroke, GLOW.Time, { Transparency = 1, Thickness = GLOW.To }))
	trove:Connect(fade.Completed, function(playback: Enum.PlaybackState)
		if playback == Enum.PlaybackState.Completed then
			glow.Visible = false
		end
	end)
	return function()
		stroke.Transparency, stroke.Thickness = 0, GLOW.From
		glow.Visible = true
		fade:Play()
	end
end

-- The band of light that crosses `card`, out of sight until it plays.
local function buildSweep(card: Frame, trove: Packages.Trove): () -> ()
	local band = Layers.shine(card, SWEEP, COLORS.Highlight)
	band.Name = "MomentSweep"
	band.ZIndex = Layers.Z.Sticker
	local gradient = band:FindFirstChildOfClass("UIGradient")
	assert(gradient, "PanelMoves: the band of light has no gradient")
	gradient.Offset = SWEEP_FROM
	local cross = trove:Add(TweenService:Create(gradient, SWEEP_TIME, { Offset = SWEEP_TO }))
	return function()
		gradient.Offset = SWEEP_FROM
		cross:Play()
	end
end

-- Prepares the moment of `card`, whose `pieces` spring into place, owned by `trove`; returns the function
-- that plays it.
function PanelMoves.celebration(card: Frame, pieces: { Frame }, trove: Packages.Trove): () -> ()
	local moves: { () -> () } = { buildGlow(card, trove), buildSweep(card, trove) }
	for _, piece in pieces do
		table.insert(moves, spring(piece, trove))
	end
	return function()
		for _, play in moves do
			play()
		end
	end
end

-- Returns the function that shakes `frame`, owned by `trove`.
function PanelMoves.shaker(frame: Frame, trove: Packages.Trove): () -> ()
	local tween: Tween =
		trove:Add(TweenService:Create(frame, MOVES.Shake, { Rotation = MOVES.ShakeTurn }))
	return function()
		tween:Cancel()
		frame.Rotation = -MOVES.ShakeTurn
		tween:Play()
	end
end

-- Brings `faces` in, one after another, each time the panel `name` opens, owned by `trove`. Each is
-- inside the place its list gives it, so that no other moves with it.
function PanelMoves.enter(
	faces: { Frame },
	ctx: ClientContext.ClientContext,
	name: ClientContext.PanelName,
	trove: Packages.Trove
)
	local scales: { UIScale }, tweens: { Tween } = {}, {}
	for index, face in faces do
		local scale = Instance.new("UIScale")
		scale.Name = POP
		scale.Parent = face
		local timing = TweenInfo.new(
			MOVES.EnterSeconds,
			Enum.EasingStyle.Back,
			Enum.EasingDirection.Out,
			0,
			false,
			(index - 1) * MOVES.EnterStep
		)
		scales[index] = scale
		tweens[index] = trove:Add(TweenService:Create(scale, timing, { Scale = 1 }))
	end
	local function follow(current: ClientContext.PanelName?)
		if current == name then
			for index, scale in scales do
				scale.Scale = MOVES.EnterScale
				tweens[index]:Play()
			end
		end
	end
	trove:Connect(ctx.PanelControls.Changed, follow)
	follow(ctx.PanelControls.current())
end

return PanelMoves
