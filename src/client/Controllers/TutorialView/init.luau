--!strict
-- TutorialView: the step of the tutorial in course, and the arrow in the world over where it takes the
-- player, with arrows on the ground that lead there round what is solid (decision D90, spec 005). The
-- server says the goal and the place; this checks their shape and draws them, on this client alone. A
-- new target moves the arrow, which glides there. A player sent for another Rare without a Calm left is
-- led home to refill it first: the way there and back is what the server's goal does not know. While the
-- player trains there is no arrow: it would hang over the camera, and they are where they have to be.
-- Once the tutorial is over the arrow comes back for whoever asks where something is (Asked) and, for who does
-- nothing else, for what calls them by itself (Calls).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)
local OwnPlot = require(script.Parent.Parent.UI.OwnPlot)
local Theme = require(script.Parent.Parent.UI.Theme)
local Arrow = require(script.Arrow)
local Asked = require(script.Asked)
local Calls = require(script.Calls)
local Lead = require(script.Lead)
local Trail = require(script.Trail)
local Way = require(script.Way)

type ClientContext = ClientContext.ClientContext

local SCOPE = "TutorialView"
local STATE = "tutorial"
local ARROW = Theme.Guide.Arrow
-- Every goal this client can show.
local GOALS: { [string]: boolean } = {
	capture = true,
	deliver = true,
	collect = true,
	train = true,
	rare = true,
	bring = true,
	upgrade = true,
	uncommon = true,
	golden = true,
}
table.freeze(GOALS)
-- The goals that point at a sleeping beast, which has a mark over it.
local BEASTS: { [string]: boolean } =
	{ capture = true, uncommon = true, rare = true, golden = true }
table.freeze(BEASTS)
-- Those of them that are hard to bring home without a Calm.
local HARD: { [string]: boolean } = { rare = true, golden = true }
table.freeze(HARD)
-- Nearer than `ARROW.FullSize` the arrow shrinks, so that it looks no bigger from up close, down to this
-- many times its size. It goes away for a player so many studs from its target, less than from where they
-- capture a beast (Config/Trip.CaptureDistance), and for a camera so near it.
local LEAST_SCALE = 0.15
local THERE_STUDS = 7
local CAMERA_STUDS = 8

local changed: Packages.Signal<Tutorial.TutorialView?> = Signal.new()
local lost: Packages.Signal<boolean> = Signal.new()

local TutorialView = {}

TutorialView.name = "TutorialView"

-- Fires with the step in course, or nil once the tutorial is done, when it or isRefilling changed.
TutorialView.Changed = changed
-- Fires when the beast the player was led to is lost, with whether another player took it.
TutorialView.Lost = lost

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local current: Tutorial.TutorialView? = nil
local refilling = false
local arrow: Arrow.Handle? = nil
local trail: Trail.Handle? = nil
local way: Way.Handle? = nil
-- Where the tip of the arrow goes and where it is on its way there, but for its bob, and how much
-- higher than its place it still is; no target hides it.
local target: Vector3? = nil
local at: Vector3? = nil
local drop = 0
-- How many times as big the arrow may get.
local most = ARROW.Most
-- What the player asked the way to, or nil, and what calls them while there is nothing else.
local asked: Asked.Asked? = nil
local calls = Calls.new()
local isCalled = false
-- How far the bob of the arrow has gone, in radians.
local bob = 0

local function isFinite(value: unknown): boolean
	return type(value) == "number" and math.abs(value) < math.huge
end

-- Reads a step that crossed the wire, or returns nil when it is not one.
local function viewOf(value: unknown): Tutorial.TutorialView?
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	local fields = value :: { [string]: unknown }
	local step, goal, place = fields.step, fields.goal, fields.at
	if type(step) ~= "number" or step % 1 ~= 0 or step < 1 or step > TutorialRules.STEPS then
		return nil
	end
	if type(goal) ~= "string" or not GOALS[goal] then
		return nil
	end
	if place == nil then
		-- Reason: the goal is one of GOALS, checked above.
		return table.freeze({ step = step, goal = goal :: any, at = nil })
	end
	if type(place) ~= "table" then
		return nil
	end
	-- Reason: as above, for the two numbers of the place.
	local point = place :: { [string]: unknown }
	if not (isFinite(point.x) and isFinite(point.z)) then
		return nil
	end
	-- Reason: both are finite numbers, checked above.
	local kept = table.freeze({ x = point.x :: any, z = point.z :: any })
	return table.freeze({ step = step, goal = goal :: any, at = kept })
end

-- Whether the player is sent for a Rare with no Calm left. The charges read 0 until the server sends
-- the first ones, so only a 0 that arrived counts.
local function needsCalm(): boolean
	return current ~= nil
		and HARD[current.goal] == true
		and ctx.ClientState.get("calmCharges") ~= nil
		and ctx.TripControls.calmCharges() < 1
end

local function onLost(isTaken: boolean)
	lost:Fire(isTaken)
end

-- Goes on leading who asked or, if nobody did, to what calls the player; the tutorial goes before both.
local function stepLead(seconds: number)
	if current then
		asked, isCalled = nil, false
		return
	end
	local wasLeading = asked ~= nil or isCalled
	if asked and not Asked.step(asked, ctx, seconds, onLost) then
		asked = nil
	end
	local place: Vector3?
	if asked then
		place, isCalled = asked.target, false
		Calls.stop(calls)
	else
		place = Calls.step(calls, ctx, seconds)
		isCalled = place ~= nil
	end
	if wasLeading or place then
		most, target = ARROW.Most, place
	end
end

-- Works out again where the arrow goes and tells the listeners.
local function refresh()
	refilling = needsCalm()
	local lift = ARROW.Lift
	most = ARROW.Most
	if #ctx.TripControls.cargo() > 0 then
		lift, most = ARROW.CargoLift, ARROW.CargoMost
	elseif current and BEASTS[current.goal] and not refilling then
		lift = ARROW.BeastLift
	end
	local place: WorldLayout.Point? = if current then current.at else nil
	if refilling then
		local plot = OwnPlot.layout(ctx)
		place = if plot then plot.delivery.center else place
	end
	if ctx.ProgressControls.training() then
		place = nil
	end
	target = if place then Vector3.new(place.x, lift, place.z) else nil
	changed:Fire(current)
end

local function onState(value: unknown)
	local read = if value == nil then nil else viewOf(value)
	if value ~= nil and read == nil then
		Log.warn(SCOPE, "ignored a tutorial state that is not a step, its goal and its place")
		return
	end
	if value == nil and current == nil then
		return
	end
	current = read
	refresh()
end

-- The player got on or off the treadmill, or took or left a beast: the arrow goes away or lower.
local function onDoing()
	if current then
		refresh()
	end
end

-- The Calm or the plot changed: only a player sent for a Rare may have to go somewhere else.
local function onHome()
	if current and HARD[current.goal] then
		refresh()
	end
end

-- Moves the arrow on by `seconds` towards `goal`, over it if it was not on screen.
local function stepArrow(drawn: Arrow.Handle, goal: Vector3, seconds: number)
	local share = 1 - math.exp(-ARROW.Speed * seconds)
	if at == nil then
		drop = ARROW.Drop
	end
	local place = (at or goal):Lerp(goal, share)
	at = place
	drop -= drop * share
	bob = (bob + ARROW.BobSpeed * seconds) % (2 * math.pi)
	local cameraPosition = ctx.deps.cameraPosition
	local camera = (if cameraPosition then cameraPosition() else nil) or place + Vector3.zAxis
	local scale = math.clamp((camera - place).Magnitude / ARROW.FullSize, LEAST_SCALE, most)
	local rise = Vector3.new(0, drop + ARROW.Bob * (1 + math.sin(bob)), 0)
	drawn.place(place + rise, camera, scale)
end

-- Whether the arrow over `goal` would be in the way: of a window that is open, of the hint for a player who
-- is there, where what they do has its own button, or of everything for a camera beside it.
local function isInTheWay(goal: Vector3): boolean
	local ownPosition, cameraPosition = ctx.deps.ownPosition, ctx.deps.cameraPosition
	local here = if ownPosition then ownPosition() else nil
	local camera = if cameraPosition then cameraPosition() else nil
	local ground = Vector3.new(1, 0, 1)
	return ctx.PanelControls.current() ~= nil
		or (here ~= nil and ((goal - here) * ground).Magnitude < THERE_STUDS)
		or (camera ~= nil and ((at or goal) - camera).Magnitude < CAMERA_STUDS)
end

-- Lays the trail from the feet of the player to `goal`, or takes it away while they have no character.
local function stepTrail(guide: Trail.Handle, goal: Vector3, seconds: number)
	local ownPosition = ctx.deps.ownPosition
	local here = if ownPosition then ownPosition() else nil
	if here and way then
		guide.place(
			way.to({ x = here.X, z = here.Z }, { x = goal.X, z = goal.Z }, seconds),
			seconds
		)
	else
		guide.hide()
	end
end

local function step(seconds: number)
	stepLead(seconds)
	local drawn, guide, goal = arrow, trail, target
	if drawn == nil or guide == nil or (goal == nil and at == nil) then
		return
	end
	debug.profilebegin(SCOPE)
	if goal == nil then
		at = nil
		guide.hide()
	else
		stepArrow(drawn, goal, seconds)
		stepTrail(guide, goal, seconds)
	end
	drawn.setShown(goal ~= nil and not isInTheWay(goal))
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function TutorialView.init(context: ClientContext)
	ctx = context
end

-- Makes the arrow and the trail, where the client has a world, and follows the step in course,
-- starting from what already arrived.
function TutorialView.start()
	local root, frame = ctx.deps.worldRoot, ctx.deps.frame
	if root and frame then
		local newArrow, newTrail = Arrow.new(root), Trail.new(root)
		arrow, trail, way = newArrow, newTrail, Way.new(ctx)
		connections:Add(function()
			newArrow.destroy()
			newTrail.destroy()
		end)
		connections:Connect(frame, step)
	end
	local state = ctx.ClientState
	connections:Connect(state.changed(STATE), onState)
	connections:Connect(ctx.TripControls.CalmChargesChanged, onHome)
	connections:Connect(ctx.TripControls.CargoChanged, onDoing)
	connections:Connect(ctx.ProgressControls.TrainingChanged, onDoing)
	connections:Connect(state.changed("plot"), onHome)
	onState(state.get(STATE))
end

-- The step in course, or nil while there is no tutorial.
function TutorialView.view(): Tutorial.TutorialView?
	return current
end

-- Whether the player has to go home to refill their Calm before the Rare they are sent for.
function TutorialView.isRefilling(): boolean
	return refilling
end

-- Whether the arrow is taken: by the step in course, by a player who asked for the way or by what calls them.
function TutorialView.isLeading(): boolean
	return current ~= nil or asked ~= nil or isCalled
end

-- Whether the arrow leads where the player asked to go.
function TutorialView.isAsked(): boolean
	return asked ~= nil
end

-- Whether the arrow leads anywhere but to the giant that calls them.
function TutorialView.isElsewhere(): boolean
	return asked ~= nil or (isCalled and not calls.isToGiant)
end

-- Leads the player to where `goal` is done, unless the tutorial leads them. `beasts` says which ones will
-- do when it is a beast, and `isDone` whether there is nothing left to do there.
function TutorialView.leadTo(goal: Goal.Place, beasts: Tutorial.Wanted?, isDone: (() -> boolean)?)
	if current == nil then
		asked = Asked.new(goal, beasts or {}, isDone)
	end
end

-- Whether a beast that is `wanted` sleeps in sight (Types/Tutorial).
function TutorialView.sees(wanted: Tutorial.Wanted): boolean
	return Lead.nearestBeast(ctx, wanted) ~= nil
end

-- Leads the player to the nearest sleeping beast, unless the tutorial leads them.
function TutorialView.leadToBeast()
	TutorialView.leadTo("Beast")
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.TutorialViewController = TutorialView

return controller
