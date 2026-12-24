--!strict
-- CollectionPanel: the species and mutations the player delivered, a tab per biome and one for the
-- Legendary beasts, the reward of each biome (decision D95) and the one of each new species and mutation
-- on its card (spec 007). The cards of a tab exist while it
-- shows, with their drawings; the rest of the window stays. It also tells the player, with the panel
-- open or closed, what a reward paid and why one was refused. It opens on a reward that waits.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local CollectionRules = require(ReplicatedStorage.Shared.Rules.CollectionRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local HudLayout = require(script.Parent.Parent.Hud.HudLayout)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Refusal = require(script.Parent.Parent.Refusal)
local Theme = require(script.Parent.Parent.Theme)
local ThemeCollection = require(script.Parent.Parent.ThemeCollection)
local CollectionCard = require(script.Parent.CollectionCard)
local CollectionFooter = require(script.Parent.CollectionFooter)
local CollectionGem = require(script.Parent.CollectionGem)
local CollectionOffers = require(script.Parent.CollectionOffers)
local CollectionTabs = require(script.Parent.CollectionTabs)
local PanelWindow = require(script.Parent.PanelWindow)

type ClientContext = ClientContext.ClientContext

local NAME = "CollectionPanel"
local PANEL: ClientContext.PanelName = "Index"
local TEXTS = Copy.Collection
local SIZES = Theme.Collection
-- The most frequent first: the order of the gems of a card and of the legend.
local MUTATIONS: { Beast.Mutation } = { "Golden", "Crystal", "Shadow" }
table.freeze(MUTATIONS)

-- What the panel holds. `cards` and `waiting` are of the tab that shows, in `page`.
type View = {
	ctx: ClientContext,
	content: Frame,
	body: Frame,
	row: Frame,
	rowLayout: UIListLayout,
	legend: Frame,
	footerHolder: Frame,
	footer: CollectionFooter.Handle,
	tabs: CollectionTabs.Handle,
	popIn: Tween,
	page: Packages.Trove,
	layout: ThemeCollection.Layout,
	tab: string,
	cards: { [string]: CollectionCard.Handle },
	waiting: { (size: Vector2) -> () },
	-- What the row of the cards holds: nothing, gray cards or those of the species.
	shows: "nothing" | "waiting" | "cards",
	isSlow: boolean,
	-- Whether the player pressed a tab since the window opened.
	hasChosen: boolean,
}

local CollectionPanel = {}

-- The tab the panel opens on when no reward waits: the one it closed on.
local lastTab = CollectionOffers.tabs[1]

-- Has the panel open on `tab` the next time, unless a reward waits in another.
function CollectionPanel.turnTo(tab: string)
	lastTab = tab
end

-- The chance of `mutation` as the legend says it: "Shadow 0.2%".
function CollectionPanel.chanceOf(mutation: Beast.Mutation): string
	local percent = string.format("%g", Mutations[mutation].Chance * 100)
	return string.format(TEXTS.Chance, mutation, percent)
end

-- The size of the cards of the tab that shows: as many as its species fit in the rows of the page.
local function cardSize(view: View): Vector2
	local layout = view.layout
	local count = math.ceil(#CollectionOffers.speciesOf(view.tab) / layout.Rows)
	local share = (layout.Width - (count - 1) * layout.CardGap) / count
	return Vector2.new(math.min(layout.Card.X, math.floor(share)), layout.Card.Y)
end

-- Throws away the cards that show, with their drawings.
local function clear(view: View)
	view.page:Clean()
	table.clear(view.cards)
	table.clear(view.waiting)
	view.shows = "nothing"
end

-- Builds the cards of the tab that shows: gray ones until the collection comes.
local function build(view: View)
	clear(view)
	local ctx, size = view.ctx, cardSize(view)
	local isLoaded = ctx.CollectionControls.isLoaded()
	view.shows = if isLoaded then "cards" else "waiting"
	for order, species in CollectionOffers.speciesOf(view.tab) do
		if isLoaded then
			view.cards[species.id] = CollectionCard.new(view.row, {
				species = species,
				order = order,
				size = size,
				mutations = MUTATIONS,
				beastView = ctx.BeastView,
				onClaim = function()
					ctx.CollectionControls.claimSpecies(species.id)
				end,
			}, view.page)
		else
			table.insert(view.waiting, CollectionCard.waiting(view.row, order, size, view.page))
		end
	end
end

-- Writes what shows for what the player has now. The collection that comes with the panel open turns it
-- to the tab whose reward waits, unless the player already chose one.
local function refresh(view: View)
	local controls = view.ctx.CollectionControls
	local isStale = view.shows == (if controls.isLoaded() then "waiting" else "cards")
	if isStale then
		if controls.isLoaded() and not view.hasChosen then
			view.tab = CollectionOffers.firstTab(view.ctx, view.tab)
			lastTab = view.tab
		end
		build(view)
	end
	local obtained, due = controls.view().obtained, controls.due()
	for species, card in view.cards do
		local coins = CollectionRules.dueCoins(due, species)
		card.update(obtained[species], coins, controls.isClaiming(species))
	end
	view.footer.update(CollectionOffers.of(view.ctx, view.tab, view.isSlow))
	view.tabs.select(view.tab, CollectionOffers.waitingTabs(view.ctx))
end

-- Shows the page of `tab`, which pops in.
local function show(view: View, tab: string)
	view.tab, lastTab = tab, tab
	build(view)
	refresh(view)
	local scale = view.row:FindFirstChildOfClass("UIScale")
	if scale then
		scale.Scale = SIZES.PageScale
		view.popIn:Play()
	end
end

-- Puts everything where `layout` says.
local function place(view: View, layout: ThemeCollection.Layout)
	view.layout = layout
	view.content.Size = UDim2.fromOffset(layout.Content.X, layout.Content.Y)
	view.body.Position = UDim2.fromOffset(layout.Page.X, layout.Page.Y)
	view.body.Size = UDim2.new(0, layout.Width, 1, -layout.Page.Y)
	local tall = layout.Rows * layout.Card.Y + (layout.Rows - 1) * layout.CardGap
	view.row.Size = UDim2.new(1, 0, 0, tall)
	view.row.Position = UDim2.new(0.5, 0, 0, tall / 2)
	view.rowLayout.Padding = UDim.new(0, layout.CardGap)
	view.legend.Position = UDim2.fromOffset(0, layout.Legend)
	view.footerHolder.Position = UDim2.fromOffset(0, layout.Footer)
	view.footer.place(layout.Button)
	view.tabs.place(layout)
	local size = cardSize(view)
	for _, card in view.cards do
		card.setSize(size)
	end
	for _, setSize in view.waiting do
		setSize(size)
	end
end

-- The gem and the chance of each mutation, in one line of `body`.
local function buildLegend(body: Frame, trove: Packages.Trove): Frame
	local legend = Layers.frame("Legend", body)
	legend.Size = UDim2.new(1, 0, 0, SIZES.Legend.Height)
	for index, mutation in MUTATIONS do
		local entry = Layers.frame(`{mutation}Chance`, legend)
		entry.Position = UDim2.fromScale((index - 1) / #MUTATIONS, 0)
		entry.Size = UDim2.fromScale(1 / #MUTATIONS, 1)
		CollectionGem.sample(entry, mutation, SIZES.Legend.Gem, trove)
		local text = CollectionPanel.chanceOf(mutation)
		local label = Label.new(entry, { text = text, size = "small", align = "left" })
		Layers.own(trove, label)
		local left = SIZES.Legend.Gem + SIZES.Legend.Gap
		label.instance.Position = UDim2.fromOffset(left, 0)
		label.instance.Size = UDim2.new(1, -left, 1, 0)
	end
	return legend
end

-- What a page is made of, whatever its tab, in `page`: the row of the cards, its layout and its scale,
-- and where the footer goes.
local function buildPage(page: Frame): (Frame, UIListLayout, UIScale, Frame)
	local row = Layers.frame("Cards", page)
	row.AnchorPoint = Vector2.new(0.5, 0.5)
	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowLayout.Wraps = true
	rowLayout.Parent = row
	local scale = Instance.new("UIScale")
	scale.Parent = row
	local footerHolder = Layers.frame("Footer", page)
	footerHolder.Size = UDim2.new(1, 0, 0, SIZES.Footer.Height)
	return row, rowLayout, scale, footerHolder
end

-- Builds what the window holds, whatever the tab.
local function buildView(body: Frame, ctx: ClientContext, trove: Packages.Trove): View
	PanelWindow.glass(body)
	local content = Layers.frame("Collection", body)
	content.AnchorPoint = Vector2.new(0.5, 0.5)
	content.Position = UDim2.fromScale(0.5, 0.5)
	content.ZIndex = Layers.Z.Text
	local page = Layers.frame("Page", content)
	local row, rowLayout, scale, footerHolder = buildPage(page)
	local view: View
	local claim = PanelWindow.once(ctx.deps.clock or os.clock, function()
		ctx.CollectionControls.claim(view.tab)
	end)
	local function onAction(action: CollectionFooter.Action)
		if action == "claim" then
			claim()
		elseif action == "catch" then
			-- What is missing is out there.
			ctx.PanelControls.close()
		elseif action == "biomes" then
			ctx.PanelControls.open("Biomes")
		end
	end
	local tabs = CollectionTabs.new(content, function(tab: string)
		view.hasChosen = true
		if tab ~= view.tab then
			show(view, tab)
		end
	end, trove)
	view = {
		ctx = ctx,
		content = content,
		body = page,
		row = row,
		rowLayout = rowLayout,
		legend = buildLegend(page, trove),
		footerHolder = footerHolder,
		footer = CollectionFooter.new(footerHolder, onAction, trove),
		tabs = tabs,
		popIn = trove:Add(TweenService:Create(scale, Theme.Motion.Pop, { Scale = 1 })),
		page = trove:Add(Trove.new()),
		layout = SIZES.Wide,
		tab = lastTab,
		cards = {},
		waiting = {},
		shows = "nothing",
		isSlow = false,
		hasChosen = false,
	}
	return view
end

-- Has the cards exist while `window` shows, and says so when the collection takes long to come.
local function followWindow(view: View, window: Frame, trove: Packages.Trove)
	local visit = trove:Add(Trove.new())
	local function onVisible()
		visit:Clean()
		view.isSlow, view.hasChosen = false, false
		if not window.Visible then
			clear(view)
			return
		end
		show(view, CollectionOffers.firstTab(view.ctx, lastTab))
		visit:Add(task.delay(SIZES.SlowSeconds, function()
			view.isSlow = true
			refresh(view)
		end))
	end
	trove:Connect(window:GetPropertyChangedSignal("Visible"), onVisible)
	if window.Visible then
		onVisible()
	end
end

-- Looks a few times per second for the creatures whose meshes came after their cards.
local function followCreatures(view: View, trove: Packages.Trove)
	local frame, waited = view.ctx.deps.frame, 0
	if frame == nil then
		return
	end
	trove:Connect(frame, function(seconds: number)
		if next(view.cards) == nil then
			return
		end
		debug.profilebegin(NAME)
		waited += seconds
		if waited >= SIZES.LookSeconds then
			waited = 0
			for _, card in view.cards do
				card.refresh()
			end
		end
		debug.profileend()
	end)
end

-- Tells the player what a reward paid and why one was refused, whatever panel is open.
local function explain(view: View, trove: Packages.Trove)
	local controls = view.ctx.CollectionControls
	trove:Connect(controls.Claimed, function(biome: string, coins: number)
		Toast.show(string.format(TEXTS.Paid, Format.thousands(coins)), "good")
		if view.shows == "cards" and view.tab == biome then
			view.footer.burst()
		end
	end)
	trove:Connect(controls.SpeciesClaimed, function(species: string, coins: number)
		Toast.show(string.format(TEXTS.Paid, Format.thousands(coins)), "good")
		local card = view.cards[species]
		if card then
			card.celebrate()
		end
	end)
	trove:Connect(controls.Refused, function(code: string)
		Toast.show(Refusal.text("Collection", code), "bad")
	end)
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function CollectionPanel.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local windowProps: PanelWindow.Props =
		{ title = Copy.Panels.Index, header = "blue", icon = "Index", panel = PANEL }
	local window = PanelWindow.new(root, ctx, windowProps, trove)
	local view = buildView(window.body, ctx, trove)
	HudLayout.follow(parent, trove, function(compact: boolean)
		place(view, CollectionTabs.layoutFor(compact))
	end)
	local function update()
		refresh(view)
	end
	trove:Connect(ctx.CollectionControls.Changed, update)
	trove:Connect(ctx.BiomeControls.Changed, update)
	explain(view, trove)
	followWindow(view, window.instance, trove)
	followCreatures(view, trove)
	update()
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return CollectionPanel
