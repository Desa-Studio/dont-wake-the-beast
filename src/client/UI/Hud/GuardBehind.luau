--!strict
-- GuardBehind: the dark that climbs from the foot of the screen as the mother of what the player carries
-- comes up behind them (spec 009, L): the camera looks ahead, so this is how they know. It takes no input.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local GuardLook = require(ReplicatedStorage.Shared.Config.GuardLook)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)

local NAME = "GuardBehind"
local LOOK = GuardLook.Dark
-- A change smaller than this does not show: it is not written.
local LEAST = 0.01
local FADE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.35, 0.45),
	NumberSequenceKeypoint.new(1, 1),
})

local GuardBehind = {}

-- Builds the screen under `parent`, the root of the layer that covers the whole screen, and returns its
-- handle.
function GuardBehind.build(
	parent: Instance,
	ctx: ClientContext.ClientContext
): ClientContext.ScreenHandle
	local trove = Trove.new()
	local band: Frame = trove:Add(Layers.frame(NAME, nil))
	band.Visible = false
	band.AnchorPoint = Vector2.new(0, 1)
	band.Position = UDim2.fromScale(0, 1)
	local gradient = Layers.paint(band, ColorSequence.new(LOOK.Color), -90)
	gradient.Transparency = FADE
	local shown = 0
	local function look()
		local close = ctx.GuardView.behind()
		if math.abs(close - shown) < LEAST and (close > 0 or shown == 0) then
			return
		end
		shown = close
		band.Visible = close > 0
		band.Size = UDim2.fromScale(1, LOOK.Height * (0.4 + 0.6 * close))
		band.BackgroundTransparency = 1 - (1 - LOOK.Through) * close
	end
	local frame = ctx.deps.frame
	if frame then
		trove:Connect(frame, look)
	end
	band.Parent = parent
	return table.freeze({
		instance = band,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return GuardBehind
