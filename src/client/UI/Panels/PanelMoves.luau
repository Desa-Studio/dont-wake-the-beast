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

-- Returns the function that shakes `frame`, which nothing else moves, owned by `trove`.
function PanelMoves.shaker(frame: Frame, trove: Packages.Trove): () -> ()
	local home, side = frame.Position, UDim2.fromOffset(MOVES.ShakeBy, 0)
	local tween: Tween =
		trove:Add(TweenService:Create(frame, MOVES.Shake, { Position = home + side }))
	-- It ends as it starts, to one side.
	trove:Connect(tween.Completed, function(playback: Enum.PlaybackState)
		if playback == Enum.PlaybackState.Completed then
			frame.Position = home
		end
	end)
	return function()
		tween:Cancel()
		frame.Position = home - side
		tween:Play()
	end
end

-- Brings in the faces that `facesOf` returns, one after another, each time the panel `name` opens, owned
-- by `trove`. Each is inside the place its list gives it, so that no other moves with it.
function PanelMoves.enter(
	facesOf: () -> { Frame },
	ctx: ClientContext.ClientContext,
	name: ClientContext.PanelName,
	trove: Packages.Trove
)
	local visit = trove:Extend()
	local function follow(current: ClientContext.PanelName?)
		visit:Clean()
		if current ~= name then
			return
		end
		for index, face in facesOf() do
			-- Those that come late are out of sight.
			local delay = math.min(index - 1, MOVES.EnterMost) * MOVES.EnterStep
			local scale = visit:Add(Instance.new("UIScale"))
			scale.Name = POP
			scale.Scale = MOVES.EnterScale
			scale.Parent = face
			local style, way = Enum.EasingStyle.Back, Enum.EasingDirection.Out
			local timing = TweenInfo.new(MOVES.EnterSeconds, style, way, 0, false, delay)
			visit:Add(TweenService:Create(scale, timing, { Scale = 1 })):Play()
		end
	end
	trove:Connect(ctx.PanelControls.Changed, follow)
	follow(ctx.PanelControls.current())
end

-- The same for the cards of `shelf`, those it has when it opens.
function PanelMoves.enterShelf(
	shelf: ScrollingFrame,
	ctx: ClientContext.ClientContext,
	name: ClientContext.PanelName,
	trove: Packages.Trove
)
	PanelMoves.enter(function(): { Frame }
		local places: { Frame } = {}
		for _, place in shelf:GetChildren() do
			if place:IsA("Frame") then
				table.insert(places, place)
			end
		end
		table.sort(places, function(a: Frame, b: Frame): boolean
			return a.LayoutOrder < b.LayoutOrder
		end)
		local faces = {}
		for _, place in places do
			local face = place:FindFirstChild("Face")
			if face and face:IsA("Frame") then
				table.insert(faces, face)
			end
		end
		return faces
	end, ctx, name, trove)
end

return PanelMoves
