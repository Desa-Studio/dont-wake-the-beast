--!strict
-- CollectionDrawing: a beast drawn inside a card of the collection panel, still and asleep, or its
-- shadow while the player never had it. BeastView builds it, without a clip: it moves with nobody's
-- loop and takes no place among the beasts of the world that do. The meshes of a creature may come
-- after the panel opened: `refresh` changes its blocks for it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

local LOOK = Theme.Collection.Drawing
local SHADOW = Theme.Collection.Missing.Shadow
local NAME = "Drawing"
local REST = UDim2.fromScale(0.5, 0.5)
-- The way the camera looks.
local TURN = CFrame.lookAt(Vector3.zero, -LOOK.From)

export type Handle = {
	-- Shows the beast in its colors, or its shadow.
	read setFound: (found: boolean) -> (),
	-- Draws the creature of the species, if it wears blocks and its meshes are there now.
	read refresh: () -> (),
	read hop: () -> (),
}

local CollectionDrawing = {}

-- A place to draw, named `name`, that fills `parent`.
local function buildFrame(name: string, parent: Instance?): ViewportFrame
	local view = Instance.new("ViewportFrame")
	view.Name = name
	view.BackgroundTransparency = 1
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.Position = REST
	view.Size = UDim2.fromScale(1, 1)
	view.Parent = parent
	return view
end

-- What a drawing is made of: the frame that hops, the beast in it and, behind the beast, its dark copy,
-- a bit larger and lower, which lifts it from a card of its own color. One camera sees both.
type Views = { holder: Frame, front: ViewportFrame, back: ViewportFrame, camera: Camera }

local function buildViews(parent: Instance): Views
	local holder = Layers.frame("Beast", parent)
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = REST
	local back = buildFrame("Back", holder)
	back.Position = REST + UDim2.fromOffset(0, LOOK.BackDrop)
	back.Size = UDim2.fromScale(LOOK.BackScale, LOOK.BackScale)
	back.ImageColor3 = SHADOW
	back.ImageTransparency = LOOK.BackFade
	back.Visible = false
	local front = buildFrame(NAME, holder)
	front.ZIndex = back.ZIndex + 1
	front.ImageColor3 = SHADOW
	front.Ambient = LOOK.Ambient
	front.LightColor = LOOK.Light
	front.LightDirection = LOOK.LightDirection
	local camera = Instance.new("Camera")
	camera.FieldOfView = LOOK.FieldOfView
	camera.Parent = front
	front.CurrentCamera, back.CurrentCamera = camera, camera
	return { holder = holder, front = front, back = back, camera = camera }
end

-- The corners of the parts of `drawing` that show, from its pivot, turned as the camera sees them. A
-- creature also carries parts nobody sees, larger than it: those of its other poses.
local function cornersOf(drawing: Model): { Vector3 }
	local corners = {}
	for _, part in drawing:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			for index = 0, 7 do
				local side = Vector3.new(index % 2, index // 2 % 2, index // 4) - Vector3.one / 2
				local corner = part.CFrame * (part.Size * side)
				table.insert(corners, TURN:Inverse() * corner)
			end
		end
	end
	return corners
end

-- Where the camera goes to see all of `corners`, as near as it can, in a view `ratio` times as wide as
-- it is tall.
local function frameOf(corners: { Vector3 }, ratio: number): CFrame
	local low, high = corners[1], corners[1]
	for _, corner in corners do
		low, high = low:Min(corner), high:Max(corner)
	end
	local middle = (low + high) / 2
	local tall = math.tan(math.rad(LOOK.FieldOfView) / 2)
	local wide = tall * ratio
	local distance = 0
	for _, corner in corners do
		local from = corner - middle
		local needed = math.max(math.abs(from.X) / wide, math.abs(from.Y) / tall) + from.Z
		distance = math.max(distance, needed)
	end
	return TURN * CFrame.new(middle + Vector3.new(0, 0, distance))
end

-- The functions that aim the camera of `views`: at a new drawing, and again when the view changes its
-- shape. One that only grows or shrinks, as when a page pops in, sees the same.
local function aimer(views: Views): ((drawing: Model) -> (), () -> ())
	local corners: { Vector3 }, aimed = {}, 0
	local function aim()
		local room = views.front.AbsoluteSize
		if room.X <= 0 or room.Y <= 0 or #corners == 0 then
			return
		end
		local ratio = room.X / room.Y
		if math.abs(ratio - aimed) > LOOK.SameShape then
			aimed = ratio
			views.camera.CFrame = frameOf(corners, ratio)
		end
	end
	return function(drawing: Model)
		corners, aimed = cornersOf(drawing), 0
		aim()
	end, aim
end

-- Draws `beast`, a species or one with its mutation, under `parent`, as a shadow, owned by `trove`.
function CollectionDrawing.new(
	parent: Instance,
	beast: string | { read species: string, read mutation: string? },
	beastView: ClientContext.BeastViewController,
	trove: Packages.Trove
): Handle
	local species = if type(beast) == "string" then beast else beast.species
	local mutation = if type(beast) == "string" then nil else beast.mutation
	local views = buildViews(parent)
	local holder, front, back = trove:Add(views.holder), views.front, views.back
	local aimAt, aim = aimer(views)
	local isCreature, drawing = false, nil :: Model?
	local function draw()
		if drawing then
			drawing:Destroy()
		end
		isCreature = beastView.isCreature(species)
		local made =
			beastView.buildDrawing({ name = species, species = species, mutation = mutation })
		made.Parent = front
		back:ClearAllChildren()
		made:Clone().Parent = back
		aimAt(made)
		drawing = made
	end
	draw()
	trove:Connect(front:GetPropertyChangedSignal("AbsoluteSize"), aim)
	local up = REST - UDim2.fromOffset(0, LOOK.HopRise)
	local goal = { Position = up, Rotation = LOOK.HopTurn }
	local hop: Tween = trove:Add(TweenService:Create(holder, LOOK.Hop, goal))
	return table.freeze({
		setFound = function(found: boolean)
			front.ImageColor3 = if found then Theme.Colors.White else SHADOW
			back.Visible = found
		end,
		refresh = function()
			if not isCreature and beastView.isCreature(species) then
				draw()
			end
		end,
		hop = function()
			-- From the ground, whatever the last one left halfway.
			hop:Cancel()
			holder.Position, holder.Rotation = REST, 0
			hop:Play()
		end,
	})
end

return CollectionDrawing
