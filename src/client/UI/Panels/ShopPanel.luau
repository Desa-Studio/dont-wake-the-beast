--!strict
-- ShopPanel: the shop: the Speed ladder, the passes, the coins and the helpers, one row each with
-- what it does and what it costs (decision D85). A tap asks the server, which opens the prompt of
-- Roblox; nothing here is a purchase. It also tells the player, with the panel open or closed, what
-- they got and why a purchase was refused. The Second Chance has no row: it is offered in its window.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local ShopConfig = require(ReplicatedStorage.Shared.Config.Shop)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local ShopRules = require(ReplicatedStorage.Shared.Rules.ShopRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Theme = require(script.Parent.Parent.Theme)
local PanelWindow = require(script.Parent.PanelWindow)
local ShopRows = require(script.Parent.ShopRows)

type ClientContext = ClientContext.ClientContext

local NAME = "ShopPanel"
local TITLE = "Shop"
local PANEL: ClientContext.PanelName = "Shop"
local COINS_NOTE = "Coins reset when you rebirth."
local CONFIRMING_NOTE = "Roblox is checking. Hang on!"
-- The prompt of Roblox always shows the price.
local LATE_NOTE = "Tap Buy to see the price!"
-- What a purchase this client has no name for is called.
local UNKNOWN_NAME = "Your purchase"
-- What the panel sells, by group, from top to bottom.
type Group = { read name: string, read keys: { string } }
local GROUPS: { Group } = {
	{ name = "Speed", keys = { "SpeedX2", "SpeedX4", "SpeedX8", "SpeedX16" } },
	{ name = "Passes", keys = Shop.PassKeys :: { string } },
	{ name = "Coins", keys = { "CoinsSmall", "CoinsMedium", "CoinsLarge" } },
	{ name = "Helpers", keys = { "CalmRefill", "InstantRepair" } },
}
table.freeze(GROUPS)
-- What the player reads when the server refuses a purchase, by the code of the refusal; any other
-- code reads as FAILED. SILENT is the code of a window that closed: its button went with it.
local REFUSALS: { [string]: string } = {
	coming_soon = "Coming soon!",
	busy = "Finish your other purchase first.",
	needs_previous = "Get the step before it first.",
	already_owned = "You already have it!",
	cart_fine = "Your cart is fine.",
	calm_full = "Your Calm is already full.",
	not_ready = "Still loading. Try again.",
	rate_limited = "Slow down! Try again.",
	in_progress = "Slow down! Try again.",
}
table.freeze(REFUSALS)
local FAILED = "Something went wrong. Try again."
local SILENT = "no_window"

local ShopPanel = {}

-- The product or the pass `key`, or nil when this client does not have it.
local function itemOf(key: string): ShopConfig.Product?
	return ShopConfig.Products[key] or ShopConfig.Passes[key]
end

-- What the row of `key` offers: the first of these that holds.
local function offerOf(ctx: ClientContext, key: string): ShopRows.Offer
	local controls = ctx.ShopControls
	local view, step = controls.view(), ShopRules.stepOf(key)
	if not controls.isLoaded() then
		return { look = "off", text = "Loading…" }
	end
	if step and step <= view.step then
		return { look = "owned", text = "Owned", current = step == view.step }
	end
	if table.find(view.passes, key) then
		return { look = "owned", text = "Active" }
	end
	if view.pending and table.find(view.pending, key) then
		return { look = "confirming", text = "Confirming…", note = CONFIRMING_NOTE }
	end
	if not controls.isForSale(key) then
		return { look = "off", text = "Coming soon" }
	end
	-- They may own it already: no price until Roblox says.
	if view.unread and table.find(view.unread, key) then
		return { look = "off", text = "Loading…" }
	end
	if step and not ShopRules.canBuyStep(view.step, step) then
		return { look = "locked", text = `Get x{Treadmill.Ladder[step]} first` }
	end
	if controls.isAsking(key) then
		return { look = "off", text = "Opening…" }
	end
	local calls = step ~= nil
	if controls.isTest(key) then
		return { look = "test", text = "TEST", calls = calls }
	end
	local price = controls.priceOf(key)
	local text = if price then `{Theme.Shop.Robux} {Format.thousands(price)}` else "Buy"
	local note = if controls.isPriceLate(key) then LATE_NOTE else nil
	return { look = "sale", text = text, note = note, calls = calls }
end

-- What the player reads about something they paid for.
local function noticeText(notice: Shop.PurchaseNotice): string
	local item = itemOf(notice.key)
	local name = if item then item.DisplayName else UNKNOWN_NAME
	local coins = Format.thousands(notice.coins or 0)
	if notice.outcome == "coins" then
		return `Nothing to use it on, so you got {coins} coins!`
	elseif notice.outcome == "saved" then
		return "Second Chance saved for your next escape!"
	elseif notice.outcome == "rescued" then
		return "Saved! Your beast is asleep again."
	elseif notice.outcome == "waiting" then
		return `{name} is waiting! Get the step before it.`
	end
	return if notice.coins then `+{coins} coins!` else `{name} is yours!`
end

-- Tells the player what they got and why the server refused a purchase, whatever panel is open.
local function explain(ctx: ClientContext, trove: Packages.Trove)
	trove:Connect(ctx.NetClient.PurchaseNoticed, function(notice: Shop.PurchaseNotice)
		Toast.show(noticeText(notice), "good")
	end)
	trove:Connect(ctx.ShopControls.Refused, function(code: string)
		if code ~= SILENT then
			Toast.show(REFUSALS[code] or FAILED, "bad")
		end
	end)
end

-- What `refresh` writes again: the rows by key and the note of the helpers.
type View = { rows: { [string]: ShopRows.Handle }, setSaved: (text: string) -> () }

-- Builds every group with its rows in `list`.
local function buildList(list: Instance, ctx: ClientContext, trove: Packages.Trove): View
	local rows: { [string]: ShopRows.Handle } = {}
	local notes: { [string]: (text: string) -> () } = {}
	local order = 0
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
						ctx.ShopControls.buy(key)
					end,
				}, trove)
			end
		end
	end
	notes.Coins(COINS_NOTE)
	return { rows = rows, setSaved = notes.Helpers }
end

-- Writes every row for what the player has, what is for sale and what the pen makes now.
local function refresh(view: View, ctx: ClientContext)
	for key, row in view.rows do
		row.update(offerOf(ctx, key))
	end
	local uncollected = ctx.EconomyControls.uncollected()
	local rate = if uncollected then uncollected.rate else 0
	for _, pack in { "CoinsSmall", "CoinsMedium", "CoinsLarge" } :: { Shop.CoinPack } do
		local coins = ShopRules.packCoins(pack, rate, ctx.ProgressControls.rebirths())
		view.rows[pack].setEffect(`+{Format.thousands(coins)} coins`)
	end
	local saved = ctx.ShopControls.view().secondChances
	view.setSaved(if saved > 0 then `Second Chance saved: {saved}` else "")
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function ShopPanel.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local windowProps: PanelWindow.Props =
		{ title = TITLE, header = "purple", icon = "Shop", panel = PANEL }
	local window = PanelWindow.new(root, ctx, windowProps, trove)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, Theme.Panels.Gap)
	local view = buildList(PanelWindow.scroller(window.body, "Rows", layout), ctx, trove)
	local function update()
		refresh(view, ctx)
	end
	local controls = ctx.ShopControls
	trove:Connect(controls.Changed, update)
	trove:Connect(controls.PriceChanged, update)
	trove:Connect(controls.AskingChanged, update)
	trove:Connect(ctx.ProgressControls.RebirthsChanged, update)
	trove:Connect(ctx.PanelControls.Changed, update)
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
