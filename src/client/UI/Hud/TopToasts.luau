--!strict
-- TopToasts: the toasts of the game, at the top center, where the offer of a Second Chance and the
-- hint of the tutorial also go. They live in the layer over the HUD and go under whichever shows, as
-- wide as the shop button leaves. On a phone there is no room under the offer, which goes lower
-- there: one toast shows at a time, over it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)
local ShopButton = require(script.Parent.ShopButton)

local TOAST = Theme.Sizes.Toast
local OFFER = "SecondChanceButton"
-- The pieces of the HUD the toasts go under, by name.
local PIECES = { OFFER, "TutorialHint" }
table.freeze(PIECES)

local TopToasts = {}

-- Where the toasts go in `layer` among `pieces`: how far from its top, and how many at once.
local function placeOf(layer: Instance, pieces: { GuiObject }): (number, number)
	local compact = HudLayout.isCompact(layer)
	local top, count = TOAST.Top, TOAST.Rows
	for _, piece in pieces do
		if piece.Visible and compact and piece.Name == OFFER then
			count = 1
		elseif piece.Visible and piece.AnchorPoint.Y == 0 then
			local bottom = piece.Position.Y.Offset + piece.Size.Y.Offset
			top = math.max(top, bottom + TOAST.Gap)
		end
	end
	return top, count
end

-- Builds the stack under `parent`, the root of its layer, clear of the pieces of `hud`, the root of
-- the HUD, which has the same size; returns its handle.
function TopToasts.build(parent: Instance, hud: Instance): ClientContext.ScreenHandle
	local trove = Trove.new()
	local toasts = Toast.new(parent, {})
	Layers.own(trove, toasts)
	local pieces: { GuiObject } = {}
	for _, name in PIECES do
		local piece = hud:FindFirstChild(name)
		if piece and piece:IsA("GuiObject") then
			table.insert(pieces, piece)
		end
	end
	local function place()
		local top, count = placeOf(parent, pieces)
		toasts.setPlace(ShopButton.widthBeside(parent, TOAST.Size.X), top, count)
	end
	for _, piece in pieces do
		trove:Connect(piece:GetPropertyChangedSignal("Visible"), place)
		trove:Connect(piece:GetPropertyChangedSignal("Position"), place)
	end
	HudLayout.follow(parent, trove, place)
	return table.freeze({
		instance = toasts.instance,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return TopToasts
