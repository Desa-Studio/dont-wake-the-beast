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

-- A player whose character is there: what they wear of ours, if anything, and whether the server said they
-- wear nothing, which it has not said yet of who has just come in.
type Seen = { read character: Instance, worn: Outfit.Worn?, wasOff: boolean }

local SCOPE = "PajamasView"

local PajamasView = {}

PajamasView.name = SCOPE

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local seen: { [number]: Seen } = {}
-- When papers last flew around each player.
local cheered: { [number]: number } = {}
-- One part of each mesh, to copy; a mesh that has not come is not there.
local templates: Outfit.Templates = {}
local sinceLook = 0
-- How many times the meshes were asked for, and in how long they are again; nil when nothing is missing.
local tries = 0
local retryIn: number? = nil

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

-- Throws papers around `userId`, who is `at`, if they are near and it has been a while.
local function cheer(userId: number, at: Vector3)
	local clock, cameraPosition = ctx.deps.clock or os.clock, ctx.deps.cameraPosition
	local camera, last = if cameraPosition then cameraPosition() else nil, cheered[userId]
	local isFar = camera ~= nil and (at - camera).Magnitude > Config.CheerStuds
	if isFar or (last and clock() - last < Config.CheerSeconds) then
		return
	end
	cheered[userId] = clock()
	ctx.Effects.cheer(CFrame.new(at), Config.Glitter)
end

-- Dresses or undresses `player`, whose character has `root`, as the server says.
local function check(userId: number, player: Instance, root: BasePart)
	local character = root.Parent
	if character == nil then
		return
	end
	local before = seen[userId]
	local entry: Seen = if before and before.character == character
		then before
		else { character = character, worn = nil, wasOff = false }
	if entry ~= before then
		drop(userId)
		seen[userId] = entry
	end
	local worn, said = entry.worn, player:GetAttribute(Config.Attribute)
	if said ~= true then
		undress(entry)
		entry.wasOff = said == false
	elseif worn == nil then
		entry.worn = Outfit.wear(character, templates)
		if entry.wasOff then
			cheer(userId, root.Position)
		end
	elseif worn.isStale then
		Outfit.refresh(worn)
	end
end

local function look()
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
	for userId in cheered do
		if here[userId] == nil then
			cheered[userId] = nil
		end
	end
	for userId, player in here do
		local root = rootOf(userId)
		if root then
			check(userId, player, root)
		else
			-- Too far to be here: what comes back later may be new.
			drop(userId)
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

-- Has the mesh of `piece` be the template `name`: it weighs nothing and touches nothing. It yields. Returns whether
-- it came; whoever is dressed without it is dressed again.
local function bring(make: (meshId: string) -> BasePart, name: string, piece: Config.Piece): boolean
	local isMade, part = pcall(make, piece.MeshId)
	if not isMade then
		Log.warn(SCOPE, `the {name} of the pajamas did not come: {part}`)
		return false
	end
	part.Anchored = false
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.Massless = true
	part.Color = Color3.new(1, 1, 1)
	part.Material = Enum.Material.SmoothPlastic
	templates[name] = part
	for _, entry in seen do
		if entry.worn then
			entry.worn.isStale = true
		end
	end
	return true
end

-- Asks for the meshes that are missing, and again for as long as one does not come.
local function ask(make: (meshId: string) -> BasePart)
	local hasAll = true
	-- Reason: read by the name of each piece.
	for name, piece in Config.Pieces :: any do
		if templates[name] == nil and not bring(make, name, piece) then
			hasAll = false
		end
	end
	tries += 1
	if hasAll then
		retryIn = nil
	else
		retryIn = if tries < Config.Tries then Config.RetrySeconds else Config.LateRetrySeconds
	end
end

-- The one loop of the module.
local function step(seconds: number)
	debug.profilebegin(SCOPE)
	sinceLook += seconds
	if sinceLook >= BeastLook.ViewCheckSeconds then
		sinceLook = 0
		look()
	end
	swing(seconds)
	local make = ctx.deps.createMeshPart
	if retryIn and make then
		retryIn -= seconds
		if retryIn <= 0 then
			retryIn = nil
			connections:Add(task.spawn(ask, make))
		end
	end
	debug.profileend()
end

-- Stores dependencies. Must not yield.
function PajamasView.init(context: ClientContext)
	ctx = context
end

-- Makes the pieces, once, and follows the players. Whoever is dressed before a piece comes gets it then.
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
		ask(make)
		-- Before anybody needs them: the first rebirth shows them at once.
		if ctx.deps.preload then
			ctx.deps.preload({ Config.Shirt, Config.Pants })
		end
	end))
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.PajamasViewController = PajamasView

return controller
