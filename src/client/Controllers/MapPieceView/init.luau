--!strict
-- MapPieceView: makes the pieces of the voxel map (Config/MapPieces, spec 003) from their meshes. Each
-- mesh is made once, when the client starts, and cloned from then on. A mesh that fails is asked for
-- again; the log says so once, and a piece that never comes is not drawn. Of the pieces that stand, only
-- those the player can make out are in the world (Reach).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local MapPiece = require(ReplicatedStorage.Shared.Types.MapPiece)
local Reach = require(script.Reach)

type ClientContext = ClientContext.ClientContext
type MapPiece = MapPiece.MapPiece

-- The parts of a piece, around its origin: its body and what glows on it, at least one of them.
type Template = { body: BasePart?, glow: BasePart? }

local SCOPE = "MapPieceView"
local BODY, GLOW = "Body", "Glow"
-- After this long, in seconds, the map is drawn with the meshes that came.
local MOST_WAIT = 10
-- How many times a mesh is asked for, and how long after a failure, in seconds: each wait is longer.
local TRIES = 4
local RETRY_SECONDS = 3
-- What is no taller than this, in studs, is ground.
local FLAT = 2
local WHITE = Color3.new(1, 1, 1)
-- What glows is neon in the colours of its mesh, dimmed: at full it burns to white.
local GLOW_COLOR = Color3.new(0.78, 0.78, 0.78)

local MapPieceView = {}

MapPieceView.name = "MapPieceView"

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local templates: { [string]: Template } = {}
-- The pieces still being made, how many of them were never tried through, and since when.
local coming: { [string]: boolean } = {}
local pending = 0
local startedAt = 0

local function now(): number
	local clock = ctx.deps.clock
	return if clock then clock() else 0
end

-- A part of the mesh `meshId`, as big as `size`, that is only seen, `offset` from the origin of its piece.
local function partOf(
	make: (string) -> BasePart,
	name: string,
	meshId: string,
	size: Vector3,
	offset: Vector3
): BasePart
	local part = make(meshId)
	part.Name = name
	part.Size = size
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Color = WHITE
	part.Material = Enum.Material.Plastic
	part.CFrame = CFrame.new(offset)
	return part
end

local function bodyOf(piece: MapPiece, make: (string) -> BasePart): BasePart
	local body = partOf(make, BODY, piece.MeshId, piece.Size, piece.Offset)
	local look = ctx.deps.pieceTint
	if piece.Tinted and look then
		look:Clone().Parent = body
	elseif body:IsA("MeshPart") then
		body.TextureID = piece.TextureId
	end
	-- There are hundreds of what grows in the fields: its shadows would cost a phone dearly. That of the
	-- ground would fall on nothing.
	body.CastShadow = piece.Room == 0 and piece.Size.Y > FLAT
	return body
end

local function glowOf(piece: MapPiece, make: (string) -> BasePart): BasePart
	local glow = partOf(make, GLOW, piece.GlowMeshId, piece.GlowSize, piece.GlowOffset)
	glow.Material = Enum.Material.Neon
	glow.Color = GLOW_COLOR
	glow.CastShadow = false
	return glow
end

local function templateOf(piece: MapPiece, make: (string) -> BasePart): Template
	return {
		body = if piece.MeshId ~= "" then bodyOf(piece, make) else nil,
		glow = if piece.GlowMeshId ~= "" then glowOf(piece, make) else nil,
	}
end

-- Makes the template of `piece`, over again while it fails. Yields.
local function obtain(name: string, piece: MapPiece, make: (string) -> BasePart)
	for try = 1, TRIES do
		local ok, made: any = pcall(templateOf, piece, make)
		if try == 1 then
			pending -= 1
		end
		if ok then
			templates[name] = made
			break
		elseif try == 1 then
			Log.warn(SCOPE, `the piece {name} is not drawn yet: {made}`)
		end
		if try < TRIES then
			task.wait(RETRY_SECONDS * try)
		end
	end
	coming[name] = nil
end

-- Stores dependencies and creates state. Must not yield.
function MapPieceView.init(context: ClientContext)
	ctx = context
end

-- Starts making every piece, each in its own thread because making a mesh part yields.
function MapPieceView.start()
	local pieces, make = ctx.deps.mapPieces, ctx.deps.createMeshPart
	startedAt = now()
	if pieces == nil or make == nil then
		return
	end
	for name, piece in pieces do
		pending += 1
		coming[name] = true
		task.spawn(obtain, name, piece, make)
	end
	Reach.clear()
	local ownPosition, frame = ctx.deps.ownPosition, ctx.deps.frame
	if ownPosition and frame then
		connections:Connect(frame, function()
			local place = ownPosition()
			if place then
				debug.profilebegin("MapReach")
				Reach.step(place)
				debug.profileend()
			end
		end)
	end
end

-- Leaves in the world `model`, which stands in `home` from now on, only while the player can make it out.
-- It is a piece, or something else that shows as far as the piece `like`.
function MapPieceView.keep(model: Model, home: Instance, like: string?)
	local pieces, ownPosition = ctx.deps.mapPieces, ctx.deps.ownPosition
	local piece = pieces and pieces[like or model.Name]
	if piece == nil then
		return
	end
	local isBody, scale = piece.MeshId ~= "", model:GetScale()
	local size = if isBody then piece.Size else piece.GlowSize
	-- A side of a stage starts at its gate and is 400 studs long: its middle is what counts.
	local middle = (if isBody then piece.Offset else piece.GlowOffset) * scale
	local at = model:GetPivot():PointToWorldSpace(middle)
	Reach.keep(model, home, at, size.Magnitude * scale, if ownPosition then ownPosition() else nil)
end

-- Has the pieces around `place`, far from the player, stand in the world too, for a film there; without a
-- place, no longer.
MapPieceView.visit = Reach.visit
-- Whether all of them do.
MapPieceView.isDressed = Reach.isDressed
-- The parts of the pieces in the world within some studs of a place, for a film to look past them.
MapPieceView.around = Reach.around

-- With "Low", the pieces show from nearer.
function MapPieceView.setDetail(detail: Creature.Detail)
	Reach.setLow(detail == "Low")
end

-- Whether the map can be drawn: every piece was made or failed once, or MOST_WAIT went by.
function MapPieceView.isReady(): boolean
	return pending == 0 or now() - startedAt >= MOST_WAIT
end

-- Whether the piece `name` is still being made.
function MapPieceView.isComing(name: string): boolean
	return coming[name] == true
end

-- Returns a new model of the piece `name`, its origin at that of the world and without a parent; nil
-- when its mesh is not there. `tint` is the colour of a piece that the game colours.
function MapPieceView.make(name: string, tint: Color3?): Model?
	local template = templates[name]
	if template == nil then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = name
	model.WorldPivot = CFrame.identity
	if template.body then
		local body = template.body:Clone()
		body.Parent = model
		if tint then
			local look = body:FindFirstChildOfClass("SurfaceAppearance")
			if look then
				look.Color = tint
			else
				body.Color = tint
			end
		end
	end
	if template.glow then
		template.glow:Clone().Parent = model
	end
	return model
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.MapPieceViewController = MapPieceView

return controller
