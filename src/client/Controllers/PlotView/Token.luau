--!strict
-- Token: what the pen of the player promises: a piece of its next look, unlit, that turns slowly over the
-- fence, with the rebirth that lights it written over it (spec 007, P1). Only this client has it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local PlotLooks = require(ReplicatedStorage.Shared.Config.PlotLooks)
local PlotLook = require(ReplicatedStorage.Shared.Types.PlotLook)
local Client = script.Parent.Parent.Parent
local Icon = require(Client.UI.Primitives.Icon)
local Layers = require(Client.UI.Primitives.Layers)
local Theme = require(Client.UI.Theme)
local Assembly = require(script.Parent.Assembly)

export type Token = {
	read assembly: Assembly.Assembly,
	read label: BillboardGui,
	read home: CFrame,
	seconds: number,
	destroy: () -> (),
}

-- The pill of the labels of the plot (UI/World/PlotLabels), a little wider for its text.
local PLACE = Theme.Guide.Plot
local SIZE = Vector2.new(272, 42)
local FACE = ColorSequence.new(Color3.fromRGB(150, 144, 176), Color3.fromRGB(82, 76, 108))
-- How big it is on the screen, as a share of its size, and from how far it is read.
local SCALE = 0.62
local REACH = 48
local TURN_SECONDS = 9
local BOB_SECONDS, BOB_STUDS = 3.5, 0.35

local Token = {}

local function buildLabel(rebirth: number, adornee: BasePart): (BillboardGui, () -> ())
	local gui = Instance.new("BillboardGui")
	gui.Name = "NextLook"
	gui.LightInfluence = 0
	gui.MaxDistance = REACH
	gui.Size = UDim2.fromOffset(SIZE.X * SCALE, SIZE.Y * SCALE)
	gui.Adornee = adornee
	local body = Layers.frame("Body", gui)
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, 0.5)
	body.Size = UDim2.fromOffset(SIZE.X, SIZE.Y)
	local scale = Instance.new("UIScale")
	scale.Scale = SCALE
	scale.Parent = body
	Layers.corner(body, PLACE.Corner)
	Layers.paint(body, FACE)
	Layers.stroke(body, Theme.Colors.StrokeDark, PLACE.Stroke)
	Layers.studs(body, true)
	Layers.line(body, Theme.Sizes.Bevel.Inset, Theme.Colors.White, Theme.Sizes.Bevel.Fade)
	local icon = Icon.new(body, { name = "Lock", size = PLACE.Icon })
	icon.instance.AnchorPoint = Vector2.new(0, 0.5)
	icon.instance.Position = UDim2.new(0, PLACE.Padding / 2, 0.5, 0)
	icon.instance.Rotation = PLACE.Tilt
	icon.instance.ZIndex = Layers.Z.Sticker
	local text = Layers.text(body, {
		name = "Text",
		text = string.format(Copy.Plots.NextLook, rebirth),
		font = Theme.Fonts.Hud,
		size = PLACE.Text,
		stroke = PLACE.TextStroke,
		tint = Theme.Colors.StrokeDark,
		extruded = true,
	})
	local left = PLACE.Icon + PLACE.Padding
	text.box.Position = UDim2.fromOffset(left, 0)
	text.box.Size = UDim2.new(1, -(left + PLACE.Padding), 1, 0)
	return gui, icon.destroy
end

-- What the label hangs from, which nobody sees or bumps into.
local function buildAnchor(at: CFrame): Part
	local anchor = Instance.new("Part")
	anchor.Name = "TokenLabel"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.CastShadow = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.CFrame = at
	return anchor
end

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
	local anchor = buildAnchor(home * CFrame.new(0, PlotLooks.TokenLabelUp, 0))
	anchor.Parent = assembly.model
	local label, dropLabel = buildLabel(look.From, anchor)
	label.Parent = anchor
	assembly.model.Parent = parent
	return {
		assembly = assembly,
		label = label,
		home = home,
		seconds = 0,
		destroy = function()
			dropLabel()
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
