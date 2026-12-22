--!strict
-- BiomeUnlock: the moment a card of the biomes panel opens because the player paid for it: a golden
-- glow around the card that fades, a band of light that crosses it, and the picture and the word
-- Open that spring into place. Its tweens are made once with the card and played again.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

local COLORS = Theme.Colors
local TIMING = Theme.Motion
-- The glow: how thick it starts and ends, how far off the card it sits and how long it fades.
local GLOW = { From = 9, To = 2, Gap = 1, Time = TweenInfo.new(1.8, Enum.EasingStyle.Quad) }
table.freeze(GLOW)
local SWEEP: Theme.Shine = { Turn = 20, Bands = { 0.4, 0.5, 0.3, 0.52, 0.56, 0.5 } }
table.freeze(SWEEP)
local SWEEP_TIME = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 1)
local SWEEP_FROM, SWEEP_TO = Vector2.new(-1, 0), Vector2.new(1, 0)
-- How small what springs into place starts.
local SPRING_SCALE = 0.5

-- What the moment moves: the card, the picture of the biome and the word that says it is open.
export type Target = { read card: Frame, read picture: Frame, read open: Frame }

local BiomeUnlock = {}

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
	local glow = Layers.frame("UnlockGlow", card)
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
	band.Name = "UnlockSweep"
	band.ZIndex = Layers.Z.Sticker
	local gradient = band:FindFirstChildOfClass("UIGradient")
	assert(gradient, "BiomeUnlock: the band of light has no gradient")
	gradient.Offset = SWEEP_FROM
	local cross = trove:Add(TweenService:Create(gradient, SWEEP_TIME, { Offset = SWEEP_TO }))
	return function()
		gradient.Offset = SWEEP_FROM
		cross:Play()
	end
end

-- Prepares the moment on `target`, owned by `trove`, and returns the function that plays it.
function BiomeUnlock.new(target: Target, trove: Packages.Trove): () -> ()
	local moves: { () -> () } = {
		buildGlow(target.card, trove),
		buildSweep(target.card, trove),
		spring(target.picture, trove),
		spring(target.open, trove),
	}
	return function()
		for _, play in moves do
			play()
		end
	end
end

return BiomeUnlock
