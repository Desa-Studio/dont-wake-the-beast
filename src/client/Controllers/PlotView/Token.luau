--!strict
-- Token: what the pen of the player promises: a piece of its next look, unlit, that turns slowly over the
-- fence, with the rebirth that lights it written over it (spec 007, P1). Only this client has it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local PlotLooks = require(ReplicatedStorage.Shared.Config.PlotLooks)
local PlotLook = require(ReplicatedStorage.Shared.Types.PlotLook)
local Client = script.Parent.Parent.Parent
local Pill = require(Client.UI.World.Pill)
local Assembly = require(script.Parent.Assembly)

export type Token = {
	read assembly: Assembly.Assembly,
	read label: BillboardGui,
	read home: CFrame,
	seconds: number,
	destroy: () -> (),
}

-- The pill of its label, a little wider than those of the plot (UI/World/PlotLabels) for its text.
local SIZE = Vector2.new(272, 42)
local FACE = ColorSequence.new(Color3.fromRGB(150, 144, 176), Color3.fromRGB(82, 76, 108))
-- How big it is on the screen, as a share of its size, and from how far it is read.
local SCALE = 0.62
local REACH = 48
local LABEL: Pill.Spec = table.freeze({
	name = "NextLook",
	icon = "Lock",
	size = SIZE,
	scale = SCALE,
	reach = REACH,
	colors = FACE,
})
local TURN_SECONDS = 9
local BOB_SECONDS, BOB_STUDS = 3.5, 0.35

local Token = {}

-- Shows in `parent` the token of `look`, which comes with rebirth `look.From`, on the plot whose origin is
-- `origin`.
function Token.new(
	look: PlotLook.Look,
	origin: CFrame,
	maker: Assembly.Maker,
	parent: Instance
): Token
	local home = origin * CFrame.new(PlotLooks.TokenAt)
	local paint = { owned = PlotLooks.Unlit, unlit = PlotLooks.Unlit }
	local assembly = Assembly.build("NextLook", look.Token, home, paint, maker)
	local anchor = Pill.anchor("TokenLabel", home * CFrame.new(0, PlotLooks.TokenLabelUp, 0))
	anchor.Parent = assembly.model
	local pill = Pill.new(LABEL, anchor)
	pill.write(string.format(Copy.Plots.NextLook, look.From))
	assembly.model.Parent = parent
	return {
		assembly = assembly,
		label = pill.gui,
		home = home,
		seconds = 0,
		destroy = function()
			pill.destroy()
			assembly.model:Destroy()
		end,
	}
end

-- Turns `token` on for `seconds` more.
function Token.step(token: Token, seconds: number)
	token.seconds += seconds
	local turn = 2 * math.pi * token.seconds / TURN_SECONDS
	local bob = BOB_STUDS * math.sin(2 * math.pi * token.seconds / BOB_SECONDS)
	local at = token.home * CFrame.new(0, bob, 0) * CFrame.Angles(0, turn, 0)
	for _, item in token.assembly.items do
		item.part.CFrame = at * item.frame
	end
end

return Token
