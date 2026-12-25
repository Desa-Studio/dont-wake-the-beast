--!strict
-- NightNews: what the banner (Hud/Announcement) says of each night, as it falls and as it dawns, and of who
-- catches its Legendary (spec 007, J1). Which kind of night it is is told only when it falls: until then it is a mystery.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local LegendaryConfig = require(ReplicatedStorage.Shared.Config.Legendary)
local Config = require(ReplicatedStorage.Shared.Config.Night)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local BiomeTypes = require(ReplicatedStorage.Shared.Types.Biome)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local NightTypes = require(ReplicatedStorage.Shared.Types.Night)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = ClientContext.ClientContext

export type News = { read text: string, read look: Theme.NewsName, read seconds: number }

local TEXTS = Copy.Night

local NightNews = {}

-- What the banner says when the phase of `moment` begins, or nil for one that is no news.
function NightNews.of(moment: NightTypes.Moment): News?
	if moment.phase == "Dawn" then
		return { text = TEXTS.Dawned, look = "Dawn", seconds = Config.NewsSeconds }
	elseif moment.phase ~= "Falling" then
		return nil
	end
	if moment.kind == "Golden" then
		return { text = TEXTS.Golden, look = "Golden", seconds = Config.NewsSeconds }
	end
	local text = if moment.kind == "Long" then TEXTS.Long else TEXTS.Fell
	return {
		text = string.format(text, moment.endsAt - moment.startsAt),
		look = "Night",
		seconds = Config.NewsSeconds,
	}
end

-- What the banner says of a step of the story of a Legendary, or nil for a species the game lacks.
function NightNews.ofStory(story: BiomeTypes.LegendaryStory): News?
	if not BeastRegistry.has(story.species) then
		return nil
	end
	local text = string.format(TEXTS.Home, story.who)
	if story.stage == "caught" then
		text = string.format(TEXTS.Caught, story.who, BeastRegistry.get(story.species).name)
	elseif story.stage == "escaped" then
		text = if story.biome then string.format(TEXTS.Escaped, story.biome) else TEXTS.EscapedHome
	end
	return { text = text, look = "Story", seconds = LegendaryConfig.StorySeconds }
end

-- What the banner says at dawn of the stray in the farthest biome the player has open, or nil when that is
-- the last one: no beast comes from beyond it.
function NightNews.ofStray(ctx: ClientContext): News?
	local owned, order = ctx.BiomeControls.owned(), WorldLayout.biomes()
	local farthest = 1
	for index, biome in order do
		farthest = if table.find(owned, biome) then index else farthest
	end
	local from = order[farthest + 1]
	if from == nil then
		return nil
	end
	local text = string.format(TEXTS.Stray, from, order[farthest])
	return { text = text, look = "Stray", seconds = Config.NewsSeconds }
end

-- What the banner says of the night peddler when the phase of `moment` begins: he is told of once, as he comes with
-- the night that falls.
function NightNews.ofPeddler(moment: NightTypes.Moment): News?
	if moment.phase ~= "Falling" or not PeddlerRules.comesWith(moment.index) then
		return nil
	end
	return { text = Copy.Peddler.Here, look = "Peddler", seconds = Config.NewsSeconds }
end

-- Calls `say` with each piece of news, and whether it goes over the one that is being told, until `trove` is
-- cleaned. The story of a Legendary does: its next step may come right after.
function NightNews.follow(
	ctx: ClientContext,
	trove: Packages.Trove,
	say: (news: News, atOnce: boolean) -> ()
)
	trove:Connect(ctx.NightControls.PhaseChanged, function(moment: NightTypes.Moment)
		local news = NightNews.of(moment)
		if news then
			say(news, false)
		end
		-- After what the night itself is.
		local comes = ctx.PeddlerControls.comes()
		local peddler = if comes then NightNews.ofPeddler(moment) else nil
		if peddler then
			say(peddler, false)
		end
		local hasStray = moment.phase == "Dawn" and NightRules.bringsStray(moment.index)
		local stray = if hasStray then NightNews.ofStray(ctx) else nil
		if stray then
			say(stray, false)
		end
	end)
	trove:Connect(ctx.BiomeControls.LegendaryStory, function(story: BiomeTypes.LegendaryStory)
		local news = NightNews.ofStory(story)
		if news then
			say(news, true)
		end
	end)
end

return NightNews
