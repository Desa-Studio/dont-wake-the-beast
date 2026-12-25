--!strict
-- Hour: the light and the lanterns of the Golden Hour (spec 012, AS). Both come and go by and by. Each lantern has a
-- place in the world and the map repeats them all along the way, so that they are round the player wherever they
-- go: only the farthest ones jump, from one side to the other.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Looks = require(ReplicatedStorage.Shared.Config.GoldenHourLooks)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type ClientContext = ClientContext.ClientContext

local LOOK = Looks.Lanterns
-- What they are strewn with, always the same.
local SEED = 19
local TURN = 2 * math.pi

-- Where a lantern is, over the ground, and where in its bob.
type Spot = { read x: number, read y: number, read z: number, read phase: number }

local Hour = {}

local folder: Instance? = nil
-- The lanterns while there are any: two parts each, a body and its cap.
local model: Model? = nil
local parts: { BasePart } = {}
local places: { CFrame } = {}
local spots: { Spot } = {}
-- How much of it there is, from 0 to 1; how much the lanterns show, and for how long they have floated.
local share, shown, floated = 0, 1, 0

local function buildPart(name: string, size: Vector3, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Size = size
	part.Color = color
	part.Parent = parent
	return part
end

local function buildLanterns(parent: Instance): Model
	local made, rng = Instance.new("Model"), Random.new(SEED)
	made.Name = "Lanterns"
	-- One in each cell of a square, or they would come in bunches.
	local side = math.ceil(math.sqrt(LOOK.Count))
	local cell = LOOK.Span / side
	for index = 0, LOOK.Count - 1 do
		local paper = LOOK.Papers[index % #LOOK.Papers + 1]
		local body = buildPart("LanternBody", LOOK.Body, paper, made)
		body.Material = Enum.Material.Neon
		table.insert(parts, body)
		table.insert(parts, buildPart("LanternCap", LOOK.Cap, LOOK.Frame, made))
		table.insert(spots, {
			x = (index % side + rng:NextNumber()) * cell,
			y = rng:NextNumber(LOOK.Low, LOOK.High),
			z = (index // side + rng:NextNumber()) * cell,
			phase = rng:NextNumber(0, TURN),
		})
	end
	made.Parent = parent
	return made
end

local function dropLanterns()
	if model then
		model:Destroy()
		model = nil
		table.clear(parts)
		table.clear(places)
		table.clear(spots)
	end
end

-- The one of the places `at`, `at` + Span, `at` + 2 Span… that is nearest to `center`.
local function nearest(at: number, center: number): number
	local half = LOOK.Span / 2
	return (at - center + half) % LOOK.Span - half + center
end

-- Has the lanterns in their places round `center`.
local function float(center: Vector3, isStill: boolean)
	-- They come up slowing down.
	local under = if isStill then 0 else LOOK.Rise * (1 - share) ^ 3
	for index, spot in spots do
		local angle = TURN * floated / LOOK.BobSeconds + spot.phase
		local swing = math.sin(angle)
		local at = CFrame.new(
			nearest(spot.x + LOOK.Drift * floated, center.X),
			spot.y - under + LOOK.Bob * swing,
			nearest(spot.z, center.Z)
		) * CFrame.Angles(0, spot.phase, math.rad(LOOK.Sway) * math.cos(angle))
		places[2 * index - 1] = at
		places[2 * index] = at * CFrame.new(0, (LOOK.Body.Y + LOOK.Cap.Y) / 2, 0)
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Shows the lanterns as much as there is of the hour.
local function fade()
	if shown ~= share then
		shown = share
		for _, part in parts do
			part.Transparency = 1 - share
		end
	end
end

local function showLanterns(ctx: ClientContext, seconds: number, hasLanterns: boolean)
	local ownPosition, parent = ctx.deps.ownPosition, folder
	local center = if ownPosition then ownPosition() else nil
	if parent == nil or share == 0 or not hasLanterns then
		dropLanterns()
		return
	elseif center == nil then
		-- Dead for a moment: they stay where they are.
		return
	end
	if model == nil then
		model, shown = buildLanterns(parent), -1
	end
	local isStill = CameraShot.isStill()
	if not isStill then
		floated += seconds
	end
	float(center, isStill)
	fade()
end

-- Keeps in `parent` what it makes.
function Hour.build(parent: Instance)
	folder = parent
end

-- `seconds` went by. Without `hasLanterns` there is only the light.
function Hour.step(ctx: ClientContext, seconds: number, hasLanterns: boolean)
	local goal = if ctx.NightControls.hourPhase() == "On" then 1 else 0
	if share == 0 and goal == 0 then
		return
	end
	local step = seconds / Looks.FadeSeconds
	share = if goal > share then math.min(goal, share + step) else math.max(goal, share - step)
	ctx.AmbienceView.setLayer("hour", Looks.Light, share * Looks.Share)
	showLanterns(ctx, seconds, hasLanterns)
end

-- Forgets what it made; whoever owns the folder takes it away.
function Hour.clear()
	dropLanterns()
	folder, share, shown, floated = nil, 0, 1, 0
end

return Hour
