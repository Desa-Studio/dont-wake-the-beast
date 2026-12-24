--!strict
-- Omen: three seconds of the whole server when a Shadow comes (spec 007, J4): the sky darkens, a violet
-- bolt falls where it sleeps, a wave runs over the ground, the camera shakes a little and a pillar stays.
-- The picture never gets brighter than it was: some players are sensitive to light. In `Low`, or for who
-- asked Roblox for less motion, it neither flashes nor shakes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Wonder = require(ReplicatedStorage.Shared.Types.Wonder)
local Pillars = require(script.Parent.Pillars)
local Ribbons = require(script.Parent.Ribbons)

-- A stretch of the bolt: its light, both its ends in the world and how wide it is next to the trunk.
type Stretch = { stack: Ribbons.Stack, from: Vector3, to: Vector3, width: number }

local LOOK = WonderLooks.Omen
local WHITE = Color3.new(1, 1, 1)
local GRADE, BOLT, WAVE = "OmenGrade", "Bolt", "OmenWave"
-- The stretches of each branch, how long each one is next to one of the trunk and how much thinner.
local TWIGS, TWIG_LENGTH, TWIG_WIDTH = 2, 1.1, 0.45
-- Of the time the bolt is seen: when it is down to half its width, its only dip, and when it is back.
local DIP_AT, DIP_END = 0.25, 0.4
-- How high over the ground the wave runs, and how thick its hoops are.
local WAVE_UP, WAVE_THICK = 0.4, 0.3

local Omen = {}

local parent: Instance? = nil
local grade: ColorCorrectionEffect? = nil
local detail: Creature.Detail = "High"
local stretches: { Stretch } = {}
local ground: Part? = nil
local hoops: { CylinderHandleAdornment } = {}
-- How long the one that plays has been on; nil while none does. Where it falls and whether it struck.
local since: number? = nil
local place = Vector3.zero
local hasStruck = false

local function stretchAt(index: number, folder: Instance): Stretch
	local made = stretches[index]
	if made == nil then
		local stack = Ribbons.build(BOLT, LOOK.Bolt, "bolt")
		stack.spot.Parent = folder
		made = { stack = stack, from = Vector3.zero, to = Vector3.zero, width = 1 }
		stretches[index] = made
	end
	return made
end

-- Works out the way of a bolt that falls on `at`: the same one on every client for the same `seed`.
local function shape(at: Vector3, seed: number, folder: Instance)
	local rng = Random.new(seed)
	local function stray(size: number): Vector3
		return Vector3.new(rng:NextNumber(-size, size), 0, rng:NextNumber(-size, size))
	end
	local joints = { at }
	for index = 1, LOOK.BoltJoints do
		local up = LOOK.BoltHeight * index / LOOK.BoltJoints
		table.insert(joints, at + Vector3.yAxis * up + stray(LOOK.BoltStray))
	end
	for index = 1, LOOK.BoltJoints do
		local trunk = stretchAt(index, folder)
		trunk.from, trunk.to, trunk.width = joints[index], joints[index + 1], 1
	end
	local length = LOOK.BoltHeight / LOOK.BoltJoints * TWIG_LENGTH
	for branch = 1, LOOK.BoltBranches do
		local from = joints[2 + branch * 2]
		local way = (stray(1) - Vector3.yAxis * 0.5).Unit
		for twig = 1, TWIGS do
			local to = from + (way + stray(0.35)) * length
			local piece = stretchAt(LOOK.BoltJoints + (branch - 1) * TWIGS + twig, folder)
			piece.from, piece.to, piece.width = from, to, TWIG_WIDTH / twig
			from = to
		end
	end
end

local function hideBolt()
	for _, stretch in stretches do
		Ribbons.hide(stretch.stack)
	end
end

-- Draws the bolt `done` of its time through, from 0 to 1: whole at once, thinner for an instant, back
-- without its branches and then into a thread.
local function drawBolt(done: number, camera: Vector3?)
	if done < 0 or done >= 1 then
		hideBolt()
		return
	end
	local distance = if camera then (place - camera).Magnitude else 0
	local width = if done < DIP_AT then 1 elseif done < DIP_END then 0.5 else 1 - done * done
	width *= Ribbons.growth(distance)
	for index, stretch in stretches do
		if index > LOOK.BoltJoints and done >= DIP_AT then
			Ribbons.hide(stretch.stack)
			continue
		end
		local from, scale = Ribbons.seen(stretch.from, camera, place)
		local to = Ribbons.seen(stretch.to, camera, place)
		Ribbons.draw(stretch.stack, from, to, width * stretch.width * scale, detail)
	end
end

local function buildWave(folder: Instance): Part
	local spot = Ribbons.spot(WAVE)
	for index, color in LOOK.WaveColors do
		local hoop = Instance.new("CylinderHandleAdornment")
		hoop.Name = `Hoop{index}`
		hoop.Color3 = color
		hoop.Height = WAVE_THICK
		hoop.Visible = false
		hoop.CFrame = CFrame.Angles(math.pi / 2, 0, 0)
		hoop.Adornee = spot
		hoop.Parent = spot
		table.insert(hoops, hoop)
	end
	spot.Parent = folder
	return spot
end

-- Closes a ring on where the bolt will fall, `done` of its way through, from 0 to 1.
local function drawGather(done: number)
	local hoop = hoops[1]
	if hoop then
		local radius = LOOK.GatherStuds * (1 - done * done) + 1
		hoop.Visible = true
		hoop.Radius = radius
		hoop.InnerRadius = radius * 0.86
		hoop.Transparency = 0.9 - 0.75 * done
	end
end

-- Draws the wave `done` of its way through, from 0 to 1.
local function drawWave(done: number)
	local shows = done >= 0 and done < 1
	for index, hoop in hoops do
		hoop.Visible = shows
		if shows then
			local way = 1 - (1 - done) * (1 - done)
			local radius = math.max(LOOK.WaveStuds * way - (index - 1) * LOOK.WaveWidth, 0.5)
			hoop.Radius = radius
			hoop.InnerRadius = math.max(radius - LOOK.WaveWidth * (1 - 0.6 * done), 0)
			hoop.Transparency = 0.25 + 0.75 * done * done
		end
	end
end

-- How dark the picture is at `at`, from 0 to 1: the bolt gives some of it back for an instant.
local function darkness(at: number): number
	local dark = math.min(at / LOOK.DarkAt, (LOOK.Seconds - at) / (LOOK.Seconds - LOOK.DawnAt), 1)
	local lit = (at - LOOK.StrikeAt) / LOOK.BoltSeconds
	local relief = if lit >= 0 and lit < 1 then LOOK.Relief * (1 - lit) else 0
	return math.clamp(dark, 0, 1) * (1 - relief)
end

local function paint(share: number)
	local effect = grade
	if effect then
		effect.Enabled = share > 0
		effect.Brightness = LOOK.Dark * share
		effect.Saturation = LOOK.Gray * share
		effect.TintColor = WHITE:Lerp(LOOK.Tint, share)
	end
end

-- Says where the bolt goes in the world, and the light of the place it darkens; `trove` owns what is made.
function Omen.mount(folder: Instance, lighting: Lighting?, trove: Packages.Trove)
	parent = folder
	if lighting then
		local effect: ColorCorrectionEffect = trove:Add(Instance.new("ColorCorrectionEffect"))
		effect.Name = GRADE
		effect.Enabled = false
		effect.Parent = lighting
		grade = effect
	end
end

-- Plays the omen of the Shadow `view`. One that comes while another plays starts it over.
function Omen.play(view: Wonder.WonderView)
	local folder = parent
	if folder == nil then
		return
	end
	hideBolt()
	since, hasStruck = 0, false
	place = Vector3.new(view.x, 0, view.z)
	shape(place, math.floor(view.at), folder)
	local spot = ground or buildWave(folder)
	ground = spot
	spot.CFrame = CFrame.new(place + Vector3.yAxis * WAVE_UP)
	Pillars.hold(view.id, LOOK.PillarAt)
end

-- Moves the omen on by `seconds`. `strike` is told where the bolt falls, when it does.
function Omen.step(seconds: number, camera: Vector3?, strike: (at: Vector3) -> ())
	local at = since
	if at == nil then
		return
	end
	at += seconds
	since = at
	if at >= LOOK.Seconds then
		since = nil
		hideBolt()
		drawWave(1)
		paint(0)
		return
	end
	paint(darkness(at))
	drawBolt((at - LOOK.StrikeAt) / LOOK.BoltSeconds, camera)
	if at >= LOOK.GatherAt and at < LOOK.StrikeAt then
		drawGather((at - LOOK.GatherAt) / (LOOK.StrikeAt - LOOK.GatherAt))
	else
		drawWave((at - LOOK.StrikeAt) / LOOK.WaveSeconds)
	end
	if at >= LOOK.StrikeAt and not hasStruck then
		hasStruck = true
		strike(place)
	end
end

-- How much shows from now on, of the one that plays too.
function Omen.setDetail(wanted: Creature.Detail)
	detail = wanted
end

return Omen
