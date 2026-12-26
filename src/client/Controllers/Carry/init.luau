--!strict
-- Carry: runs the local player's capture: CaptureStart on the press, CaptureFinish once the hold
-- has passed since the server's ok, CaptureCancel on an early release. The server checks all of it
-- again. Its submodule Follow draws every carried beast in its carrier's arms, on every client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Requests = require(ReplicatedStorage.Shared.Infra.Requests)
local CaptureRules = require(ReplicatedStorage.Shared.Rules.CaptureRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Follow = require(script.Follow)

type ClientContext = ClientContext.ClientContext
type Signal<T...> = Packages.Signal<T...>

-- Where the local capture is. `starting` waits for the server's ok, `holding` counts the hold,
-- `finishing` waits for the answer to CaptureFinish and `retrying` for the moment to ask again.
type Phase = "idle" | "starting" | "holding" | "finishing" | "retrying"

type Capture = {
	phase: Phase,
	-- Tells apart the captures one after another, so a late answer finds its own.
	token: number,
	beastId: string,
	hold: number,
	okAt: number,
	retryAt: number,
	-- Until when `finishing` waits.
	answerBy: number,
	attempts: number,
}

local MAX_FINISH_ATTEMPTS = 2
-- The refusals the player is told about. A beast that is not available any more was caught by somebody
-- else, loose or asleep. `no_room`: they press with their arms or their cart full. `locked`: the
-- beast comes from a biome the player has not opened (decision D78). `vanished`: it disappeared,
-- as a Legendary does when the next one comes, and nobody has it. `too_far`, `no_capture` and
-- `too_soon`: the server, which has them a little behind, did not count the press or the hold. The
-- rest, a press too many or a server still loading, pass on their own.
local TOLD: { [string]: boolean } = {
	not_available = true,
	lost_it = true,
	noticed = true,
	locked = true,
	vanished = true,
	no_room = true,
	too_far = true,
	no_capture = true,
	too_soon = true,
}
table.freeze(TOLD)

local capturableChanged: Signal<boolean> = Signal.new()
local captureProgress: Signal<number> = Signal.new()
local captureRefused: Signal<string, string> = Signal.new()

local Carry = {}

Carry.name = "Carry"

-- Fires when Capture gets or loses something to do, and when the beast in reach is another one.
Carry.CapturableChanged = capturableChanged
-- Fires with how much of the hold is done, from 0 to 1, and with 0 when a capture ends.
Carry.CaptureProgress = captureProgress
-- Fires with the code of the server's refusal when a capture is refused for a reason the player
-- is told, one of TOLD, and with the beast.
Carry.CaptureRefused = captureRefused

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local capture: Capture = {
	phase = "idle",
	token = 0,
	beastId = "",
	hold = 0,
	okAt = 0,
	retryAt = 0,
	answerBy = 0,
	attempts = 0,
}
-- The beast the server just gave the local player, until the cargo it sends next shows it: its
-- arm is already taken, so Capture does not show again for that moment.
local taken: string? = nil
local capturable = false
-- The beast in reach at the last look.
local inReach: string? = nil
local lastProgress = 0
-- Seconds since the last look at who is carried and what is in reach.
local sinceCheck = 0

-- The client's clock, which Main always passes. Without it, as in the specs that boot Carry
-- without a frame either, no hold is ever counted.
local function now(): number
	local clock = ctx.deps.clock
	return if clock then clock() else 0
end

local function cargo(): { unknown }
	local value = ctx.ClientState.get("cargo")
	-- Reason: the server's state sync sends the cargo as a list of beast ids.
	return if type(value) == "table" then value :: { unknown } else {}
end

-- How many beasts the local player can hold: the slots of their cart while it is out (the state
-- key `cart`), and Config/Trip.ArmSlots otherwise.
local function capacity(): number
	local cart = ctx.ClientState.get("cart")
	if type(cart) ~= "table" then
		return TripConfig.ArmSlots
	end
	-- Reason: the server's state sync sends the cart as a table of Types/Cart.CartView.
	local view = cart :: { mode: unknown, slots: unknown }
	local slots = view.slots
	return if view.mode == "out" and type(slots) == "number" then slots else TripConfig.ArmSlots
end

-- Whether `beastId` left the world: one that somebody caught keeps its model.
local function isGone(beastId: string): boolean
	local state = ctx.BeastView.stateOf(beastId)
	return state == nil or state == "Gone"
end

-- Whether the local player already has `beastId`: their cargo or its carrier says so.
local function isMine(beastId: string): boolean
	if table.find(cargo(), beastId) then
		return true
	end
	for model, carrier in ctx.BeastView.carried() do
		if carrier == ctx.deps.userId and model:GetAttribute("BeastId") == beastId then
			return true
		end
	end
	return false
end

-- Tells the player why `beastId` was refused, when that is worth telling: the server answers
-- not_available too for a beast that nobody has any more, for a player who just died and, after a cut,
-- for one it already gave to the player who presses again.
local function tellRefusal(code: string, beastId: string)
	local ownPosition = ctx.deps.ownPosition
	if not TOLD[code] or (ownPosition and ownPosition() == nil) or isMine(beastId) then
		return
	end
	local why = if code == "not_available" and isGone(beastId) then "vanished" else code
	captureRefused:Fire(why, beastId)
end

local function setProgress(value: number)
	if value ~= lastProgress then
		lastProgress = value
		captureProgress:Fire(value)
	end
end

-- Looks again at whether Capture has something to do and with which beast, and tells the listeners
-- when either changed.
local function evaluate()
	local nearest = ctx.BeastView.nearestCapturable()
	local can = capture.phase ~= "idle" or (Carry.freeSlots() > 0 and nearest ~= nil)
	local isOther = can and nearest ~= inReach
	inReach = nearest
	if can ~= capturable or isOther then
		capturable = can
		capturableChanged:Fire(can)
	end
end

local function reset()
	capture.phase = "idle"
	setProgress(0)
	evaluate()
end

-- Sends CaptureFinish in its own thread, since a request waits for the server.
local function finish()
	capture.phase = "finishing"
	capture.attempts += 1
	capture.answerBy = now() + Requests.AnswerSeconds
	local token, beastId = capture.token, capture.beastId
	task.spawn(function()
		local result = ctx.NetClient.request("CaptureFinish", { beastId = beastId })
		if capture.token ~= token or capture.phase ~= "finishing" then
			return
		end
		local tooSoon = not result.ok and result.code == "too_soon"
		if tooSoon and capture.attempts < MAX_FINISH_ATTEMPTS then
			-- The server's clock started when CaptureStart reached it; it is a moment away.
			capture.phase = "retrying"
			capture.retryAt = now() + TripConfig.CaptureRetrySeconds
			return
		end
		if result.ok and not table.find(cargo(), beastId) then
			taken = beastId
		end
		reset()
		if result.ok then
			return
		end
		tellRefusal(result.code, beastId)
		-- After a refusal the server may still hold the capture; no_capture says it holds none.
		if result.code ~= "no_capture" then
			ctx.NetClient.request("CaptureCancel", {})
		end
	end)
end

local function sendStart(token: number, beastId: string)
	local result = ctx.NetClient.request("CaptureStart", { beastId = beastId })
	if capture.token ~= token or capture.phase ~= "starting" then
		-- Released while the start was on its way: the server may be holding a capture now. A
		-- newer capture in progress has replaced it there, and a cancel would end that one.
		if result.ok and capture.phase == "idle" then
			ctx.NetClient.request("CaptureCancel", {})
		end
		return
	end
	if not result.ok then
		reset()
		tellRefusal(result.code, beastId)
		return
	end
	capture.phase = "holding"
	capture.okAt = now()
end

-- Starts a capture of the nearest capturable beast, if there is one. With no arm free it only says so.
function Carry.beginCapture()
	local beastId = if capture.phase == "idle" then ctx.BeastView.nearestCapturable() else nil
	if beastId == nil then
		return
	end
	if Carry.freeSlots() < 1 then
		tellRefusal("no_room", beastId)
		return
	end
	capture.token += 1
	capture.phase = "starting"
	capture.beastId = beastId
	capture.attempts = 0
	capture.hold = CaptureRules.holdSeconds(ctx.BeastView.stateOf(beastId) or "Sleeping")
	evaluate()
	task.spawn(sendStart, capture.token, beastId)
end

-- Ends the press of Capture: before the hold is over it cancels the capture. Once the hold is
-- over the finish is already on its way and a release changes nothing.
function Carry.endCapture()
	local phase = capture.phase
	if phase == "holding" then
		task.spawn(ctx.NetClient.request, "CaptureCancel", {})
	end
	if phase == "holding" or phase == "starting" then
		-- A start still on its way sends its own cancel when its answer arrives.
		capture.token += 1
		reset()
	end
end

-- The player let go of Capture: who only tapped it, or did it too soon, is told to hold it.
local function letGo()
	local phase = capture.phase
	Carry.endCapture()
	if phase == "holding" or phase == "starting" then
		tellRefusal("too_soon", capture.beastId)
	end
end

-- Counts the hold and asks for the finish when it is over, or again after a too_soon. A finish without an
-- answer is given up: a late one finds another token and says nothing, and if the server did give the
-- beast, its cargo and the beast's carrier show it.
local function stepCapture()
	if capture.phase == "holding" then
		local done = (now() - capture.okAt) / capture.hold
		setProgress(math.min(done, 1))
		if done >= 1 then
			finish()
		end
	elseif capture.phase == "retrying" and now() >= capture.retryAt then
		finish()
	elseif capture.phase == "finishing" and now() >= capture.answerBy then
		capture.token += 1
		reset()
	end
end

-- Gives up a capture whose beast is no longer the one in reach, or whose player has no
-- character: the hold would only end in a refusal. A beast this close that left the world vanished.
local function checkReach()
	local phase = capture.phase
	if phase == "starting" or phase == "holding" then
		if ctx.BeastView.nearestCapturable() ~= capture.beastId then
			local state = ctx.BeastView.stateOf(capture.beastId)
			Carry.endCapture()
			if state ~= "Sleeping" and state ~= "Loose" then
				-- Gone, or in the arms of another.
				tellRefusal("not_available", capture.beastId)
			elseif ctx.BeastView.nearestCapturable() == nil then
				tellRefusal("too_far", capture.beastId)
			end
		end
	end
end

-- The one loop of the module: the hold and the carried beasts every frame, the rest a few times
-- per second.
local function step(seconds: number)
	debug.profilebegin("Carry")
	sinceCheck += seconds
	if sinceCheck >= BeastLook.ViewCheckSeconds then
		sinceCheck = 0
		checkReach()
		Follow.check()
		evaluate()
	end
	stepCapture()
	Follow.step(seconds)
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function Carry.init(context: ClientContext)
	ctx = context
	Follow.init(context)
end

-- Listens to the Capture action, to the cargo and to what changes in the drawings, and starts the loop.
function Carry.start()
	Follow.start(connections)
	connections:Connect(ctx.Input.ActionBegan, function(action: ClientContext.GameAction)
		if action == "Capture" then
			Carry.beginCapture()
		end
	end)
	connections:Connect(ctx.Input.ActionEnded, function(action: ClientContext.GameAction)
		if action == "Capture" then
			letGo()
		end
	end)
	connections:Connect(ctx.ClientState.changed("cargo"), function()
		-- The cargo the server sent after a capture counts the beast it gave.
		taken = nil
		evaluate()
	end)
	local frame = ctx.deps.frame
	if frame then
		connections:Connect(frame, step)
	end
end

-- How many more beasts the local player can take, in their cart while it is out and in their
-- arms otherwise, after the cargo the server sent and the beast it has just given.
function Carry.freeSlots(): number
	local carrying = #cargo() + (if taken then 1 else 0)
	return math.max(capacity() - carrying, 0)
end

-- Whether Capture has something to do: a capture in progress, or a beast in reach and a free arm.
function Carry.canCapture(): boolean
	evaluate()
	return capturable
end

-- Whether a capture is in progress, from the press until the server answers.
function Carry.isCapturing(): boolean
	return capture.phase ~= "idle"
end

-- The middle of the carried beast with that id as this client draws it, or nil while it does not.
Carry.placeOf = Follow.placeOf

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.CarryController = Carry

return controller
