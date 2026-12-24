--!strict
-- HandsFull: takes a piece of the HUD away while the player carries a beast, and brings it back once
-- they deliver or lose it (spec 007, J2): then only the bars, Calm and Sprint matter. It shrinks to the
-- corner it hangs from and pops back.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Theme = require(script.Parent.Parent.Theme)

local TIMING = Theme.Motion

local HandsFull = {}

-- Whether the player carries a beast now.
function HandsFull.now(ctx: ClientContext.ClientContext): boolean
	return #ctx.TripControls.cargo() > 0
end

-- Keeps `root`, which shows otherwise, away while the player carries, until `trove` is cleaned.
function HandsFull.hide(root: GuiObject, ctx: ClientContext.ClientContext, trove: Packages.Trove)
	local scale = Instance.new("UIScale")
	scale.Name = "HandsFull"
	scale.Parent = root
	local leave: Tween = trove:Add(TweenService:Create(scale, TIMING.WindowClose, { Scale = 0 }))
	local enter: Tween = trove:Add(TweenService:Create(scale, TIMING.WindowOpen, { Scale = 1 }))
	local isAway = HandsFull.now(ctx)
	root.Visible = not isAway
	scale.Scale = if isAway then 0 else 1
	trove:Connect(leave.Completed, function(playback: Enum.PlaybackState)
		if isAway and playback == Enum.PlaybackState.Completed then
			root.Visible = false
		end
	end)
	trove:Connect(ctx.TripControls.CargoChanged, function()
		local goes = HandsFull.now(ctx)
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
	end)
end

return HandsFull
