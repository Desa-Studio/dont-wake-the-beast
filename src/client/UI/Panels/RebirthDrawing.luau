--!strict
-- RebirthDrawing: the treadmill of a level inside a card of the rebirth window: its model, which turns a
-- little to each side, or an icon while its meshes and its pictures are not there, for without them it is
-- gray, or when the level has no model.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Log = require(ReplicatedStorage.Shared.Infra.Log)
local MeshParts = require(ReplicatedStorage.Shared.Infra.MeshParts)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ModelMesh = require(ReplicatedStorage.Shared.Types.ModelMesh)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TreadmillModel = require(ReplicatedStorage.Shared.Types.TreadmillModel)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local PanelDrawing = require(script.Parent.PanelDrawing)

type ClientContext = ClientContext.ClientContext
type MakePart = (meshId: string) -> BasePart

local LOOK = ThemeWindows.Rebirth
local CENTER = Vector2.new(0.5, 0.5)

-- What is drawn: the level asked for last, its drawing, the icon that takes its place and, while a model
-- under it settles, how many seconds are left.
type View = { level: number?, drawing: PanelDrawing.Handle, icon: Frame, settling: number? }

type Piece = { read mesh: ModelMesh.ModelMesh, read glows: boolean }

export type Handle = {
	-- Says of which level the treadmill is.
	read show: (level: number) -> (),
	-- Turns it a little more.
	read sway: (step: number) -> (),
}

local SCOPE = "RebirthDrawing"

local RebirthDrawing = {}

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

-- Every mesh of `config`, and whether it glows.
local function meshesOf(config: TreadmillModel.TreadmillModel): { Piece }
	local pieces: { Piece } = {}
	for _, mesh in config.Body do
		table.insert(pieces, { mesh = mesh, glows = false })
	end
	for _, mesh in config.Glow do
		table.insert(pieces, { mesh = mesh, glows = true })
	end
	for _, moving in config.Moving do
		table.insert(pieces, { mesh = moving.Mesh, glows = moving.Glow })
	end
	return pieces
end

-- The pictures that `pieces` and the belt, whose picture is `belt`, wear.
local function picturesOf(pieces: { Piece }, belt: string): { string }
	local ids: { string } = if belt ~= "" then { belt } else {}
	for _, piece in pieces do
		local id = piece.mesh.TextureId
		if id ~= "" and not table.find(ids, id) then
			table.insert(ids, id)
		end
	end
	return ids
end

-- Draws the model of `level` once all its meshes, each asked for in a thread of its own because it yields,
-- and its pictures come, if by then `view` still is of that level. Pictures that do not come keep nothing
-- waiting: the engine goes on asking for them.
local function draw(view: View, ctx: ClientContext, level: number)
	local models, make: MakePart? = ctx.deps.treadmillModels, ctx.deps.createMeshPart
	local config = models and models[level]
	if not (config and make) then
		return
	end
	local model = Instance.new("Model")
	model.Name = "Treadmill"
	beltPart(config.Belt).Parent = model
	-- The pictures are one thing more to wait for.
	local pieces = meshesOf(config)
	local left, warned = #pieces + 1, false
	local function onCame()
		left -= 1
		if left > 0 then
			return
		elseif view.level ~= level then
			model:Destroy()
			return
		end
		view.drawing.show(model)
		view.settling = LOOK.SettleSeconds
	end
	local function onFailure(failure: string)
		if not warned then
			warned = true
			Log.warn(SCOPE, `the treadmill of level {level} shows as an icon for now: {failure}`)
		end
	end
	for _, piece in pieces do
		task.spawn(function()
			local part = MeshParts.obtain(function(): BasePart
				local name = if piece.glows then "Glow" else "Body"
				return MeshParts.make(make, name, piece.mesh, piece.glows)
			end, onFailure)
			if part then
				part.Parent = model
				onCame()
			end
		end)
	end
	task.spawn(function()
		local preload = ctx.deps.preload
		if preload then
			pcall(preload, picturesOf(pieces, config.Belt.TextureId))
		end
		onCame()
	end)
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
		view.drawing.setVeiled(true)
		view.icon.Visible, view.settling = true, nil
		draw(view, ctx, level)
	end
	return table.freeze({
		show = show,
		sway = function(step: number)
			view.drawing.sway(step)
			if view.settling then
				view.settling -= step
				if view.settling <= 0 then
					view.settling = nil
					view.icon.Visible = false
					view.drawing.setVeiled(false)
				end
			end
		end,
	})
end

return RebirthDrawing
