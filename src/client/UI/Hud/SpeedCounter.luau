--!strict
-- SpeedCounter: the HUD counter of the player's Speed, like that of the coins and right under
-- them. While the player trains, the number grows with every frame, as the server's rule makes
-- it grow (decision D71), and the icon pulses; it follows the frames only while they train.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Progress = require(ReplicatedStorage.Shared.Types.Progress)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Motion = require(script.Parent.Parent.Motion)
local Theme = require(script.Parent.Parent.Theme)
local ChatRoom = require(script.Parent.ChatRoom)
local Counter = require(script.Parent.Counter)
local HandsFull = require(script.Parent.HandsFull)

type ClientContext = ClientContext.ClientContext

local NAME = "SpeedCounter"
local ICON = "Speed"
local PLACE = Theme.Hud.Counter

local SpeedCounter = {}

-- Keeps the number of `counter` as the Speed of the player: with every frame while they train.
local function follow(counter: Counter.Handle, ctx: ClientContext, trove: Packages.Trove)
	local scale, amount = counter.scale, counter.amount
	local progress = ctx.ProgressControls
	local serverTime, frame = ctx.deps.serverTime, ctx.deps.frame
	-- What training holds: the pulse of the icon and the frames the number follows.
	-- The server restarts the training every tick; only its start and its end change that.
	local training = trove:Extend()
	local following = false
	local function show()
		local now = if serverTime then serverTime() else 0
		local write = if following then amount.setLive else amount.setText
		write(Counter.write(progress.speedAt(now)))
	end
	local function train(current: Progress.Training?)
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
	trove:Connect(progress.TrainingChanged, train)
	train(progress.training())
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function SpeedCounter.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local counter = Counter.new(root, parent, {
		icon = ICON,
		name = "SpeedIcon",
		tint = PLACE.SpeedTint,
		fill = PLACE.Speed,
		above = 1,
	}, trove)
	follow(counter, ctx, trove)
	HandsFull.hide(root, ctx, trove)
	ChatRoom.keepAside(root, parent, trove)
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return SpeedCounter
