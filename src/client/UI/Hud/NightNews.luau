--!strict
-- NightNews: what the banner (Hud/Announcement) says of each night, as it falls and as it dawns (spec 007,
-- J1). Which kind of night it is is told only when it falls: until then it is a mystery.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Config = require(ReplicatedStorage.Shared.Config.Night)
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

-- Calls `say` with each piece of news, until `trove` is cleaned.
function NightNews.follow(ctx: ClientContext, trove: Packages.Trove, say: (news: News) -> ())
	trove:Connect(ctx.NightControls.PhaseChanged, function(moment: NightTypes.Moment)
		local news = NightNews.of(moment)
		if news then
			say(news)
		end
	end)
end

return NightNews
