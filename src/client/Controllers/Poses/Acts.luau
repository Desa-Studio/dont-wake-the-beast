--!strict
-- Acts: what a body does in each act, frame by frame: it moves its steps, its breath and its rocking on,
-- and has PoseRules and BearerRules write the pose. Only Poses uses it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Poses)
local BearerRules = require(ReplicatedStorage.Shared.Rules.BearerRules)
local GaitRules = require(ReplicatedStorage.Shared.Rules.GaitRules)
local PoseRules = require(ReplicatedStorage.Shared.Rules.PoseRules)
local SneakRules = require(ReplicatedStorage.Shared.Rules.SneakRules)
local Pose = require(ReplicatedStorage.Shared.Types.Pose)
local Blur = require(script.Parent.Blur)
local Finger = require(script.Parent.Finger)
local Rig = require(script.Parent.Rig)

-- What a player does that has a pose. The last three take a moment.
export type Act = "train" | "pull" | "carry" | "sneak" | "hush" | "catch" | "putDown" | "fright"

-- One player in a pose.
export type Body = {
	act: Act,
	read root: BasePart,
	read humanoid: Humanoid,
	read rig: Rig.Rig,
	read blur: Blur.Blur,
	read finger: Finger.Finger,
	read pose: Pose.Pose,
	-- How much of the pose shows, from 0 to 1.
	weight: number,
	phase: number,
	-- How long they have been at this act.
	seconds: number,
	-- How much they walk, how much their load weighs, how much they are in the air and how much they calm
	-- what they carry, from 0 to 1, as they are drawn now.
	moving: number,
	load: number,
	air: number,
	calm: number,
	-- Where their hands hold what they carry, and where that is now from there.
	hands: Pose.Hands,
	sway: CFrame,
	-- How they held it when this act began.
	start: BearerRules.Grip,
	-- The time that has gone by since the pose was last made.
	owed: number,
	isFar: boolean,
}

-- What is known of a player this frame.
export type News = {
	read speed: number,
	-- What they carry weighs, in the arms or in the cart.
	read weight: number,
	read calms: boolean,
	-- How long they have trained and held what they hold, whoever was looking.
	read trained: number,
	read held: number,
	read hands: Pose.Hands?,
}

local TURN = 2 * math.pi

local Acts = {}

-- `value` nearer to `goal` by what `seconds` do of a change that takes `span`.
local function toward(value: number, goal: number, seconds: number, span: number): number
	return value + (goal - value) * (1 - math.exp(-3 * seconds / span))
end

-- Moves on what every act has in common. Returns the studs per second they walk at.
local function follow(body: Body, news: News, seconds: number): number
	local velocity = body.root.AssemblyLinearVelocity
	local pace = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local ease = Config.EaseSeconds
	local isWalking, isFlying =
		pace > Config.Pull.MovingSpeed, math.abs(velocity.Y) > Config.AirSpeed
	body.seconds += seconds
	body.moving = toward(body.moving, if isWalking then 1 else 0, seconds, ease)
	body.air = toward(body.air, if isFlying then 1 else 0, seconds, ease)
	body.load = toward(body.load, PoseRules.load(news.speed, news.weight), seconds, ease)
	body.calm = toward(body.calm, if news.calms then 1 else 0, seconds, Config.Carry.RockEase)
	body.hands = news.hands or body.hands
	return if isWalking then pace else 0
end

-- How far to a side they rock what they carry now, from -1 to 1.
local function rockingOf(body: Body): number
	return body.calm * math.sin(TURN * Config.Carry.RocksPerSecond * body.seconds)
end

local function train(body: Body, news: News, _pace: number, seconds: number)
	local effort, tired = PoseRules.effort(news.speed), PoseRules.tired(news.trained)
	body.phase = GaitRules.advance(body.phase, PoseRules.runCadence(effort, tired), seconds)
	PoseRules.run(body.pose, {
		phase = body.phase,
		effort = effort,
		tired = tired,
		legs = body.rig.legs,
	})
end

local function pull(body: Body, _news: News, pace: number, seconds: number)
	body.phase = GaitRules.advance(body.phase, PoseRules.pullCadence(pace, body.load), seconds)
	PoseRules.pull(body.pose, {
		phase = body.phase,
		breath = TURN * Config.Pull.BreathsPerSecond * body.seconds,
		moving = body.moving,
		load = body.load,
		rocking = rockingOf(body),
		legs = body.rig.legs,
	})
end

local function carry(body: Body, news: News, pace: number, seconds: number)
	body.phase = GaitRules.advance(body.phase, BearerRules.cadence(pace, body.load), seconds)
	body.sway = BearerRules.carry(body.pose, {
		phase = body.phase,
		seconds = news.held,
		moving = body.moving,
		load = body.load,
		rocking = rockingOf(body),
		calm = body.calm,
		hands = body.hands,
		legs = body.rig.legs,
	})
end

-- An act by a sleeping beast, whose pose `write` makes.
local function tiptoe(write: (pose: Pose.Pose, stance: SneakRules.Stance) -> ())
	return function(body: Body, _news: News, pace: number, seconds: number)
		body.phase = GaitRules.advance(body.phase, SneakRules.cadence(pace), seconds)
		write(body.pose, {
			phase = body.phase,
			seconds = body.seconds,
			moving = body.moving,
			legs = body.rig.legs,
		})
	end
end

local function momentOf(body: Body): BearerRules.Moment
	return { seconds = body.seconds, moving = body.moving, legs = body.rig.legs }
end

local STEPS: { [Act]: (body: Body, news: News, pace: number, seconds: number) -> () } = {
	train = train,
	pull = pull,
	carry = carry,
	sneak = tiptoe(SneakRules.sneak),
	hush = tiptoe(SneakRules.hush),
	catch = function(body: Body)
		BearerRules.catch(body.pose, momentOf(body))
	end,
	putDown = function(body: Body)
		body.sway = BearerRules.putDown(body.pose, momentOf(body), body.start)
	end,
	fright = function(body: Body)
		BearerRules.fright(body.pose, momentOf(body))
	end,
}
table.freeze(STEPS)

-- Has `body` do `act` from now on, going there from how it is.
function Acts.turnTo(body: Body, act: Act)
	body.act = act
	body.seconds = 0
	body.start = { hands = body.pose.hands or body.hands, sway = body.sway }
	Rig.turnOver(body.rig)
end

-- Moves `body` on by `seconds` and makes its pose.
function Acts.step(body: Body, news: News, seconds: number)
	local pace = follow(body, news, seconds)
	body.sway = CFrame.identity
	body.pose.serial += 1
	body.pose.lips = false
	STEPS[body.act](body, news, pace, seconds)
	if body.act == "train" then
		Blur.show(body.blur, PoseRules.effort(news.speed))
	else
		-- In the air the legs are those of the jump.
		body.pose.legs *= 1 - body.air
		Blur.show(body.blur, 0)
	end
	-- Once the hand is there, and only as far as the pose is on the body.
	Finger.show(body.finger, if body.act == "hush" then body.rig.settled * body.weight else 0)
	body.rig.settled = math.min(body.rig.settled + seconds / Config.TurnSeconds, 1)
end

return Acts
