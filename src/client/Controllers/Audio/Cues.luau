--!strict
-- Cues: when each sound of the game plays. It follows the moments, the notices and the state of the
-- other controllers, and looks a few times per second at what no signal tells: how close the nearest
-- sleeping beast is, when a carried one gets restless and when the cage of the cart runs low. What
-- is already so when the player joins makes no sound.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local CaptureRules = require(ReplicatedStorage.Shared.Rules.CaptureRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local BiomeTypes = require(ReplicatedStorage.Shared.Types.Biome)
local CartTypes = require(ReplicatedStorage.Shared.Types.Cart)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local ShopTypes = require(ReplicatedStorage.Shared.Types.Shop)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local TutorialTypes = require(ReplicatedStorage.Shared.Types.Tutorial)
local CaptureLock = require(script.Parent.Parent.Parent.UI.Hud.CaptureLock)
local Motion = require(script.Parent.Parent.Parent.UI.Motion)
local Theme = require(script.Parent.Parent.Parent.UI.Theme)

type ClientContext = ClientContext.ClientContext

-- What Audio does for the cues.
export type Mixer = {
	read play: (name: string, level: number?) -> (),
	read loop: (name: string, level: number) -> (),
}

-- The sound of the cart when it gets into each mode.
local CART: { [CartTypes.CartMode]: string } =
	{ out = "CartOut", parked = "CartPark", broken = "CartBreak" }
table.freeze(CART)
-- The sound of what became of a purchase. One that waits for the step before it makes none.
local PURCHASE: { [ShopTypes.Outcome]: string } = {
	granted = "Purchase",
	coins = "Purchase",
	saved = "Purchase",
	rescued = "Rescue",
	first = "Rescue",
}
table.freeze(PURCHASE)

local Cues = {}

local ctx: ClientContext
local mixer: Mixer
-- Seconds since the last look.
local sinceCheck = 0
-- Whether the player was already in the game at the last look: their pen arrived.
local isIn = false
-- The mood of each carried beast at the last look, by its id.
local moods: { [string]: TripTypes.Mood } = {}
local cartMode: CartTypes.CartMode? = nil
-- Whether the cage was low already in this trip.
local wasLow = false
-- The step of the tutorial at the last change, from 1.
local tutorialStep: number? = nil

-- Whether the local player hears the tantrum of `model`: they lost it, or it got away near the
-- camera. The sound is not positional, so a far escape of another player would sound right here.
local function hears(model: Model): boolean
	local me = ctx.deps.userId
	if me ~= nil and model:GetAttribute("LostBy") == me then
		return true
	end
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	local body = model.PrimaryPart
	local near = camera
		and body
		and (body.Position - camera).Magnitude <= BeastLook.TantrumHearDistance
	return near == true
end

-- Snores for the nearest sleeping beast alone, louder the closer it is to the player, or to the
-- camera while they have no character.
local function lookAtSleepers()
	local ownPosition, cameraPosition = ctx.deps.ownPosition, ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	local here = (if ownPosition then ownPosition() else nil) or camera
	local level = 0
	if camera and here then
		local reach = BeastLook.SnoreHearDistance
		-- BeastView measures from the camera: far enough to take in all around the player.
		for _, near in ctx.BeastView.sleepingNear(reach + (camera - here).Magnitude) do
			level = math.max(level, 1 - (near.position - here).Magnitude / reach)
		end
	end
	mixer.loop("Snore", level)
end

-- Tells of each carried beast that was asleep at the last look and is restless now.
local function lookAtCargo(now: number)
	local seen: { [string]: TripTypes.Mood } = {}
	for _, bar in ctx.TripControls.cargo() do
		local mood = SleepRules.stateOf(SleepRules.meterAt(bar, now))
		if moods[bar.id] == "Asleep" and mood == "Restless" then
			mixer.play("Restless")
		end
		seen[bar.id] = mood
	end
	moods = seen
end

-- Whether the cage of a cart that is out has less left than the share its bar turns red at.
local function isCageLow(now: number): boolean
	local view, cage = ctx.CartControls.view(), ctx.CartControls.cageAt(now)
	if view == nil or cage == nil or view.mode ~= "out" then
		return false
	end
	return cage / view.cageMax < Theme.Cart.Danger
end

local function serverNow(): number
	local serverTime = ctx.deps.serverTime
	return if serverTime then serverTime() else 0
end

-- The one loop of the module.
local function step(seconds: number)
	sinceCheck += seconds
	if sinceCheck < BeastLook.ViewCheckSeconds then
		return
	end
	sinceCheck = 0
	debug.profilebegin("Audio")
	local now = serverNow()
	isIn = ctx.ClientState.get("pen") ~= nil
	lookAtSleepers()
	lookAtCargo(now)
	if not wasLow and isCageLow(now) then
		wasLow = true
		mixer.play("CageLow")
	end
	debug.profileend()
end

-- The first cart that arrives is the one the player had: it makes no sound, nor does its low cage.
local function onCart(view: CartTypes.CartView?)
	local before = cartMode
	local mode = if view then view.mode else nil
	cartMode = mode
	if before == nil then
		wasLow = isCageLow(serverNow())
	elseif mode ~= "out" then
		wasLow = false
	end
	if before and mode and mode ~= before then
		mixer.play(CART[mode])
	end
end

-- Sounds with the banner of UI/Hud/Announcement, but for one that waited since before the player
-- joined.
local function onLegendary(view: BiomeTypes.LegendaryView?)
	if view and isIn and BeastRegistry.has(view.species) then
		mixer.play("Legendary")
	end
end

-- The step of the tutorial that ends without a sound of its own takes that of an upgrade.
local function onTutorial(view: TutorialTypes.TutorialView?)
	local before = tutorialStep
	tutorialStep = if view then view.step else nil
	if before and before ~= tutorialStep and TutorialRules.endsUnheard(before) then
		mixer.play("Upgrade")
	end
end

-- Plays `name` each time `signal` fires, whatever it carries.
local function on(connections: Packages.Trove, signal: Packages.Signal<...any>, name: string)
	connections:Connect(signal, function()
		mixer.play(name)
	end)
end

-- What the player does and gets.
local function followPlayer(connections: Packages.Trove)
	local moments = ctx.Moments
	on(connections, moments.Captured, "Capture")
	on(connections, moments.Delivered, "Deliver")
	on(connections, moments.Upgraded, "Upgrade")
	on(connections, moments.Rebirthed, "Rebirth")
	on(connections, ctx.BiomeControls.Bought, "Unlock")
	on(connections, ctx.PeddlerControls.Bought, "Purchase")
	on(connections, ctx.CollectionControls.Claimed, "Reward")
	on(connections, Motion.Tapped, "Click")
	-- The pop of a capture, which nobody does on a treadmill; a golden one is a reward.
	connections:Connect(ctx.ProgressControls.BubblePopped, function(isGolden: boolean)
		mixer.play(if isGolden then "Reward" else "Capture")
	end)
	connections:Connect(moments.Collected, function(_coins: number, inPerson: boolean)
		if inPerson then
			mixer.play("Coins")
		end
	end)
	connections:Connect(ctx.NetClient.PurchaseNoticed, function(notice: ShopTypes.PurchaseNotice)
		local name = PURCHASE[notice.outcome]
		if name then
			mixer.play(name)
		end
	end)
	connections:Connect(ctx.Carry.CaptureRefused, function(code: string, beastId: string)
		-- Who has to hold it longer is told how, and that sounds like no error. No hold catches a beast of a closed biome.
		if not CaptureRules.isShort(code) or CaptureLock.isClosed(ctx, beastId) then
			mixer.play("Refused")
		end
	end)
	for _, refused in
		{
			ctx.TripControls.CalmRefused,
			ctx.EconomyControls.Refused,
			ctx.ProgressControls.Refused,
			ctx.CartControls.Refused,
			ctx.PeddlerControls.Refused,
			ctx.BiomeControls.Refused,
			ctx.ShopControls.Refused,
			ctx.CollectionControls.Refused,
			ctx.CompanionControls.Refused,
			ctx.GiantControls.Refused,
			ctx.GiftControls.Refused,
			ctx.GoalControls.Refused,
		}
	do
		on(connections, refused, "Refused")
	end
end

-- What happens on the way: bumps, escapes, the cart, the treadmill and the Legendary.
local function followTrip(connections: Packages.Trove)
	connections:Connect(ctx.NetClient.Noticed, function(notice: TripTypes.Notice)
		if notice.kind == "bump" then
			mixer.play("Bump")
		elseif notice.kind == "guard" then
			mixer.play(if notice.event == "outran" then "Rescue" else "Tantrum")
		end
	end)
	-- Louder the closer she is.
	connections:Connect(ctx.GuardView.Stepped, function(close: number)
		if close > 0 then
			mixer.play("GuardStep", close)
		end
	end)
	connections:Connect(ctx.BeastView.Escaped, function(model: Model)
		if hears(model) then
			mixer.play("Tantrum")
		end
	end)
	connections:Connect(ctx.CartControls.Changed, onCart)
	connections:Connect(ctx.TutorialView.Changed, onTutorial)
	connections:Connect(ctx.BiomeControls.LegendaryChanged, onLegendary)
	connections:Connect(ctx.ProgressControls.TrainingChanged, function(training: unknown)
		mixer.loop("Treadmill", if training then 1 else 0)
	end)
end

-- Follows everything that makes a sound; `connections` owns what it connects.
function Cues.start(context: ClientContext, connections: Packages.Trove, audio: Mixer)
	ctx, mixer = context, audio
	onCart(ctx.CartControls.view())
	onTutorial(ctx.TutorialView.view())
	followPlayer(connections)
	followTrip(connections)
	local frame = ctx.deps.frame
	if frame then
		connections:Connect(frame, step)
	end
end

return Cues
