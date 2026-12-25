--!strict
-- Tests for LiveReader: a service hears of what the live config says when it changes and after a failure, and never
-- waits for it (spec 011, AD).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local LiveReader = require(ReplicatedStorage.Shared.Infra.LiveReader)
local Live = require(ReplicatedStorage.Shared.Types.Live)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local FakeCodeSource = require(ReplicatedStorage.Tests.fakes.FakeCodeSource)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local RETRY = 30

local source: FakeCodeSource.FakeCodeSource
local frame: Packages.Signal<number>
local trove: Packages.Trove
local now: number
local read: { unknown }

local function follow(from: Live.Source?)
	LiveReader.follow(trove, {
		scope = "LiveReaderSpec",
		source = from or source:asSource(),
		clock = function()
			return now
		end,
		frame = frame,
		retrySeconds = RETRY,
		onRead = function(raw: unknown)
			table.insert(read, raw)
		end,
	})
end

local function pass(seconds: number)
	now += seconds
	frame:Fire(1 / 60)
end

beforeEach(function()
	source, frame, trove = FakeCodeSource.new(), Signal.new(), Trove.new()
	now, read = 100, {}
end)

afterEach(function()
	trove:Destroy()
end)

describe("LiveReader.follow", function()
	it("reads at once and each time it changes, and no more", function()
		source.published = "a"
		follow()
		pass(1000)
		expect(read).toEqual({ "a" })
		source:publish("b")
		pass(0)
		expect(read).toEqual({ "a", "b" })
	end)

	it("stops with its trove", function()
		follow()
		trove:Destroy()
		source:publish("b")
		pass(1000)
		expect(source.reads).toBe(1)
	end)

	it("reads again a while after one that failed", function()
		source.mode = "throws"
		follow()
		source.mode, source.published = "works", "a"
		pass(RETRY - 1)
		expect(read).toEqual({})
		pass(1)
		expect(read).toEqual({ "a" })
	end)
end)

describe("LiveReader.follow and an answer that does not come", function()
	it("lets who calls go on and asks again when a read never answers", function()
		source.mode = "hangs"
		follow()
		pass(RETRY - 1)
		expect(source.reads).toBe(1)
		pass(1)
		expect(source.reads).toBe(2)
		-- The news of a change waits no longer than that either.
		source:publish("off")
		source.mode = "works"
		pass(RETRY)
		expect(read).toEqual({ "off" })
		pass(1000)
		expect(source.reads).toBe(3)
	end)

	it("takes an answer that came late, unless a newer one came before it", function()
		local waiting: { thread } = {}
		local slow = {
			read = function(): unknown
				table.insert(waiting, coroutine.running())
				return coroutine.yield()
			end,
			Changed = source.Changed,
		}
		follow(slow)
		pass(RETRY)
		expect(#waiting).toBe(2)
		task.spawn(waiting[1], "late")
		expect(read).toEqual({ "late" })
		task.spawn(waiting[2], "newer")
		expect(read).toEqual({ "late", "newer" })

		source.Changed:Fire()
		pass(0)
		pass(RETRY)
		task.spawn(waiting[4], "last")
		task.spawn(waiting[3], "old")
		expect(read).toEqual({ "late", "newer", "last" })
	end)
end)
