--!strict
-- GoalTile: what the player should do next, folded beside the menu of a phone out in a biome (spec 011, AA) or training on (012, BM): the
-- picture of the goal over how far they are. A press says the goal whole and leads there. Hud/GoalLine says when.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Button = require(script.Parent.Parent.Primitives.Button)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Theme = require(script.Parent.Parent.Theme)
local ChatRoom = require(script.Parent.ChatRoom)
local GoalFace = require(script.Parent.GoalFace)

type Face = GoalFace.Face

export type Handle = {
	-- Shows the tile of a goal, or takes it away with nil.
	read set: (face: Face?) -> (),
}

local NAME = "GoalTile"
local TEXTS = Copy.Goals
local PLACE = Theme.Hud.Buttons
local TIMING = Theme.Motion
-- A count to more than this goes as a share: its digits would not fit.
local MOST_COUNTED = 99

local GoalTile = {}

-- What the tile says of `face`: a count, a share or, with nothing to count, its short word.
local function wordOf(face: Face): string
	local counts = face.counts
	if counts == nil then
		return face.short
	elseif counts.need <= MOST_COUNTED then
		return string.format(TEXTS.Progress, `{math.floor(counts.have)}`, `{counts.need}`)
	end
	return string.format(TEXTS.Share, math.floor(counts.have / counts.need * 100))
end

-- The place of the tile on `layer`, at the right of the menu, hidden, and what pops it in.
local function buildRoot(layer: Instance, trove: Packages.Trove): (Frame, UIScale)
	local size = PLACE.Tile.Size
	-- The chat of a phone takes that corner.
	local root = Layers.frame(NAME, ChatRoom.holder(layer, trove))
	root.Visible = false
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromOffset(
		PLACE.Margin + PLACE.Menu.Size.X + PLACE.Gap + size.X / 2,
		PLACE.Margin + size.Y / 2
	)
	root.Size = UDim2.fromOffset(size.X, size.Y)
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Parent = root
	return root, pop
end

-- Builds the tile on `layer`, the root of the HUD, hidden.
function GoalTile.new(layer: Instance, trove: Packages.Trove): Handle
	local root, pop = buildRoot(layer, trove)
	local popIn: Tween = trove:Add(TweenService:Create(pop, TIMING.ToastIn, { Scale = 1 }))
	local shown: Face? = nil
	local button = Button.new(root, {
		text = "",
		theme = "blue",
		style = "Small",
		icon = "Paw",
		onActivated = function()
			local face = shown
			if face then
				Toast.show(face.text, "good")
				face.press()
			end
		end,
	})
	Layers.own(trove, button)
	button.instance.Name = `{NAME}Button`
	button.setTile(true, PLACE.Tile)
	button.instance.Size = UDim2.fromScale(1, 1)
	return table.freeze({
		set = function(face: Face?)
			local before = shown
			shown = face
			root.Visible = face ~= nil
			if face == nil then
				return
			end
			if before == nil or before.key ~= face.key then
				button.setTheme(face.theme)
				button.setIcon(face.icon)
				pop.Scale = TIMING.Toast.InScale
				popIn:Play()
			end
			button.setText(wordOf(face))
		end,
	})
end

return GoalTile
