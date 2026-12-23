--!strict
-- GateView: takes away, on this client alone, the gate of each biome its player has open (decision
-- D78), and dims the closed ones. The gate is one part for everybody, so only its
-- LocalTransparencyModifier changes, and only here; who may walk through is the server's
-- (World/Characters). A gate the player has just bought flashes, throws sparks where they stand and
-- fades, once no panel covers it. With less detail that light has no glow and no sparks (decision D98).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext

-- The gate of `biome`: how much of its goodbye is left, in seconds, and whether that already runs.
-- A biome without a goodbye has its gate simply there or not.
type Goodbye = { left: number, running: boolean }

-- Where World/Map and World/Strips put each gate: <root>/World/<biome>/Gate.
local MAP_NAME = "World"
local GATE_NAME = "Gate"
-- How often the gates are looked up again: they stream in and out with the world.
local CHECK_SECONDS = 0.25
-- The goodbye: how long it takes and how much of it is the flash before the fade.
local SECONDS = 1.4
local FLASH_SHARE = 0.25
-- How much of the light of a closed gate is taken away: at full neon, two in a row burn to white and
-- hide the biome behind them.
local CLOSED_FADE = 0.7
-- The flash and the sparks: a curtain of light on the gate, in studs.
local COLOR = Color3.fromRGB(120, 255, 200)
local CURTAIN = Vector3.new(60, 24, 1)
-- How see-through the curtain starts: a player at the gate has it all over the screen.
local CURTAIN_FADE = 0.6
local SPARKS = 160

local GateView = {}

GateView.name = "GateView"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local goodbyes: { [string]: Goodbye } = {}
local sinceCheck = 0
local curtain: Part? = nil
local sparks: ParticleEmitter? = nil
-- What the settings asked for, maybe before `start`.
local detail: Creature.Detail = "High"

-- The part of the gate of `biome` while it is streamed in.
local function gateOf(biome: string): BasePart?
	local root = ctx.deps.worldRoot
	local map = root and root:FindFirstChild(MAP_NAME)
	local strip = map and map:FindFirstChild(biome)
	local gate = strip and strip:FindFirstChild(GATE_NAME)
	return if gate and gate:IsA("BasePart") then gate else nil
end

-- How hidden the gate of `biome` is now, from CLOSED_FADE to 1.
local function hiddenOf(biome: string): number
	local goodbye = goodbyes[biome]
	if goodbye == nil then
		return if ctx.BiomeControls.isOpen(biome) then 1 else CLOSED_FADE
	end
	local done = 1 - goodbye.left / SECONDS
	local gone = math.clamp((done - FLASH_SHARE) / (1 - FLASH_SHARE), 0, 1)
	return CLOSED_FADE + (1 - CLOSED_FADE) * gone
end

-- Writes on every gate that is streamed in how hidden it is.
local function show()
	for index, biome in WorldLayout.biomes() do
		local gate = if index > 1 then gateOf(biome) else nil
		if gate then
			gate.LocalTransparencyModifier = hiddenOf(biome)
		end
	end
end

-- Gives the curtain the look of the detail of now. Out of it, the sparks that fly are gone too.
local function dress()
	local part, emitter = curtain, sparks
	if part and emitter then
		local isLow = detail == "Low"
		part.Material = if isLow then Enum.Material.SmoothPlastic else Enum.Material.Neon
		emitter.Parent = if isLow then nil else part
	end
end

local function buildSparks(): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Sparks"
	emitter.Enabled = false
	emitter.Color = ColorSequence.new(Color3.new(1, 1, 1), COLOR)
	emitter.LightEmission = 1
	emitter.Lifetime = NumberRange.new(0.7, 1.5)
	emitter.Speed = NumberRange.new(6, 18)
	emitter.SpreadAngle = Vector2.new(60, 60)
	emitter.Acceleration = Vector3.new(0, -12, 0)
	emitter.Size = NumberSequence.new(0.9, 0)
	-- Towards the plaza (+Z), where the player comes from.
	emitter.EmissionDirection = Enum.NormalId.Back
	return emitter
end

-- Makes the curtain of light, hidden, under `parent`: one, played again for each gate.
local function buildCurtain(parent: Instance, trove: Packages.Trove)
	local part = Instance.new("Part")
	part.Name = "GateCurtain"
	part.Color = COLOR
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Size = CURTAIN
	curtain, sparks = trove:Add(part), trove:Add(buildSparks())
	dress()
	part.Parent = parent
end

-- Puts the curtain on the gate of `biome`, in front of where the player stands, and throws the
-- sparks.
local function flash(biome: string)
	local part, emitter, ownPosition = curtain, sparks, ctx.deps.ownPosition
	if part == nil or emitter == nil then
		return
	end
	local zone = WorldLayout.gate(biome)
	local here = if ownPosition then ownPosition() else nil
	local reach = math.max(0, zone.size.x / 2 - CURTAIN.X / 2)
	local x = math.clamp(if here then here.X else 0, -reach, reach)
	part.CFrame = CFrame.new(x, CURTAIN.Y / 2, zone.center.z + zone.size.z / 2)
	if detail == "High" then
		emitter:Emit(SPARKS)
	end
end

-- Moves the goodbyes on by `seconds`. One waits while a panel covers the world: the player would
-- miss it.
local function stepGoodbyes(seconds: number)
	for biome, goodbye in goodbyes do
		if not goodbye.running and ctx.PanelControls.current() == nil then
			goodbye.running = true
			flash(biome)
		end
		if goodbye.running then
			goodbye.left -= seconds
			local done = 1 - math.max(0, goodbye.left) / SECONDS
			local light = curtain
			if light then
				light.Transparency = CURTAIN_FADE + (1 - CURTAIN_FADE) * done
			end
			if goodbye.left <= 0 then
				goodbyes[biome] = nil
			end
		end
	end
end

local function step(seconds: number)
	local moving = next(goodbyes) ~= nil
	sinceCheck += seconds
	if not moving and sinceCheck < CHECK_SECONDS then
		return
	end
	debug.profilebegin("GateView")
	sinceCheck = 0
	stepGoodbyes(seconds)
	show()
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function GateView.init(context: ClientContext)
	ctx = context
end

-- Makes the curtain, where the client has a world, and follows the purchases and the frames.
function GateView.start()
	local root = ctx.deps.worldRoot
	if root then
		buildCurtain(root, connections)
	end
	connections:Connect(ctx.BiomeControls.Bought, function(biome: string)
		goodbyes[biome] = { left = SECONDS, running = false }
	end)
	local frame = ctx.deps.frame
	if frame then
		connections:Connect(frame, step)
	end
end

-- How much of the goodbye of a gate shows from now on, of the one that plays too.
function GateView.setDetail(wanted: Creature.Detail)
	detail = wanted
	dress()
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.GateViewController = GateView

return controller
