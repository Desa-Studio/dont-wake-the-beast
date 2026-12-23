--!strict
-- CreaturePose: where every bone of a creature is at an instant of a clip. Pure: it reads the
-- data creatures/gen wrote (Types/Creature) and returns CFrames in the creature's own space,
-- whose origin is on the ground under the middle of its body.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)

-- The CFrame of each bone, by name: what moves a point of the rest pose to where it is now.
export type Pose = { [string]: CFrame }

-- Numbers per key of a track: the turn about x, y and z in degrees, then the shift in studs.
local KEY = 6
local ASLEEP: { [string]: boolean } = { Sleep = true, Stir = true }
table.freeze(ASLEEP)
-- The share of the breath out in which the snore bubble grows, and after which it bursts.
local BURST = 0.75

local CreaturePose = {}

-- The key `seconds` into `clip` falls after, from 0, and how far towards the next one it is.
local function keyAt(clip: Creature.Clip, seconds: number): (number, number)
	local last = math.round(clip.Seconds * clip.Fps)
	local at = seconds * clip.Fps
	if clip.Loop and last > 0 then
		at %= last
	else
		at = math.clamp(at, 0, last)
	end
	local first = math.min(math.floor(at), math.max(last - 1, 0))
	return first, at - first
end

-- What is wrong with the breaths of a sleeping body, or nil.
local function breathProblem(asleep: Creature.Asleep): string?
	for name in ASLEEP do
		local breath = asleep.Breaths[name]
		if breath == nil then
			return `the sleeping body has no breath for {name}`
		elseif breath.Seconds <= 0 or breath.Inhale >= breath.Seconds then
			return `breath {name}: it lasts {breath.Seconds} s and breathes in for {breath.Inhale}`
		end
	end
	return nil
end

-- The name of a piece of `creature` that no bone moves, or nil.
local function looseOf(creature: Creature.Creature): string?
	local bones: { [string]: boolean } = {}
	for _, bone in creature.Bones do
		bones[bone.Name] = true
	end
	for _, piece in creature.Pieces do
		if not bones[piece.Name] then
			return piece.Name
		end
	end
	return nil
end

-- What is wrong with the data of `creature`, or nil when every piece has its bone, every clip has the
-- keys it says it has and its sleeping body, if any, can breathe. The functions below trust that, so
-- a creature with a problem is not drawn at all.
function CreaturePose.problem(creature: Creature.Creature): string?
	local loose = looseOf(creature)
	if loose then
		return `the piece {loose} has no bone`
	end
	for name, clip in creature.Clips do
		local keys = math.round(clip.Seconds * clip.Fps) + 1
		for bone, track in clip.Tracks do
			if #track ~= keys * KEY then
				return `clip {name}: the track of {bone} has {#track} numbers, not {keys * KEY}`
			end
		end
		if #clip.Bubble ~= 0 and #clip.Bubble ~= keys then
			return `clip {name}: the bubble has {#clip.Bubble} keys, not {keys}`
		end
	end
	return if creature.Asleep then breathProblem(creature.Asleep) else nil
end

-- The pose `seconds` into the clip `clipName`. A clip that loops wraps and one that plays once
-- holds its end. A bone without a track, and every bone of a clip the creature does not have,
-- stays at rest.
function CreaturePose.sample(creature: Creature.Creature, clipName: string, seconds: number): Pose
	local clip = creature.Clips[clipName]
	local first, share = 0, 0
	if clip then
		first, share = keyAt(clip, seconds)
	end
	local pose: Pose = {}
	for _, bone in creature.Bones do
		local track = if clip then clip.Tracks[bone.Name] else nil
		local moved = CFrame.identity
		if track then
			local a = first * KEY
			local b = math.min(a + KEY, #track - KEY)
			local function value(index: number): number
				return track[a + index] + (track[b + index] - track[a + index]) * share
			end
			-- The same turn creatures/gen/clips.py applies: about the pivot, then the shift.
			moved = CFrame.new(bone.Pivot + Vector3.new(value(4), value(5), value(6)))
				* CFrame.Angles(math.rad(value(1)), math.rad(value(2)), math.rad(value(3)))
				* CFrame.new(-bone.Pivot)
		end
		local parent = pose[bone.Parent]
		pose[bone.Name] = if parent then parent * moved else moved
	end
	return pose
end

-- The pose `alpha` of the way from `from` to `to`: 0 is the first and 1 the second.
function CreaturePose.blend(from: Pose, to: Pose, alpha: number): Pose
	local pose: Pose = {}
	for name, target in to do
		local start = from[name]
		pose[name] = if start then start:Lerp(target, alpha) else target
	end
	return pose
end

-- The clip a beast in `state` plays: asleep unless it runs loose and awake or walks its pen.
function CreaturePose.clipFor(state: Beast.State?, awake: boolean): string
	if state == "Loose" and awake then
		return "Run"
	elseif state == "Penned" then
		return "Idle"
	end
	return "Sleep"
end

-- Whether a creature playing `clipName` is asleep, which picks its far mesh.
function CreaturePose.asleep(clipName: string): boolean
	return ASLEEP[clipName] == true
end

-- The body to draw instead of the pieces while `creature` plays `clipName`, or nil when it is
-- awake or has none.
function CreaturePose.lying(creature: Creature.Creature, clipName: string): Creature.Asleep?
	return if CreaturePose.asleep(clipName) then creature.Asleep else nil
end

-- How far into its growth a sleeping body is `seconds` into its breath, from 0 to 1: up and down
-- again, eased at both ends, as `swell` of creatures/gen/clips.py.
function CreaturePose.swell(breath: Creature.Breath, seconds: number): number
	local at = seconds % breath.Seconds
	if at < breath.Inhale then
		return (1 - math.cos(math.pi * at / breath.Inhale)) / 2
	end
	local out = (at - breath.Inhale) / (breath.Seconds - breath.Inhale)
	return (1 + math.cos(math.pi * out)) / 2
end

-- How many times its size at rest a sleeping body is `seconds` into its breath, along each axis.
function CreaturePose.growth(breath: Creature.Breath, seconds: number): Vector3
	local swollen = CreaturePose.swell(breath, seconds)
	local wider = 1 + breath.Wider * swollen
	return Vector3.new(wider, 1 + breath.Taller * swollen, wider)
end

-- Where a point of a sleeping body that is at `point` at rest, from the creature's origin, is once
-- the body has grown by `growth`: it grows about the ground under the middle of its box, so that
-- it keeps resting there.
function CreaturePose.grown(asleep: Creature.Asleep, point: Vector3, growth: Vector3): Vector3
	local about = Vector3.new(asleep.Offset.X, 0, asleep.Offset.Z)
	return about + (point - about) * growth
end

-- The radius of the snore bubble of a sleeping body `seconds` into its breath: it grows as the
-- creature breathes out, and bursts, as `snore` of creatures/gen/clips.py.
function CreaturePose.snore(breath: Creature.Breath, seconds: number): number
	local grown = (seconds % breath.Seconds - breath.Inhale)
		/ (BURST * (breath.Seconds - breath.Inhale))
	return if grown > 0 and grown <= 1 then breath.Bubble * grown else 0
end

-- The radius of the snore bubble `seconds` into the clip; 0 when there is none.
function CreaturePose.bubble(creature: Creature.Creature, clipName: string, seconds: number): number
	local clip = creature.Clips[clipName]
	if clip == nil or #clip.Bubble == 0 then
		return 0
	end
	local first, share = keyAt(clip, seconds)
	local a = clip.Bubble[first + 1]
	local b = clip.Bubble[math.min(first + 2, #clip.Bubble)]
	return a + (b - a) * share
end

return CreaturePose
