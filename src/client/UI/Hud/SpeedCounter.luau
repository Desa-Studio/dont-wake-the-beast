--!strict
-- SpeedCounter: the HUD counter of the player's Speed, the same pill as the coins and right under
-- them. While the player trains, the number grows with every frame, as the server's rule makes
-- it grow (decision D71), and the icon pulses; it follows the frames only while they train.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Progress = require(ReplicatedStorage.Shared.Types.Progress)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Motion = require(script.Parent.Parent.Motion)
local CoinsCounter = require(script.Parent.CoinsCounter)
local HudLayout = require(script.Parent.HudLayout)

type ClientContext = ClientContext.ClientContext

local NAME = "SpeedCounter"
local ICON = "Speed"

local SpeedCounter = {}

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function SpeedCounter.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	HudLayout.followCorner(parent, ctx, trove, function()
		HudLayout.placeCounter(root, parent, ctx, 1)
	end)
	local scale, amount = CoinsCounter.pill(root, ICON, "SpeedIcon", trove)
	local progress = ctx.ProgressControls
	local serverTime, frame = ctx.deps.serverTime, ctx.deps.frame
	-- What training holds: the pulse of the icon and the frames the number follows.
	-- The server restarts the training every tick; only its start and its end change that.
	local training = trove:Extend()
	local following = false
	local function show()
		local now = if serverTime then serverTime() else 0
		local write = if following then amount.setLive else amount.setText
		write(Format.thousands(progress.speedAt(now)))
	end
	local function follow(current: Progress.Training?)
		local follows = current ~= nil and serverTime ~= nil and frame ~= nil
		if follows ~= following then
			following = follows
			training:Clean()
			if follows and frame then
				local stopPulse = Motion.pulse(scale)
				training:Add(function()
					stopPulse()
				end)
				training:Connect(frame, function()
					debug.profilebegin(NAME)
					show()
					debug.profileend()
				end)
			end
		end
		show()
	end
	trove:Connect(progress.SpeedChanged, show)
	trove:Connect(progress.TrainingChanged, follow)
	follow(progress.training())
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return SpeedCounter
