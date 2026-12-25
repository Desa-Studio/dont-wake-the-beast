--!strict
-- PenPanel: the window of the player's pen: a shelf with a large card per beast, each with the button that
-- sells it, the one that has it follow the player and that of the Dream Bed (PenShelf), how full the pen is on the header and, at the end of the shelf, the places that the
-- next level of the Pen upgrade opens. An empty pen sends the player out to catch, after the arrow of
-- TutorialView.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Window = require(script.Parent.Parent.Primitives.Window)
local Theme = require(script.Parent.Parent.Theme)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local PanelCards = require(script.Parent.PanelCards)
local PanelMoves = require(script.Parent.PanelMoves)
local PanelStates = require(script.Parent.PanelStates)
local PanelWindow = require(script.Parent.PanelWindow)
local PenCard = require(script.Parent.PenCard)
local PenShelf = require(script.Parent.PenShelf)

type ClientContext = ClientContext.ClientContext

local NAME = "PenPanel"
local PANEL: ClientContext.PanelName = "Pen"
local BEAST_ICON = "Paw"
local TEXTS = Copy.Panels.Pen
local COUNT = ThemeWindows.Count
local BODY = Theme.Sizes.Text.body.Height

local PenPanel = {}

-- How full the pen is, on a pill in the header of `window`, at the left of its X. Returns what writes it
-- and what makes it shine.
local function buildCount(window: Window.Handle, trove: Packages.Trove): (Label.Handle, () -> ())
	local header = assert(window.closeButton.instance.Parent, "PenPanel: the window has no header")
	local pill = PanelCards.pill(header, "Count")
	pill.AnchorPoint = Vector2.new(1, 0.5)
	pill.Position = UDim2.new(1, -COUNT.Right, 0.5, 0)
	pill.Size = UDim2.fromOffset(COUNT.Size.X, COUNT.Size.Y)
	local icon = Icon.new(pill, { name = BEAST_ICON, size = COUNT.Icon })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = Vector2.new(0, 0.5)
	icon.instance.Position = UDim2.fromScale(0, 0.5)
	icon.instance.Rotation = Theme.Sizes.WindowIcon.Tilt
	local count = Label.new(pill, { text = "", size = "body" })
	Layers.own(trove, count)
	count.instance.AnchorPoint = Vector2.new(0, 0.5)
	count.instance.Position = UDim2.new(0, COUNT.Icon, 0.5, 0)
	count.instance.Size = UDim2.new(1, -COUNT.Icon - 4, 0, BODY)
	return count, PanelMoves.celebration(pill, { icon.instance }, trove)
end

-- Returns the function that shows at the end of `shelf` the places that the next level of the Pen upgrade
-- opens, if there is one and the levels have come, owned by `trove`.
local function lockedPlaces(
	shelf: ScrollingFrame,
	ctx: ClientContext,
	trove: Packages.Trove
): () -> ()
	local economy, visit, shown = ctx.EconomyControls, trove:Extend(), nil :: number?
	return function()
		local level = economy.upgrades().Pen
		local hasNext = economy.isLoaded("upgrades") and UpgradeRules.price("Pen", level) ~= nil
		local target = if hasNext then level + 1 else nil
		if target == shown then
			return
		end
		shown = target
		visit:Clean()
		if target then
			PenCard.locked(shelf, target, function()
				ctx.PanelControls.open("Upgrades")
			end, visit)
		end
	end
end

-- The shelf in `content`, which asks EconomyControls for the sales, owned by `trove`.
local function buildShelf(
	content: Frame,
	ctx: ClientContext,
	trove: Packages.Trove
): PenShelf.Handle
	return PenShelf.new(content, ctx, {
		panel = PANEL,
		name = "Beast",
		waitKey = "sell",
		graceSeconds = 1,
		follows = true,
		dreams = true,
		sell = function(index: number, entry: Economy.PenEntry)
			ctx.EconomyControls.sell(index, entry)
		end,
	}, trove)
end

-- What an empty pen says, over `content`: its button closes the window and leads to a beast.
local function buildEmpty(content: Frame, ctx: ClientContext, trove: Packages.Trove): Frame
	return PanelStates.poster(content, {
		name = "EmptyPen",
		icon = BEAST_ICON,
		text = TEXTS.Empty,
		button = {
			name = "GoButton",
			text = TEXTS.Go,
			onActivated = function()
				ctx.PanelControls.close()
				ctx.TutorialView.leadToBeast()
			end,
		},
	}, trove)
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function PenPanel.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local windowProps: PanelWindow.Props =
		{ title = TEXTS.Title, header = "green", icon = BEAST_ICON, panel = PANEL }
	local window = PanelWindow.new(root, ctx, windowProps, trove)
	local content = Layers.frame("Content", window.body)
	local count, shine = buildCount(window, trove)
	local shelf = buildShelf(content, ctx, trove)
	local empty = buildEmpty(content, ctx, trove)
	local economy = ctx.EconomyControls
	local setLoaded = PanelStates.waiting(window.body, content, ThemeWindows.Beast.Waiting, trove)
	local refreshLocked = lockedPlaces(shelf.shelf, ctx, trove)
	local held = 0
	local function refresh()
		local pen = economy.pen()
		local isLoaded = economy.isLoaded("pen")
		setLoaded(isLoaded)
		shelf.show(nil, pen)
		empty.Visible, shelf.shelf.Visible = #pen == 0, #pen > 0
		local capacity = Format.thousands(economy.penCapacity())
		-- A beast that left was sold: there is room for another one.
		if #pen < held and ctx.PanelControls.current() == PANEL then
			shine()
		end
		held = #pen
		count.setText(if isLoaded then `{Format.thousands(#pen)}/{capacity}` else "")
	end
	trove:Connect(economy.PenChanged, refresh)
	trove:Connect(economy.UpgradesChanged, refreshLocked)
	refresh()
	refreshLocked()
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return PenPanel
