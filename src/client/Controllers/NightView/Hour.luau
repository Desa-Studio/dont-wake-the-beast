--!strict
-- Hour: the light and the lanterns of the Golden Hour (spec 012, AS). Both come and go by and by. Each lantern has a
-- place in the world and the map repeats them all along the way, so that they are round the player wherever they
-- go: only the farthest ones jump, from one side to the other, and by then they do not show.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local FirstCover = require(ReplicatedFirst.First.FirstCover)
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
-- How transparent each lantern is.
local clears: { number } = {}
-- How much of it there is, from 0 to 1, whether it is on its way out and for how long the lanterns have floated.
local share, isLeaving, floated = 0, false, 0
-- Two transparencies nearer than this look the same.
local SAME = 0.01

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
		table.clear(clears)
	end
end

-- The one of the places `at`, `at` + Span, `at` + 2 Span… that is nearest to `center`.
local function nearest(at: number, center: number): number
	local half = LOOK.Span / 2
	return (at - center + half) % LOOK.Span - half + center
end

-- Has the lantern `index`, at `x` and `z`, show as much as there is of the hour, and less by the edge of the square
-- round `center`.
local function fade(index: number, x: number, z: number, center: Vector3)
	local away = math.max(math.abs(x - center.X), math.abs(z - center.Z))
	local clear = 1 - share * math.clamp((LOOK.Span / 2 - away) / LOOK.Edge, 0, 1)
	local was = clears[index]
	if was == nil or math.abs(was - clear) >= SAME or (clear % 1 == 0 and was ~= clear) then
		clears[index] = clear
		parts[2 * index - 1].Transparency = clear
		parts[2 * index].Transparency = clear
	end
end

-- Has the lanterns in their places round `center`.
local function float(center: Vector3, isStill: boolean)
	-- They come up from below slowing down, and go up faster and faster.
	local rise = if isStill then 0 else LOOK.Rise * (1 - share) ^ 3
	local over = if isLeaving then rise else -rise
	for index, spot in spots do
		local angle = TURN * floated / LOOK.BobSeconds + spot.phase
		local swing = math.sin(angle)
		local x = nearest(spot.x + LOOK.Drift * floated, center.X)
		local z = nearest(spot.z, center.Z)
		fade(index, x, z, center)
		local at = CFrame.new(x, spot.y + over + LOOK.Bob * swing, z)
			* CFrame.Angles(0, spot.phase, math.rad(LOOK.Sway) * math.cos(angle))
		places[2 * index - 1] = at
		places[2 * index] = at * CFrame.new(0, (LOOK.Body.Y + LOOK.Cap.Y) / 2, 0)
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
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
	model = model or buildLanterns(parent)
	local isStill = CameraShot.isStill()
	if not isStill then
		floated += seconds
	end
	float(center, isStill)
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
	-- One that turns back halfway goes on from where it is.
	isLeaving = goal < share or (isLeaving and share > 0 and share < 1)
	local step = seconds / Looks.FadeSeconds
	if FirstCover.current() then
		-- Who comes in the middle of it finds it there.
		share = goal
	elseif goal > share then
		share = math.min(goal, share + step)
	else
		share = math.max(goal, share - step)
	end
	ctx.AmbienceView.setLayer("hour", Looks.Light, share * Looks.Share)
	showLanterns(ctx, seconds, hasLanterns)
end

-- Forgets what it made; whoever owns the folder takes it away.
function Hour.clear()
	dropLanterns()
	folder, share, isLeaving, floated = nil, 0, false, 0
end

return Hour
