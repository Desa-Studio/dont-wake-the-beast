--!strict
-- HandsFull: takes a piece of the HUD away while the player carries a beast, and brings it back once
-- they deliver or lose it (spec 007, J2): then only the bars, Calm and Sprint matter. The counters of a phone
-- go while the player is out in a biome too (spec 011, AA). It shrinks to the corner it hangs from and pops
-- back.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)
local Moment = require(script.Parent.Moment)
local PhoneCorner = require(script.Parent.PhoneCorner)

local TIMING = Theme.Motion

local HandsFull = {}

-- Whether the player carries a beast now.
function HandsFull.now(ctx: ClientContext.ClientContext): boolean
	return #ctx.TripControls.cargo() > 0
end

-- Keeps `root`, which shows otherwise, away while `goesNow` says so, until `trove` is cleaned; returns what
-- looks at it again.
local function keep(root: GuiObject, trove: Packages.Trove, goesNow: () -> boolean): () -> ()
	local scale = Instance.new("UIScale")
	scale.Name = "HandsFull"
	scale.Parent = root
	local leave: Tween = trove:Add(TweenService:Create(scale, TIMING.WindowClose, { Scale = 0 }))
	local enter: Tween = trove:Add(TweenService:Create(scale, TIMING.WindowOpen, { Scale = 1 }))
	local isAway = goesNow()
	root.Visible = not isAway
	scale.Scale = if isAway then 0 else 1
	trove:Connect(leave.Completed, function(playback: Enum.PlaybackState)
		if isAway and playback == Enum.PlaybackState.Completed then
			root.Visible = false
		end
	end)
	return function()
		local goes = goesNow()
		if goes == isAway then
			return
		end
		isAway = goes
		if goes then
			leave:Play()
		else
			root.Visible = true
			enter:Play()
		end
	end
end

-- Keeps `root`, which shows otherwise, away while the player carries, until `trove` is cleaned.
function HandsFull.hide(root: GuiObject, ctx: ClientContext.ClientContext, trove: Packages.Trove)
	local look = keep(root, trove, function(): boolean
		return HandsFull.now(ctx)
	end)
	trove:Connect(ctx.TripControls.CargoChanged, look)
end

-- The same for `root`, a counter of `layer`, which on a phone goes in a biome too.
function HandsFull.hideCounter(
	root: GuiObject,
	layer: Instance,
	ctx: ClientContext.ClientContext,
	trove: Packages.Trove
)
	local look = keep(root, trove, function(): boolean
		return not PhoneCorner.hasCounters(ctx, layer)
	end)
	Moment.follow(ctx, trove, look)
	HudLayout.follow(layer, trove, function()
		look()
	end)
end

return HandsFull
