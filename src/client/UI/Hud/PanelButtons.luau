--!strict
-- PanelButtons: the three buttons that show but on a trip (Hud/HandsFull): the shop, the index and the
-- menu, small; a player in the tutorial or, on a phone, with the goal folded beside it (Hud/Moment.folds) has only
-- the menu, which opens the other two. With the rest (decision D05 of spec 005: the pen, the upgrades, the rebirth and the biomes have a stand in the
-- world). A column at the left edge under Roblox's top bar or, on a phone, a row of tiles at the top,
-- out of the reach of the thumb, with the index last: it gives its place up (Hud/ThirdSeat). The economy, the progress, the cart and the biomes belong to them, so
-- they also tell the player why the server refused a sale, a purchase, a drink, the treadmill, a
-- rebirth, the cart or a biome, as a bad toast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Button = require(script.Parent.Parent.Primitives.Button)
local KeyHint = require(script.Parent.Parent.Primitives.KeyHint)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Refusal = require(script.Parent.Parent.Refusal)
local Theme = require(script.Parent.Parent.Theme)
local ChatRoom = require(script.Parent.ChatRoom)
local HandsFull = require(script.Parent.HandsFull)
local HudLayout = require(script.Parent.HudLayout)
local Moment = require(script.Parent.Moment)
local IndexNews = require(script.Parent.IndexNews)
local PanelMarks = require(script.Parent.PanelMarks)
local ShopCall = require(script.Parent.ShopCall)
local ThirdSeat = require(script.Parent.ThirdSeat)

type ClientContext = ClientContext.ClientContext

local NAME = "PanelButtons"
local PLACE = Theme.Hud.Buttons

-- Each button, in the order it shows: its name, label, icon, theme, the panel it opens and the panels
-- whose marks it shows.
type Spec = {
	read name: string,
	read text: string,
	read icon: string,
	read theme: string,
	read panel: ClientContext.PanelName,
	read marks: { ClientContext.PanelName },
}

local MENU: ClientContext.PanelName = "More"
-- The last one of the row of a phone.
local LAST: ClientContext.PanelName = "Index"
local BUTTONS: { Spec } = {
	{
		name = "OpenShop",
		text = Copy.Hud.Panels.Shop,
		icon = "Shop",
		theme = "robux",
		panel = "Shop",
		marks = { "Shop" },
	},
	{
		name = "IndexButton",
		text = Copy.Panels.Index,
		icon = "Index",
		theme = "blue",
		panel = "Index",
		marks = { "Index" },
	},
	{
		name = "MoreButton",
		text = Copy.Panels.More,
		icon = "More",
		theme = "yellow",
		panel = MENU,
		marks = { "Pen", "Upgrades", "Rebirth", "Biomes", "Codes", "Settings" },
	},
}
table.freeze(BUTTONS)

-- One button on the screen: its holder, which pulses, so that the button keeps its own scale for the
-- hover and the press.
type Placed = {
	read holder: Frame,
	read button: Button.Handle,
	read panel: ClientContext.PanelName,
	read speakFor: (panels: { ClientContext.PanelName }) -> (),
}

local PanelButtons = {}

-- Shows or hides the mark that says `panel` has something new, on its button or, if it is inside, on the
-- menu.
PanelButtons.setMark = PanelMarks.set

-- Puts the buttons in a column, or in a row of tiles on a phone; only the menu when it goes `alone`.
local function arrange(root: Frame, placed: { Placed }, compact: boolean, alone: boolean)
	local at = Vector2.zero
	local order = {}
	for _, one in placed do
		if not alone or one.panel == MENU then
			table.insert(order, one)
		end
	end
	if compact then
		table.sort(order, function(a: Placed, b: Placed): boolean
			return a.panel ~= LAST and b.panel == LAST
		end)
	end
	for _, one in order do
		local tile: Button.TileShape? = nil
		if compact then
			tile = if one.panel == MENU then PLACE.Menu else PLACE.Tile
		end
		local size = if tile then tile.Size else PLACE.Size
		one.button.setTile(tile ~= nil, tile)
		one.button.instance.Size = UDim2.fromScale(1, 1)
		one.holder.Size = UDim2.fromOffset(size.X, size.Y)
		one.holder.Position = UDim2.fromOffset(at.X + size.X / 2, at.Y + size.Y / 2)
		at += if compact
			then Vector2.new(size.X + PLACE.Gap, 0)
			else Vector2.new(0, size.Y + PLACE.Gap)
	end
	root.Size = if compact
		then UDim2.fromOffset(at.X - PLACE.Gap, PLACE.Tile.Size.Y)
		else UDim2.fromOffset(PLACE.Size.X, at.Y - PLACE.Gap)
end

-- Whether only the menu serves on `layer` now: in the tutorial, which needs neither the shop nor the index, and
-- beside the goal folded on a phone.
local function isAlone(ctx: ClientContext, layer: Instance): boolean
	return ctx.ClientState.get("tutorial") ~= nil or Moment.folds(ctx, layer)
end

-- The button of `spec` in `root`, in a holder with a scale of its own.
local function buildButton(
	root: Frame,
	spec: Spec,
	ctx: ClientContext,
	trove: Packages.Trove
): (Placed, UIScale)
	local holder = Layers.frame(`{spec.name}Holder`, root)
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local button = Button.new(holder, {
		text = spec.text,
		theme = spec.theme,
		style = "Small",
		icon = spec.icon,
		onActivated = function()
			ctx.PanelControls.open(spec.panel)
		end,
	})
	Layers.own(trove, button)
	button.instance.Name = spec.name
	local speakFor = PanelMarks.attach(button.instance, spec.marks, trove)
	return { holder = holder, button = button, panel = spec.panel, speakFor = speakFor }, scale
end

-- Has `menu` say the button of the gamepad that enters it while it is the only one there: the first of them,
-- which says it the rest of the time, does not show then. Returns how to tell it whether it is.
local function followEntry(
	menu: GuiObject,
	ctx: ClientContext,
	trove: Packages.Trove
): (only: boolean) -> ()
	local badge = trove:Extend()
	local only, says = false, false
	local function look()
		local should = only and ctx.Input.device() == "Gamepad"
		if should == says then
			return
		end
		says = should
		badge:Clean()
		if should then
			Layers.own(badge, KeyHint.new(menu, ctx, "Menu"))
		end
	end
	trove:Connect(ctx.Input.DeviceChanged, look)
	return function(now: boolean)
		only = now
		look()
	end
end

-- Has the menu of `placed` wear the marks of the buttons that are not there too, but in the tutorial, which has
-- its own guide.
local function followMarks(placed: { Placed }, ctx: ClientContext)
	local isLearning = ctx.ClientState.get("tutorial") ~= nil
	for index, one in placed do
		if one.panel ~= MENU then
			continue
		end
		local marks = table.clone(BUTTONS[index].marks)
		for _, other in placed do
			if not other.holder.Visible and not isLearning then
				table.insert(marks, other.panel)
			end
		end
		one.speakFor(marks)
	end
end

-- Tells the player why the server refused what these panels and the cart ask for, and that a biome
-- they bought is open.
local function explainRefusals(ctx: ClientContext, trove: Packages.Trove)
	-- `group` is the one of Copy.Refusals: every refusal says something, or a button would go back in
	-- silence.
	local function follow(refused: Packages.Signal<string>, group: string)
		trove:Connect(refused, function(code: string)
			Toast.show(Refusal.text(group, code), "bad")
		end)
	end
	follow(ctx.EconomyControls.Refused, "Economy")
	follow(ctx.ProgressControls.Refused, "Progress")
	follow(ctx.CartControls.Refused, "Cart")
	follow(ctx.BiomeControls.Refused, "Biomes")
	follow(ctx.CompanionControls.Refused, "Companion")
	trove:Connect(ctx.BiomeControls.Bought, function(biome: string)
		Toast.show(string.format(Copy.Hud.BiomeOpen, biome), "good")
	end)
end

-- Calls `look` when what serves the player may be another: with the line, which folds as soon as the goal changes.
local function followMoment(ctx: ClientContext, trove: Packages.Trove, look: () -> ())
	Moment.follow(ctx, trove, look)
	trove:Connect(ctx.GoalControls.Changed, look)
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function PanelButtons.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.Position = UDim2.fromOffset(PLACE.Margin, PLACE.Margin)
	local placed: { Placed } = {}
	for index, spec in BUTTONS do
		local one, scale = buildButton(root, spec, ctx, trove)
		if spec.panel == "Shop" then
			ShopCall.follow(scale, ctx, trove)
		end
		-- The gamepad has no button for each panel: it enters the menu at the first of them.
		local other: ClientContext.InterfaceAction? = if index == 1 then "Menu" else nil
		Layers.own(trove, KeyHint.new(one.button.instance, ctx, spec.panel, other))
		table.insert(placed, one)
	end
	explainRefusals(ctx, trove)
	IndexNews.follow(ctx, trove)
	local alone = false
	-- Reason: the menu is the last of BUTTONS.
	local tellEntry = followEntry(placed[#placed].button.instance, ctx, trove)
	local function seat()
		local gives = HudLayout.isCompact(parent) and ThirdSeat.isTaken()
		for _, one in placed do
			one.holder.Visible = one.panel == MENU or not (alone or (one.panel == LAST and gives))
		end
		followMarks(placed, ctx)
	end
	local function place()
		alone = isAlone(ctx, parent)
		tellEntry(alone)
		arrange(root, placed, HudLayout.isCompact(parent), alone)
		seat()
	end
	HudLayout.follow(parent, trove, place)
	trove:Connect(ctx.ClientState.changed("tutorial"), place)
	followMoment(ctx, trove, function()
		if isAlone(ctx, parent) ~= alone then
			place()
		end
	end)
	HandsFull.hide(root, ctx, trove)
	ThirdSeat.follow(trove, seat)
	root.Parent = ChatRoom.holder(parent, trove)
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return PanelButtons
