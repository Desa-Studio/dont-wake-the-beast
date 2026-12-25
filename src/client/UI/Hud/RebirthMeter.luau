--!strict
-- RebirthMeter: how much of the next rebirth the player has, always in sight under the Speed (spec 006), but on
-- a phone, which has it on the own plot, where the rebirth is, and not while the player trains (spec 011, AA):
-- the worse of the two parts it asks for, so it never promises more than there is. It comes with the end of
-- the tutorial, turns gold and pulses once the player can rebirth, and goes away with a beast in the arms
-- and after the last rebirth. It takes no press: Hud/GoalLine is what leads there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Theme = require(script.Parent.Parent.Theme)
local ChatRoom = require(script.Parent.ChatRoom)
local HudLayout = require(script.Parent.HudLayout)
local Moment = require(script.Parent.Moment)
local PhoneCorner = require(script.Parent.PhoneCorner)

type ClientContext = ClientContext.ClientContext

local NAME = "RebirthMeter"
local ICON = "Rebirth"
local TEXTS = Copy.Goals
local METER = Theme.Hud.Meter
-- A share as 29 % may come out of the division a hair under it.
local ROUNDING = 1e-9

local RebirthMeter = {}

-- Writes on `bar` how much of the next rebirth there is.
local function write(bar: ProgressBar.Handle, share: number)
	local isReady = share >= 1
	bar.setValue(share)
	bar.setTone(if isReady then "warn" else "calm")
	bar.setText(
		if isReady
			then TEXTS.RebirthReady
			else string.format(TEXTS.Rebirth, math.floor(share * 100 + ROUNDING))
	)
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function RebirthMeter.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local bar = ProgressBar.new(root, { tone = "calm" })
	Layers.own(trove, bar)
	local icon = Icon.new(root, { name = ICON, size = METER.Icon })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.instance.Rotation = Theme.Hud.Counter.Tilt
	icon.instance.ZIndex = Layers.Z.Sticker
	local left = METER.Icon + METER.Gap
	bar.instance.Size = UDim2.new(1, -left, 1, 0)
	-- As the counters: the icon at the edge of the screen it is on.
	HudLayout.follow(parent, trove, function(compact: boolean)
		HudLayout.placeMeter(root, parent)
		local middle = METER.Icon / 2
		icon.instance.Position =
			UDim2.new(if compact then 1 else 0, if compact then -middle else middle, 0.5, 0)
		bar.instance.Position = UDim2.fromOffset(if compact then 0 else left, 0)
	end)
	local function look()
		local share = ctx.GoalControls.rebirthProgress()
		local shows = share ~= nil and PhoneCorner.hasMeter(ctx, parent)
		root.Visible = shows
		if share and shows then
			write(bar, share)
		end
	end
	trove:Connect(ctx.GoalControls.Changed, look)
	Moment.follow(ctx, trove, look)
	HudLayout.follow(parent, trove, function()
		look()
	end)
	ChatRoom.keepAside(root, parent, trove)
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return RebirthMeter
