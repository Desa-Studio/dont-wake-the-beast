--!strict
-- DangerOrder: the short order over the red edge of the screen (Hud/Danger): what helps the beast that is
-- about to wake up. Large and without a panel, where the game speaks, and the first to (Hud/Speech).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local BigText = require(script.Parent.Parent.Primitives.BigText)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local Danger = require(script.Parent.Danger)
local HudLayout = require(script.Parent.HudLayout)
local Speech = require(script.Parent.Speech)

local NAME = "DangerOrder"
local SPEECH = Theme.Hud.Speech
local PLACE = Theme.Hud.Danger

local DangerOrder = {}

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function DangerOrder.build(
	parent: Instance,
	ctx: ClientContext.ClientContext
): ClientContext.ScreenHandle
	local trove = Trove.new()
	local text = BigText.new(parent, {
		name = NAME,
		size = SPEECH.Text,
		stroke = SPEECH.Stroke,
		fill = PLACE.Fill,
		tint = PLACE.Outline,
	})
	Layers.own(trove, text)
	local wanted: string?, shown: string? = nil, nil
	local voice: Speech.Voice
	local function update()
		local order = if voice.may() then wanted else nil
		if order ~= shown then
			shown = order
			text.say(order)
		end
	end
	HudLayout.followSpeech(text.instance, parent, ctx, SPEECH.Size, trove, text.grow)
	voice = Speech.join(parent, ctx, "Danger", trove, update)
	Danger.follow(ctx, trove, function(order: string?)
		wanted = order
		voice.want(order ~= nil)
		update()
	end)
	return table.freeze({
		instance = text.instance,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return DangerOrder
