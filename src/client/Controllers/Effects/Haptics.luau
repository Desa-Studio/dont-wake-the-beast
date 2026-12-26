--!strict
-- Haptics: when the phone or the gamepad of the player vibrates (spec 013): they stumble, something rams them,
-- the heart of the last seconds before a beast wakes up, the moment it does and the beast that gets home.
-- Config/Haptics says how each one feels. Nothing goes on: neither the steps of a mother nor a treadmill.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Vibration = require(ReplicatedStorage.Shared.Infra.Vibration)
local HapticRules = require(ReplicatedStorage.Shared.Rules.HapticRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Haptic = require(ReplicatedStorage.Shared.Types.Haptic)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

local Haptics = {}

local ctx: ClientContext.ClientContext
local isOn = true
local last: Haptic.Name? = nil
local felt: { [Haptic.Name]: number } = {}
-- The beat of the heart at the last look; nil while it is quiet.
local beat: number? = nil
-- The beasts of this trip whose waking up was already felt, by id.
local woken: { [string]: true } = {}
local wasEmpty = true

-- Whether the player holds something that may vibrate: with a keyboard, a gamepad left on the table would.
local function isHeld(): boolean
	local preferredInput = ctx.deps.preferredInput
	return preferredInput ~= nil and preferredInput() ~= Enum.PreferredInput.KeyboardAndMouse
end

-- Has the player feel `name`, unless they turned it off, hold nothing that vibrates or feel something that
-- matters more.
function Haptics.play(name: Haptic.Name)
	local now = (ctx.deps.clock or os.clock)()
	if not isOn or not isHeld() then
		return
	end
	if HapticRules.mayPlay(name, { last = last, at = felt }, now) then
		last, felt[name] = name, now
		Vibration.play(name)
	end
end

-- Whether they vibrate from now on. It may come before `start`.
function Haptics.setOn(on: boolean)
	isOn = on
end

-- The beast `id` woke up: it is felt once, however many ways the client hears of it.
local function wake(id: string)
	if not woken[id] then
		woken[id] = true
		Haptics.play("Awake")
	end
end

-- Feels each beast of the cargo that is awake now and, with one about to be, its heart.
function Haptics.step()
	local serverTime, cargo = ctx.deps.serverTime, ctx.TripControls.cargo()
	if serverTime == nil or #cargo == 0 then
		beat, wasEmpty = nil, true
		return
	end
	if wasEmpty then
		-- Another trip. Those of the last one are not forgotten sooner: they get away after they leave it.
		wasEmpty = false
		table.clear(woken)
	end
	local now, left = serverTime(), math.huge
	for _, bar in cargo do
		if SleepRules.stateOf(SleepRules.meterAt(bar, now)) == "Awake" then
			wake(bar.id)
		else
			woken[bar.id] = nil
			-- One that does not get to wake up is in no danger.
			left = if bar.isKept then left else math.min(left, SleepRules.leftAt(bar, now))
		end
	end
	local before = beat
	beat = HapticRules.beatOf(left)
	if beat and (before == nil or beat < before) then
		Haptics.play("Heartbeat")
	end
end

local function onNotice(notice: TripTypes.Notice)
	if notice.kind == "bump" then
		local isRam = notice.hazard == "ram" or notice.hazard == "guard"
		Haptics.play(if isRam then "Ram" else "Stumble")
	end
end

-- A beast got away awake: that of the player may have left the cargo before its bar was seen empty.
local function onEscaped(model: Model)
	local id = model:GetAttribute("BeastId")
	if type(id) == "string" and model:GetAttribute("LostBy") == ctx.deps.userId then
		wake(id)
	end
end

-- Follows what is felt; `connections` owns what it connects.
function Haptics.start(context: ClientContext.ClientContext, connections: Packages.Trove)
	ctx = context
	connections:Connect(ctx.NetClient.Noticed, onNotice)
	connections:Connect(ctx.BeastView.Escaped, onEscaped)
	connections:Connect(ctx.Moments.Delivered, function()
		Haptics.play("Prize")
	end)
end

return Haptics
