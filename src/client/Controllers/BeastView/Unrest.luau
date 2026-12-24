--!strict
-- Unrest: what a beast that sleeps badly lets see (spec 007, A1). One that is carried says the same as its
-- bar: its carrier's client has the bar, and any other only the mood the server tells. One that sleeps in
-- the world and heard the local player sprint, as Services/Beasts/Loose works it out, looks at them for as
-- long as it knows about them. Only a drawing: whether it can be caught is the server's.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local PosesConfig = require(ReplicatedStorage.Shared.Config.Poses)
local Config = require(ReplicatedStorage.Shared.Config.Tantrums)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local UnrestRules = require(ReplicatedStorage.Shared.Rules.UnrestRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Faces = require(script.Parent.Faces)
local Queries = require(script.Parent.Queries)

type ClientContext = ClientContext.ClientContext

-- A carried beast: what it shows, and since when.
type Carried = {
	read drawing: Model,
	stage: UnrestRules.Stage,
	seconds: number,
	-- Whether its face has ever moved: until then there is none to bring back to rest.
	hasFace: boolean,
}

-- A sleeping beast that heard the player: until when it knows, and how far it has turned.
type Alert = {
	read drawing: Model,
	-- Where the drawing lies over the body: a colossus, higher.
	read rest: CFrame,
	untilAt: number,
	seconds: number,
	turn: number,
}

local LOOK = Config.Unrest
-- How far from the camera the beasts by the player are looked for: the camera is behind them.
local SEEN = 80

local Unrest = {}

local ctx: ClientContext
local carried: { [Model]: Carried } = {}
local alerts: { [Model]: Alert } = {}
local sinceCheck = 0

-- Stores the context. Must not yield.
function Unrest.follow(context: ClientContext)
	ctx = context
end

local function faceOf(model: Model, drawing: Model): Faces.Face?
	local species = Queries.speciesOf(model)
	local creatures = ctx.deps.creatures
	local creature = if creatures and species then creatures[species] else nil
	return Faces.of(drawing, species, if creature then creature.Asleep else nil)
end

-- What the beast of `model`, drawn as `drawing`, shows now: by its bar when it is the local player's. A
-- creature that is up in a cart has nothing left to tell.
local function stageOf(model: Model, drawing: Model): UnrestRules.Stage
	local isUp = model:GetAttribute("Mood") == "Awake" and model:GetAttribute("CartSlot") ~= nil
	if isUp and ctx.BeastView.standingBox(drawing) then
		return "Calm"
	end
	local serverTime = ctx.deps.serverTime
	if serverTime and model:GetAttribute("Carrier") == ctx.deps.userId then
		local id = model:GetAttribute("BeastId")
		for _, bar in ctx.TripControls.cargo() do
			if bar.id == id then
				return UnrestRules.stageOf(SleepRules.meterAt(bar, serverTime()))
			end
		end
	end
	return UnrestRules.stageOfMood(model:GetAttribute("Mood"))
end

-- The entry of the carried beast of `model`, drawn as `drawing`: a new one for a new drawing.
local function entryOf(model: Model, drawing: Model): Carried
	local known = carried[model]
	if known and known.drawing == drawing then
		return known
	end
	local entry: Carried = { drawing = drawing, stage = "Calm", seconds = 0, hasFace = false }
	carried[model] = entry
	drawing.Destroying:Once(function()
		if carried[model] == entry then
			carried[model] = nil
		end
	end)
	return entry
end

-- Moves the unrest of the carried beast of `model`, drawn as `drawing`, on by `seconds`, and returns how far
-- its body is off the place it is held at.
function Unrest.of(model: Model, drawing: Model, seconds: number): CFrame
	local entry = entryOf(model, drawing)
	local stage = stageOf(model, drawing)
	if stage ~= entry.stage then
		entry.stage, entry.seconds = stage, 0
	end
	entry.seconds += seconds
	entry.hasFace = entry.hasFace or stage ~= "Calm"
	local face = if entry.hasFace then faceOf(model, drawing) else nil
	if face then
		Faces.show(
			face,
			UnrestRules.eye(stage, entry.seconds),
			UnrestRules.ear(stage, entry.seconds),
			0
		)
	end
	return UnrestRules.gesture(
		stage,
		entry.seconds,
		if CameraShot.isStill() then Config.LessMotion else 1
	)
end

-- Whether the local player runs now, with their feet and not only with the key.
local function isRunning(): boolean
	local rootOf, userId = ctx.deps.rootOf, ctx.deps.userId
	local root = if rootOf and userId then rootOf(userId) else nil
	if root == nil or not ctx.TripControls.sprinting() then
		return false
	end
	local velocity = root.AssemblyLinearVelocity
	return Vector2.new(velocity.X, velocity.Z).Magnitude > PosesConfig.Pull.MovingSpeed
end

-- Has every sleeping beast that hears the player know about them from `now` on.
local function listen(here: Vector3, now: number)
	for _, beast in ctx.BeastView.sleepingNear(SEEN) do
		local way = beast.position - here
		local model = beast.body.Parent
		if
			model
			and model:IsA("Model")
			and Vector2.new(way.X, way.Z).Magnitude <= TripConfig.NoticeDistance
		then
			local alert, drawing = alerts[model], ctx.BeastView.drawingOf(model)
			if alert then
				alert.untilAt = now + TripConfig.NoticeSeconds
			elseif drawing then
				alerts[model] = {
					drawing = drawing,
					rest = beast.body.CFrame:ToObjectSpace(drawing:GetPivot()),
					untilAt = now + TripConfig.NoticeSeconds,
					seconds = 0,
					turn = 0,
				}
			end
		end
	end
end

-- Has the beast of `model`, whose body is at `at`, look at `here`, or go back to sleep once it forgets or the
-- player is nowhere.
local function look(model: Model, alert: Alert, at: CFrame, here: Vector3?, seconds: number)
	local clock = ctx.deps.clock
	local knows = here ~= nil and clock ~= nil and clock() < alert.untilAt
	local face = faceOf(model, alert.drawing)
	local isWhole = alert.drawing:FindFirstChild("SleepBody") ~= nil
	local most = (if isWhole then LOOK.BodyTurn else LOOK.HeadTurn)
		* (if CameraShot.isStill() then Config.LessMotion else 1)
	local goal = if knows and here then UnrestRules.towards(at, here, most) else 0
	alert.turn += (goal - alert.turn) * (1 - math.exp(-3 * seconds / LOOK.TurnSeconds))
	alert.seconds = if knows then alert.seconds + seconds else 0
	local isOver = not knows and math.abs(alert.turn) < 0.5
	local turn = if isOver then 0 else alert.turn
	if isWhole then
		alert.drawing:PivotTo(at * alert.rest * CFrame.Angles(0, math.rad(turn), 0))
	end
	if face then
		Faces.show(face, UnrestRules.eye("Struggle", alert.seconds), 0, if isWhole then 0 else turn)
	end
	if isOver then
		alerts[model] = nil
	end
end

-- Moves the beasts that heard the player on by `seconds`: after BeastView puts each on its body, and before
-- their parts move.
function Unrest.step(seconds: number)
	local ownPosition, clock = ctx.deps.ownPosition, ctx.deps.clock
	local here = if ownPosition then ownPosition() else nil
	sinceCheck += seconds
	if here and clock and sinceCheck >= BeastLook.ViewCheckSeconds then
		sinceCheck = 0
		if isRunning() then
			listen(here, clock())
		end
	end
	for model, alert in alerts do
		local body = Queries.bodyOf(model)
		local isHere = body ~= nil and alert.drawing.Parent ~= nil
		if body and isHere and Queries.stateOf(model) == "Sleeping" then
			look(model, alert, body.CFrame, here, seconds)
		else
			alerts[model] = nil
		end
	end
end

return Unrest
