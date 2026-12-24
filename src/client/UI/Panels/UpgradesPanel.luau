--!strict
-- UpgradesPanel: the window of the upgrades bought with coins: a shelf with a large card per upgrade
-- (UpgradeCard), three in sight, and gray ones until the server sends their levels.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local PanelCards = require(script.Parent.PanelCards)
local PanelMoves = require(script.Parent.PanelMoves)
local PanelStates = require(script.Parent.PanelStates)
local PanelWindow = require(script.Parent.PanelWindow)
local UpgradeCard = require(script.Parent.UpgradeCard)

type ClientContext = ClientContext.ClientContext
type Cards = { [Economy.UpgradeName]: UpgradeCard.Handle }

local NAME = "UpgradesPanel"
local PANEL: ClientContext.PanelName = "Upgrades"

local UpgradesPanel = {}

-- The upgrades by their first price: a new player sees first one they can pay, and no card moves later.
local function byPrice(): { Economy.UpgradeName }
	local names = table.clone(Economy.UpgradeNames)
	table.sort(names, function(a: Economy.UpgradeName, b: Economy.UpgradeName): boolean
		return (UpgradeRules.price(a, 0) or 0) < (UpgradeRules.price(b, 0) or 0)
	end)
	return names
end

-- A card per upgrade in `shelf`, owned by `trove`: they come in when the window opens, and one whose
-- purchase is refused shakes.
local function buildCards(shelf: ScrollingFrame, ctx: ClientContext, trove: Packages.Trove): Cards
	local cards: Cards = {}
	-- What the player asked for since the window opened, until its answer.
	local asked: { [Economy.UpgradeName]: boolean } = {}
	-- Reason: UpgradeLevels has a field per upgrade name; read here by the name of each card.
	local levels = (ctx.EconomyControls.upgrades() :: any) :: { [string]: number }
	for order, name in byPrice() do
		local card = UpgradeCard.new(shelf, {
			name = name,
			order = order,
			clock = ctx.deps.clock or os.clock,
			onBuy = function()
				asked[name] = true
				ctx.EconomyControls.buy(name)
			end,
		}, trove)
		cards[name] = card
	end
	PanelMoves.enterShelf(shelf, ctx, PANEL, trove)
	trove:Connect(ctx.EconomyControls.Refused, function()
		for name, card in cards do
			if asked[name] and not ctx.EconomyControls.isWaiting(`buy:{name}`) then
				asked[name] = nil
				card.shake()
			end
		end
	end)
	-- The level of a purchase may come before its answer.
	trove:Connect(ctx.EconomyControls.UpgradesChanged, function()
		-- Reason: as above.
		local now = (ctx.EconomyControls.upgrades() :: any) :: { [string]: number }
		for name in cards do
			if now[name] ~= levels[name] then
				asked[name] = nil
			end
		end
		levels = now
	end)
	trove:Connect(ctx.PanelControls.Changed, function()
		table.clear(asked)
	end)
	return cards
end

-- Writes `cards` as `ctx` has the player.
local function refresh(cards: Cards, ctx: ClientContext)
	local economy = ctx.EconomyControls
	-- Reason: UpgradeLevels has a field per upgrade name; read here by the name of each card.
	local levels = (economy.upgrades() :: any) :: { [string]: number }
	for name, card in cards do
		card.update({
			level = levels[name],
			coins = economy.coins(),
			hasCart = ctx.CartControls.view() ~= nil,
			isWaiting = economy.isWaiting(`buy:{name}`),
		})
	end
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function UpgradesPanel.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local windowProps: PanelWindow.Props = {
		title = Copy.Panels.Upgrades.Title,
		header = "blue",
		icon = "Upgrades",
		panel = PANEL,
	}
	local body = PanelWindow.new(root, ctx, windowProps, trove).body
	local content = Layers.frame("Content", body)
	local cards = buildCards(PanelCards.shelf(content, "Cards"), ctx, trove)
	local economy = ctx.EconomyControls
	local setLoaded = PanelStates.waiting(body, content, ThemeWindows.Upgrade.Waiting, trove)
	local function update()
		local isLoaded = economy.isLoaded("upgrades")
		setLoaded(isLoaded)
		-- The levels of before the state are not the player's: the first ones would look just bought.
		if isLoaded then
			refresh(cards, ctx)
		end
	end
	trove:Connect(economy.UpgradesChanged, update)
	trove:Connect(economy.CoinsChanged, update)
	trove:Connect(economy.WaitingChanged, update)
	trove:Connect(ctx.CartControls.Changed, update)
	update()
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return UpgradesPanel
