--!strict
-- LandmarkView: draws the fixed pieces of the map (Config/Landmarks, spec 003): the pens, the plaza,
-- the slopes, the giants and the gates, and the carts on show. What of them is solid is the server's
-- (World/Solids): nothing here can be bumped into, but what keeps the camera from going behind the slope,
-- which is past the wall of the map (Config/CameraStops). They are made a slice of each frame, once their meshes
-- are there, so a phone keeps its pace, and the nearest to the player first: it is what they see.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local CameraStops = require(ReplicatedStorage.Shared.Config.CameraStops)
local Carts = require(ReplicatedStorage.Shared.Config.Carts)
local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local Scenery = require(ReplicatedStorage.Shared.Config.Scenery)
local LandmarkRules = require(ReplicatedStorage.Shared.Rules.LandmarkRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type ClientContext = ClientContext.ClientContext
-- One piece to make and where. It returns whether it is done: not while its mesh is still on its way.
type Job = { read at: Vector3, read run: () -> boolean }

local FOLDER_NAME = "LandmarkViews"
-- How long one frame may spend making pieces.
local SLICE_SECONDS = 0.003
-- The stand a cart is shown on: how high its top is, and where the board with the rebirth is, seen
-- from the front of the stand (its -z).
local STAND = "CartStand"
local STAND_TOP = 3
local BOARD_SIZE = Vector3.new(7.2, 3, 0.1)
local BOARD_AT = CFrame.new(0, 3, -8.1)
local BOARD_PIXELS = 40
local BOARD_FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local BOARD_TEXT = Color3.fromRGB(255, 220, 110)

-- The pen of a plot is of PlotView: it changes with the rebirths of its owner.
local PEN = "Pen"
local STOP = "CameraStop"
-- That of the slope, should an engine to come draw them.
local STOP_COLOR = Color3.fromRGB(78, 140, 58)

-- SceneryView makes breathe the pieces with this tag.
local GIANT_TAG = "MapGiant"

local LandmarkView = {}

LandmarkView.name = "LandmarkView"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()

-- The rebirth that gives a cart, written on the board of its stand.
local function buildLabel(rebirth: number, stand: CFrame, parent: Instance)
	local board = Instance.new("Part")
	board.Name = "Board"
	board.Anchored = true
	board.CanCollide = false
	board.CanTouch = false
	board.CanQuery = false
	board.CastShadow = false
	board.Transparency = 1
	board.Size = BOARD_SIZE
	board.CFrame = stand * BOARD_AT
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = BOARD_PIXELS
	local label = Instance.new("TextLabel")
	label.Name = "Rebirth"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = BOARD_FONT
	label.TextColor3 = BOARD_TEXT
	label.TextScaled = true
	label.Text = `Rebirth {rebirth}`
	label.Parent = gui
	gui.Parent = board
	board.Parent = parent
end

-- Puts cart `index`, as it looks in the game, on the stand at `stand`.
local function showCart(index: number, stand: CFrame, root: Folder)
	local cart = Carts.Carts[index]
	local model = ctx.CartView.display(index, stand * CFrame.new(0, STAND_TOP, 0))
	if cart and model then
		model.Name = `Cart{index}`
		buildLabel(cart.Rebirth, stand, model)
		model.Parent = root
		-- It comes and goes with its stand, or it would float without it.
		ctx.MapPieceView.keep(model, root, STAND)
	end
end

-- Puts in `model`, the piece `name` as it is made, what keeps the camera from going behind it. The camera
-- only minds what is opaque: a mesh without an id is, and draws nothing.
local function fill(model: Model, name: string)
	for _, stop in CameraStops[name] or {} do
		local part = Instance.new("Part")
		part.Name = STOP
		part.Anchored = true
		part.CanTouch = false
		part.CastShadow = false
		part.Color = STOP_COLOR
		part.Size = stop.Size
		part.Position = stop.Center
		local nothing = Instance.new("SpecialMesh")
		nothing.MeshType = Enum.MeshType.FileMesh
		nothing.Parent = part
		part.Parent = model
	end
end

-- The jobs of the whole map, one per piece.
local function plan(root: Folder): { Job }
	local jobs: { Job } = {}
	local stands = 0
	for _, landmark in LandmarkRules.of(Landmarks) do
		if MapPieces[landmark.Piece].Room > 0 or landmark.Piece == PEN then
			-- The first are planted in the field of their biome, clear of what the seed lays there (BiomeView).
			continue
		end
		local at = LandmarkRules.frameOf(landmark)
		table.insert(jobs, {
			at = at.Position,
			run = function(): boolean
				local model = ctx.MapPieceView.make(landmark.Piece, landmark.Tint)
				if model then
					fill(model, landmark.Piece)
					model:ScaleTo(landmark.Scale)
					model:PivotTo(at)
					if Scenery.Breath[landmark.Piece] then
						model:AddTag(GIANT_TAG)
					end
					model.Parent = root
					ctx.MapPieceView.keep(model, root)
				end
				return model ~= nil or not ctx.MapPieceView.isComing(landmark.Piece)
			end,
		})
		if landmark.Piece == STAND then
			stands += 1
			local index = stands
			table.insert(jobs, {
				at = at.Position,
				run = function(): boolean
					showCart(index, at, root)
					return true
				end,
			})
		end
	end
	return jobs
end

-- Puts last in `jobs`, which are done from the end, those nearest to where the player is or, before they are
-- anywhere, to the plaza.
local function sortByNear(jobs: { Job })
	local ownPosition = ctx.deps.ownPosition
	local from = (if ownPosition then ownPosition() else nil) or Vector3.zero
	local away: { [Job]: number } = {}
	for _, job in jobs do
		away[job] = Vector2.new(job.at.X - from.X, job.at.Z - from.Z).Magnitude
	end
	table.sort(jobs, function(a: Job, b: Job): boolean
		return away[a] > away[b]
	end)
end

-- Does jobs from the end of `jobs` for SLICE_SECONDS and takes them out; those whose mesh is still on
-- its way go to the front, and each is asked at most once a frame.
local function work(jobs: { Job })
	local clock = ctx.deps.clock
	local deadline = if clock then clock() + SLICE_SECONDS else 0
	for _ = 1, #jobs do
		-- Out before it runs: one that throws is lost, not tried for ever.
		local job = table.remove(jobs) :: Job
		if not job.run() then
			table.insert(jobs, 1, job)
		end
		if clock == nil or clock() >= deadline then
			return
		end
	end
end

-- Stores dependencies and creates state. Must not yield.
function LandmarkView.init(context: ClientContext)
	ctx = context
end

-- Makes the folder of the pieces and, once their meshes are there, a few of them each frame until all
-- stand; then it lets go of the frame.
function LandmarkView.start()
	local worldRoot, frame = ctx.deps.worldRoot, ctx.deps.frame
	if worldRoot == nil or frame == nil or ctx.deps.mapPieces == nil then
		return
	end
	local root: Folder = connections:Add(Instance.new("Folder"))
	root.Name = FOLDER_NAME
	root.Parent = worldRoot
	local jobs = plan(root)
	local isSorted = false
	local connection
	connection = connections:Connect(frame, function()
		if not ctx.MapPieceView.isReady() then
			return
		end
		debug.profilebegin("LandmarkView")
		if not isSorted then
			isSorted = true
			sortByNear(jobs)
		end
		work(jobs)
		debug.profileend()
		if #jobs == 0 and connection then
			connections:Remove(connection)
		end
	end)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.LandmarkViewController = LandmarkView

return controller
