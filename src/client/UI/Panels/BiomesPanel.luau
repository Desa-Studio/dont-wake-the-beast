--!strict
-- BiomesPanel: the window of the biomes (decision D78): the one that comes next, large (BiomeHero), over
-- the path of all of them (BiomeTile), in the order a player reaches them. A press on another shows it
-- large. Unlocking goes through BiomeControls, and a biome the player has just bought is celebrated.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BiomePrices = require(ReplicatedStorage.Shared.Config.BiomePrices)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local BiomeHero = require(script.Parent.BiomeHero)
local BiomeTile = require(script.Parent.BiomeTile)
local PanelMoves = require(script.Parent.PanelMoves)
local PanelStates = require(script.Parent.PanelStates)
local PanelWindow = require(script.Parent.PanelWindow)

type ClientContext = ClientContext.ClientContext

local NAME = "BiomesPanel"
local PANEL: ClientContext.PanelName = "Biomes"
local SIZE = ThemeWindows.Biome

local BiomesPanel = {}

-- What the biome at `index` of `order` offers, `isOpen` telling the open ones.
function BiomesPanel.offerOf(
	order: { string },
	index: number,
	isOpen: (biome: string) -> boolean
): BiomeHero.Offer
	if isOpen(order[index]) then
		return "open"
	end
	return if index > 1 and not isOpen(order[index - 1]) then "needs" else "unlock"
end

-- The obstacles of a biome as the window says them: "Potholes, mud and rocks".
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

-- The place in `order` of the biome that comes next: the first closed one, or the last when all are open.
function BiomesPanel.nextOf(order: { string }, isOpen: (biome: string) -> boolean): number
	for index, biome in order do
		if not isOpen(biome) then
			return index
		end
	end
	return #order
end

-- What the window shows: the biomes in their order, large the one the player chose, or the next one.
type View = {
	ctx: ClientContext,
	order: { string },
	setLoaded: (isLoaded: boolean) -> (),
	hero: BiomeHero.Handle,
	tiles: { BiomeTile.Handle },
	chosen: number?,
	-- The one the player asked for last.
	asked: string?,
}

local function shownOf(view: View): number
	return view.chosen or BiomesPanel.nextOf(view.order, view.ctx.BiomeControls.isOpen)
end

local function refresh(view: View)
	local controls, order = view.ctx.BiomeControls, view.order
	local shown = shownOf(view)
	local biome = order[shown]
	view.setLoaded(view.ctx.ClientState.get("biomes") ~= nil)
	view.hero.update({
		biome = biome,
		previous = order[shown - 1],
		obstacles = BiomesPanel.obstaclesOf(Biomes[biome]),
		price = BiomePrices[biome] or 0,
		offer = BiomesPanel.offerOf(order, shown, controls.isOpen),
		coins = view.ctx.EconomyControls.coins(),
		isBuying = controls.buying() == biome,
	})
	for index, tile in view.tiles do
		tile.update(controls.isOpen(order[index]), index == shown)
	end
end

-- Asks for the biome that shows, or says what comes before it. BiomeControls answers when the coins are
-- not enough.
local function press(view: View)
	local shown = shownOf(view)
	local controls, order = view.ctx.BiomeControls, view.order
	if BiomesPanel.offerOf(order, shown, controls.isOpen) == "needs" then
		view.hero.shake()
		Toast.show(string.format(Copy.Panels.Biome.First, order[shown - 1]), "bad")
	else
		view.asked = order[shown]
		controls.buy(order[shown])
	end
end

-- The path of the biomes at the foot of `content`: a tile each, which choose the one that shows.
local function buildPath(view: View, content: Frame, trove: Packages.Trove)
	local path = Layers.frame("Path", content)
	path.AnchorPoint = Vector2.new(0, 1)
	path.Position = UDim2.fromScale(0, 1)
	path.Size = UDim2.new(1, 0, 0, SIZE.Tile)
	local count = #view.order
	local step = (count - 1) * SIZE.Gap / count
	for index, biome in view.order do
		local tile = BiomeTile.new(path, biome, function()
			view.chosen = index
			refresh(view)
		end, trove)
		local at = (index - 1) / count
		tile.instance.Position = UDim2.new(at, (index - 1) * (SIZE.Gap - step), 0, 0)
		tile.instance.Size = UDim2.new(1 / count, -step, 1, 0)
		view.tiles[index] = tile
	end
end

-- Keeps the window in step with the biomes and the coins, and opens it on the biome that comes next.
local function follow(view: View, trove: Packages.Trove)
	local ctx = view.ctx
	local controls = ctx.BiomeControls
	local function update()
		refresh(view)
	end
	trove:Connect(controls.Changed, update)
	trove:Connect(controls.BuyingChanged, update)
	trove:Connect(ctx.EconomyControls.CoinsChanged, update)
	trove:Connect(controls.Bought, function(biome: string)
		-- It stays in sight, open, until the player goes on.
		view.chosen = table.find(view.order, biome)
		refresh(view)
		view.hero.celebrate()
	end)
	trove:Connect(controls.Refused, function()
		-- The player may look at another one by now.
		if view.asked == view.order[shownOf(view)] then
			view.hero.shake()
		end
	end)
	trove:Connect(ctx.PanelControls.Changed, function(current: ClientContext.PanelName?)
		if current == PANEL then
			view.chosen = nil
			refresh(view)
		end
	end)
	PanelMoves.enter(function(): { Frame }
		return { view.hero.face }
	end, ctx, PANEL, trove)
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function BiomesPanel.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local windowProps: PanelWindow.Props =
		{ title = Copy.Panels.Biomes, header = "green", icon = "Meadow", panel = PANEL }
	local window = PanelWindow.new(root, ctx, windowProps, trove)
	local content = Layers.frame("Content", window.body)
	content.Position = UDim2.fromOffset(SIZE.Padding, SIZE.Padding)
	content.Size = UDim2.new(1, -2 * SIZE.Padding, 1, -2 * SIZE.Padding)
	local view: View
	local heroSize = UDim2.new(1, 0, 1, -(SIZE.Tile + SIZE.Gap))
	local hero = BiomeHero.new(content, heroSize, function()
		press(view)
	end, trove)
	local built: View = {
		ctx = ctx,
		order = WorldLayout.biomes(),
		setLoaded = PanelStates.waiting(window.body, content, SIZE.Waiting, trove),
		hero = hero,
		tiles = {},
		chosen = nil,
		asked = nil,
	}
	view = built
	buildPath(view, content, trove)
	follow(view, trove)
	refresh(view)
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return BiomesPanel
