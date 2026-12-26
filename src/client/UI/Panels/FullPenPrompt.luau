--!strict
-- FullPenPrompt: the choice of who arrives at a full pen: more room, for who has the coins for it (PenRoom), or what to
-- sell: the beasts of the pen and the one that arrives, tagged New, each on a card with what selling it pays
-- (PenShelf), from the one that makes the least. It
-- opens while the beast waits (PanelControls) and choosing one asks the server to make room. As in the
-- pen, a sale needs a second press within ConfirmSeconds: a slip here would sell a Legendary. One the
-- server refuses leaves the prompt open, to try again.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local PanelWindow = require(script.Parent.PanelWindow)
local PenRoom = require(script.Parent.PenRoom)
local PenShelf = require(script.Parent.PenShelf)

type ClientContext = ClientContext.ClientContext
type PenEntry = Economy.PenEntry

local NAME = "FullPenPrompt"
local PANEL: ClientContext.PanelName = "FullPen"
local TEXTS = Copy.Panels.FullPen
local MESSAGE = ThemeWindows.Message

local FullPenPrompt = {}

-- What tells `entry` from a beast of another kind, in the key below.
local function kindOf(entry: PenEntry): string
	local isAsleep = entry.wakesAt ~= nil
	return `{entry.species}:{entry.mutation or ""}:{entry.size or ""}:{isAsleep}`
end

-- A key that changes when the beasts to choose from do.
local function keyOf(arriving: PenEntry?, pen: { PenEntry }): string
	local parts = {}
	for _, entry in pen do
		table.insert(parts, kindOf(entry))
	end
	local first = if arriving then kindOf(arriving) else "none"
	return `{first}|{table.concat(parts, ",")}`
end

-- The message over the shelf of the beasts to choose from, in `body`.
local function buildBody(body: Frame, ctx: ClientContext, trove: Packages.Trove): PenShelf.Handle
	local message = Label.new(body, { text = "", size = "body" })
	Layers.own(trove, message)
	message.instance.Position = UDim2.fromOffset(0, ThemeWindows.Shelf.Gap / 2)
	local area = Layers.frame("ChoicesArea", body)
	area.Position = UDim2.fromOffset(0, MESSAGE)
	area.Size = UDim2.new(1, 0, 1, -MESSAGE)
	local shelf = PenShelf.new(area, ctx, {
		panel = PANEL,
		name = "Choice",
		waitKey = "resolve",
		-- The prompt closes with the answer, or stays to try again.
		graceSeconds = 0,
		leastFirst = true,
		sell = function(index: number, entry: PenEntry)
			ctx.EconomyControls.resolveFullPen(index, entry)
		end,
	}, trove)
	local function say()
		message.setText(if PenRoom.canBuy(ctx) then TEXTS.Grow else TEXTS.Message)
	end
	PenRoom.follow(shelf.shelf, ctx, PANEL, say, trove)
	say()
	return shelf
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function FullPenPrompt.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local windowProps: PanelWindow.Props =
		{ title = TEXTS.Title, header = "gold", icon = "Paw", panel = PANEL }
	local window = PanelWindow.new(root, ctx, windowProps, trove)
	local shelf = buildBody(window.body, ctx, trove)
	local economy = ctx.EconomyControls
	local shownKey: string? = nil
	local function refresh()
		local arriving, pen = economy.fullPen(), economy.pen()
		local key = keyOf(arriving, pen)
		if key ~= shownKey then
			shownKey = key
			shelf.show(arriving, if arriving then pen else {})
		end
	end
	trove:Connect(economy.FullPenChanged, refresh)
	trove:Connect(economy.PenChanged, refresh)
	refresh()
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return FullPenPrompt
