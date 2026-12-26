--!strict
-- StandBoard: the sign of a stand: a studded panel on a board of wood over two posts, with its icon floating
-- over it. Parts of this client alone, which nothing bumps into: they are there to be read.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

local LOOK = Theme.Stands
local BOARD = LOOK.Board
local PANEL = LOOK.Panel
local COST = PANEL.Cost
local FLOATING = LOOK.Icon
local COLORS = Theme.Colors
-- No stand asks for more than two things.
local MOST_COSTS = 2

-- Something the next step asks for: its icon, how much, and whether the player has it. One that is alone may ask for
-- all the row.
export type Cost = {
	read icon: string,
	read text: string,
	read met: boolean,
	read isWide: boolean?,
}

-- What a sign says: two lines and the costs, none when there is nothing left to get.
export type Content = { read name: string, read change: string, read costs: { Cost } }

export type Props = {
	read title: string,
	-- A key of Assets.Icons and one of Theme.ButtonThemes.
	read icon: string,
	read theme: string,
}

export type Handle = {
	read write: (content: Content) -> (),
	-- Moves the floating icon to `phase` radians of its bob, for a camera at `camera`: from near it is
	-- smaller, or it would fill the screen of who walks by.
	read bob: (phase: number, camera: Vector3?) -> (),
	-- Shows the floating icon, which calls the player over, or takes it away.
	read call: (isCalling: boolean) -> (),
	-- Has the sign seen through as much as `share`, from 0 to 1. What is written on it does not fade: it is not there
	-- while the wood is hardly seen.
	read fade: (share: number) -> (),
}

-- One cost: a chip with an icon and an amount. The icons it may have are made once.
type Chip = {
	frame: Frame,
	fill: UIGradient,
	text: Layers.Text,
	icons: { [string]: GuiObject },
}

local StandBoard = {}

-- The room of the board of a sign, from its foot: what covers who stands in front of it. Under it there is only air.
StandBoard.Cover = table.freeze({
	Middle = Vector3.new(0, BOARD.Height + BOARD.Cap.Y / 2, BOARD.Behind / 2),
	Size = Vector3.new(BOARD.Cap.X, BOARD.Size.Y + BOARD.Cap.Y, BOARD.Cap.Z + BOARD.Behind),
})

local function part(name: string, size: Vector3, at: CFrame, color: Color3, parent: Instance): Part
	local made = Instance.new("Part")
	made.Name = name
	made.Anchored = true
	made.CanCollide = false
	made.CanQuery = false
	made.CanTouch = false
	made.TopSurface = Enum.SurfaceType.Smooth
	made.BottomSurface = Enum.SurfaceType.Smooth
	made.Material = Enum.Material.Plastic
	made.MaterialVariant = WorldConfig.StudVariant
	made.Color = color
	made.Size = size
	made.CFrame = at
	made.Parent = parent
	return made
end

-- The wood of the sign, whose foot is `at` and which looks towards its -Z; returns the parts of its
-- panel and of the one behind, which covers the posts.
local function buildWood(model: Model, at: CFrame): (Part, Part)
	for _, side in { -1, 1 } do
		local foot = at * CFrame.new(side * BOARD.PostAt, BOARD.Post.Y / 2, BOARD.Size.Z / 2)
		part("Post", BOARD.Post, foot, BOARD.DarkWood, model)
	end
	local middle = at * CFrame.new(0, BOARD.Height, 0)
	part("Board", BOARD.Size, middle, BOARD.Wood, model)
	local top = BOARD.Height + (BOARD.Size.Y + BOARD.Cap.Y) / 2
	part("Cap", BOARD.Cap, at * CFrame.new(0, top, 0), BOARD.DarkWood, model)
	local panelSize = BOARD.Size - Vector3.new(2 * BOARD.Edge, 2 * BOARD.Edge, 0)
	local panel = part("Panel", panelSize, middle * CFrame.new(0, 0, -0.1), COLORS.Slot, model)
	local behind = middle * CFrame.new(0, 0, BOARD.Behind)
	return panel, part("BackPanel", panelSize, behind, COLORS.Slot, model)
end

-- A line of text `at.Top` px from the top of `parent`.
local function line(
	parent: Instance,
	name: string,
	at: { read Top: number, read Height: number, read Size: number },
	fill: ColorSequence?
): Layers.Text
	local text = Layers.text(parent, {
		name = name,
		text = "",
		font = Theme.Fonts.Heavy,
		size = at.Size,
		stroke = PANEL.Stroke,
		tint = COLORS.StrokeDark,
		extruded = false,
		fill = fill,
	})
	text.box.Position = UDim2.fromOffset(PANEL.Padding, at.Top)
	text.box.Size = UDim2.new(1, -2 * PANEL.Padding, 0, at.Height)
	return text
end

-- The header: the name of the window in its color.
local function buildHeader(body: Frame, props: Props)
	local theme = Theme.ButtonThemes[props.theme]
	local header = Layers.frame("Header", body)
	header.Size = UDim2.new(1, 0, 0, PANEL.Header)
	Layers.paint(header, theme.Face)
	Layers.studs(header, true)
	Layers.stroke(header, theme.Outline, PANEL.Stroke)
	local text = Layers.text(header, {
		name = "Title",
		text = props.title,
		font = Theme.Fonts.Hud,
		size = PANEL.Title,
		stroke = PANEL.Stroke,
		tint = theme.Text,
		extruded = true,
	})
	text.box.Position = UDim2.fromOffset(PANEL.Padding, PANEL.Padding / 2)
	text.box.Size = UDim2.new(1, -2 * PANEL.Padding, 1, -PANEL.Padding)
end

local function buildChip(row: Frame, index: number): Chip
	local frame = Layers.frame(`Cost{index}`, row)
	frame.LayoutOrder = index
	Layers.corner(frame, COST.Corner)
	local fill = Layers.paint(frame, Theme.ButtonThemes[LOOK.Met].Face)
	Layers.studs(frame, true)
	Layers.stroke(frame, COLORS.StrokeDark, PANEL.Stroke)
	local text = Layers.text(frame, {
		name = "Amount",
		text = "",
		font = Theme.Fonts.Heavy,
		size = COST.Size,
		stroke = PANEL.Stroke,
		tint = COLORS.StrokeDark,
		extruded = false,
	})
	local left = COST.Icon + COST.Gap
	text.box.Position = UDim2.fromOffset(left, 0)
	text.box.Size = UDim2.new(1, -(left + COST.Gap), 1, 0)
	return { frame = frame, fill = fill, text = text, icons = {} }
end

-- The row of the costs, which pulses while the player can pay them all.
local function buildCosts(body: Frame): (Frame, UIScale, { Chip })
	local row = Layers.frame("Costs", body)
	row.AnchorPoint = Vector2.new(0.5, 0.5)
	row.Position = UDim2.new(0.5, 0, 0, COST.Top + COST.Height / 2)
	row.Size = UDim2.new(1, -2 * PANEL.Padding, 0, COST.Height)
	local scale = Instance.new("UIScale")
	scale.Name = "Pulse"
	scale.Parent = row
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, COST.Gap)
	layout.Parent = row
	local chips: { Chip } = {}
	for index = 1, MOST_COSTS do
		table.insert(chips, buildChip(row, index))
	end
	return row, scale, chips
end

-- Writes `cost` on `chip`, one of `count`.
local function writeChip(chip: Chip, cost: Cost?, count: number)
	chip.frame.Visible = cost ~= nil
	if cost == nil then
		return
	end
	-- Two share the row; one alone does not need all of it.
	local share = if count > 1 then 0.5 elseif cost.isWide then 1 else 0.7
	chip.frame.Size = UDim2.new(share, -COST.Gap / 2, 1, 0)
	chip.fill.Color = Theme.ButtonThemes[if cost.met then LOOK.Met else LOOK.Missing].Face
	Layers.write(chip.text, cost.text)
	if chip.icons[cost.icon] == nil then
		local icon = Icon.new(chip.frame, { name = cost.icon, size = COST.Icon })
		icon.instance.AnchorPoint = Vector2.new(0, 0.5)
		icon.instance.Position = UDim2.new(0, COST.Gap / 2, 0.5, 0)
		icon.instance.ZIndex = Layers.Z.Icon
		chip.icons[cost.icon] = icon.instance
	end
	for name, icon in chip.icons do
		icon.Visible = name == cost.icon
	end
end

-- The gui named `name` on the `side` of the panel `face`, with its body.
local function buildGui(face: Part, name: string, side: Enum.NormalId): Frame
	local gui = Instance.new("SurfaceGui")
	gui.Name = name
	gui.Face = side
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = LOOK.Pixels
	gui.LightInfluence = 0
	gui.MaxDistance = LOOK.Reach
	gui.ClipsDescendants = true
	local body = Layers.frame("Body", gui)
	Layers.paint(body, COLORS.WindowBody)
	Layers.studs(body, true)
	gui.Parent = face
	return body
end

-- The back of the sign, for who sees it from the plot: its name over its icon.
local function buildBack(face: Part, props: Props)
	local body = buildGui(face, "BackSign", Enum.NormalId.Back)
	buildHeader(body, props)
	local icon = Icon.new(body, { name = props.icon, size = PANEL.BackIcon })
	icon.instance.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.instance.Position = UDim2.new(0.5, 0, 0.5, PANEL.Header / 2)
	icon.instance.Rotation = PANEL.Tilt
	icon.instance.ZIndex = Layers.Z.Icon
end

-- The icon that floats over the sign.
local function buildFloating(face: Part, props: Props): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Floating"
	gui.Size = UDim2.fromScale(FLOATING.Size, FLOATING.Size)
	gui.StudsOffsetWorldSpace = Vector3.new(0, FLOATING.Lift, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = FLOATING.Reach
	-- Drawn at the size of its place: the picture fills it whatever the distance.
	local icon = Icon.new(gui, { name = props.icon, size = LOOK.Pixels })
	icon.instance.Size = UDim2.fromScale(1, 1)
	icon.instance.Rotation = PANEL.Tilt
	gui.Parent = face
	return gui
end

-- Returns what has the sign that `model` holds now seen through (Handle.fade): what comes into it later, as the circle of
-- a stand, stays whole.
local function fader(model: Model): (share: number) -> ()
	local parts: { BasePart }, written: { SurfaceGui } = {}, {}
	for _, piece in model:GetDescendants() do
		if piece:IsA("BasePart") then
			table.insert(parts, piece)
		elseif piece:IsA("SurfaceGui") then
			table.insert(written, piece)
		end
	end
	return function(share: number)
		for _, piece in parts do
			piece.LocalTransparencyModifier = share
		end
		for _, gui in written do
			gui.Enabled = share < 0.5
		end
	end
end

-- Builds the sign in `model` with its foot at `at`, looking towards its -Z; `trove` lets go of its pulse.
function StandBoard.new(model: Model, at: CFrame, props: Props, trove: Packages.Trove): Handle
	local face, behind = buildWood(model, at)
	buildBack(behind, props)
	local body = buildGui(face, "Sign", Enum.NormalId.Front)
	buildHeader(body, props)
	local name = line(body, "Name", PANEL.Name)
	local change = line(body, "Change", PANEL.Change, COLORS.Notes.good)
	local _, scale, chips = buildCosts(body)
	local floating = buildFloating(face, props)
	local fade, isCalled, isFaded = fader(model), true, false
	local function float()
		floating.Enabled = isCalled and not isFaded
	end
	local pulse: Pulse.Holder = {}
	trove:Add(function()
		Pulse.toggle(pulse, scale, false)
	end)
	return table.freeze({
		write = function(content: Content)
			Layers.write(name, content.name)
			Layers.write(change, content.change)
			local canPay = #content.costs > 0
			for index, chip in chips do
				local cost: Cost? = content.costs[index]
				writeChip(chip, cost, #content.costs)
				canPay = canPay and (cost == nil or cost.met)
			end
			Pulse.toggle(pulse, scale, canPay)
		end,
		bob = function(phase: number, camera: Vector3?)
			local lift = FLOATING.Lift + FLOATING.Bob * math.sin(phase)
			floating.StudsOffsetWorldSpace = Vector3.new(0, lift, 0)
			local away = if camera
				then (face.Position + Vector3.yAxis * lift - camera).Magnitude
				else FLOATING.Nearest
			local size = FLOATING.Size * math.min(away / FLOATING.Nearest, 1)
			floating.Size = UDim2.fromScale(size, size)
		end,
		call = function(isCalling: boolean)
			isCalled = isCalling
			float()
		end,
		fade = function(share: number)
			fade(share)
			isFaded = share > 0
			float()
		end,
	})
end

return StandBoard
