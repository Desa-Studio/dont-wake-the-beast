--!strict
-- TopToasts: where the toasts of the game go: at the top center, under whatever hangs there and is no
-- sentence: the Sleep bars, the row of the cart, the hint of a barrier and the offer of a Second Chance.
-- They live in the layer over the HUD, as wide as the buttons leave. On a phone whose top is taken they go
-- at the bottom center or, with the offer there, at the left of the Calm button and under the tiles.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)

local TOAST = Theme.Sizes.Toast
-- The pieces of the HUD the toasts go under when they hang from the top, by name.
local PIECES = { "SecondChanceButton", "BarrierHint" }
table.freeze(PIECES)

-- The one they go over or beside on a phone.
local CALM = "CalmButton"

-- The pieces of the HUD that show where the toasts go: those they go under and the Calm button.
type Hud = { read root: Instance, read pieces: { GuiObject }, read calm: GuiObject? }

local TopToasts = {}

-- Where a toast goes in a layer: how wide it is, how far from its top and how far left of its middle.
type Place = { read width: number, read top: number, read shift: number }

-- The place on `layer`, a phone, of a toast `width` wide that would start `top` from its top, clear of
-- `calm`, which is at the right of the middle.
local function besideCalm(layer: Instance, calm: GuiObject, width: number, top: number): Place
	local size = HudLayout.sizeOf(layer)
	-- Its root hangs from the bottom right corner and has its bar too.
	local corner = size
		+ Vector2.new(calm.Position.X.Offset, calm.Position.Y.Offset)
		- Vector2.new(calm.Size.X.Offset, calm.Size.Y.Offset)
	if corner.Y - top >= TOAST.Size.Y + TOAST.Gap then
		return { width = width, top = top, shift = 0 }
	end
	local shift = math.max((size.X + width) / 2 + TOAST.Gap - corner.X, 0)
	return { width = width, top = math.max(top, HudLayout.underTiles()), shift = shift }
end

-- Where a toast goes in `layer`, under its bars and those of `hud` that show.
local function placeOf(ctx: ClientContext.ClientContext, layer: Instance, hud: Hud): Place
	local width = HudLayout.widthBeside(layer, TOAST.Size.X)
	local compact = HudLayout.isCompact(layer)
	local top = math.max(TOAST.Top, HudLayout.underCart(ctx, compact))
	for _, piece in hud.pieces do
		if piece.Visible and piece.AnchorPoint.Y == 0 then
			top = math.max(top, piece.Position.Y.Offset + piece.Size.Y.Offset + TOAST.Gap)
		end
	end
	if HudLayout.goesLow(layer, top, TOAST.Size.Y) and not HudLayout.offerShows(hud.root) then
		local bottom = HudLayout.sizeOf(layer).Y - Theme.Hud.Speech.Bottom - TOAST.Size.Y
		return { width = width, top = bottom, shift = 0 }
	end
	if compact and hud.calm then
		return besideCalm(layer, hud.calm, width, top)
	end
	return { width = width, top = top, shift = 0 }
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
	return {
		root = root,
		pieces = pieces,
		calm = if calm and calm:IsA("GuiObject") then calm else nil,
	}
end

-- Builds the place of the toasts under `parent`, the root of its layer, clear of the pieces of `hud`, the root of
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
		toasts.setPlace(at.width, at.top, at.shift)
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
