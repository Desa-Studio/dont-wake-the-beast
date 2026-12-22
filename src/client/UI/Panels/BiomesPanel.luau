--!strict
-- BiomesPanel: the panel of the biomes (decision D78): one card per biome of the world, in the
-- order a player reaches them, with its obstacles and whether it is open, on sale for coins or
-- waits for the one before it. Unlocking goes through BiomeControls; the card of a biome the player
-- has just bought celebrates it. It opens scrolled to the first closed biome: a phone fits two cards.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BiomePrices = require(ReplicatedStorage.Shared.Config.BiomePrices)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local BiomeCard = require(script.Parent.BiomeCard)
local PanelWindow = require(script.Parent.PanelWindow)

type ClientContext = ClientContext.ClientContext

local NAME = "BiomesPanel"
local PANEL: ClientContext.PanelName = "Biomes"

local BiomesPanel = {}

-- What the card of the biome at `index` of `order` offers, `isOpen` telling the open ones.
function BiomesPanel.offerOf(
	order: { string },
	index: number,
	isOpen: (biome: string) -> boolean
): BiomeCard.Offer
	if isOpen(order[index]) then
		return "open"
	end
	return if index > 1 and not isOpen(order[index - 1]) then "needs" else "unlock"
end

-- The obstacles of a biome as its card says them: "Potholes, mud and rocks".
function BiomesPanel.obstaclesOf(config: Biomes.BiomeConfig): string
	local names = { "Potholes" }
	if config.Mud then
		table.insert(names, "mud")
	end
	if config.Rocks then
		table.insert(names, "rocks")
	end
	if config.Wild then
		table.insert(names, "charging beasts")
	end
	local last = table.remove(names) or ""
	return if #names > 0 then `{table.concat(names, ", ")} and {last}` else last
end

-- Scrolls `list` to the card of the first closed biome of `order` whenever the panel opens. It aims
-- again each time the canvas changes size, which it does while the window grows into place and not
-- while the player scrolls.
local function aimAtClosed(
	list: ScrollingFrame,
	order: { string },
	ctx: ClientContext,
	trove: Packages.Trove
)
	local function aim()
		if ctx.PanelControls.current() ~= PANEL then
			return
		end
		for _, biome in order do
			local card = list:FindFirstChild(`{biome}Card`)
			if card and card:IsA("GuiObject") and not ctx.BiomeControls.isOpen(biome) then
				local down = card.AbsolutePosition.Y - list.AbsolutePosition.Y
				list.CanvasPosition += Vector2.new(0, down - Theme.Panels.Gap)
				return
			end
		end
	end
	trove:Connect(ctx.PanelControls.Changed, aim)
	trove:Connect(list:GetPropertyChangedSignal("AbsoluteCanvasSize"), aim)
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function BiomesPanel.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local windowProps: PanelWindow.Props =
		{ title = "Biomes", header = "green", icon = "Meadow", panel = PANEL }
	local window = PanelWindow.new(root, ctx, windowProps, trove)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, Theme.Panels.Gap)
	local list = PanelWindow.scroller(window.body, "Cards", layout)
	local controls, economy = ctx.BiomeControls, ctx.EconomyControls
	local order = WorldLayout.biomes()
	local cards: { BiomeCard.Handle } = {}
	for index, biome in order do
		local props: BiomeCard.Props = {
			biome = biome,
			previous = order[index - 1],
			obstacles = BiomesPanel.obstaclesOf(Biomes[biome]),
			price = BiomePrices[biome],
			order = index,
			onUnlock = function()
				controls.buy(biome)
			end,
		}
		table.insert(cards, BiomeCard.new(list, props, trove))
	end
	local function refresh()
		for index, card in cards do
			local offer = BiomesPanel.offerOf(order, index, controls.isOpen)
			card.update(offer, economy.coins(), controls.buying() == order[index])
		end
	end
	trove:Connect(controls.Changed, refresh)
	trove:Connect(controls.BuyingChanged, refresh)
	trove:Connect(controls.Bought, function(biome: string)
		local index = table.find(order, biome)
		if index then
			cards[index].celebrate()
		end
	end)
	trove:Connect(economy.CoinsChanged, refresh)
	refresh()
	aimAtClosed(list, order, ctx, trove)
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return BiomesPanel
