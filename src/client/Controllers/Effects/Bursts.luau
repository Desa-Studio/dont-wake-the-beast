--!strict
-- Bursts: plays what Config/EffectLooks.Bursts describes, each from a reserve of four that is made
-- as it is needed: with the four playing, the next one does not show. In `Low` no particle comes
-- out, and only the figures that are pieces show.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Figures = require(script.Parent.Figures)
local Sheets = require(script.Parent.Sheets)

-- What a burst may need besides where it is: the part it goes along with, or that the coins fly to,
-- and what its figure asks for.
export type Options = {
	read root: BasePart?,
	read count: number?,
	read size: number?,
}

type Emitter = { emitter: ParticleEmitter, look: EffectLooks.Particles }
type Burst = {
	look: EffectLooks.BurstLook,
	spot: Part,
	emitters: { Emitter },
	figure: Figures.Figure?,
	-- How long it has left; 0 while it waits in the reserve.
	left: number,
	-- The part it goes along with, while it is in the world, and where it goes from it.
	root: BasePart?,
	offset: CFrame,
	-- Where the player last was: where the coins go.
	goal: Vector3,
}

local COINS: EffectLooks.FigureName = "Coins"

local Bursts = {}

local parent: Instance? = nil
local reserves: { [string]: { Burst } } = {}
-- Seconds since the last burst of each name.
local since: { [string]: number } = {}
local detail: Creature.Detail = "High"

local function buildEmitter(look: EffectLooks.Particles): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Texture = look.Texture
	emitter.Lifetime = look.Lifetime
	emitter.Size = look.Size
	emitter.Transparency = look.Transparency or NumberSequence.new(0)
	emitter.Speed = look.Speed
	emitter.SpreadAngle = Vector2.new(look.Spread, look.Spread)
	emitter.Acceleration = look.Acceleration or Vector3.zero
	emitter.Drag = look.Drag or 0
	emitter.RotSpeed = look.Spin or NumberRange.new(0)
	emitter.Rotation = if look.Spin then NumberRange.new(0, 360) else NumberRange.new(0)
	emitter.LightEmission = look.LightEmission
	emitter.LightInfluence = look.LightInfluence
	emitter.EmissionDirection = Enum.NormalId.Top
	Sheets.wear(emitter, look.Sheet)
	return emitter
end

local function build(name: string, look: EffectLooks.BurstLook, folder: Instance): Burst
	local spot = Instance.new("Part")
	spot.Name = name
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanTouch = false
	spot.CanQuery = false
	spot.CastShadow = false
	spot.Transparency = 1
	spot.Size = look.Area
	local emitters: { Emitter } = {}
	for _, particles in look.Particles do
		local emitter = buildEmitter(particles)
		emitter.Parent = spot
		table.insert(emitters, { emitter = emitter, look = particles })
	end
	local figure = if look.Figure then Figures.build(look.Figure) else nil
	if figure then
		figure.setDetail(detail)
	end
	spot.Parent = folder
	return {
		look = look,
		spot = spot,
		emitters = emitters,
		figure = figure,
		left = 0,
		root = nil,
		offset = CFrame.identity,
		goal = Vector3.zero,
	}
end

-- A burst of `name` that waits, a new one while there are fewer than the reserve holds, or nil.
local function take(name: string, look: EffectLooks.BurstLook, folder: Instance): Burst?
	local reserve = reserves[name] or {}
	reserves[name] = reserve
	for _, burst in reserve do
		if burst.left <= 0 then
			return burst
		end
	end
	if #reserve >= EffectLooks.Reserve then
		return nil
	end
	local burst = build(name, look, folder)
	table.insert(reserve, burst)
	return burst
end

-- Lets the particles of `burst` out; with a `color`, in that colour and more of them.
local function emit(burst: Burst, color: Color3?)
	local factor = if color then EffectLooks.RichFactor else 1
	for _, entry in burst.emitters do
		local emitter, look = entry.emitter, entry.look
		emitter.Color = if color and look.Tinted then ColorSequence.new(color) else look.Color
		emitter.Rate = look.Rate * factor
		emitter.Enabled = true
		emitter:Emit(look.Burst * factor)
	end
end

local function hush(burst: Burst)
	for _, entry in burst.emitters do
		entry.emitter.Enabled = false
	end
end

local function stop(burst: Burst)
	burst.left = 0
	burst.root = nil
	hush(burst)
	if burst.figure then
		burst.figure.stop()
	end
end

-- Puts `burst` where it is now: with the part it goes along with, or where that last was.
local function place(burst: Burst)
	local root, spot = burst.root, burst.spot
	if root and root.Parent then
		burst.goal = root.Position
		if burst.look.Figure ~= COINS then
			spot.CFrame = root.CFrame * burst.offset
		end
	end
	if burst.figure then
		burst.figure.step(1 - burst.left / burst.look.Seconds, spot.CFrame, burst.goal)
	end
end

-- Says where the bursts go in the world.
function Bursts.mount(folder: Instance)
	parent = folder
end

-- Plays the burst `name` of Config/EffectLooks at `at`; a `color` makes it that colour and bigger.
-- Nothing shows when the last one is too recent, when four play already or, for one that is only
-- particles, in `Low`.
function Bursts.play(name: string, at: CFrame, color: Color3?, options: Options?)
	local look, folder = EffectLooks.Bursts[name], parent
	local isShown = detail == "High" or look.ShowsInLow
	if folder == nil or not isShown or (since[name] or math.huge) < look.GapSeconds then
		return
	end
	local burst = take(name, look, folder)
	if burst == nil then
		return
	end
	since[name] = 0
	local extra: Options = options or {}
	local root = extra.root
	burst.left = look.Seconds
	burst.root = root
	burst.offset = if root then root.CFrame:ToObjectSpace(at) else CFrame.identity
	burst.goal = if root then root.Position else at.Position
	burst.spot.CFrame = at
	if detail == "High" then
		emit(burst, color)
	end
	if burst.figure then
		burst.figure.start(burst.spot, {
			count = extra.count,
			size = extra.size or look.WaveStuds,
			color = look.WaveColor,
			seconds = look.Seconds,
		})
	end
	place(burst)
end

-- Moves `burst`, which plays, on by `seconds`; when its time is over it goes back to the reserve.
local function advance(burst: Burst, seconds: number)
	burst.left -= seconds
	if burst.left <= 0 then
		stop(burst)
		return
	end
	if burst.look.Seconds - burst.left >= burst.look.EmitSeconds then
		hush(burst)
	end
	place(burst)
end

-- Moves every burst that plays on by `seconds`.
function Bursts.step(seconds: number)
	for name, elapsed in since do
		since[name] = elapsed + seconds
	end
	for _, reserve in reserves do
		for _, burst in reserve do
			if burst.left > 0 then
				advance(burst, seconds)
			end
		end
	end
end

-- Puts out at once what `burst` shows and `Low` does not.
local function dim(burst: Burst)
	hush(burst)
	for _, entry in burst.emitters do
		entry.emitter:Clear()
	end
	if burst.left > 0 and not burst.look.ShowsInLow then
		stop(burst)
	end
end

-- How much shows from now on, of what plays too.
function Bursts.setDetail(wanted: Creature.Detail)
	detail = wanted
	for _, reserve in reserves do
		for _, burst in reserve do
			if burst.figure then
				burst.figure.setDetail(wanted)
			end
			if wanted == "Low" then
				dim(burst)
			end
		end
	end
end

return Bursts
