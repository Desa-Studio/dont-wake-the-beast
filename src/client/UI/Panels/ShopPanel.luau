--!strict
-- ShopPanel: the shop: the Speed ladder, all of it in one row (decision D139), the passes, the coins
-- and the helpers, one row each with what it does and what it costs (decision D85). A tap asks the server, which opens the prompt of
-- Roblox; nothing here is a purchase. It also tells the player, with the panel open or closed, what
-- they got, that a pass started to work and why a purchase was refused. The Second Chance has no row:
-- it is offered in its window.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ShopConfig = require(ReplicatedStorage.Shared.Config.Shop)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local ShopRules = require(ReplicatedStorage.Shared.Rules.ShopRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Refusal = require(script.Parent.Parent.Refusal)
local Theme = require(script.Parent.Parent.Theme)
local PanelStates = require(script.Parent.PanelStates)
local PanelWindow = require(script.Parent.PanelWindow)
local ShopRows = require(script.Parent.ShopRows)
local SpeedRow = require(script.Parent.SpeedRow)

type ClientContext = ClientContext.ClientContext

local NAME = "ShopPanel"
local PANEL: ClientContext.PanelName = "Shop"
local TEXTS = Copy.Panels.Shop
-- The helper that is of no use without a cart.
local REPAIR: Shop.ProductKey = "InstantRepair"
-- The first group, whose one row sells the next step of the ladder.
local SPEED = "Speed"
-- The pass that says what it does with the coins of the player.
local DOUBLE: Shop.PassKey = "DoubleCoins"
-- What the panel sells under it, by group, from top to bottom.
type Group = { read name: string, read keys: { string } }
local GROUPS: { Group } = {
	{ name = "Passes", keys = Shop.PassKeys :: { string } },
	{ name = "Coins", keys = { "CoinsSmall", "CoinsMedium", "CoinsLarge" } },
	{ name = "Helpers", keys = { "CalmRefill", "InstantRepair" } },
}
table.freeze(GROUPS)
-- The code of a window that closed: its button went with it, so nobody reads why.
local SILENT = "no_window"

-- The steps of the Speed ladder that were paid and wait for the one before.
type PaidSteps = { [number]: true }

local ShopPanel = {}

-- The product or the pass `key`, or nil when this client does not have it.
local function itemOf(key: string): ShopConfig.Product?
	return ShopConfig.Products[key] or ShopConfig.Passes[key]
end

-- What the row of `key` offers a player the server already told about: the first of these that holds.
-- A step of the Speed ladder is always the next one.
local function offerOf(ctx: ClientContext, key: string): ShopRows.Offer
	local controls = ctx.ShopControls
	local view = controls.view()
	if table.find(view.passes, key) then
		return { look = "owned", text = TEXTS.Active }
	end
	if view.pending and table.find(view.pending, key) then
		return { look = "confirming", text = TEXTS.Confirming, note = TEXTS.ConfirmingNote }
	end
	if not controls.isForSale(key) then
		return { look = "off", text = TEXTS.Soon }
	end
	-- They may own it already: no price until Roblox says.
	if view.unread and table.find(view.unread, key) then
		return { look = "off", text = Copy.Panels.Loading }
	end
	if key == REPAIR and ctx.CartControls.view() == nil then
		return { look = "locked", text = TEXTS.NeedsCart }
	end
	local calls, isTest = ShopRules.stepOf(key) ~= nil, controls.isTest(key)
	if controls.isAsking(key) then
		return { look = if isTest then "test" else "sale", text = TEXTS.Opening, waiting = true }
	end
	if isTest then
		return { look = "test", text = TEXTS.Test, calls = calls }
	end
	local price = controls.priceOf(key)
	local text = if price then `{Theme.Shop.Robux} {Format.thousands(price)}` else TEXTS.Buy
	local note = if controls.isPriceLate(key) then TEXTS.LateNote else nil
	return { look = "sale", text = text, note = note, calls = calls }
end

-- What the row of the Speed ladder offers a player on `step`, and says under it when a later step is in
-- `paid`: it cannot arrive before the one on sale.
local function speedOfferOf(ctx: ClientContext, step: number, paid: PaidSteps): ShopRows.Offer
	local key = ShopRules.keyOf(step + 1)
	if key == nil then
		return { look = "owned", text = TEXTS.Max }
	end
	local offer = offerOf(ctx, key)
	for later = step + 2, #Treadmill.Ladder - 1 do
		if paid[later] then
			offer.note = string.format(TEXTS.StepPaid, ShopRules.speedMultiplier(later))
			break
		end
	end
	return offer
end

-- What the player reads about something they paid for.
local function noticeText(notice: Shop.PurchaseNotice): string
	local item = itemOf(notice.key)
	local name = if item then item.DisplayName else TEXTS.Unknown
	local coins = Format.thousands(notice.coins or 0)
	if notice.outcome == "coins" then
		return string.format(TEXTS.Unused, coins)
	elseif notice.outcome == "saved" then
		return TEXTS.Saved
	elseif notice.outcome == "rescued" then
		return TEXTS.Rescued
	elseif notice.outcome == "first" then
		return TEXTS.First
	elseif notice.outcome == "waiting" then
		return string.format(TEXTS.Waiting, name)
	end
	if notice.coins then
		return string.format(TEXTS.Paid, coins)
	end
	return TEXTS.Used[notice.key] or string.format(TEXTS.Got, name)
end

-- Tells the player of each pass that starts to work, but for those they came with: the first shop of
-- the server has them, or says that Roblox was not asked about them yet.
local function followPasses(ctx: ClientContext, trove: Packages.Trove)
	local controls = ctx.ShopControls
	local before: Shop.ShopView? = nil
	local function look()
		local last = before
		local now = if controls.isLoaded() then controls.view() else nil
		before = now
		if last == nil or now == nil then
			return
		end
		for _, key in now.passes do
			local wasKnown = last.unread == nil or table.find(last.unread, key) == nil
			local item = itemOf(key)
			if item and wasKnown and table.find(last.passes, key) == nil then
				Toast.show(string.format(TEXTS.PassOn, item.DisplayName), "good")
			end
		end
	end
	trove:Connect(controls.Changed, look)
	look()
end

-- Tells the player what they got and why the server refused a purchase, whatever panel is open.
local function explain(ctx: ClientContext, trove: Packages.Trove)
	trove:Connect(ctx.NetClient.PurchaseNoticed, function(notice: Shop.PurchaseNotice)
		Toast.show(noticeText(notice), "good")
	end)
	trove:Connect(ctx.ShopControls.Refused, function(code: string)
		if code ~= SILENT then
			Toast.show(Refusal.text("Shop", code), "bad")
		end
	end)
end

-- The rows by key, and by group what writes the note at the right of its ribbon.
type Rows = { [string]: ShopRows.Handle }
type Notes = { [string]: (text: string) -> () }

-- What `refresh` writes again: the rows, the notes that change and whether the shop came.
type View = {
	speed: SpeedRow.Handle,
	rows: Rows,
	setSpeedNote: (text: string) -> (),
	setSaved: (text: string) -> (),
	setLoaded: (isLoaded: boolean) -> (),
}

-- Builds every group with its rows in `list`.
local function buildList(
	list: Instance,
	ctx: ClientContext,
	trove: Packages.Trove
): (Rows, Notes, SpeedRow.Handle)
	local rows: Rows, notes: Notes = {}, {}
	-- One guard for every row: two presses this close are a double tap, also when the second one falls on
	-- the row beside the first.
	local buy = PanelWindow.once(ctx.deps.clock or os.clock, ctx.ShopControls.buy)
	notes[SPEED] = ShopRows.ribbon(list, SPEED, 1, trove)
	local speed = SpeedRow.new(list, 2, function()
		local key = ShopRules.keyOf(ctx.ShopControls.view().step + 1)
		if key then
			buy(key)
		end
	end, trove)
	local order = 2
	for _, group in GROUPS do
		order += 1
		notes[group.name] = ShopRows.ribbon(list, group.name, order, trove)
		for _, key in group.keys do
			local item = itemOf(key)
			-- A pass whose row Config/Shop does not have yet is not sold.
			if item then
				order += 1
				rows[key] = ShopRows.new(list, {
					key = key,
					name = item.DisplayName,
					effect = item.EffectText,
					loud = ShopConfig.Packs[key] ~= nil,
					icon = item.Icon,
					group = group.name,
					order = order,
					onBuy = function()
						buy(key)
					end,
				}, trove)
			end
		end
	end
	return rows, notes, speed
end

-- The groups with their rows, in the body of the window, and what waits for the shop in their place.
local function buildView(body: Frame, ctx: ClientContext, trove: Packages.Trove): View
	local content = Layers.frame("Content", body)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, Theme.Panels.Gap)
	local rows, notes, speed = buildList(PanelWindow.scroller(content, "Rows", layout), ctx, trove)
	notes.Coins(TEXTS.CoinsNote)
	return {
		speed = speed,
		rows = rows,
		setSpeedNote = notes[SPEED],
		setSaved = notes.Helpers,
		setLoaded = PanelStates.waiting(body, content, Theme.Shop.Waiting, trove),
	}
end

-- What the ribbon of the Speed says, the first one, which shows without scrolling: that nothing is for
-- sale yet or, from the first step on, what the player trains at.
local function speedNoteOf(shop: Shop.ShopView): string
	if #shop.forSale == 0 then
		return TEXTS.SoonNote
	end
	local factor = ShopRules.speedMultiplier(shop.step)
	return if shop.step > 0 then string.format(TEXTS.TrainsAt, factor) else ""
end

-- What the row of 2x Coins says it does, to who makes `rate` coins per second: that, and twice as much. The words
-- of its Config to who has it, or may have it, or has nothing in the pen.
local function doubleEffectOf(shop: Shop.ShopView, rate: number): string
	local isTheirs = table.find(shop.passes, DOUBLE)
		or (shop.pending and table.find(shop.pending, DOUBLE))
		or (shop.unread and table.find(shop.unread, DOUBLE))
	if isTheirs or rate <= 0 then
		return ShopConfig.Passes[DOUBLE].EffectText
	end
	local doubled = rate * ShopRules.coinsMultiplier(true, false)
	return string.format(TEXTS.Doubled, Format.perSecond(rate), Format.perSecond(doubled))
end

-- Writes every row for what the player has, what is for sale and what the pen makes now.
local function refresh(view: View, ctx: ClientContext, paid: PaidSteps)
	view.setLoaded(ctx.ShopControls.isLoaded())
	for key, row in view.rows do
		row.update(offerOf(ctx, key))
	end
	local uncollected = ctx.EconomyControls.uncollected()
	local rate = if uncollected then uncollected.rate else 0
	for _, pack in { "CoinsSmall", "CoinsMedium", "CoinsLarge" } :: { Shop.CoinPack } do
		local coins = ShopRules.packCoins(pack, rate, ctx.ProgressControls.rebirths())
		view.rows[pack].setEffect(string.format(TEXTS.Pack, Format.thousands(coins)))
	end
	local shop = ctx.ShopControls.view()
	view.rows[DOUBLE].setEffect(doubleEffectOf(shop, rate))
	view.speed.update(shop.step, speedOfferOf(ctx, shop.step, paid))
	view.setSpeedNote(speedNoteOf(shop))
	local saved = shop.secondChances
	view.setSaved(if saved > 0 then string.format(TEXTS.SavedNote, saved) else "")
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function ShopPanel.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local windowProps: PanelWindow.Props =
		{ title = TEXTS.Title, header = "purple", icon = "Shop", panel = PANEL }
	local view = buildView(PanelWindow.new(root, ctx, windowProps, trove).body, ctx, trove)
	local paid: PaidSteps = {}
	local function update()
		refresh(view, ctx, paid)
	end
	trove:Connect(ctx.NetClient.PurchaseNoticed, function(notice: Shop.PurchaseNotice)
		local step = ShopRules.stepOf(notice.key)
		if step and notice.outcome == "waiting" then
			paid[step] = true
			update()
		end
	end)
	local controls = ctx.ShopControls
	trove:Connect(controls.Changed, update)
	trove:Connect(controls.PriceChanged, update)
	trove:Connect(controls.AskingChanged, update)
	trove:Connect(ctx.ProgressControls.RebirthsChanged, update)
	trove:Connect(ctx.PanelControls.Changed, update)
	trove:Connect(ctx.CartControls.Changed, update)
	-- What the pen makes has no signal of its own, and EconomyControls reads the state after this
	-- handler: the row is written once it did.
	trove:Connect(ctx.ClientState.changed("uncollected"), function()
		task.defer(function()
			if root.Parent and ctx.PanelControls.current() == PANEL then
				update()
			end
		end)
	end)
	explain(ctx, trove)
	followPasses(ctx, trove)
	update()
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return ShopPanel
