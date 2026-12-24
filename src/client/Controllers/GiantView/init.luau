--!strict
-- GiantView: what a giant that wakes up looks like in the world (spec 007, G1): it breathes faster, its
-- birds fly off, the ground beats, its eyes open and the place gets the colour of dusk, all of it by how
-- calm it is; then it yawns and a warm wave crosses the map, or it sneezes and the leaves do. With the
-- effects at their lowest, or for who asked for less motion, there are its eyes, the lights and the words.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Giant)
local Looks = require(ReplicatedStorage.Shared.Config.GiantLooks)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local AmbienceRules = require(ReplicatedStorage.Shared.Rules.AmbienceRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local GiantTypes = require(ReplicatedStorage.Shared.Types.Giant)
local Blows = require(script.Blows)
local Eyes = require(script.Eyes)
local Flock = require(script.Flock)
local Spots = require(script.Spots)
local Wave = require(script.Wave)

type ClientContext = ClientContext.ClientContext

local NAME = "GiantView"
local FOLDER_NAME = "GiantViews"
local LAYER = "giant"
-- An ending older than this when it is first heard of already happened: who comes in then sees none of it.
local FRESH_SECONDS = 3
-- How long the dusk takes to go, from all of it, in seconds.
local DUSK_SECONDS = 2.5

local GiantView = {}

GiantView.name = NAME

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local isShown = true
-- The giant it draws, and what it did in the last frame.
local current: string? = nil
local stage: GiantTypes.Stage? = nil
local ending: GiantTypes.Ending? = nil
local elapsed = 0
-- Seconds since the last beat of the ground, how much dusk there is and whether the sneeze went off.
local sinceBeat, dusk = 0, 0
local hasSneezed = false

local function serverNow(): number
	local clock = ctx.deps.serverTime or ctx.deps.clock or os.clock
	return clock()
end

-- Where the player is, or where they look from.
local function ownPlace(): Vector3
	local ownPosition, cameraPosition = ctx.deps.ownPosition, ctx.deps.cameraPosition
	local place = if ownPosition then ownPosition() else nil
	return place or (if cameraPosition then cameraPosition() else nil) or Vector3.zero
end

local function isMoving(): boolean
	return isShown and not CameraShot.isStill()
end

-- A smooth hump: 0 at both ends of `done`, from 0 to 1, and 1 in the middle.
local function hump(done: number): number
	return if done > 0 and done < 1 then math.sin(done * math.pi) ^ 2 else 0
end

-- How it breathes `since` seconds after its ending.
local function endingStir(since: number): { depth: number, pace: number, push: number }
	if ending == "Calmed" then
		return { depth = 1, pace = 1, push = Looks.Yawn.Push * hump(since / Looks.Yawn.Seconds) }
	end
	local itch = math.clamp(since / Config.SneezeSeconds, 0, 1)
	local after = since - Config.SneezeSeconds
	local push = if after < 0
		then -Looks.Sneeze.Back * itch ^ 2
		else Looks.Sneeze.Forth * hump(after / Looks.Sneeze.Seconds)
	return { depth = 1, pace = 1, push = push }
end

-- Has the giant of `view` breathe by what goes on.
local function stir(view: GiantTypes.GiantView, open: number)
	local names = Looks.Faces[view.name].Pieces
	if not isMoving() then
		ctx.SceneryView.stir(names, nil)
		return
	end
	if stage == "Ending" then
		ctx.SceneryView.stir(names, endingStir(serverNow() - (view.endedAt or 0)))
		return
	end
	local wild = if stage == "Waking" then open else 0
	ctx.SceneryView.stir(names, {
		depth = math.lerp(Looks.Stirring.Depth, Looks.Awake.Depth, wild),
		pace = math.lerp(Looks.Stirring.Pace, Looks.Awake.Pace, wild),
		push = 0,
	})
end

-- Lets the ground beat: slowly as it stirs, and by how open its eyes are as it wakes up.
local function beat(view: GiantTypes.GiantView, seconds: number, open: number)
	sinceBeat += seconds
	local every = if stage == "Stirring" then Looks.Beat.StirSeconds else Looks.Beat.WakeSeconds
	if stage == "Ending" or sinceBeat < every then
		return
	end
	sinceBeat = 0
	Blows.beat()
	Blows.breathe()
	local away = (Looks.Faces[view.name].Nose - ownPlace()).Magnitude
	local strength = (1 - away / Looks.Beat.Reach) * math.lerp(0.5, 1, open)
	if strength > 0 then
		ctx.Effects.shake({ Seconds = Looks.Beat.Seconds, Studs = Looks.Beat.Studs * strength })
	end
end

-- The sneeze goes off once its nose itched long enough: the wave, the shake and all that was in its nose.
local function sneeze(view: GiantTypes.GiantView)
	local since = serverNow() - (view.endedAt or 0)
	if ending ~= "Sneezed" or hasSneezed or since < Config.SneezeSeconds then
		return
	end
	hasSneezed = true
	if isMoving() and since < FRESH_SECONDS + Config.SneezeSeconds then
		Blows.sneeze()
		Wave.send("Sneezed", Looks.Faces[view.name].Nose.Z)
		ctx.Effects.shake(Looks.SneezeShake)
	end
end

-- What happens once as each stage begins.
local function turnTo(view: GiantTypes.GiantView, now: GiantTypes.Stage)
	stage = now
	sinceBeat = math.huge
	if now == "Stirring" and isMoving() then
		Flock.scatter(Looks.Faces[view.name].Crown)
	elseif now == "Ending" then
		ending, hasSneezed = view.ending, false
		local isFresh = serverNow() - (view.endedAt or 0) < FRESH_SECONDS
		if view.ending == "Calmed" and isMoving() and isFresh then
			Blows.breathe()
			Wave.send("Calmed", Looks.Faces[view.name].Nose.Z)
		end
	end
end

-- Lets go of the giant it drew.
local function leave()
	if current then
		ctx.SceneryView.stir(Looks.Faces[current].Pieces, nil)
	end
	current, stage, ending = nil, nil, nil
	Eyes.clear()
	Spots.hide()
	Blows.stop()
end

-- Lays over the place the dusk of the giant and the light of the wave that goes by, one into the other.
local function shine(seconds: number, wanted: number, wave: Looks.Wave?, share: number)
	local step = seconds / DUSK_SECONDS
	dusk += math.clamp(wanted - dusk, -step, step)
	local dark = Looks.LightShare * dusk
	local warm = if wave then wave.Share * share else 0
	local look = if wave and warm > 0
		then AmbienceRules.between(Looks.Light, wave.Light, warm / (warm + dark))
		else Looks.Light
	ctx.AmbienceView.setLayer(LAYER, look, math.max(dark, warm))
end

local function drawSpots(view: GiantTypes.GiantView)
	if stage == "Ending" then
		Spots.hide()
		return
	end
	local cameraPosition = ctx.deps.cameraPosition
	local place = ownPlace()
	Spots.show(
		view.name,
		(if cameraPosition then cameraPosition() else nil) or place,
		if view.calming then place else nil,
		elapsed,
		not isMoving()
	)
end

-- The one loop of the module.
local function step(seconds: number)
	local view = ctx.GiantControls.view()
	if view == nil and current == nil and dusk == 0 and not Wave.isOn() then
		return
	end
	debug.profilebegin(NAME)
	elapsed += seconds
	local open = ctx.GiantControls.eyeOpen()
	if view == nil or view.name ~= current then
		leave()
	end
	if view then
		if current == nil then
			current = view.name
			Blows.moveTo(view.name)
		end
		local now = ctx.GiantControls.stage()
		if now and now ~= stage then
			turnTo(view, now)
		end
		stir(view, open)
		if isMoving() then
			beat(view, seconds, open)
		end
		sneeze(view)
		local face = Looks.Faces[view.name]
		Eyes.show(
			view.name,
			open,
			ctx.SceneryView.liftOf(face.Pieces[1], face.Eyes[1].At.Y),
			elapsed
		)
		drawSpots(view)
	end
	Flock.step(seconds)
	Blows.step(seconds)
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	local wave, share = Wave.step(seconds, ownPlace(), camera)
	local isUp = view ~= nil and stage ~= "Ending"
	shine(seconds, if isUp then math.max(0.35, open) else 0, wave, share)
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function GiantView.init(context: ClientContext)
	ctx = context
end

-- Makes what any giant needs, once, and starts the loop.
function GiantView.start()
	local worldRoot, frame = ctx.deps.worldRoot, ctx.deps.frame
	if worldRoot == nil or frame == nil then
		return
	end
	local folder: Folder = connections:Add(Instance.new("Folder"))
	folder.Name = FOLDER_NAME
	folder.Parent = worldRoot
	for _, part in { Eyes, Spots, Flock, Blows, Wave } do
		part.mount(folder)
		connections:Add(part.clear)
	end
	connections:Connect(frame, step)
end

-- With "Low" there is no motion but that of its eyes: the lights, the dusk and the words stay.
function GiantView.setDetail(detail: Creature.Detail)
	isShown = detail ~= "Low"
	if not isShown then
		Flock.stop()
		Blows.stop()
		Wave.stop()
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.GiantViewController = GiantView

return controller
