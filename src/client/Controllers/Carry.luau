--!strict
-- Carry: draws every carried beast in its carrier's arms, on every client, and runs the local
-- player's capture: CaptureStart on the press, CaptureFinish once the hold has passed since the
-- server's ok, CaptureCancel on an early release. The server checks all of it again.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local CaptureRules = require(ReplicatedStorage.Shared.Rules.CaptureRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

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
	attempts: number,
}

-- A carried beast this client draws, and whose arms it is in.
type Held = { drawing: Model, carrier: number }

local CARRY_OFFSET = CFrame.new(BeastLook.CarryOffset)
local MAX_FINISH_ATTEMPTS = 2

local capturableChanged: Signal<boolean> = Signal.new()
local captureProgress: Signal<number> = Signal.new()
local captureRefused: Signal<string> = Signal.new()

local Carry = {}

Carry.name = "Carry"

-- Fires when Capture gets or loses something to do.
Carry.CapturableChanged = capturableChanged
-- Fires with how much of the hold is done, from 0 to 1, and with 0 when a capture ends.
Carry.CaptureProgress = captureProgress
-- Fires with the code of the server's refusal when a capture is refused. Nothing fires it until
-- R001-T032.
Carry.CaptureRefused = captureRefused

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local capture: Capture =
	{ phase = "idle", token = 0, beastId = "", hold = 0, okAt = 0, retryAt = 0, attempts = 0 }
local held: { [Model]: Held } = {}
local capturable = false
local lastProgress = 0
-- Seconds since the last look at who is carried and what is in reach.
local sinceCheck = 0

local function now(): number
	local clock = ctx.deps.clock
	return if clock then clock() else os.clock()
end

local function rootOf(userId: number): BasePart?
	local find = ctx.deps.rootOf
	return if find then find(userId) else nil
end

local function setProgress(value: number)
	if value ~= lastProgress then
		lastProgress = value
		captureProgress:Fire(value)
	end
end

-- Looks again at whether Capture has something to do, and tells the listeners when it changed.
local function evaluate()
	local can = capture.phase ~= "idle"
		or (Carry.freeSlots() > 0 and ctx.BeastView.nearestCapturable() ~= nil)
	if can ~= capturable then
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
		reset()
		-- After a refusal the server may still hold the capture; no_capture says it holds none.
		if not result.ok and result.code ~= "no_capture" then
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
		return
	end
	capture.phase = "holding"
	capture.okAt = now()
end

-- Starts a capture of the nearest capturable beast, if there is one and an arm is free.
function Carry.beginCapture()
	if capture.phase ~= "idle" or Carry.freeSlots() < 1 then
		return
	end
	local beastId = ctx.BeastView.nearestCapturable()
	if beastId == nil then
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

-- Counts the hold and asks for the finish when it is over, or again after a too_soon.
local function stepCapture()
	if capture.phase == "holding" then
		local done = (now() - capture.okAt) / capture.hold
		setProgress(math.min(done, 1))
		if done >= 1 then
			finish()
		end
	elseif capture.phase == "retrying" and now() >= capture.retryAt then
		finish()
	end
end

local function drop(model: Model)
	local entry = held[model]
	if entry then
		held[model] = nil
		connections:Remove(entry.drawing)
	end
end

-- Moves every carried beast to its carrier's chest, and drops it once it is not carried there.
local function follow()
	for model, entry in held do
		local root = rootOf(entry.carrier)
		local stillCarried = model.Parent ~= nil
			and model:GetAttribute("State") == "Carried"
			and model:GetAttribute("Carrier") == entry.carrier
		if root and stillCarried then
			entry.drawing:PivotTo(root.CFrame * CARRY_OFFSET)
		else
			drop(model)
		end
	end
end

-- Starts drawing the beasts that became carried by somebody with a character.
local function pickUp()
	local worldRoot = ctx.deps.worldRoot
	if worldRoot == nil then
		return
	end
	for model, carrier in ctx.BeastView.carried() do
		if held[model] == nil and rootOf(carrier) then
			local drawing = ctx.BeastView.buildDrawing(model.Name)
			connections:Add(drawing)
			drawing.Parent = worldRoot
			held[model] = { drawing = drawing, carrier = carrier }
		end
	end
end

-- Gives up a capture whose beast is no longer the one in reach, or whose player has no
-- character: the hold would only end in a refusal.
local function checkReach()
	local phase = capture.phase
	if phase == "starting" or phase == "holding" then
		if ctx.BeastView.nearestCapturable() ~= capture.beastId then
			Carry.endCapture()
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
		pickUp()
		evaluate()
	end
	stepCapture()
	follow()
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function Carry.init(context: ClientContext)
	ctx = context
end

-- Listens to the Capture action and to the cargo, and starts the loop.
function Carry.start()
	connections:Connect(ctx.Input.ActionBegan, function(action: ClientContext.GameAction)
		if action == "Capture" then
			Carry.beginCapture()
		end
	end)
	connections:Connect(ctx.Input.ActionEnded, function(action: ClientContext.GameAction)
		if action == "Capture" then
			Carry.endCapture()
		end
	end)
	connections:Connect(ctx.ClientState.changed("cargo"), evaluate)
	local frame = ctx.deps.frame
	if frame then
		connections:Connect(frame, step)
	end
end

-- How many more beasts the local player's arms can take, after the cargo the server sent.
function Carry.freeSlots(): number
	local cargo = ctx.ClientState.get("cargo")
	local carrying = if type(cargo) == "table" then #cargo else 0
	return math.max(TripConfig.ArmSlots - carrying, 0)
end

-- Whether Capture has something to do: a capture in progress, or a beast in reach and a free arm.
function Carry.canCapture(): boolean
	evaluate()
	return capturable
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.CarryController = Carry

return controller
