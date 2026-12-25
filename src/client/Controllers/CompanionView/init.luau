--!strict
-- CompanionView: draws, on every client, the beast that follows each player around (spec 007, M1): the one
-- the server names on the Player (Services/Companions), a third of its size, at their side. It goes while
-- its player carries or pulls the cart, and the own one also while the camera is close; it sleeps while
-- they train, jumps for each delivery and, for who taps it, jumps with a heart. The server knows nothing
-- of where it is.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Config = require(ReplicatedStorage.Shared.Config.Companions)
local CompanionRules = require(ReplicatedStorage.Shared.Rules.CompanionRules)
local CompanionWalkRules = require(ReplicatedStorage.Shared.Rules.CompanionWalkRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Hearts = require(script.Hearts)
local Pet = require(script.Pet)

type ClientContext = ClientContext.ClientContext

-- The companion of one player: what is drawn, of which beast and whether of blocks, where it walks, and how
-- many of the deliveries of its player it has cheered.
type Companion = {
	key: string,
	species: string,
	pet: Pet.Pet,
	walk: CompanionWalkRules.Walk?,
	root: BasePart?,
	asleep: boolean,
	cheered: number,
}

local FOLDER_NAME = "CompanionViews"
local NAMES = Config.Attributes

local CompanionView = {}

CompanionView.name = "CompanionView"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local companions: { [number]: Companion } = {}
local folder: Folder? = nil
local sinceCheck = 0
local detail: Creature.Detail = "High"

local function cheersOf(player: Instance): number
	local value = player:GetAttribute(NAMES.Cheers)
	return if type(value) == "number" then value else 0
end

local function drop(userId: number)
	local companion = companions[userId]
	if companion then
		companions[userId] = nil
		Pet.destroy(companion.pet)
	end
end

-- The companion of the player `userId` as the beast `key`: the one there is, or a new one if that was
-- another beast or wears blocks and its creature has arrived. nil for a key without a beast.
local function companionFor(userId: number, player: Instance, key: unknown): Companion?
	local species, mutation = CompanionRules.read(key)
	local known = companions[userId]
	if species == nil then
		drop(userId)
		return nil
	end
	local isOld = known ~= nil
		and (known.key ~= key or (known.pet.root == nil and ctx.BeastView.isCreature(species)))
	if known and not isOld then
		return known
	end
	drop(userId)
	local pet = Pet.new(
		{
			name = `Companion{userId}`,
			species = species,
			mutation = mutation,
			clip = "Idle",
		},
		ctx.BeastView,
		function()
			CompanionView.pat(userId)
		end
	)
	local companion: Companion = {
		key = key :: string,
		species = species,
		pet = pet,
		walk = if known then known.walk else nil,
		root = nil,
		asleep = false,
		cheered = if known then known.cheered else cheersOf(player),
	}
	companions[userId] = companion
	return companion
end

-- Whether the companion of the player `userId`, who is at `root`, is near enough to `camera` to be drawn
-- and, the own one, not in front of it.
local function inSight(userId: number, root: BasePart, camera: Vector3?, isShown: boolean): boolean
	if camera == nil then
		return true
	end
	local studs = (camera - root.Position).Magnitude
	local closest = Config.CloseStuds + if isShown then 0 else Config.CloseMargin
	local isOwn = userId == ctx.deps.userId
	if isOwn and studs < closest then
		return false
	end
	local reach = if detail == "Low" and not isOwn then Config.LowReachStuds else Config.ReachStuds
	return studs < reach + if isShown then Config.ReachMargin else 0
end

local function ownerAt(root: BasePart): CompanionWalkRules.Owner
	local at, look = root.Position, root.CFrame.LookVector
	return { x = at.X, z = at.Z, heading = math.atan2(-look.X, -look.Z) }
end

-- Shows or hides the companion of the player `userId` as the server and the camera have it now.
local function checkPlayer(userId: number, player: Instance, parent: Folder, camera: Vector3?)
	local companion = companionFor(userId, player, player:GetAttribute(NAMES.Key))
	if companion == nil then
		return
	end
	local pet, rootOf = companion.pet, ctx.deps.rootOf
	local root, mood = if rootOf then rootOf(userId) else nil, player:GetAttribute(NAMES.Mood)
	companion.root, companion.asleep = root, mood == "Asleep"
	if root == nil or mood == "Away" or not inSight(userId, root, camera, Pet.isShown(pet)) then
		Pet.hide(pet)
		-- What it does not see it does not cheer later.
		companion.walk, companion.cheered = nil, cheersOf(player)
		return
	end
	if not Pet.isShown(pet) then
		local walk = companion.walk or CompanionWalkRules.behind(ownerAt(root))
		companion.walk = walk
		Pet.show(pet, walk, parent)
	end
	local cheers = cheersOf(player)
	if cheers > companion.cheered then
		Pet.jump(pet, Config.CheerJumps)
	end
	companion.cheered = cheers
end

-- Looks at every player there is, and forgets those who left.
local function check(parent: Folder, camera: Vector3?)
	local players = ctx.deps.players
	local here: { [number]: Instance } = if players then players() else {}
	for userId in companions do
		if here[userId] == nil then
			drop(userId)
		end
	end
	for userId, player in here do
		checkPlayer(userId, player, parent, camera)
	end
end

-- Moves the companion on by `seconds`, after its player.
local function follow(companion: Companion, seconds: number)
	local walk, root = companion.walk, companion.root
	if walk == nil or root == nil or root.Parent == nil then
		return
	end
	local owner = ownerAt(root)
	local bed = if companion.asleep then { x = owner.x + Config.BedStuds, z = owner.z } else nil
	local now = CompanionWalkRules.step(walk, owner, seconds, bed)
	companion.walk = now
	local doing = CompanionWalkRules.doing(now, companion.asleep)
	Pet.step(companion.pet, now, doing, seconds, ctx.BeastView)
end

-- The one loop of the module: who has a companion a few times per second, and the companions every frame.
local function step(seconds: number)
	debug.profilebegin("CompanionView")
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	sinceCheck += seconds
	if folder and sinceCheck >= BeastLook.ViewCheckSeconds then
		sinceCheck = 0
		check(folder, camera)
	end
	for _, companion in companions do
		follow(companion, seconds)
	end
	Hearts.step(seconds, camera)
	debug.profileend()
end

-- Measures again the companion whose `drawing` has just changed into its mutation.
local function onDressed(drawing: Model)
	for _, companion in companions do
		if companion.pet.drawing == drawing then
			Pet.measure(companion.pet, ctx.BeastView)
		end
	end
end

-- Stores dependencies and creates state. Must not yield.
function CompanionView.init(context: ClientContext)
	ctx = context
end

-- Makes the folder of the drawings and starts the loop.
function CompanionView.start()
	local worldRoot = ctx.deps.worldRoot
	if worldRoot then
		local views: Folder = connections:Add(Instance.new("Folder"))
		views.Name = FOLDER_NAME
		views.Parent = worldRoot
		folder = views
	end
	connections:Add(function()
		for userId in companions do
			drop(userId)
		end
		Hearts.clear()
	end)
	connections:Connect(ctx.BeastView.Dressed, onDressed)
	local frame = ctx.deps.frame
	if frame then
		connections:Connect(frame, step)
	end
end

-- How much of them shows from now on: with "Low", of those of the others only the ones near the camera.
function CompanionView.setDetail(wanted: Creature.Detail)
	detail = wanted
end

-- What a tap on the companion of the player `userId` does, on this client alone: it jumps, with a heart.
function CompanionView.pat(userId: number)
	local companion, parent = companions[userId], folder
	if companion and parent and Pet.isShown(companion.pet) and companion.pet.jumps == 0 then
		Pet.jump(companion.pet, Config.TapJumps)
		Hearts.rise(Pet.top(companion.pet), parent)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.CompanionViewController = CompanionView

return controller
