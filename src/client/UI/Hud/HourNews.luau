--!strict
-- HourNews: what the banner says of the Golden Hour (spec 012, AS): as it begins, or as soon as a player who comes in
-- the middle of it can read it, with the cover of the start gone, once; and as it is over, to who was told, with the day and the hour of the next. Who still learns the game hears nothing.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FirstCover = require(ReplicatedFirst.First.FirstCover)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Config = require(ReplicatedStorage.Shared.Config.GoldenHour)
local GoldenHourRules = require(ReplicatedStorage.Shared.Rules.GoldenHourRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local HourWhen = require(script.Parent.Parent.HourWhen)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = ClientContext.ClientContext
export type News = { read text: string, read look: Theme.NewsName, read seconds: number }
-- Says a piece of news; returns whether anybody was there to hear it.
export type Say = (news: News) -> boolean

export type Handle = {
	-- Tells of the hour, if it is on and was not told.
	read tell: () -> (),
	-- Whether the night `index` is the one that began the hour, and that was told: nothing is left to say of it.
	read hasTold: (index: number) -> boolean,
	-- The night `index` falls, which was told already: says that the hour is over if it is the first one after it.
	read close: (index: number) -> (),
}

local HourNews = {}

local function newsOf(text: string): News
	return { text = text, look = "Golden", seconds = Config.NewsSeconds }
end

-- Tells through `say`.
function HourNews.new(ctx: ClientContext, say: Say): Handle
	local isTold = false
	return table.freeze({
		tell = function()
			local night = ctx.NightControls
			if night.hourPhase() ~= "On" then
				-- Switched off halfway: it is not over, there is none.
				isTold = isTold and GoldenHourRules.phaseAt(night.now()) ~= "On"
			elseif
				not isTold
				and FirstCover.current() == nil
				and ctx.TutorialView.view() == nil
			then
				isTold = say(newsOf(Copy.GoldenHour.On))
			end
		end,
		hasTold = function(index: number): boolean
			return isTold and GoldenHourRules.has(index) and not GoldenHourRules.has(index - 1)
		end,
		close = function(index: number)
			if isTold and not GoldenHourRules.has(index) then
				isTold = false
				if GoldenHourRules.has(index - 1) then
					local startsAt = GoldenHourRules.spanOf(ctx.NightControls.now())
					say(newsOf(HourWhen.back(startsAt)))
				end
			end
		end,
	})
end

return HourNews
