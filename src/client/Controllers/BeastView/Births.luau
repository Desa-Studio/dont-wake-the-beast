--!strict
-- Births: the drawings of the beasts that have just come to the world in front of the player, which grow
-- out of the ground, or fade in for who asked Roblox for less motion. BeastView owns the drawings and tells
-- it which ones are new; a drawing that is here is moved by nobody else.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BirthConfig = require(ReplicatedStorage.Shared.Config.Births)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local BirthRules = require(ReplicatedStorage.Shared.Rules.BirthRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local CreatureTemplates = require(script.Parent.CreatureTemplates)

-- `scale` is that of the drawing once it is whole, `place` where it goes then and `height` how far its pivot
-- is over the ground there.
type Birth = {
	read drawing: Model,
	read scale: number,
	read place: CFrame,
	read height: number,
	read fades: boolean,
	-- Called once, as it begins to grow or to show.
	read onBegin: () -> (),
	hasBegun: boolean,
	-- Whether its body is there to be seen, how long and how many frames it has waited for that and how long
	-- ago it began.
	isReady: boolean,
	frames: number,
	waited: number,
	seconds: number,
}

-- How transparent one that is about to fade in is.
local HINT = 0.98

local Births = {}

local births: { [Model]: Birth } = {}
-- The beasts that were drawn asleep once: one that is put down again does not come out of the ground.
local known: { [Model]: true } = setmetatable({}, { __mode = "k" }) :: any

-- Whether the player sees the beast of `model`, whose body is `body`, come now. Asked as it is drawn: only
-- the first time may it be so.
function Births.comes(ctx: ClientContext.ClientContext, model: Model, body: BasePart): boolean
	if known[model] then
		return false
	end
	known[model] = true
	local serverTime, toCamera = ctx.deps.serverTime, ctx.deps.toCamera
	if
		serverTime == nil
		or not BirthRules.isNew(model:GetAttribute(BirthConfig.Attribute), serverTime())
	then
		return false
	end
	local toward = if toCamera then toCamera(body.Position) else nil
	return toward == nil or BirthRules.isSeen(toward)
end

-- Draws `birth` as it is `share` of the way through.
local function show(birth: Birth, share: number)
	local drawing = birth.drawing
	if birth.fades then
		-- Its face may be put meanwhile: the parts are asked for each time.
		for _, part in drawing:GetDescendants() do
			if part:IsA("BasePart") then
				-- Never all of it before it begins: the engine would not get its meshes ready.
				part.LocalTransparencyModifier = math.min(1 - share, HINT)
			end
		end
		return
	end
	local size = BirthRules.sizeAt(share)
	drawing:ScaleTo(birth.scale * size)
	drawing:PivotTo(birth.place * CFrame.new(0, birth.height * (size - 1), 0))
end

-- Has `drawing`, that of `model`, come to the world from now on: it is whole and in its place, `height`
-- studs over the ground. `onBegin` is called once it may be seen.
function Births.start(model: Model, drawing: Model, height: number, onBegin: () -> ())
	local birth: Birth = {
		drawing = drawing,
		scale = drawing:GetScale(),
		place = drawing:GetPivot(),
		height = height,
		fades = CameraShot.isStill(),
		onBegin = onBegin,
		hasBegun = false,
		isReady = false,
		frames = 0,
		waited = 0,
		seconds = 0,
	}
	births[model] = birth
	show(birth, 0)
end

-- Has the drawing of `model` be whole and in its place now, if it was coming.
function Births.finish(model: Model)
	local birth = births[model]
	if birth then
		births[model] = nil
		show(birth, 1)
	end
end

-- Forgets `model`, whose drawing is gone.
function Births.forget(model: Model)
	births[model] = nil
end

-- Whether Births moves the drawing of `model`, so nothing else should.
function Births.owns(model: Model): boolean
	return births[model] ~= nil
end

-- Has `birth` be ready once its body is there to be seen: now for one that is not drawn with it, of blocks or
-- too far.
local function awaitBody(birth: Birth)
	local body = birth.drawing:FindFirstChild("SleepBody")
	if body and body:IsA("BasePart") and body.Transparency < 1 then
		CreatureTemplates.whenSeen(body, function()
			birth.isReady = true
		end)
	else
		birth.isReady = true
	end
end

-- Moves `birth`, which has not begun, on by `seconds`.
local function hold(birth: Birth, seconds: number)
	-- Its face may be put meanwhile.
	show(birth, 0)
	birth.frames += 1
	if birth.frames == 2 then
		-- After the first one it shows what goes with how far it is.
		awaitBody(birth)
	end
	birth.waited += seconds
	if birth.isReady or birth.waited >= BirthConfig.MostWaitSeconds then
		birth.hasBegun = true
		birth.onBegin()
	end
end

-- Moves them on by `seconds`.
function Births.step(seconds: number)
	for model, birth in births do
		if not birth.hasBegun then
			hold(birth, seconds)
			-- The frame it begins in may be a long one, and does not count.
			continue
		end
		birth.seconds += seconds
		local whole = if birth.fades then BirthConfig.FadeSeconds else BirthConfig.GrowSeconds
		if birth.seconds >= whole then
			Births.finish(model)
		else
			show(birth, birth.seconds / whole)
		end
	end
end

return Births
