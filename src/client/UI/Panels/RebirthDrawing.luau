--!strict
-- RebirthDrawing: the treadmill of a level inside a card of the rebirth window: its model, which turns a
-- little to each side, or an icon while its meshes are not there or when the level has no model.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Log = require(ReplicatedStorage.Shared.Infra.Log)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ModelMesh = require(ReplicatedStorage.Shared.Types.ModelMesh)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TreadmillModel = require(ReplicatedStorage.Shared.Types.TreadmillModel)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local PanelDrawing = require(script.Parent.PanelDrawing)

type ClientContext = ClientContext.ClientContext
type MakePart = (meshId: string) -> BasePart

local LOOK = ThemeWindows.Rebirth
local CENTER = Vector2.new(0.5, 0.5)

-- What is drawn: the level asked for last, its drawing and the icon that takes its place.
type View = { level: number?, drawing: PanelDrawing.Handle, icon: Frame }

export type Handle = {
	-- Says of which level the treadmill is.
	read show: (level: number) -> (),
	-- Turns it a little more.
	read sway: (step: number) -> (),
}

local SCOPE = "RebirthDrawing"

local RebirthDrawing = {}

local function meshPart(make: MakePart, mesh: ModelMesh.ModelMesh, glows: boolean): BasePart
	local part = make(mesh.MeshId)
	part.Name = if glows then "Glow" else "Body"
	part.Anchored = true
	part.Size = mesh.Size
	part.CFrame = CFrame.new(mesh.Offset)
	part.Color = Theme.Colors.White
	part.Material = if glows then Enum.Material.Neon else Enum.Material.SmoothPlastic
	if mesh.TextureId ~= "" and not glows and part:IsA("MeshPart") then
		part.TextureID = mesh.TextureId
	end
	return part
end

local function beltPart(belt: TreadmillModel.Belt): BasePart
	local part = Instance.new("Part")
	part.Name = "Belt"
	part.Anchored = true
	part.Size = belt.Size
	part.CFrame = CFrame.new(belt.Center)
	part.Color = LOOK.Belt
	part.Material = Enum.Material.SmoothPlastic
	if belt.TextureId ~= "" then
		local texture = Instance.new("Texture")
		texture.Face = Enum.NormalId.Top
		texture.Texture = belt.TextureId
		texture.StudsPerTileU = belt.Size.X
		texture.StudsPerTileV = belt.Tile
		texture.Parent = part
	end
	return part
end

-- The parts of `config`, still. It yields, and throws when a mesh does not come.
local function build(config: TreadmillModel.TreadmillModel, make: MakePart): Model
	local model = Instance.new("Model")
	model.Name = "Treadmill"
	beltPart(config.Belt).Parent = model
	for _, mesh in config.Body do
		meshPart(make, mesh, false).Parent = model
	end
	for _, mesh in config.Glow do
		meshPart(make, mesh, true).Parent = model
	end
	for _, moving in config.Moving do
		meshPart(make, moving.Mesh, moving.Glow).Parent = model
	end
	return model
end

-- Draws the model of `level`, once its meshes come, if by then `view` still is of that level.
local function draw(view: View, ctx: ClientContext, level: number)
	local models, make = ctx.deps.treadmillModels, ctx.deps.createMeshPart
	local config = models and models[level]
	if not (config and make) then
		return
	end
	local ok, made = pcall(build, config, make)
	if not ok then
		Log.warn(SCOPE, `the treadmill of level {level} shows as an icon: {made}`)
		return
	elseif view.level ~= level then
		made:Destroy()
		return
	end
	view.drawing.show(made)
	view.icon.Visible = false
end

local function buildIcon(parent: Instance, trove: Packages.Trove): Frame
	local icon = Icon.new(parent, { name = "Treadmill", size = LOOK.IconSize })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = CENTER
	icon.instance.Position = UDim2.fromScale(0.5, 0.5)
	icon.instance.Size = UDim2.fromScale(LOOK.Icon, LOOK.Icon)
	icon.instance.SizeConstraint = Enum.SizeConstraint.RelativeYY
	icon.instance.ZIndex = Layers.Z.Line
	return icon.instance
end

-- Prepares a drawing that fills `parent`, owned by `trove`.
function RebirthDrawing.new(parent: Instance, ctx: ClientContext, trove: Packages.Trove): Handle
	local view: View = {
		level = nil,
		drawing = PanelDrawing.new(parent, LOOK.From, trove),
		icon = buildIcon(parent, trove),
	}
	-- A mesh that comes once the window is gone draws nothing.
	trove:Add(function()
		view.level = nil
	end)
	local function show(level: number)
		if level == view.level then
			return
		end
		view.level = level
		view.drawing.show(nil)
		view.icon.Visible = true
		-- A mesh yields until it comes. The thread ends by itself: the level it drew for tells it whether
		-- somebody still waits.
		task.spawn(draw, view, ctx, level)
	end
	return table.freeze({ show = show, sway = view.drawing.sway })
end

return RebirthDrawing
