--!strict
-- Effects: what the client shows of what happens, and changes nothing of the game: the bursts that
-- celebrate what the player did (Celebrations, over Bursts, Figures and Flash), the tantrum of a
-- beast that gets away awake (Tantrum), the shake of the camera when something hits the player or
-- they lose a beast (CameraShake), what they feel in their hands (Haptics) and the beacon over each loose beast (Beacons). A beast with a good
-- mutation is a show of its own (spec 007, J4): its gleam from near (Gleams), its pillar from anywhere
-- (Pillars), three seconds of the whole server for a Shadow (Omen), the star that makes one
-- (FallingStar), its trail on the way home (Trails) and its light in the pen (Auras). Every effect comes from a reserve and goes back
-- to it: nothing is made twice.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local OmenLight = require(ReplicatedStorage.Shared.Config.OmenLight)
local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Haptic = require(ReplicatedStorage.Shared.Types.Haptic)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Wonder = require(ReplicatedStorage.Shared.Types.Wonder)
local Arrivals = require(script.Arrivals)
local Auras = require(script.Auras)
local Beacons = require(script.Beacons)
local Bursts = require(script.Bursts)
local CameraShake = require(script.CameraShake)
local Celebrations = require(script.Celebrations)
local FallingStar = require(script.FallingStar)
local Flash = require(script.Flash)
local Gleams = require(script.Gleams)
local Haptics = require(script.Haptics)
local Omen = require(script.Omen)
local Pillars = require(script.Pillars)
local Sheets = require(script.Sheets)
local Tantrum = require(script.Tantrum)
local Trails = require(script.Trails)

type ClientContext = ClientContext.ClientContext

local FOLDER_NAME = "Effects"

local Effects = {}

Effects.name = "Effects"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local detail: Creature.Detail = "High"
-- Whether the player asked Roblox for less motion: they see what `Low` shows.
local isStill = false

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
	if model.PrimaryPart == nil then
		return
	end
	Tantrum.play(model)
	ctx.BeastView.shake(model, BeastLook.TantrumSeconds)
	if model:GetAttribute("LostBy") == ctx.deps.userId then
		CameraShake.start(ownHumanoid(), EffectLooks.LostShake)
	end
end

-- Shakes the camera on a bump, and harder when it was a wild beast or a mother.
local function onNotice(notice: TripTypes.Notice)
	if notice.kind ~= "bump" then
		return
	end
	local isRam = notice.hazard == "ram" or notice.hazard == "guard"
	CameraShake.start(ownHumanoid(), if isRam then EffectLooks.RamShake else nil)
	if isRam then
		Celebrations.hit()
	end
end

-- Tells each part how much shows now.
local function applyDetail()
	local shown: Creature.Detail = if isStill then "Low" else detail
	for _, part in { Tantrum, Bursts, Celebrations, Omen, Arrivals, Pillars, FallingStar } do
		part.setDetail(shown)
	end
	for _, part in { Gleams, Trails, Auras } do
		part.setDetail(shown)
	end
end

-- The player may ask Roblox for less motion at any time.
local function watchStill()
	if CameraShot.isStill() ~= isStill then
		isStill = not isStill
		applyDetail()
	end
end

-- Has the player feel something that hits `at`: a shake as `look` says, weaker the farther it is and none
-- past `studs`. Returns whether they are near enough to feel it.
local function feel(at: Vector3, look: EffectLooks.Shake, studs: number): boolean
	local ownPosition = ctx.deps.ownPosition
	local here = if ownPosition then ownPosition() else nil
	local distance = if here then (here - at).Magnitude else math.huge
	if distance >= studs or isStill or detail == "Low" then
		return false
	end
	local share = 1 - distance / studs
	CameraShake.start(ownHumanoid(), { Seconds = look.Seconds, Studs = look.Studs * share })
	return true
end

-- The bolt of a Shadow fell at `at`.
local function onStrike(at: Vector3)
	if feel(at, WonderLooks.Omen.Shake, WonderLooks.Omen.NearStuds) then
		Flash.play(WonderLooks.Omen.FlashShare)
	end
end

-- A rare beast has just come: a Shadow stops the whole server, and a Crystal bursts out of the ground.
local function onWonder(view: Wonder.WonderView)
	if view.kind == "Shadow" then
		Omen.play(view)
	elseif view.kind == "Crystal" and not view.fell then
		Arrivals.play(view)
	end
end

-- The star `view` fell and changed its beast.
local function onStarFell(view: Wonder.StarView)
	local at = Vector3.new(view.x, 1, view.z)
	Bursts.play("StarFall", CFrame.new(at))
	if view.kind then
		Effects.burst(view.kind, CFrame.new(at))
	end
	feel(at, WonderLooks.Star.Shake, WonderLooks.Star.ShakeStuds)
end

-- A beast comes out of the ground, in the biome it was born in or, for a stray, the one it went to.
local function onSprouted(model: Model)
	local species, body = model:GetAttribute("Species"), model.PrimaryPart
	if body and type(species) == "string" and BeastRegistry.has(species) then
		local biome = model:GetAttribute("Stray") or BeastRegistry.get(species).biome
		Bursts.play(`{biome}Sprout`, body.CFrame * CFrame.new(0, -body.Size.Y / 2, 0))
	end
end

-- Darkens the place `share` of the way to the light of an omen.
local function darken(share: number)
	ctx.AmbienceView.setLayer("omen", OmenLight, share)
end

-- The one loop of the module.
local function step(seconds: number)
	debug.profilebegin("Effects")
	watchStill()
	CameraShake.step(seconds, ownHumanoid)
	Haptics.step()
	Tantrum.step(seconds)
	Bursts.step(seconds)
	Flash.step(seconds)
	Celebrations.step(seconds)
	Beacons.step(seconds, ctx.BeastView)
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	Omen.step(seconds, camera, darken, onStrike)
	Arrivals.step(seconds, Effects.burst)
	Pillars.step(seconds, camera)
	FallingStar.step(seconds, camera)
	Gleams.step(seconds, camera, Effects.burst)
	Trails.step(seconds, camera)
	Auras.step(seconds, camera)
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
		Omen.mount(folder)
		Arrivals.mount(folder)
		Pillars.mount(folder, ctx)
		FallingStar.mount(folder, ctx)
		Gleams.mount(folder, ctx)
		Trails.mount(folder, ctx)
		Auras.mount(folder, ctx)
	end
	if guiRoot then
		Flash.mount(guiRoot, connections)
	end
	if ctx.deps.preload then
		Sheets.bring(ctx.deps.preload)
	end
	Celebrations.start(ctx, connections)
	Haptics.start(ctx, connections)
	connections:Connect(ctx.BeastView.Escaped, onEscaped)
	connections:Connect(ctx.BeastView.Sprouted, onSprouted)
	connections:Connect(ctx.NetClient.Noticed, onNotice)
	connections:Connect(ctx.Moments.WonderAppeared, onWonder)
	connections:Connect(ctx.Moments.StarCalled, FallingStar.call)
	connections:Connect(ctx.Moments.StarFell, onStarFell)
	local frame = ctx.deps.frame
	if frame then
		connections:Connect(frame, step)
	end
end

-- How many effects show from now on (decision D98). It may come before `start`: each part keeps it
-- and what it makes later follows it.
function Effects.setDetail(wanted: Creature.Detail)
	detail = wanted
	applyDetail()
end

-- Plays the burst of `mutation` at `at`: when somebody gets the beast, a star makes it or it comes home
-- for the first time. Nothing for a mutation without one.
function Effects.burst(mutation: string, at: CFrame)
	local name = `{mutation}Burst`
	if EffectLooks.Bursts[name] then
		Bursts.play(name, at)
	end
end

-- Throws papers at `at`, some of them of `color`.
function Effects.cheer(at: CFrame, color: Color3)
	Bursts.play("Confetti", at, color)
end

-- Shakes the camera of the player: `strength` times a bump of the way (Types/WorldViews).
function Effects.shake(strength: EffectLooks.Shake)
	CameraShake.start(ownHumanoid(), strength)
end

-- Whether the phone or the gamepad of the player vibrates from now on. It may come before `start`.
function Effects.setVibration(on: boolean)
	Haptics.setOn(on)
end

-- Has the player feel `name`, unless they turned it off or play with a keyboard.
function Effects.vibrate(name: Haptic.Name)
	Haptics.play(name)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.EffectsController = Effects

return controller
