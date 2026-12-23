--!strict
-- PanelStates: what a panel shows while it has nothing of its own to show: gray cards that glow until
-- the server's state comes, and a poster, a drawing over turning rays with a sentence that cheers the
-- player on, where a list is empty or all is done.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Motion = require(script.Parent.Parent.Motion)
local Button = require(script.Parent.Parent.Primitives.Button)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local CollectionCard = require(script.Parent.CollectionCard)
local CollectionGem = require(script.Parent.CollectionGem)

local PANELS = Theme.Panels
local POSTER = PANELS.Poster
local WAITING = PANELS.Waiting
local CENTER = Vector2.new(0.5, 0.5)

-- How many gray cards, and how large.
export type Cards = { read Count: number, read Size: Vector2 }

export type Poster = {
	-- The name of its frame.
	read name: string,
	-- A key of Assets.Icons.
	read icon: string,
	read text: string,
	read note: string?,
	-- The button that takes the player to what fills the panel.
	read button: { read name: string, read text: string, read onActivated: () -> () }?,
}

local PanelStates = {}

-- Lays out what is put in `parent` in the middle of it, by its LayoutOrder.
local function center(parent: Frame, direction: Enum.FillDirection)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = direction
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, PANELS.Gap)
	layout.Wraps = direction == Enum.FillDirection.Horizontal
	layout.Parent = parent
end

-- The gray cards of `cards` over `Loading…` in `body`, owned by `visit`.
local function buildWaiting(body: Frame, cards: Cards, visit: Packages.Trove)
	local cover: Frame = visit:Add(Layers.frame("Waiting", nil))
	center(cover, Enum.FillDirection.Vertical)
	local rows = math.ceil(cards.Count * cards.Size.X / WAITING.Width)
	local row = Layers.frame("Cards", cover)
	row.Size = UDim2.fromOffset(WAITING.Width, rows * (cards.Size.Y + PANELS.Gap) - PANELS.Gap)
	center(row, Enum.FillDirection.Horizontal)
	for order = 1, cards.Count do
		CollectionCard.waiting(row, order, cards.Size, visit)
	end
	local label = Label.new(cover, { text = Copy.Panels.Loading, size = "body" })
	Layers.own(visit, label)
	label.instance.LayoutOrder = 2
	visit:Add(task.delay(WAITING.SlowSeconds, function()
		label.setText(Copy.Panels.Slow)
	end))
	cover.Parent = body
end

-- Returns the function that says whether the state a panel shows has come: until then `content`, what
-- the panel shows in `body`, hides and `cards` take its place, owned by `trove`.
function PanelStates.waiting(
	body: Frame,
	content: Frame,
	cards: Cards,
	trove: Packages.Trove
): (isLoaded: boolean) -> ()
	local visit = trove:Extend()
	return function(isLoaded: boolean)
		if content.Visible == isLoaded then
			return
		end
		content.Visible = isLoaded
		visit:Clean()
		if not isLoaded then
			buildWaiting(body, cards, visit)
		end
	end
end

-- The drawing of a poster: the icon, which beats, over rays that turn.
local function buildDrawing(poster: Frame, icon: string, trove: Packages.Trove)
	local drawing = Layers.frame("Drawing", poster)
	drawing.LayoutOrder = 1
	drawing.Size = UDim2.fromOffset(POSTER.Drawing, POSTER.Drawing)
	CollectionGem.rays(
		drawing,
		{ color = Theme.Colors.Highlight, share = POSTER.Rays, fade = POSTER.RaysFade },
		trove
	)
	local sticker = Icon.new(drawing, { name = icon, size = POSTER.Icon })
	Layers.own(trove, sticker)
	sticker.instance.AnchorPoint = CENTER
	sticker.instance.Position = UDim2.fromScale(0.5, 0.5)
	sticker.instance.Rotation = Theme.Sizes.WindowIcon.Tilt
	sticker.instance.ZIndex = Layers.Z.Icon
	local scale = Instance.new("UIScale")
	scale.Parent = sticker.instance
	local stopPulse = Motion.pulse(scale)
	trove:Add(function()
		stopPulse()
	end)
end

-- A poster that covers `parent`, owned by `trove`.
function PanelStates.poster(parent: Instance, props: Poster, trove: Packages.Trove): Frame
	local poster: Frame = trove:Add(Layers.frame(props.name, nil))
	center(poster, Enum.FillDirection.Vertical)
	buildDrawing(poster, props.icon, trove)
	local title = Label.new(poster, { text = props.text, size = "title" })
	Layers.own(trove, title)
	title.instance.LayoutOrder = 2
	title.instance.Size = UDim2.new(1, 0, 0, POSTER.Title)
	if props.note then
		local note = Label.new(poster, { text = props.note, size = "body" })
		Layers.own(trove, note)
		note.instance.LayoutOrder = 3
	end
	if props.button then
		local button = Button.new(poster, {
			text = props.button.text,
			theme = "green",
			style = "Stud",
			onActivated = props.button.onActivated,
		})
		Layers.own(trove, button)
		button.instance.Name = props.button.name
		button.instance.LayoutOrder = 4
		button.instance.Size = UDim2.fromOffset(POSTER.Button.X, POSTER.Button.Y)
	end
	poster.Parent = parent
	return poster
end

return PanelStates
