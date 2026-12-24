--!strict
-- CoinsCounter: the HUD counter of the player's coins, under the buttons or, on a phone, in the top right
-- corner. A new balance is counted up (or down) to over CountSeconds, while the coin pulses and the number
-- pops; it follows the frames only while it counts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Motion = require(script.Parent.Parent.Motion)
local Theme = require(script.Parent.Parent.Theme)
local ChatRoom = require(script.Parent.ChatRoom)
local Counter = require(script.Parent.Counter)
local HandsFull = require(script.Parent.HandsFull)
local HudLayout = require(script.Parent.HudLayout)

type ClientContext = ClientContext.ClientContext

local NAME = "CoinsCounter"
local ICON = "Coin"
local PANELS = Theme.Panels
local PLACE = Theme.Hud.Counter
-- The sum of the frame times may fall a hair short of CountSeconds; the count still ends there.
local END_TOLERANCE = 1e-6

-- A count in progress, from the balance shown when it began to the new one.
type Count = { from: number, to: number, startedAt: number }

local CoinsCounter = {}

-- How far a count that began `elapsed` seconds ago has gone, from 0 to 1, easing out.
local function progressOf(elapsed: number): number
	local t = elapsed / PANELS.CountSeconds
	if t >= 1 - END_TOLERANCE then
		return 1
	end
	return 1 - (1 - math.max(t, 0)) ^ 2
end

-- Shows the balance on `amount` and counts it to each new one on the frames of `ctx`, while the
-- coin's `scale` pulses. Without a clock or a frame, a new balance shows at once.
local function follow(
	amount: Label.Handle,
	scale: UIScale,
	ctx: ClientContext,
	trove: Packages.Trove
)
	local economy = ctx.EconomyControls
	local clock, frame = ctx.deps.clock, ctx.deps.frame
	local shown = economy.coins()
	local count: Count? = nil
	-- What a count holds while it runs: the pulse of the coin and the frames it follows.
	local counting = trove:Extend()
	local function show(value: number)
		shown = value
		amount.setText(Counter.write(value))
	end
	local function onFrame()
		debug.profilebegin("CoinsCounter")
		local going = count
		if going and clock then
			local progress = progressOf(clock() - going.startedAt)
			show(going.from + (going.to - going.from) * progress)
			if progress >= 1 then
				count = nil
				counting:Clean()
			end
		end
		debug.profileend()
	end
	trove:Connect(economy.CoinsChanged, function(balance: number)
		if clock and frame then
			if count == nil then
				local stopPulse = Motion.pulse(scale)
				counting:Add(function()
					stopPulse()
				end)
				counting:Connect(frame, onFrame)
			end
			count = { from = shown, to = balance, startedAt = clock() }
		else
			show(balance)
		end
	end)
	show(shown)
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function CoinsCounter.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	HudLayout.foldList(parent, ctx, trove)
	local counter = Counter.new(root, parent, {
		icon = ICON,
		name = "CoinIcon",
		tint = PLACE.CoinTint,
		fill = PLACE.Coins,
		above = 0,
	}, trove)
	follow(counter.amount, counter.scale, ctx, trove)
	HandsFull.hide(root, ctx, trove)
	ChatRoom.keepAside(root, parent, trove)
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return CoinsCounter
