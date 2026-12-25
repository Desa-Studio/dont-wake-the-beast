--!strict
-- PajamasView: dresses, on every client, each player the server says wears the pajamas of the first rebirth
-- (Services/Pajamas; spec 012, AL). A few times per second it looks at who does, and every frame it swings the
-- tail of the caps that are near. Papers fly around who puts them on.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Config = require(ReplicatedStorage.Shared.Config.Pajamas)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Outfit = require(script.Outfit)

type ClientContext = ClientContext.ClientContext

-- A player whose character is there: what they wear of ours, if anything.
type Seen = { read character: Instance, worn: Outfit.Worn? }

local SCOPE = "PajamasView"

local PajamasView = {}

PajamasView.name = SCOPE

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local seen: { [number]: Seen } = {}
local templates: Outfit.Templates? = nil
local sinceLook = 0

local function undress(entry: Seen)
	if entry.worn then
		Outfit.takeOff(entry.worn)
		entry.worn = nil
	end
end

local function drop(userId: number)
	local entry = seen[userId]
	if entry then
		seen[userId] = nil
		undress(entry)
	end
end

-- Dresses or undresses `player`, whose character has `root`, as the server says.
local function check(userId: number, player: Instance, root: BasePart, made: Outfit.Templates)
	local character = root.Parent
	if character == nil then
		return
	end
	local before = seen[userId]
	local isNews = before ~= nil and before.character == character
	local entry: Seen = if before and isNews then before else { character = character, worn = nil }
	if not isNews then
		drop(userId)
		seen[userId] = entry
	end
	local worn = entry.worn
	if player:GetAttribute(Config.Attribute) ~= true then
		undress(entry)
	elseif worn == nil then
		entry.worn = Outfit.wear(character, made)
		if isNews then
			ctx.Effects.cheer(CFrame.new(root.Position), Config.Glitter)
		end
	elseif worn.isStale then
		Outfit.refresh(worn)
	end
end

local function look(made: Outfit.Templates)
	local players, rootOf = ctx.deps.players, ctx.deps.rootOf
	if players == nil or rootOf == nil then
		return
	end
	local here = players()
	for userId in seen do
		if here[userId] == nil then
			drop(userId)
		end
	end
	for userId, player in here do
		local root = rootOf(userId)
		if root then
			check(userId, player, root, made)
		end
	end
end

-- Swings the tails near the camera.
local function swing(seconds: number)
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	if camera == nil or GuiService.ReducedMotionEnabled then
		return
	end
	for _, entry in seen do
		local worn = entry.worn
		local tail = if worn then worn.tail else nil
		if worn and tail and (tail.head.Position - camera).Magnitude < Config.SwingStuds then
			Outfit.step(worn, seconds)
		end
	end
end

-- The one loop of the module.
local function step(seconds: number)
	if templates == nil then
		return
	end
	debug.profilebegin(SCOPE)
	sinceLook += seconds
	if sinceLook >= BeastLook.ViewCheckSeconds then
		sinceLook = 0
		look(templates)
	end
	swing(seconds)
	debug.profileend()
end

-- One part of the mesh of `piece`, to copy: it weighs nothing and touches nothing. It yields.
local function templateOf(make: (meshId: string) -> BasePart, piece: Config.Piece): BasePart
	local part = make(piece.MeshId)
	part.Anchored = false
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.Massless = true
	part.Color = Color3.new(1, 1, 1)
	part.Material = Enum.Material.SmoothPlastic
	return part
end

-- Stores dependencies. Must not yield.
function PajamasView.init(context: ClientContext)
	ctx = context
end

-- Makes the pieces, once, and follows the players. Whoever is there before the pieces are is dressed when they come.
function PajamasView.start()
	connections:Add(function()
		for userId in seen do
			drop(userId)
		end
	end)
	local make, frame = ctx.deps.createMeshPart, ctx.deps.frame
	if make == nil or frame == nil then
		return
	end
	connections:Connect(frame, step)
	-- In its own thread: making a mesh yields.
	connections:Add(task.spawn(function()
		local pieces = Config.Pieces
		local isMade, made = pcall(function(): Outfit.Templates
			return {
				Cap = templateOf(make, pieces.Cap),
				Tail = templateOf(make, pieces.Tail),
				Slipper = templateOf(make, pieces.Slipper),
			}
		end)
		if not isMade then
			Log.warn(SCOPE, `no pajamas: {made}`)
			return
		end
		templates = made
		-- Before anybody needs them: the first rebirth shows them at once.
		if ctx.deps.preload then
			ctx.deps.preload({ Config.Shirt, Config.Pants })
		end
	end))
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.PajamasViewController = PajamasView

return controller
