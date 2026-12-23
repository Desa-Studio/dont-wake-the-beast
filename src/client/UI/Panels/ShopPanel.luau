--!strict
-- ShopPanel: the shop: the Speed ladder, the passes, the coins and the helpers, one row each with
-- what it does and what it costs (decision D85). A tap asks the server, which opens the prompt of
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

type ClientContext = ClientContext.ClientContext

local NAME = "ShopPanel"
local PANEL: ClientContext.PanelName = "Shop"
local TEXTS = Copy.Panels.Shop
-- The helper that is of no use without a cart.
local REPAIR: Shop.ProductKey = "InstantRepair"
-- What the panel sells, by group, from top to bottom.
type Group = { read name: string, read keys: { string } }
local GROUPS: { Group } = {
	{ name = "Speed", keys = { "SpeedX2", "SpeedX4", "SpeedX8", "SpeedX16" } },
	{ name = "Passes", keys = Shop.PassKeys :: { string } },
	{ name = "Coins", keys = { "CoinsSmall", "CoinsMedium", "CoinsLarge" } },
	{ name = "Helpers", keys = { "CalmRefill", "InstantRepair" } },
}
table.freeze(GROUPS)
-- The code of a window that closed: its button went with it, so nobody reads why.
local SILENT = "no_window"

local ShopPanel = {}

-- The product or the pass `key`, or nil when this client does not have it.
local function itemOf(key: string): ShopConfig.Product?
	return ShopConfig.Products[key] or ShopConfig.Passes[key]
end

-- What the row of `key` offers a player the server already told about: the first of these that holds.
local function offerOf(ctx: ClientContext, key: string): ShopRows.Offer
	local controls = ctx.ShopControls
	local view, step = controls.view(), ShopRules.stepOf(key)
	if step and step <= view.step then
		return { look = "owned", text = TEXTS.Owned, current = step == view.step }
	end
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
	if step and not ShopRules.canBuyStep(view.step, step) then
		return { look = "locked", text = string.format(TEXTS.StepFirst, Treadmill.Ladder[step]) }
	end
	if key == REPAIR and ctx.CartControls.view() == nil then
		return { look = "locked", text = TEXTS.NeedsCart }
	end
	local calls, isTest = step ~= nil, controls.isTest(key)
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
	rows: Rows,
	setSoon: (text: string) -> (),
	setSaved: (text: string) -> (),
	setLoaded: (isLoaded: boolean) -> (),
}

-- Builds every group with its rows in `list`.
local function buildList(list: Instance, ctx: ClientContext, trove: Packages.Trove): (Rows, Notes)
	local rows: Rows, notes: Notes = {}, {}
	local order = 0
	-- One guard for every row: with a keyboard the focus leaves the row that waits, so the second press
	-- of a double tap falls on another one.
	local buy = PanelWindow.once(ctx.deps.clock or os.clock, ctx.ShopControls.buy)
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
	return rows, notes
end

-- The groups with their rows, in the body of the window, and what waits for the shop in their place.
local function buildView(body: Frame, ctx: ClientContext, trove: Packages.Trove): View
	local content = Layers.frame("Content", body)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, Theme.Panels.Gap)
	local rows, notes = buildList(PanelWindow.scroller(content, "Rows", layout), ctx, trove)
	notes.Coins(TEXTS.CoinsNote)
	return {
		rows = rows,
		-- The first ribbon, which shows without scrolling.
		setSoon = notes.Speed,
		setSaved = notes.Helpers,
		setLoaded = PanelStates.waiting(body, content, Theme.Shop.Waiting, trove),
	}
end

-- Writes every row for what the player has, what is for sale and what the pen makes now.
local function refresh(view: View, ctx: ClientContext)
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
	view.setSoon(if #shop.forSale == 0 then TEXTS.SoonNote else "")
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
	local function update()
		refresh(view, ctx)
	end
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
