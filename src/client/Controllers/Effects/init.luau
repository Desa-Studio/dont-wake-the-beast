--!strict
-- Effects: what the client shows of what happens, and changes nothing of the game: the bursts that
-- celebrate what the player did (Celebrations, over Bursts, Figures and Flash), the tantrum of a
-- beast that gets away awake (Tantrum), the shake of the camera when something hits the player or
-- they lose a beast (CameraShake) and the beacon over each loose beast (Beacons). Every effect
-- comes from a reserve and goes back to it: nothing is made twice.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Beacons = require(script.Beacons)
local Bursts = require(script.Bursts)
local CameraShake = require(script.CameraShake)
local Celebrations = require(script.Celebrations)
local Flash = require(script.Flash)
local Tantrum = require(script.Tantrum)

type ClientContext = ClientContext.ClientContext

local FOLDER_NAME = "Effects"

local Effects = {}

Effects.name = "Effects"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()

-- The Humanoid of the local character, or nil while it has none.
local function ownHumanoid(): Humanoid?
	local rootOf, userId = ctx.deps.rootOf, ctx.deps.userId
	local root = if rootOf and userId then rootOf(userId) else nil
	local character = root and root.Parent
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

-- Plays the tantrum of `model`, a beast that just got away awake, where its body is. Whoever lost
-- it feels it too.
local function onEscaped(model: Model)
	local body = model.PrimaryPart
	if body == nil then
		return
	end
	Tantrum.play(body.CFrame)
	ctx.BeastView.shake(model, BeastLook.TantrumSeconds)
	if model:GetAttribute("LostBy") == ctx.deps.userId then
		CameraShake.start(ownHumanoid(), EffectLooks.LostShake)
	end
end

-- Shakes the camera on a bump, and harder when it was a wild beast.
local function onNotice(notice: TripTypes.Notice)
	if notice.kind ~= "bump" then
		return
	end
	local isRam = notice.hazard == "ram"
	CameraShake.start(ownHumanoid(), if isRam then EffectLooks.RamShake else nil)
	if isRam then
		Celebrations.hit()
	end
end

-- The one loop of the module.
local function step(seconds: number)
	debug.profilebegin("Effects")
	CameraShake.step(seconds, ownHumanoid)
	Tantrum.step(seconds)
	Bursts.step(seconds)
	Flash.step(seconds)
	Celebrations.step(seconds)
	Beacons.step(seconds, ctx.BeastView)
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function Effects.init(context: ClientContext)
	ctx = context
end

-- Makes the folder of the effects and follows what is worth showing, and the frames.
function Effects.start()
	local worldRoot, guiRoot = ctx.deps.worldRoot, ctx.deps.guiRoot
	if worldRoot then
		local folder: Folder = connections:Add(Instance.new("Folder"))
		folder.Name = FOLDER_NAME
		folder.Parent = worldRoot
		Tantrum.mount(folder)
		Bursts.mount(folder)
		Beacons.mount(folder)
	end
	if guiRoot then
		Flash.mount(guiRoot, connections)
	end
	Celebrations.start(ctx, connections)
	connections:Connect(ctx.BeastView.Escaped, onEscaped)
	connections:Connect(ctx.NetClient.Noticed, onNotice)
	local frame = ctx.deps.frame
	if frame then
		connections:Connect(frame, step)
	end
end

-- How many effects show from now on (decision D98). It may come before `start`: each part keeps it
-- and what it makes later follows it.
function Effects.setDetail(detail: Creature.Detail)
	Tantrum.setDetail(detail)
	Bursts.setDetail(detail)
	Celebrations.setDetail(detail)
end

-- Shakes the camera of the player: `strength` times a bump of the way (Types/WorldViews).
function Effects.shake(strength: EffectLooks.Shake)
	CameraShake.start(ownHumanoid(), strength)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.EffectsController = Effects

return controller
