--!strict
-- TopToasts: the toasts of the game, at the top center, under whatever hangs there: the Sleep bars, the
-- row of the cart, the hint of a barrier, that of the tutorial and the offer of a Second Chance. They
-- live in the layer over the HUD, as wide as the shop button leaves. On a phone, where the character is
-- right under them, as many show at once as end over the middle of the screen, and always the last one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)
local ShopButton = require(script.Parent.ShopButton)

local TOAST = Theme.Sizes.Toast
-- The pieces of the HUD the toasts go under when they hang from the top, by name.
local PIECES = { "SecondChanceButton", "TutorialHint", "BarrierHint" }
table.freeze(PIECES)

local TopToasts = {}

-- Where the toasts go in `layer`, under its bars and those of `pieces` that show: how far from its top,
-- and how many at once.
local function placeOf(
	ctx: ClientContext.ClientContext,
	layer: Instance,
	pieces: { GuiObject }
): (number, number)
	local compact = HudLayout.isCompact(layer)
	local top = math.max(TOAST.Top, HudLayout.underCart(ctx, compact))
	for _, piece in pieces do
		if piece.Visible and piece.AnchorPoint.Y == 0 then
			top = math.max(top, piece.Position.Y.Offset + piece.Size.Y.Offset + TOAST.Gap)
		end
	end
	if not compact then
		return top, TOAST.Rows
	end
	local room = HudLayout.sizeOf(layer).Y / 2 - top + TOAST.Gap
	return top, math.clamp(room // (TOAST.Size.Y + TOAST.Gap), 1, TOAST.Rows)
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
	local pieces: { GuiObject } = {}
	for _, name in PIECES do
		-- That of a barrier hangs from the left edge on a phone.
		local piece = hud:FindFirstChild(name, true)
		if piece and piece:IsA("GuiObject") then
			table.insert(pieces, piece)
		end
	end
	local function place()
		local top, count = placeOf(ctx, parent, pieces)
		toasts.setPlace(ShopButton.widthBeside(parent, TOAST.Size.X), top, count)
	end
	for _, piece in pieces do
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
