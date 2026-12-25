--!strict
-- Tests for NewsReel: the time of what the banner tells, which does not go by while something covers it, but
-- for so long that it is no news any more.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local NewsReel = require(UI.Hud.NewsReel)
local LATE = require(UI.Theme).Hud.News.Late

local now: number
local reel: NewsReel.Reel
-- What the banner was told to write last.
local written: string?

beforeEach(function()
	now, written = 100, nil
	reel = NewsReel.new(function()
		return now
	end, {
		write = function(news: NewsReel.News)
			written = news.text
		end,
		enter = function() end,
		leave = function() end,
	})
end)

-- Lets `seconds` go by in looks of a tenth, covered by a film or another voice or not; returns whether there is
-- still something to tell.
local function pass(seconds: number, cover: ("film" | "voice")?): boolean
	local isTelling = false
	for _ = 1, math.round(seconds * 10) do
		now += 0.1
		isTelling = reel.turn(cover ~= nil, cover == "voice")
	end
	return isTelling
end

describe("NewsReel", function()
	it("keeps the time it had left while it is covered", function()
		reel.take({ text = "Night", look = "Night", seconds = 4 }, false)
		expect(pass(1)).toBe(true)
		expect(pass(LATE - 1, "voice")).toBe(true)
		expect(pass(2.8)).toBe(true)
		expect(pass(0.4)).toBe(false)
	end)

	it("adds up what covers it, and drops it for the next once it is old", function()
		reel.take({ text = "Night", look = "Night", seconds = 4 }, false)
		pass(LATE / 2, "voice")
		reel.take({ text = "Dawn", look = "Dawn", seconds = 4 }, false)
		pass(0.2)
		pass(LATE / 2 - 0.5, "voice")
		expect(written).toBe("Night")
		pass(1, "voice")
		expect(written).toBe("Dawn")
	end)

	it("drops what got old while it waited for its turn", function()
		reel.take({ text = "Night", look = "Night", seconds = 4 }, false)
		pass(0.1)
		reel.take({ text = "Dawn", look = "Dawn", seconds = 4 }, false)
		expect(pass(LATE + 0.5, "voice")).toBe(false)
		expect(written).toBe("Night")
	end)

	it("does not get old behind a film", function()
		reel.take({ text = "Night", look = "Night", seconds = 4 }, false)
		expect(pass(LATE + 2, "film")).toBe(true)
		expect(pass(3.8)).toBe(true)
	end)
end)
