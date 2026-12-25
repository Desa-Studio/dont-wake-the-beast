--!strict
-- Speech: who says something at the top center of the HUD, one at a time (spec 005). A panel, the offer of
-- a Second Chance and a toast silence them all, but what to do about a beast about to wake up, which has the
-- toasts wait, also while somebody calms it; after those, whoever is first in ORDER of the ones that
-- want to speak on that layer. While the tutorial lasts its step speaks, and over it only what is about the player:
-- the beast they have, their trip and what they do now (spec 012, AO). What happens in the world waits, and gets old.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local HudLayout = require(script.Parent.HudLayout)

type ClientContext = ClientContext.ClientContext

export type Speaker =
	"Danger"
	| "Trip"
	| "Banner"
	| "Wonder"
	| "Giant"
	| "Zone"
	| "Tutorial"
	| "Invite"
	| "Goal"

export type Voice = {
	-- Says whether it has something to say, and whether that `isOwn`: about what the player does now, and not about
	-- the world.
	read want: (wants: boolean, isOwn: boolean?) -> (),
	-- Whether it may say it now.
	read may: () -> boolean,
	-- Whether `other` has something to say.
	read wants: (other: Speaker) -> boolean,
}

-- The first one speaks over the others. What says it in seconds goes before a giant, which takes over a minute: a
-- mutation or a star that waited for it would be old news.
local ORDER: { Speaker } =
	{ "Danger", "Trip", "Banner", "Wonder", "Giant", "Zone", "Tutorial", "Invite", "Goal" }
table.freeze(ORDER)
-- Those who tell only what is about the player: they speak in the tutorial too.
local OWN: { [Speaker]: true } = { Danger = true, Trip = true, Tutorial = true }
table.freeze(OWN)

-- What a speaker wants to tell: of the world or of the player.
type Topic = "world" | "own"

-- Who wants to speak on a layer, of what, and what is called when that changes, by speaker.
type Floor = { wants: { [string]: Topic? }, looks: { [string]: () -> () } }

-- Kept by the speakers of the layer, and gone with them.
local floors: { [Instance]: Floor } = setmetatable({}, { __mode = "k" }) :: any

local Speech = {}

-- Whether the player is on their first trip: the tutorial sends them for their first beast, or home with it.
function Speech.isFirstTrip(ctx: ClientContext): boolean
	local step = ctx.TutorialView.view()
	return step ~= nil and TutorialRules.isFirstTrip(step.step)
end

-- Whether `speaker` says nothing now on `floor`, so that who is in the tutorial reads what to do.
local function isSilent(ctx: ClientContext, speaker: Speaker, floor: Floor): boolean
	return ctx.TutorialView.view() ~= nil and not OWN[speaker] and floor.wants[speaker] ~= "own"
end

-- Whether `speaker` may say something on `layer`, whose `floor` says who else wants to.
local function mayTalk(layer: Instance, ctx: ClientContext, speaker: Speaker, floor: Floor): boolean
	if ctx.PanelControls.current() ~= nil or Toast.isShowing() or HudLayout.offerShows(layer) then
		return false
	end
	if isSilent(ctx, speaker, floor) then
		return false
	end
	for _, other in ORDER do
		if other == speaker then
			break
		elseif floor.wants[other] and not isSilent(ctx, other, floor) then
			return false
		end
	end
	return true
end

-- Has the toasts wait while a beast of the player is about to wake up, or somebody calms it for them and asks
-- them to stand still. Not behind a panel, which has toasts of its own.
local function holdToasts(ctx: ClientContext, floor: Floor)
	local isUrgent = floor.wants.Danger ~= nil or ctx.TripControls.helper() ~= nil
	local isInPanel = ctx.PanelControls.current() ~= nil
	Toast.hold(floor.looks.Danger ~= nil and isUrgent and not isInPanel)
end

-- Does the same each time somebody begins or stops calming it and a panel opens or closes, and lets the toasts go
-- when `trove` is cleaned.
local function followHold(ctx: ClientContext, floor: Floor, trove: Packages.Trove)
	local function look()
		holdToasts(ctx, floor)
	end
	trove:Connect(ctx.TripControls.HelperChanged, look)
	trove:Connect(ctx.PanelControls.Changed, look)
	trove:Add(function()
		Toast.hold(false)
	end)
end

-- Tells those on `floor` other than `speaker` to look again.
local function tellOthers(floor: Floor, speaker: Speaker)
	for _, other in ORDER do
		local tell = floor.looks[other]
		if tell and other ~= speaker then
			tell()
		end
	end
end

-- Gives `speaker` its voice on `layer`, the root of the HUD, until `trove` is cleaned. `look` is called
-- each time it may have to speak or to be silent.
function Speech.join(
	layer: Instance,
	ctx: ClientContext,
	speaker: Speaker,
	trove: Packages.Trove,
	look: () -> ()
): Voice
	local floor: Floor = floors[layer] or { wants = {}, looks = {} }
	floors[layer] = floor
	floor.looks[speaker] = look
	local function want(wants: boolean, isOwn: boolean?)
		local topic: Topic? = if not wants then nil elseif isOwn then "own" else "world"
		if floor.wants[speaker] == topic then
			return
		end
		floor.wants[speaker] = topic
		if speaker == "Danger" then
			holdToasts(ctx, floor)
		end
		tellOthers(floor, speaker)
	end
	trove:Add(function()
		floor.looks[speaker] = nil
		want(false)
	end)
	if speaker == "Danger" then
		followHold(ctx, floor, trove)
	end
	local offer = layer:FindFirstChild(HudLayout.offer)
	if offer and offer:IsA("GuiObject") then
		trove:Connect(offer:GetPropertyChangedSignal("Visible"), look)
	end
	trove:Connect(ctx.PanelControls.Changed, look)
	trove:Connect(ctx.TutorialView.Changed, look)
	Toast.follow(trove, look)
	return table.freeze({
		want = want,
		may = function(): boolean
			return mayTalk(layer, ctx, speaker, floor)
		end,
		wants = function(other: Speaker): boolean
			return floor.wants[other] ~= nil
		end,
	})
end

return Speech
