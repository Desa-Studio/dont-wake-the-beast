--!strict
-- TopToasts: the toasts of the game, at the top center, under whatever hangs there: the Sleep bars, the
-- row of the cart, the hint of a barrier, that of the tutorial and the offer of a Second Chance. They
-- live in the layer over the HUD, as wide as the shop button leaves. On a phone, where the character is
-- right under them, as many show at once as end over the middle of the screen and over the Calm button;
-- the last one always does, at the left of that button when it is lower.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)
local PanelButtons = require(script.Parent.PanelButtons)
local ShopButton = require(script.Parent.ShopButton)

local TOAST = Theme.Sizes.Toast
-- The pieces of the HUD the toasts go under when they hang from the top, by name.
local PIECES = { "SecondChanceButton", "TutorialHint", "BarrierHint" }
table.freeze(PIECES)

-- The one they go over or beside on a phone.
local CALM = "CalmButton"
-- From the top of a toast to that of the next one.
local STEP = TOAST.Size.Y + TOAST.Gap

-- The pieces of the HUD that show where the toasts go: those they go under and the Calm button.
type Hud = { read pieces: { GuiObject }, read calm: GuiObject? }

local TopToasts = {}

-- Where the toasts go in a layer: how wide they are, how far from its top, how many at once and how far
-- left of its middle.
type Place = { read width: number, read top: number, read count: number, read shift: number }

-- The place on `layer`, a phone, of toasts `width` wide that start `top` from its top, clear of `calm`,
-- which is at the right of the middle: as many as end over it or, when none does, between it and the
-- buttons of the panels.
local function besideCalm(layer: Instance, calm: GuiObject?, width: number, top: number): Place
	local size = HudLayout.sizeOf(layer)
	local count = math.clamp((size.Y / 2 - top + TOAST.Gap) // STEP, 1, TOAST.Rows)
	if calm == nil then
		return { width = width, top = top, count = count, shift = 0 }
	end
	-- Its root hangs from the bottom right corner and has its bar too.
	local corner = size
		+ Vector2.new(calm.Position.X.Offset, calm.Position.Y.Offset)
		- Vector2.new(calm.Size.X.Offset, calm.Size.Y.Offset)
	local over = (corner.Y - top) // STEP
	if over >= 1 then
		return { width = width, top = top, count = math.min(count, over), shift = 0 }
	end
	local stop = corner.X - TOAST.Gap
	local fitting = math.min(width, stop - PanelButtons.right(true))
	local shift = math.max((size.X + fitting) / 2 - stop, 0)
	return { width = fitting, top = top, count = count, shift = shift }
end

-- Where the toasts go in `layer`, under its bars and those of `hud` that show.
local function placeOf(ctx: ClientContext.ClientContext, layer: Instance, hud: Hud): Place
	local width = ShopButton.widthBeside(layer, TOAST.Size.X)
	local compact = HudLayout.isCompact(layer)
	local top = math.max(TOAST.Top, HudLayout.underCart(ctx, compact))
	for _, piece in hud.pieces do
		if piece.Visible and piece.AnchorPoint.Y == 0 then
			top = math.max(top, piece.Position.Y.Offset + piece.Size.Y.Offset + TOAST.Gap)
		end
	end
	if compact then
		return besideCalm(layer, hud.calm, width, top)
	end
	return { width = width, top = top, count = TOAST.Rows, shift = 0 }
end

-- What the toasts stay clear of under `root`, the root of the HUD.
local function piecesOf(root: Instance): Hud
	local pieces: { GuiObject } = {}
	for _, name in PIECES do
		-- That of a barrier hangs from the left edge on a phone.
		local piece = root:FindFirstChild(name, true)
		if piece and piece:IsA("GuiObject") then
			table.insert(pieces, piece)
		end
	end
	local calm = root:FindFirstChild(CALM, true)
	return { pieces = pieces, calm = if calm and calm:IsA("GuiObject") then calm else nil }
end

-- Builds the stack under `parent`, the root of its layer, clear of the pieces of `hud`, the root of
-- the HUD, which has the same size; returns its handle.
function TopToasts.build(
	parent: Instance,
	hud: Instance,
	ctx: ClientContext.ClientContext
): ClientContext.ScreenHandle
	local trove = Trove.new()
	local toasts = Toast.new(parent, {})
	Layers.own(trove, toasts)
	local pieces = piecesOf(hud)
	local function place()
		local at = placeOf(ctx, parent, pieces)
		toasts.setPlace(at.width, at.top, at.count, at.shift)
	end
	if pieces.calm then
		trove:Connect(pieces.calm:GetPropertyChangedSignal("Position"), place)
	end
	for _, piece in pieces.pieces do
		trove:Connect(piece:GetPropertyChangedSignal("Visible"), place)
		trove:Connect(piece:GetPropertyChangedSignal("Position"), place)
		trove:Connect(piece:GetPropertyChangedSignal("AnchorPoint"), place)
	end
	trove:Connect(ctx.TripControls.CargoChanged, place)
	trove:Connect(ctx.CartControls.Changed, place)
	HudLayout.follow(parent, trove, place)
	return table.freeze({
		instance = toasts.instance,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return TopToasts
