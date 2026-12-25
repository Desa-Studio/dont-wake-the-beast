--!strict
-- ProgressControls: what the progress HUD and the rebirth panel read and ask for: the Speed, the
-- training, the Energy Drink and the rebirths. It reads the progress state the server sends,
-- checks its shape, and turns a press into a request (Infra/Requests), one at a time of each action; a
-- refusal comes back through Refused.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Requests = require(ReplicatedStorage.Shared.Infra.Requests)
local BubbleRules = require(ReplicatedStorage.Shared.Rules.BubbleRules)
local TreadmillRules = require(ReplicatedStorage.Shared.Rules.TreadmillRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Progress = require(ReplicatedStorage.Shared.Types.Progress)

type ClientContext = ClientContext.ClientContext
type Signal<T...> = Packages.Signal<T...>
type Training = Progress.Training

local SCOPE = "ProgressControls"

local speedChanged: Signal<number> = Signal.new()
local trainingChanged: Signal<Training?> = Signal.new()
local rebirthsChanged: Signal<number> = Signal.new()
local drinkChanged: Signal<number?> = Signal.new()
local waitingChanged: Signal<> = Signal.new()
local refused: Signal<string> = Signal.new()
local bubblePopped: Signal<boolean> = Signal.new()

local ProgressControls = {}

ProgressControls.name = "ProgressControls"

-- Each fires when what it names changes; Refused, with the code of a refusal of the server.
ProgressControls.SpeedChanged = speedChanged
ProgressControls.TrainingChanged = trainingChanged
ProgressControls.RebirthsChanged = rebirthsChanged
ProgressControls.DrinkChanged = drinkChanged
ProgressControls.WaitingChanged = waitingChanged
ProgressControls.Refused = refused
-- Fires when the player pops a bubble, with whether it was golden.
ProgressControls.BubblePopped = bubblePopped

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local speed = 0
local training: Training? = nil
local rebirths = 0
-- Whether the server already sent the rebirths.
local loaded = false
local carts = 0
local drinkUntil: number? = nil
local bubblesFrom: number? = nil
local bubbleTip = false
-- What the player asked for, by action.
local requests: Requests.Requests

-- Whether `value` is a finite number of 0 or more.
local function isAmount(value: unknown): boolean
	return type(value) == "number" and value == value and value >= 0 and value ~= math.huge
end

-- Whether `value` is a whole number from 0 to `top`.
local function isCount(value: unknown, top: number): boolean
	-- Reason: read as a number only once isAmount said it is one.
	return isAmount(value) and (value :: number) % 1 == 0 and (value :: number) <= top
end

-- Reads a training that crossed the wire, or returns nil when it is not one.
local function trainingOf(value: unknown): Training?
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	local fields = value :: { [string]: unknown }
	for _, field in { "speed", "at", "rate", "boostedUntil" } do
		if not isAmount(fields[field]) then
			return nil
		end
	end
	-- Reason: the four fields are finite numbers of 0 or more, checked above.
	return table.freeze({
		speed = fields.speed :: any,
		at = fields.at :: any,
		rate = fields.rate :: any,
		boostedUntil = fields.boostedUntil :: any,
	})
end

local function onSpeed(value: unknown)
	local amount = if value == nil then 0 else value
	if not isAmount(amount) then
		Log.warn(SCOPE, "ignored a speed state that is not a number of 0 or more")
		return
	end
	-- Reason: checked to be a number above.
	local credited = amount :: number
	if credited ~= speed then
		speed = credited
		speedChanged:Fire(credited)
	end
end

local function onTraining(value: unknown)
	local read = if value == nil then nil else trainingOf(value)
	if value ~= nil and read == nil then
		Log.warn(SCOPE, "ignored a training state that is not speed, instant, rate and boost")
		return
	end
	training = read
	trainingChanged:Fire(read)
end

local function onRebirths(value: unknown)
	local count = if value == nil then 0 else value
	if not isCount(count, #Rebirth.Steps) then
		Log.warn(SCOPE, "ignored a rebirths state that is not a whole number in range")
		return
	end
	-- Reason: checked to be a number above.
	rebirths = count :: number
	loaded = value ~= nil
	rebirthsChanged:Fire(rebirths)
end

local function onCarts(value: unknown)
	local count = if value == nil then 0 else value
	if not isCount(count, #Rebirth.Steps) then
		Log.warn(SCOPE, "ignored a carts state that is not a whole number in range")
		return
	end
	-- Reason: checked to be a number above.
	carts = count :: number
end

local function onDrink(value: unknown)
	if value ~= nil and not isAmount(value) then
		Log.warn(SCOPE, "ignored a drinkUntil state that is not a number of 0 or more")
		return
	end
	-- Reason: nil or a number, checked above.
	drinkUntil = value :: number?
	drinkChanged:Fire(drinkUntil)
end

local function onBubbles(value: unknown)
	if value ~= nil and not isAmount(value) then
		Log.warn(SCOPE, "ignored a bubblesFrom state that is not a number of 0 or more")
		return
	end
	-- Reason: nil or a number, checked above.
	bubblesFrom = value :: number?
end

local function onBubbleTip(value: unknown)
	bubbleTip = value == true
end

-- What each key of the state is read with.
local READERS: { [string]: (value: unknown) -> () } = {
	speed = onSpeed,
	training = onTraining,
	rebirths = onRebirths,
	carts = onCarts,
	drinkUntil = onDrink,
	bubblesFrom = onBubbles,
	bubbleTip = onBubbleTip,
}
table.freeze(READERS)

-- Stores dependencies and creates state. Must not yield.
function ProgressControls.init(context: ClientContext)
	ctx = context
	requests = Requests.new(context, waitingChanged, refused)
end

-- Follows every key of the progress state, starting from what already arrived.
function ProgressControls.start()
	local state = ctx.ClientState
	for key, read in READERS do
		connections:Connect(state.changed(key), read)
		read(state.get(key))
	end
end

-- Whether the server already sent how many rebirths the player did.
function ProgressControls.isLoaded(): boolean
	return loaded
end

-- Whether `action` waits for its answer: "Rebirth", "BuyEnergyDrink"…
function ProgressControls.isWaiting(action: string): boolean
	return requests:isWaiting(action)
end

-- The Speed as the server last credited it.
function ProgressControls.speed(): number
	return speed
end

-- The Speed at `now`, server time, as the training in progress makes it grow (decision D71).
function ProgressControls.speedAt(now: number): number
	return if training then TreadmillRules.speedAt(training, now) else speed
end

-- The training in progress, or nil while the player does not train.
function ProgressControls.training(): Training?
	return training
end

-- How many rebirths the player did.
function ProgressControls.rebirths(): number
	return rebirths
end

-- How many carts the player has.
function ProgressControls.carts(): number
	return carts
end

-- When the Energy Drink ends, in server time, or nil while there is none.
function ProgressControls.drinkUntil(): number?
	return drinkUntil
end

-- Since when the bubbles are counted, in server time, or nil while the player does not train.
function ProgressControls.bubblesFrom(): number?
	return bubblesFrom
end

-- Whether the bubbles have to say that they are there to be popped: the player never did.
function ProgressControls.needsBubbleTip(): boolean
	return bubbleTip
end

-- What the server says of a bubble changes nothing here: the Speed comes with the state.
local function onBubbleAnswer() end

-- Asks the server for what bubble `bubble` gives. Each request is a new one, since the next training counts
-- from 1 again, and does not wait for the answer about the bubble before: that is why there are two keys.
function ProgressControls.popBubble(bubble: number)
	bubblePopped:Fire(BubbleRules.isGolden(bubble))
	requests:ask(`PopBubble{bubble % 2}`, {
		action = "PopBubble",
		args = { bubble = bubble },
		onAnswer = onBubbleAnswer,
	})
end

-- Asks the server to put the player on their treadmill.
function ProgressControls.mount()
	requests:ask("TreadmillMount", { action = "TreadmillMount" })
end

-- Asks the server to take the player off the treadmill.
function ProgressControls.dismount()
	requests:ask("TreadmillDismount", { action = "TreadmillDismount" })
end

-- Asks the server for an Energy Drink.
function ProgressControls.buyDrink()
	local about = tostring(drinkUntil)
	requests:ask("BuyEnergyDrink", { action = "BuyEnergyDrink", about = about })
end

-- Asks the server for a rebirth.
function ProgressControls.rebirth()
	requests:ask("Rebirth", { action = "Rebirth", about = tostring(rebirths) })
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.ProgressControlsController = ProgressControls

return controller
