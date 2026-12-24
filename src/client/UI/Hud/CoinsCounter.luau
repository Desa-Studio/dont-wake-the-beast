--!strict
-- CoinsCounter: the HUD counter of the player's coins, a pill in the top-right corner, or under
-- Roblox's list of players, with the coin as a tilted sticker. A new balance is counted up (or down) to
-- over CountSeconds, while the coin pulses and the number pops; it follows the frames only while it counts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Motion = require(script.Parent.Parent.Motion)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)

type ClientContext = ClientContext.ClientContext

local NAME = "CoinsCounter"
local ICON = "Coin"
local COLORS = Theme.Colors
local PANELS = Theme.Panels
local COUNTER = PANELS.Counter
-- The sum of the frame times may fall a hair short of CountSeconds; the count still ends there.
local END_TOLERANCE = 1e-6

-- A count in progress, from the balance shown when it began to the new one.
type Count = { from: number, to: number, startedAt: number }

local CoinsCounter = {}

-- The pill of a HUD counter in `root` and, over its left end, the icon `icon` as a tilted
-- sticker named `iconName`; returns the icon's scale, for a pulse, and the label of the amount.
-- The Speed counter is the same pill.
function CoinsCounter.pill(
	root: Frame,
	icon: string,
	iconName: string,
	trove: Packages.Trove
): (UIScale, Label.Handle)
	local pill = Layers.frame("Pill", root)
	pill.BackgroundTransparency = 0
	Layers.corner(pill, COUNTER.Corner)
	Layers.stroke(pill, COLORS.StrokeDark, COUNTER.Stroke)
	Layers.paint(pill, COLORS.IconTile)
	Layers.studs(pill, false)
	Layers.line(pill, COUNTER.Stroke, COLORS.White, Theme.Sizes.WindowLine.Fade)

	local sticker = Icon.new(root, { name = icon, size = COUNTER.Icon })
	Layers.own(trove, sticker)
	sticker.instance.Name = iconName
	sticker.instance.AnchorPoint = Vector2.new(0.5, 0.5)
	sticker.instance.Position = UDim2.fromScale(0, 0.5)
	sticker.instance.Rotation = COUNTER.Tilt
	sticker.instance.ZIndex = Layers.Z.Sticker
	local scale = Instance.new("UIScale")
	scale.Name = "Scale"
	scale.Parent = sticker.instance

	local amount = Label.new(pill, { text = "", size = "body", align = "right" })
	Layers.own(trove, amount)
	amount.instance.Name = "Amount"
	amount.instance.AnchorPoint = Vector2.new(0, 0.5)
	amount.instance.Position = UDim2.new(0, COUNTER.Icon / 2, 0.5, 0)
	amount.instance.Size = UDim2.new(1, -(COUNTER.Icon / 2 + COUNTER.Padding), 1, 0)
	return scale, amount
end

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
		amount.setText(Format.thousands(math.floor(value)))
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
	HudLayout.followCorner(parent, ctx, trove, function()
		HudLayout.placeCounter(root, parent, ctx, 0)
	end)
	HudLayout.foldList(parent, ctx, trove)
	local scale, amount = CoinsCounter.pill(root, ICON, "CoinIcon", trove)
	follow(amount, scale, ctx, trove)
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return CoinsCounter
