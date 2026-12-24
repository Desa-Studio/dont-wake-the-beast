--!strict
-- RebirthCards: what a rebirth gave, in a row of cards that pop in one after another (UI/Hud/RebirthScene):
-- how fast the player trains now and how fast before, that the beasts stay and, with some, the new cart.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local TreadmillRules = require(ReplicatedStorage.Shared.Rules.TreadmillRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local PanelCards = require(script.Parent.Parent.Panels.PanelCards)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = ClientContext.ClientContext

local LOOK = Theme.Hud.Reborn
local TEXTS = Copy.Home.Reborn
local MIDDLE = Vector2.new(0.5, 0.5)
local FLIGHT = TweenInfo.new(LOOK.Fly, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

type Spec = {
	read name: string,
	read icon: string,
	read colors: ColorSequence,
	read main: string,
	read sub: string?,
}
type Card = { read place: Frame, read scale: UIScale, read pop: Tween }

export type Handle = {
	read count: number,
	-- Has the card at `index` pop in, or be there at once without `moves`.
	read show: (index: number, moves: boolean) -> (),
	-- Has them go: the first one to the middle of `target`, if there is one, and the rest where they are.
	read leave: (target: GuiObject?) -> (),
	read hide: () -> (),
}

local RebirthCards = {}

-- How much the player trains each second with the treadmill of `rebirths`: what the server gives them
-- (Services/Treadmill), but for an Energy Drink, which ends.
function RebirthCards.trainingOf(ctx: ClientContext, rebirths: number): string
	local shop = ctx.ShopControls.view()
	local ladder = Treadmill.Ladder[shop.step + 1]
	local isVip = table.find(shop.passes, "Vip") ~= nil
	return Format.perSecond(TreadmillRules.gainPerSecond(rebirths, ladder, isVip, false))
end

-- What the rebirth number `rebirths` gave.
local function specsOf(ctx: ClientContext, rebirths: number): { Spec }
	local specs: { Spec } = {
		{
			name = "Training",
			icon = "Speed",
			colors = LOOK.Training,
			main = string.format(TEXTS.Training, RebirthCards.trainingOf(ctx, rebirths)),
			sub = string.format(TEXTS.Was, RebirthCards.trainingOf(ctx, rebirths - 1)),
		},
		{ name = "Stay", icon = "Paw", colors = LOOK.Stay, main = TEXTS.Stay },
	}
	if Rebirth.Steps[rebirths].Cart then
		table.insert(specs, { name = "Cart", icon = "Cart", colors = LOOK.Cart, main = TEXTS.Cart })
	end
	return specs
end

-- A line of `face`, `size` px tall, `top` px from its top.
local function buildLine(
	face: Frame,
	text: string,
	size: Label.Size,
	top: number,
	tall: number,
	trove: Packages.Trove
)
	local line = Label.new(face, { text = text, size = size })
	Layers.own(trove, line)
	line.instance.Position = UDim2.fromOffset(LOOK.Padding, top)
	line.instance.Size = UDim2.new(1, -2 * LOOK.Padding, 0, tall)
	line.instance.ZIndex = Layers.Z.Text
end

-- The card of `spec` in `row`, `offset` px right of its middle, hidden.
local function buildCard(row: Frame, spec: Spec, offset: number, trove: Packages.Trove): Card
	local size = UDim2.fromOffset(LOOK.Card.X, LOOK.Card.Y)
	local card = PanelCards.new(row, `{spec.name}Card`, size, spec.colors)
	local place: Frame = trove:Add(card.place)
	place.AnchorPoint = MIDDLE
	place.Position = UDim2.new(0.5, offset, 0.5, 0)
	place.Visible = false
	local icon = Icon.new(card.face, { name = spec.icon, size = LOOK.Icon })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = MIDDLE
	icon.instance.Position = UDim2.new(0.5, 0, 0, LOOK.Icon / 2 - LOOK.Rise)
	icon.instance.Rotation = Theme.Sizes.WindowIcon.Tilt
	icon.instance.ZIndex = Layers.Z.Sticker
	local under = LOOK.Icon - LOOK.Rise
	local free = LOOK.Card.Y - under - LOOK.Main - (if spec.sub then LOOK.Sub else 0)
	buildLine(card.face, spec.main, "body", under + free / 2, LOOK.Main, trove)
	if spec.sub then
		buildLine(card.face, spec.sub, "small", under + free / 2 + LOOK.Main, LOOK.Sub, trove)
	end
	local scale = Instance.new("UIScale")
	scale.Parent = place
	local pop: Tween =
		trove:Add(TweenService:Create(scale, Theme.Motion.Pop, { Scale = scale.Scale }))
	return { place = place, scale = scale, pop = pop }
end

-- Builds the cards of the rebirth number `rebirths` in `row`, hidden and owned by `trove`.
function RebirthCards.new(
	row: Frame,
	ctx: ClientContext,
	rebirths: number,
	trove: Packages.Trove
): Handle
	local specs, cards = specsOf(ctx, rebirths), {} :: { Card }
	for index, spec in specs do
		local offset = (index - (#specs + 1) / 2) * (LOOK.Card.X + LOOK.Gap)
		table.insert(cards, buildCard(row, spec, offset, trove))
	end
	return table.freeze({
		count = #cards,
		show = function(index: number, moves: boolean)
			local card = cards[index]
			if card.place.Visible then
				return
			end
			card.place.Visible = true
			if moves then
				card.scale.Scale = LOOK.Small
				card.pop:Play()
			end
		end,
		leave = function(target: GuiObject?)
			for _, card in cards do
				trove:Add(TweenService:Create(card.scale, FLIGHT, { Scale = LOOK.Small })):Play()
			end
			if target == nil then
				return
			end
			-- Both corners are pixels of the screen; those of `row` are larger or smaller.
			local pixel = math.max(row.AbsoluteSize.Y, 1) / LOOK.Card.Y
			local to = (target.AbsolutePosition + target.AbsoluteSize / 2 - row.AbsolutePosition)
				/ pixel
			local goal = { Position = UDim2.fromOffset(to.X, to.Y) }
			trove:Add(TweenService:Create(cards[1].place, FLIGHT, goal)):Play()
		end,
		hide = function()
			row.Visible = false
		end,
	})
end

return RebirthCards
