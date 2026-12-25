--!strict
-- HourNews: what the banner says of the Golden Hour (spec 012, AS): as it begins, or as soon as a player who comes in
-- the middle of it can hear it, once; and as it is over, to who was told. Who still learns the game hears nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Config = require(ReplicatedStorage.Shared.Config.GoldenHour)
local GoldenHourRules = require(ReplicatedStorage.Shared.Rules.GoldenHourRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = ClientContext.ClientContext
export type News = { read text: string, read look: Theme.NewsName, read seconds: number }
-- Says a piece of news; returns whether anybody was there to hear it.
export type Say = (news: News) -> boolean

export type Handle = {
	-- Tells of the hour, if it is on and was not told. Returns whether it did.
	read tell: () -> boolean,
	-- The night `index` falls, which was told already: says that the hour is over if it was the last thing it had.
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
		tell = function(): boolean
			local isOn = ctx.NightControls.hourPhase() == "On"
			if isTold or not isOn or ctx.TutorialView.view() ~= nil then
				return false
			end
			isTold = say(newsOf(Copy.GoldenHour.On))
			return isTold
		end,
		close = function(index: number)
			if isTold and not GoldenHourRules.has(index) then
				isTold = false
				if GoldenHourRules.has(index - 1) then
					say(newsOf(Copy.GoldenHour.Over))
				end
			end
		end,
	})
end

return HourNews
