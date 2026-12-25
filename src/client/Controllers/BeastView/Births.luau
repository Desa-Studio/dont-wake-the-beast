--!strict
-- Births: the drawings of the beasts that have just come to the world in front of the player, which grow
-- out of the ground, or fade in for who asked Roblox for less motion. BeastView owns the drawings and tells
-- it which ones are new; a drawing that is here is moved by nobody else.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BirthConfig = require(ReplicatedStorage.Shared.Config.Births)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local BirthRules = require(ReplicatedStorage.Shared.Rules.BirthRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

-- `scale` is that of the drawing once it is whole, `place` where it goes then and `height` how far its pivot
-- is over the ground there.
type Birth = {
	read drawing: Model,
	read scale: number,
	read place: CFrame,
	read height: number,
	read fades: boolean,
	seconds: number,
	-- Whether it was drawn already: the frame it starts in may be a long one, and does not count.
	isDrawn: boolean,
}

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
				part.LocalTransparencyModifier = 1 - share
			end
		end
		return
	end
	local size = BirthRules.sizeAt(share)
	drawing:ScaleTo(birth.scale * size)
	drawing:PivotTo(birth.place * CFrame.new(0, birth.height * (size - 1), 0))
end

-- Has `drawing`, that of `model`, come to the world from now on: it is whole and in its place, `height`
-- studs over the ground.
function Births.start(model: Model, drawing: Model, height: number)
	local birth: Birth = {
		drawing = drawing,
		scale = drawing:GetScale(),
		place = drawing:GetPivot(),
		height = height,
		fades = CameraShot.isStill(),
		seconds = 0,
		isDrawn = false,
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

-- Moves them on by `seconds`.
function Births.step(seconds: number)
	for model, birth in births do
		birth.seconds += if birth.isDrawn then seconds else 0
		birth.isDrawn = true
		local whole = if birth.fades then BirthConfig.FadeSeconds else BirthConfig.GrowSeconds
		if birth.seconds >= whole then
			Births.finish(model)
		else
			show(birth, birth.seconds / whole)
		end
	end
end

return Births
