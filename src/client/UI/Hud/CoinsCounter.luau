--!strict
-- CoinsCounter: the HUD counter of the player's coins, a pill in the top-right corner with the
-- coin as a tilted sticker. A new balance is counted up (or down) to over CountSeconds, while
-- the coin pulses and the number pops.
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

-- The pill and, over its left end, the coin; returns the coin's scale and the label.
local function build(root: Frame, trove: Packages.Trove): (UIScale, Label.Handle)
	local pill = Layers.frame("Pill", root)
	pill.BackgroundTransparency = 0
	Layers.corner(pill, COUNTER.Corner)
	Layers.stroke(pill, COLORS.StrokeDark, COUNTER.Stroke)
	Layers.paint(pill, COLORS.IconTile)
	Layers.studs(pill, false)
	Layers.line(pill, COUNTER.Stroke, COLORS.White, Theme.Sizes.WindowLine.Fade)

	local icon = Icon.new(root, { name = ICON, size = COUNTER.Icon })
	Layers.own(trove, icon)
	icon.instance.Name = "CoinIcon"
	icon.instance.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.instance.Position = UDim2.fromScale(0, 0.5)
	icon.instance.Rotation = COUNTER.Tilt
	icon.instance.ZIndex = Layers.Z.Sticker
	local scale = Instance.new("UIScale")
	scale.Name = "Scale"
	scale.Parent = icon.instance

	local amount = Label.new(pill, { text = "0", size = "body", align = "right" })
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
	local stopPulse: (() -> ())? = nil
	local function show(value: number)
		shown = value
		amount.setText(Format.thousands(math.floor(value)))
	end
	local function finish()
		count = nil
		if stopPulse then
			stopPulse()
			stopPulse = nil
		end
	end
	trove:Add(finish)
	trove:Connect(economy.CoinsChanged, function(balance: number)
		if clock == nil or frame == nil then
			show(balance)
			return
		end
		count = { from = shown, to = balance, startedAt = clock() }
		stopPulse = stopPulse or Motion.pulse(scale)
	end)
	if clock and frame then
		trove:Connect(frame, function()
			local going = count
			if going then
				local progress = progressOf(clock() - going.startedAt)
				show(going.from + (going.to - going.from) * progress)
				if progress >= 1 then
					finish()
				end
			end
		end)
	end
	show(shown)
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function CoinsCounter.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.AnchorPoint = Vector2.new(1, 0)
	root.Position = UDim2.new(1, -COUNTER.Margin, 0, COUNTER.Margin)
	root.Size = UDim2.fromOffset(COUNTER.Size.X, COUNTER.Size.Y)
	local scale, amount = build(root, trove)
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
