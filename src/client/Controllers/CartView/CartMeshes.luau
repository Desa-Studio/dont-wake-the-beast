--!strict
-- CartMeshes: builds the drawing of a cart out of the meshes of Config/CartModels (spec 005). The parts
-- of each cart are made once, when the client starts, and cloned from then on. The log says once per cart
-- that a mesh failed, and meanwhile CartView draws that cart with blocks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)
local CartModels = require(ReplicatedStorage.Shared.Config.CartModels)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local MeshParts = require(ReplicatedStorage.Shared.Infra.MeshParts)
local CartModel = require(ReplicatedStorage.Shared.Types.CartModel)
local ModelMesh = require(ReplicatedStorage.Shared.Types.ModelMesh)
local CartDrawing = require(script.Parent.CartDrawing)

type CartModel = CartModel.CartModel
type ModelMesh = ModelMesh.ModelMesh
type MakePart = (meshId: string) -> BasePart
-- A part of each mesh of a cart, by the id of the mesh: its wheels share one.
type Parts = { [string]: BasePart }

local SCOPE = "CartMeshes"

local CartMeshes = {}

-- The parts of the carts whose meshes all came.
local templates: { [number]: Parts } = {}

-- Makes a part of each mesh of `model`. Yields, and throws if one fails.
local function partsOf(model: CartModel, make: MakePart): Parts
	local parts: Parts = {}
	local function add(mesh: ModelMesh, glows: boolean)
		if parts[mesh.MeshId] == nil then
			parts[mesh.MeshId] = MeshParts.make(make, "Mesh", mesh, glows)
		end
	end
	for _, list in { model.Body, model.Damage, { model.Grip, model.Tongue } } do
		for _, mesh in list do
			add(mesh, false)
		end
	end
	for _, mesh in model.Glow do
		add(mesh, true)
	end
	for _, wheel in model.Wheels do
		add(wheel.Mesh, wheel.Glow)
	end
	return parts
end

-- Makes the templates of cart `index`, over again while it fails. Yields.
local function obtain(index: number, model: CartModel, make: MakePart)
	templates[index] = MeshParts.obtain(function(): Parts
		return partsOf(model, make)
	end, function(failure: string)
		Log.warn(SCOPE, `cart {index} is drawn with blocks for now: {failure}`)
	end) :: any -- Reason: an index set to nil stays out, which the type of the table cannot say.
end

-- Starts making the parts of every cart, each cart in its own thread because making a mesh part yields.
function CartMeshes.start(make: MakePart)
	for index, model in CartModels do
		task.spawn(obtain, index, model, make)
	end
end

-- Whether every mesh of cart `index` is here.
function CartMeshes.has(index: number): boolean
	return templates[index] ~= nil
end

-- A clone of the part of `mesh`, named `name`, in `model` if it is given one.
local function pieceOf(parts: Parts, mesh: ModelMesh, name: string, model: Model?): BasePart
	local part = parts[mesh.MeshId]:Clone()
	part.Name = name
	part.Parent = model
	return part
end

-- The body and the wheels of `source`, in `model`, and which of them are lit, as bright as `shine`.
local function piecesOf(
	parts: Parts,
	source: CartModel,
	model: Model,
	shine: number
): ({ CartDrawing.Piece }, { CartDrawing.Lit })
	local pieces: { CartDrawing.Piece }, lit: { CartDrawing.Lit } = {}, {}
	local function add(mesh: ModelMesh, name: string, glows: boolean, roll: CartDrawing.Roll?)
		local part = pieceOf(parts, mesh, name, model)
		table.insert(pieces, { part = part, at = CFrame.new(mesh.Offset), roll = roll })
		if glows then
			part.Color = Color3.new(shine, shine, shine)
			table.insert(lit, { part = part, color = part.Color })
		end
	end
	for k, mesh in source.Body do
		add(mesh, `Body{k}`, false)
	end
	for k, mesh in source.Glow do
		add(mesh, `Glow{k}`, true)
	end
	for k, wheel in source.Wheels do
		add(wheel.Mesh, `Wheel{k}`, wheel.Glow, { pivot = wheel.Pivot, radius = wheel.Radius })
	end
	return pieces, lit
end

-- Builds the drawing of cart `index`, named `name` and without a parent, or nil while its meshes are not
-- here: the caller places it and owns it.
function CartMeshes.build(index: number, name: string): CartDrawing.Drawing?
	local parts: Parts?, source, look = templates[index], CartModels[index], CartLooks.Looks[index]
	if parts == nil or source == nil or look == nil then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = name
	local pieces, lit = piecesOf(parts, source, model, look.Shine)
	model.PrimaryPart = pieces[1].part
	local damage: { CartDrawing.Piece } = {}
	for k, mesh in source.Damage do
		local part = pieceOf(parts, mesh, `Damage{k}`)
		table.insert(damage, { part = part, at = CFrame.new(mesh.Offset), roll = nil })
	end
	return {
		model = model,
		size = look.Size,
		sway = look.Sway,
		swayStuds = look.SwayStuds,
		pieces = pieces,
		lit = lit,
		handle = {
			grip = pieceOf(parts, source.Grip, "Grip", model),
			gripAt = CFrame.new(source.Grip.Offset),
			tongue = pieceOf(parts, source.Tongue, "Tongue", model),
			tongueAt = CFrame.new(source.Tongue.Offset),
		},
		damage = damage,
		wound = 0,
		isBlocks = false,
		isOnShow = false,
	}
end

return CartMeshes
