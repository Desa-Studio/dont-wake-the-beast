--!strict
-- SettingsControls: the sound, the music, the effects, the pajamas and the vibration the player chose
-- (decision D98; specs 012, AL, and 013). A change is heard and seen at once and goes to the server without the settings the player did not touch: the
-- first one at once, the next ones together. Nobody asks it for the detail or the volume: it hands
-- them to whoever draws and plays, and measures the frames for what Auto means.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Effects = require(ReplicatedStorage.Shared.Config.Effects)
local Sync = require(ReplicatedStorage.Shared.Config.SettingsSync)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local EffectsRules = require(ReplicatedStorage.Shared.Rules.EffectsRules)
local ProfileChecks = require(ReplicatedStorage.Shared.Rules.ProfileChecks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Settings = require(ReplicatedStorage.Shared.Types.Settings)

type ClientContext = ClientContext.ClientContext
type Field = "sound" | "music" | "effects" | "pajamas" | "vibration"
-- A request on its way: what it changes and until when its answer counts.
type Sent = { read fields: { Field }, read limit: number }

local SCOPE = "SettingsControls"
local PANEL: ClientContext.PanelName = "Settings"

local changed: Packages.Signal<> = Signal.new()

local SettingsControls = {}

SettingsControls.name = "SettingsControls"

-- Fires when a setting, or what Auto means now, changed, and when the saved ones arrive.
SettingsControls.Changed = changed

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- What the player has until the server says otherwise.
local current: Settings.Settings = table.freeze(ProfileChecks.defaultSettings())
local loaded = false
local auto = EffectsRules.start(nil)
-- Whether Roblox has already told of the focus of the window: it only tells when that changes.
local focusTold = false
-- How long the frames still go unmeasured after the window got the focus back.
local settling = 0
-- What the views and the sounds were last told. The views start in High.
local shownDetail: Creature.Detail = "High"
-- Whether the music may play: not before the saved settings say so, or the wait is over.
local musicReady = false
local musicAt = 0

-- The fields changed and not sent yet, and the requests without an answer yet. What the server says of
-- a field in either is older than what the player chose.
local pending: { [Field]: boolean } = {}
local waiting: { [Sent]: true } = {}
-- When what is pending goes; nil while nothing is, or after too many refusals until the server accepts
-- something.
local sendAt: number? = nil
-- Until when the changes after the last request wait to go together.
local groupUntil = 0
local refusals = 0

local function now(): number
	return (ctx.deps.clock or os.clock)()
end

-- Hands the settings, as they are now, to the sounds and, when it changed, the detail to the views.
local function apply()
	ctx.Audio.setGroups(current.sound, current.music and musicReady)
	ctx.Effects.setVibration(current.vibration ~= false)
	local wanted = SettingsControls.detail()
	if wanted ~= shownDetail then
		shownDetail = wanted
		ctx.BeastView.setDetail(wanted)
		ctx.PenView.setDetail(wanted)
		ctx.GateView.setDetail(wanted)
		ctx.Effects.setDetail(wanted)
		ctx.MapPieceView.setDetail(wanted)
		ctx.AmbienceView.setDetail(wanted)
		ctx.SceneryView.setDetail(wanted)
		ctx.NightView.setDetail(wanted)
		ctx.WeatherView.setDetail(wanted)
		ctx.GiantView.setDetail(wanted)
		ctx.GuardView.setDetail(wanted)
		ctx.CompanionView.setDetail(wanted)
	end
end

-- Whether a request that changes `field` waits for its answer.
local function isWaiting(field: Field): boolean
	for sent in waiting do
		if table.find(sent.fields, field) then
			return true
		end
	end
	return false
end

-- Ends the wait of `sent`, answered or out of time. What was not accepted undoes nothing on the screen:
-- it is pending again.
local function finish(sent: Sent, isOk: boolean)
	waiting[sent] = nil
	if isOk then
		refusals = 0
		-- The server hears again: what was given up after too many refusals goes too.
		if next(pending) and sendAt == nil then
			sendAt = now() + Sync.RetrySeconds
		end
		return
	end
	for _, field in sent.fields do
		pending[field] = true
	end
	refusals += 1
	if refusals < Sync.MaxRefusals then
		-- A newer change that waits its turn takes these along sooner.
		sendAt = math.min(sendAt or math.huge, now() + Sync.RetrySeconds)
	end
end

-- Sends everything pending, with the values of now.
local function send()
	sendAt = nil
	local fields: { Field } = {}
	local args: Context.ActionArgs = {}
	for field in pending do
		table.insert(fields, field)
		-- Reason: `field` is one of those of the settings.
		args[field] = (current :: any)[field]
	end
	if #fields == 0 then
		return
	end
	table.clear(pending)
	groupUntil = now() + Sync.GroupSeconds
	local sent: Sent = { fields = fields, limit = now() + Sync.AnswerSeconds }
	waiting[sent] = true
	-- In its own thread: the answer takes a while, or gets lost.
	task.spawn(function()
		local isOk = ctx.NetClient.request("SetSettings", args).ok
		if waiting[sent] then
			finish(sent, isOk)
		end
	end)
end

-- Ends the waits out of time and sends what is pending when its time comes.
local function flush()
	for sent in waiting do
		if now() >= sent.limit then
			finish(sent, false)
		end
	end
	if sendAt and now() >= sendAt then
		send()
	end
end

-- Puts `value` in `field` of the settings, in a new table.
local function write(field: Field, value: unknown)
	-- Reason: `value` has the type of the field: from a setter below or from `settingsOf`.
	local copy = table.clone(current) :: any
	copy[field] = value
	current = table.freeze(copy)
end

-- The player chose `value` for `field`.
local function choose(field: Field, value: unknown)
	-- Reason: `field` is one of those of the settings. Until they arrive, what shows may not be what
	-- is saved, so choosing it again counts.
	if loaded and (current :: any)[field] == value then
		return
	end
	write(field, value)
	pending[field] = true
	refusals = 0
	if field == "music" then
		musicReady = true
	end
	apply()
	sendAt = groupUntil
	flush()
	changed:Fire()
end

-- Reads the settings that came over the wire, or returns nil when they are not all there.
local function settingsOf(value: unknown): { [Field]: unknown }?
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the state crossed the wire; each field is checked before it is used.
	local fields = value :: any
	local isFine = type(fields.sound) == "boolean"
		and type(fields.music) == "boolean"
		and type(fields.pajamas) == "boolean"
		and table.find(Settings.EffectsChoices, fields.effects) ~= nil
		-- Who never chose has none.
		and (fields.vibration == nil or type(fields.vibration) == "boolean")
	if not isFine then
		return nil
	end
	return {
		sound = fields.sound,
		music = fields.music,
		effects = fields.effects,
		pajamas = fields.pajamas,
		vibration = fields.vibration,
	}
end

-- Takes what the server has saved, but for what the player changed since.
local function onState(value: unknown)
	local saved = settingsOf(value)
	if saved == nil then
		if value ~= nil then
			Log.warn(SCOPE, "ignored a settings state that is not all the settings")
		end
		return
	end
	for field, choice in saved do
		if not pending[field] and not isWaiting(field) then
			write(field, choice)
		end
	end
	if not loaded then
		-- The server is ready for the player now: what it refused before may go.
		loaded, musicReady = true, true
		if next(pending) then
			sendAt, refusals = groupUntil, 0
		end
	end
	apply()
	changed:Fire()
end

-- Whether the player is on a phone or a tablet.
local function isTouch(): boolean
	local preferredInput = ctx.deps.preferredInput
	return preferredInput ~= nil and preferredInput() == Enum.PreferredInput.Touch
end

-- What Auto means before a frame is measured.
local function startAuto()
	local savedQuality = ctx.deps.savedQuality
	auto = EffectsRules.start(if savedQuality then savedQuality() else nil, isTouch())
end

-- Moves what Auto means on one frame of `seconds`, unless the window has no focus or has just got it
-- back: that says nothing about the device. If the first Roblox tells is that the focus came, the game
-- was measured without it since it started, and that does not count; not on a phone, which stops the game
-- it does not show.
local function measure(seconds: number)
	local isFocused = ctx.deps.isFocused
	local focus = if isFocused then isFocused() else nil
	if focus and not focusTold and not isTouch() then
		startAuto()
	end
	focusTold = focusTold or focus ~= nil
	if focus == false then
		settling = Effects.RefocusSeconds
	elseif settling > 0 then
		settling -= seconds
	else
		auto = EffectsRules.step(auto, seconds)
	end
end

-- The one loop of the module: what waits to be sent, the music and what Auto means.
local function step(seconds: number)
	debug.profilebegin(SCOPE)
	flush()
	if not musicReady and now() >= musicAt then
		musicReady = true
		apply()
	end
	measure(seconds)
	if SettingsControls.detail() ~= shownDetail then
		apply()
		changed:Fire()
	end
	debug.profileend()
end

-- Stores dependencies. Must not yield.
function SettingsControls.init(context: ClientContext)
	ctx = context
end

-- Sets the levels the game starts with and follows the saved settings, the panel and the frames.
function SettingsControls.start()
	startAuto()
	musicAt = now() + Sync.MusicWaitSeconds
	apply()
	connections:Connect(ctx.ClientState.changed("settings"), onState)
	onState(ctx.ClientState.get("settings"))
	-- Whoever closes the panel may leave the game next: what is left goes now.
	local wasOpen = false
	connections:Connect(ctx.PanelControls.Changed, function(panel: ClientContext.PanelName?)
		if wasOpen and panel ~= PANEL then
			send()
		end
		wasOpen = panel == PANEL
	end)
	local frame = ctx.deps.frame
	if frame then
		connections:Connect(frame, step)
	end
end

-- Whether the server already sent the settings.
function SettingsControls.isLoaded(): boolean
	return loaded
end

-- The settings as they are now.
function SettingsControls.get(): Settings.Settings
	return current
end

-- Turns the sound effects on or off.
function SettingsControls.setSound(on: boolean)
	choose("sound", on)
end

-- Turns the music on or off.
function SettingsControls.setMusic(on: boolean)
	choose("music", on)
end

-- Chooses how many effects show.
function SettingsControls.setEffects(choice: Settings.EffectsChoice)
	choose("effects", choice)
end

-- Puts the pajamas on or takes them off: the server tells every client.
function SettingsControls.setPajamas(on: boolean)
	choose("pajamas", on)
end

-- Has the phone or the gamepad of the player vibrate, or not. Who turns it on feels it, to know what it is.
function SettingsControls.setVibration(on: boolean)
	choose("vibration", on)
	if on then
		ctx.Effects.vibrate("Prize")
	end
end

-- How much of the drawings and effects shows now: the choice, or what Auto means at the moment.
function SettingsControls.detail(): Creature.Detail
	return EffectsRules.detailFor(current.effects, auto)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.SettingsControlsController = SettingsControls

return controller
