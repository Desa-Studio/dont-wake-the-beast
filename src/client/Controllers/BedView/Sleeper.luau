--!strict
-- Sleeper: the beast in a bed: asleep under its blanket with its letters, up while it waits for its owner,
-- and its morning, when it grows before everybody's eyes, jumps on the bed and leaps into the pen
-- (Config/Bed.Morning). BeastView builds the beast and plays its clips.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bed = require(ReplicatedStorage.Shared.Config.Bed)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local BedRules = require(ReplicatedStorage.Shared.Rules.BedRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Bedding = require(script.Parent.Bedding)
local Letters = require(script.Parent.Letters)

type BeastView = ClientContext.BeastViewController

export type Sleeper = {
	read nap: BedRules.Nap,
	read model: Model,
	read drawing: Model,
	-- Whether it wears blocks, because the meshes of its creature have not come.
	read isBlocks: boolean,
	-- Where it lies (BedRules.lying), and the bed.
	read lying: CFrame,
	read place: CFrame,
	-- Its scale as it lay down, in the bed and out of it.
	read inBed: number,
	read whole: number,
	-- Where its pivot is from the end of the pillow at scale 1, and how high over its feet.
	snout: number,
	read middle: number,
	read lift: number,
	cover: Model?,
	letters: Letters.Letters?,
	-- How long ago its morning began, and the scale it was last given.
	morning: number?,
	scale: number,
}

local MORNING = Bed.Morning
-- Faces the pillow, as it lies.
local LYING = -math.pi / 2
-- How far past its size it goes before it settles.
local SPRING = 2.4
-- How high over the bed it leaps on its way into the pen.
local LEAP_STUDS = 4
-- How far from the pillow it is once it is up, in studs at its size.
local CLEAR = 0.9

local Sleeper = {}

-- Where the pivot of `sleeper` goes on the mattress at `scale`.
local function onBed(sleeper: Sleeper, scale: number, up: number): CFrame
	return sleeper.lying
		* CFrame.new(Bed.Snout - sleeper.snout * scale, Bed.Top + up + sleeper.lift * scale, 0)
		* CFrame.Angles(0, LYING, 0)
		* CFrame.new(-sleeper.middle * scale, 0, 0)
end

-- Has `sleeper` stand on the mattress, clear of the pillow: it is longer standing than asleep.
local function stand(sleeper: Sleeper, beastView: BeastView)
	local drawing = sleeper.drawing
	beastView.playDrawing(drawing, "Idle")
	local box = beastView.standingBox(drawing)
	if box then
		sleeper.snout = -box.low.Z / drawing:GetScale() + CLEAR
	end
	drawing:PivotTo(onBed(sleeper, sleeper.inBed, 0))
end

-- Puts `sleeper` in the bed, under a blanket of `owned` with its letters when it is asleep and takes `room`,
-- across, tall and long.
local function lay(sleeper: Sleeper, room: Vector3?, owned: Color3, beastView: BeastView)
	local drawing, model, lying = sleeper.drawing, sleeper.model, sleeper.lying
	drawing:ScaleTo(sleeper.inBed)
	drawing:PivotTo(onBed(sleeper, sleeper.inBed, -Bed.Sink))
	drawing.Parent = model
	if room == nil then
		stand(sleeper, beastView)
		return
	end
	local cover = Bedding.cover(room, owned, sleeper.place, lying)
	cover.Parent = model
	sleeper.cover = cover
	local mouth = CFrame.new(Bed.Snout - room.Z * 0.2, Bed.Top + room.Y + 0.8, -room.X * 0.2)
	sleeper.letters = Letters.new(sleeper.place * mouth, model)
end

-- The beast of `nap` in the bed of plot `index`, which has the colour `owned`, in `parent`: asleep or, with `isUp`,
-- awake.
function Sleeper.new(
	nap: BedRules.Nap,
	isUp: boolean,
	index: number,
	owned: Color3,
	beastView: BeastView,
	parent: Instance
): Sleeper
	local model = Instance.new("Model")
	model.Name = "Sleeper"
	local drawing = beastView.buildDrawing({
		name = "BedBeast",
		species = nap.species,
		mutation = nap.mutation,
		size = nap.size,
		clip = "Sleep",
	})
	local whole = drawing:GetScale()
	local box = beastView.boxOf(drawing)
	local low, high = box.low / whole, box.high / whole
	local size = high - low
	local inBed = whole * BedRules.fit(size)
	local sleeper: Sleeper = {
		nap = nap,
		model = model,
		drawing = drawing,
		isBlocks = beastView.standingBox(drawing) == nil,
		lying = BedRules.lying(index),
		place = BedRules.place(index),
		inBed = inBed,
		whole = whole,
		snout = -low.Z,
		middle = (low.X + high.X) / 2,
		lift = CreatureView.BodyHeight / 2,
		cover = nil,
		letters = nil,
		morning = nil,
		scale = inBed,
	}
	lay(sleeper, if isUp then nil else size * inBed, owned, beastView)
	model.Parent = parent
	return sleeper
end

-- Has `sleeper` get up, big.
function Sleeper.wake(sleeper: Sleeper, beastView: BeastView)
	sleeper.morning = 0
	stand(sleeper, beastView)
	if sleeper.cover then
		sleeper.cover:Destroy()
		sleeper.cover = nil
	end
	local letters = sleeper.letters
	if letters then
		for _, letter in letters.letters do
			for _, part in letter.parts do
				part:Destroy()
			end
		end
		sleeper.letters = nil
	end
end

-- How much of its growing is done, `seconds` into the morning: from 0 to 1, a little past it on the way.
local function growthAt(seconds: number): number
	local share = math.clamp((seconds - MORNING.GrowFrom) / MORNING.GrowSeconds, 0, 1)
	local left = share - 1
	return 1 + (SPRING + 1) * left ^ 3 + SPRING * left ^ 2
end

-- How high it is over the mattress in its jumps, `seconds` into the morning.
local function jumpAt(seconds: number): number
	local from = MORNING.GrowFrom + MORNING.GrowSeconds
	local share = (seconds - from) / (MORNING.LeapFrom - from)
	if share <= 0 or share >= 1 then
		return 0
	end
	return MORNING.JumpStuds * math.abs(math.sin(share * MORNING.Jumps * math.pi))
end

-- Where it is on its way from the bed to `spot`, on the ground of the pen, `share` of it done.
local function leapAt(sleeper: Sleeper, spot: Vector3, scale: number, share: number): CFrame
	local from = onBed(sleeper, scale, 0)
	local to = CFrame.new(spot + Vector3.yAxis * sleeper.lift * scale)
	local up = LEAP_STUDS * math.sin(math.pi * share)
	return from:Lerp(to, share) + Vector3.yAxis * up
end

-- Moves the morning of `sleeper` on by `seconds`, up to `spot`, where it lands. Returns whether it is over.
function Sleeper.rise(sleeper: Sleeper, spot: Vector3, seconds: number): boolean
	local since = (sleeper.morning or 0) + seconds
	sleeper.morning = since
	if since >= MORNING.Seconds then
		return true
	end
	local grown = BedRules.grown(sleeper.nap.size, sleeper.nap.grown)
	local scale = sleeper.inBed * (1 + (grown - 1) * growthAt(since))
	local leaping = (since - MORNING.LeapFrom) / (MORNING.Seconds - MORNING.LeapFrom)
	if leaping > 0 then
		-- In the pen it is as big as the others.
		scale += (sleeper.whole * grown - scale) * leaping
	end
	if math.abs(scale - sleeper.scale) > 0.004 then
		sleeper.scale = scale
		sleeper.drawing:ScaleTo(scale)
	end
	sleeper.drawing:PivotTo(
		if leaping > 0
			then leapAt(sleeper, spot, scale, leaping)
			else onBed(sleeper, scale, jumpAt(since))
	)
	return false
end

function Sleeper.destroy(sleeper: Sleeper)
	sleeper.drawing:Destroy()
	sleeper.model:Destroy()
end

return Sleeper
