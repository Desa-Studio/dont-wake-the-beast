--!strict
-- Speech: who says something at the top center of the HUD, one at a time (spec 005). A panel, the offer of
-- a Second Chance and a toast silence them all; after those, whoever is first in ORDER of the ones that
-- want to speak on that layer. On the first trip of a new player the news say nothing (T6-D01), nor until they
-- take the coins of that beast, when a giant is silent too (spec 009, D).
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
	-- Says whether it has something to say.
	read want: (wants: boolean) -> (),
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
-- Those who tell of beasts and nights: to who has not brought one home yet, of places they cannot enter, over
-- the only thing that says what to do.
local NEWS: { [Speaker]: true } = { Banner = true, Wonder = true }
table.freeze(NEWS)
-- And those who would cover the way to the first coins, a few steps from there. What the player did or carries
-- still speaks.
local ASIDE: { [Speaker]: true } = { Banner = true, Wonder = true, Giant = true }
table.freeze(ASIDE)
local NOBODY: { [Speaker]: true } = {}
table.freeze(NOBODY)

-- Who wants to speak on a layer and what is called when that changes, by speaker.
type Floor = { wants: { [string]: boolean }, looks: { [string]: () -> () } }

-- Kept by the speakers of the layer, and gone with them.
local floors: { [Instance]: Floor } = setmetatable({}, { __mode = "k" }) :: any

local Speech = {}

-- Whether the player is on their first trip: the tutorial sends them for their first beast, or home with it.
function Speech.isFirstTrip(ctx: ClientContext): boolean
	local step = ctx.TutorialView.view()
	return step ~= nil and TutorialRules.isFirstTrip(step.step)
end

-- Who says nothing now, so that a new player reads what to do.
local function quiet(ctx: ClientContext): { [Speaker]: true }
	local step = ctx.TutorialView.view()
	if step and TutorialRules.isFirstTrip(step.step) then
		return NEWS
	end
	return if step and TutorialRules.isFirstCoins(step.step) then ASIDE else NOBODY
end

-- Whether `speaker` may say something on `layer`, whose `floor` says who else wants to.
local function mayTalk(layer: Instance, ctx: ClientContext, speaker: Speaker, floor: Floor): boolean
	if ctx.PanelControls.current() ~= nil or Toast.isShowing() or HudLayout.offerShows(layer) then
		return false
	end
	local silent = quiet(ctx)
	if silent[speaker] then
		return false
	end
	for _, other in ORDER do
		if other == speaker then
			break
		elseif floor.wants[other] and not silent[other] then
			return false
		end
	end
	return true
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
	local function want(wants: boolean)
		if (floor.wants[speaker] == true) == wants then
			return
		end
		floor.wants[speaker] = wants
		for _, other in ORDER do
			local tell = floor.looks[other]
			if tell and other ~= speaker then
				tell()
			end
		end
	end
	trove:Add(function()
		floor.looks[speaker] = nil
		want(false)
	end)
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
			return floor.wants[other] == true
		end,
	})
end

return Speech
