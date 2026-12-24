--!strict
-- Pet: the drawing of one companion: its beast, small, which walks, runs, sits, sleeps and jumps where
-- Rules/CompanionWalkRules says, and the box around it that a tap hits. BeastView builds the beast and
-- plays its clips. There is no clip to sit with: a companion that sits leans back about its front legs,
-- and what goes under the ground does not show.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Companions)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local CompanionRules = require(ReplicatedStorage.Shared.Rules.CompanionRules)
local CompanionWalkRules = require(ReplicatedStorage.Shared.Rules.CompanionWalkRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type BeastView = ClientContext.BeastViewController
type Walk = CompanionWalkRules.Walk
type Doing = CompanionWalkRules.Doing

export type Pet = {
	drawing: Model,
	-- The part that carries the pivot of a creature, which is all of it that this moves; nil for blocks.
	root: BasePart?,
	touch: Part,
	-- Its scale once it is all there, and at it how far its pivot is over the ground, how tall it is and
	-- where its front legs are ahead of its pivot.
	scale: number,
	lift: number,
	tall: number,
	front: number,
	doing: Doing,
	-- How fast BeastView plays its clips, and where it was last put.
	pace: number,
	-- How many times longer and higher than one stride it leaps.
	leap: number,
	place: CFrame?,
	-- How far it has come, in seconds, and how much it bounces and sits, from 0 to 1.
	come: number,
	bounce: number,
	sit: number,
	-- How far into its stride it is, and into its jumps, in seconds, of how many there are.
	stride: number,
	joy: number,
	jumps: number,
}

local CLIPS: { [Doing]: string } = {
	Run = "Run",
	Walk = "Walk",
	Idle = "Idle",
	Sit = "Idle",
	Sleep = "Sleep",
}
table.freeze(CLIPS)
local SIT = math.rad(Config.SitDegrees)
-- How much further than it is big it comes before it settles.
local OVERSHOOT = 1.7

local Pet = {}

-- The least and the greatest corners of `drawing` from its pivot, standing.
local function boxOf(drawing: Model, beastView: BeastView): (Vector3, Vector3)
	local box = beastView.standingBox(drawing)
	if box then
		return box.low, box.high
	end
	local middle, size = drawing:GetBoundingBox()
	local at = drawing:GetPivot():ToObjectSpace(middle).Position
	return at - size / 2, at + size / 2
end

-- Works out how big `pet` is drawn, from how big its beast is.
function Pet.measure(pet: Pet, beastView: BeastView)
	local drawing = pet.drawing
	drawing:ScaleTo(1)
	local low, high = boxOf(drawing, beastView)
	local tall = high.Y - low.Y
	local scale = CompanionRules.scaleFor(tall)
	pet.scale = scale
	pet.lift = CreatureView.BodyHeight / 2 * scale
	pet.tall = tall * scale
	pet.front = -low.Z * Config.FrontShare * scale
	pet.touch.Size = (high - low) * scale
	drawing:ScaleTo(scale)
	pet.place = nil
end

local function touchBox(onTap: () -> ()): Part
	local part = Instance.new("Part")
	part.Name = "Touch"
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	-- A tap finds it with a ray.
	part.CanQuery = true
	part.CastShadow = false
	local detector = Instance.new("ClickDetector")
	detector.MaxActivationDistance = Config.TapStuds
	detector.MouseClick:Connect(function(_player: Player)
		onTap()
	end)
	detector.Parent = part
	return part
end

-- A new companion out of the world, drawn as `spec` says; `onTap` hears each tap on it.
function Pet.new(spec: ClientContext.DrawingSpec, beastView: BeastView, onTap: () -> ()): Pet
	local drawing = beastView.buildDrawing(spec)
	local pet: Pet = {
		drawing = drawing,
		root = if beastView.standingBox(drawing) then drawing.PrimaryPart else nil,
		touch = touchBox(onTap),
		scale = 1,
		lift = 0,
		tall = 0,
		front = 0,
		doing = "Idle",
		pace = 1,
		leap = 1,
		place = nil,
		come = 0,
		bounce = 0,
		sit = 0,
		stride = 0,
		joy = 0,
		jumps = 0,
	}
	Pet.measure(pet, beastView)
	return pet
end

-- Where the pivot of `pet` goes for `walk`.
local function placeOf(pet: Pet, walk: Walk): CFrame
	local most = if pet.root then Config.BounceStuds else Config.BlockBounceStuds
	local up = pet.bounce * pet.leap * most * math.abs(math.sin(math.pi * pet.stride))
		+ CompanionWalkRules.joy(pet.joy, pet.jumps)
	local ground = CFrame.new(walk.x, up, walk.z) * CFrame.Angles(0, walk.heading, 0)
	if pet.sit > 0.001 then
		ground *= CFrame.new(0, 0, -pet.front) * CFrame.Angles(SIT * pet.sit, 0, 0) * CFrame.new(
			0,
			0,
			pet.front
		)
	end
	return ground * CFrame.new(0, pet.lift, 0)
end

-- Grows `pet` as it comes: a little too much, and back.
local function grow(pet: Pet, seconds: number)
	if pet.come >= Config.PopSeconds then
		return
	end
	pet.come += seconds
	local left = 1 - math.min(1, pet.come / Config.PopSeconds)
	local share = 1 - (OVERSHOOT + 1) * left ^ 3 + OVERSHOOT * left ^ 2
	pet.drawing:ScaleTo(pet.scale * (Config.PopFrom + (1 - Config.PopFrom) * share))
end

-- Has `pet` go on by `seconds` where `walk` is, doing `doing`.
function Pet.step(pet: Pet, walk: Walk, doing: Doing, seconds: number, beastView: BeastView)
	if doing ~= pet.doing then
		pet.doing = doing
		beastView.playDrawing(pet.drawing, CLIPS[doing])
	end
	local pace, leap = CompanionWalkRules.gait(doing, walk.speed, pet.tall)
	if pace ~= pet.pace then
		pet.pace = pace
		beastView.paceDrawing(pet.drawing, pace)
	end
	local ease = 1 - math.exp(-Config.EaseRate * seconds)
	pet.bounce += ((if walk.moving then 1 else 0) - pet.bounce) * ease
	-- It gets up to jump.
	local sits = doing == "Sit" and pet.jumps == 0
	pet.sit += ((if sits then 1 else 0) - pet.sit) * ease
	pet.leap += (leap - pet.leap) * ease
	pet.stride = (pet.stride + walk.speed * seconds / (Config.StrideStuds * pet.leap)) % 1
	if pet.jumps > 0 then
		pet.joy += seconds
		if pet.joy >= pet.jumps * Config.JoySeconds then
			pet.joy, pet.jumps = 0, 0
		end
	end
	grow(pet, seconds)
	local place = placeOf(pet, walk)
	-- Once it sits still there is nothing to move.
	if place == pet.place then
		return
	end
	pet.place = place
	if pet.root then
		-- BeastView has the pieces follow it.
		pet.root.CFrame = place
	else
		pet.drawing:PivotTo(place)
	end
	pet.touch.CFrame = place * CFrame.new(0, pet.tall / 2 - pet.lift, 0)
end

-- Has `pet` jump `jumps` times, after those it is at.
function Pet.jump(pet: Pet, jumps: number)
	pet.jumps += jumps
end

-- Shows `pet` under `parent` at `walk`, small at first.
function Pet.show(pet: Pet, walk: Walk, parent: Instance)
	pet.come, pet.bounce, pet.sit, pet.stride, pet.joy, pet.jumps = 0, 0, 0, 0, 0, 0
	pet.drawing:ScaleTo(pet.scale * Config.PopFrom)
	pet.drawing:PivotTo(placeOf(pet, walk))
	pet.place = nil
	pet.drawing.Parent = parent
	pet.touch.Parent = parent
end

function Pet.isShown(pet: Pet): boolean
	return pet.drawing.Parent ~= nil
end

-- Takes `pet` out of the world, to come back.
function Pet.hide(pet: Pet)
	pet.drawing.Parent = nil
	pet.touch.Parent = nil
end

-- How far over the ground a heart leaves `pet` from.
function Pet.top(pet: Pet): Vector3
	return pet.touch.Position + Vector3.new(0, pet.tall / 2, 0)
end

function Pet.destroy(pet: Pet)
	pet.drawing:Destroy()
	pet.touch:Destroy()
end

return Pet
