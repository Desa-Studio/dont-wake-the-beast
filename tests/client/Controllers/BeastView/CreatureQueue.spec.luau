--!strict
-- Tests for CreatureQueue: how many creatures make their meshes at once, who goes first, and that none of them
-- keeps the others waiting for ever.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local BeastView = StarterPlayer.StarterPlayerScripts.Client.Controllers.BeastView
local CreatureQueue = require(BeastView.CreatureQueue)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local LONG = 60

local began: { string }
local open: { [string]: boolean }

-- A job that goes on until `open` has its name.
local function slow(name: string): (release: () -> ()) -> ()
	return function()
		table.insert(began, name)
		while not open[name] do
			task.wait()
		end
	end
end

local function waitFor(count: number)
	Stage.waitFor(function(): boolean
		return #began >= count
	end)
end

beforeEach(function()
	began, open = {}, {}
end)

describe("CreatureQueue", function()
	it("goes through a few at a time, in order", function()
		local queue = CreatureQueue.new(2, LONG)
		for _, name in { "a", "b", "c", "d" } do
			queue.add(slow(name), false)
		end
		expect(began).toEqual({ "a", "b" })
		open.b = true
		waitFor(3)
		expect(began).toEqual({ "a", "b", "c" })
		open.a, open.c, open.d = true, true, true
		waitFor(4)
		expect(began).toEqual({ "a", "b", "c", "d" })
	end)

	it("lets by first what is asked for now", function()
		local queue = CreatureQueue.new(1, LONG)
		queue.add(slow("a"), false)
		queue.add(slow("later"), false)
		queue.add(slow("now"), true)
		queue.add(slow("now too"), true)
		open = { a = true, later = true, now = true, ["now too"] = true }
		waitFor(4)
		expect(began).toEqual({ "a", "now", "now too", "later" })
	end)
end)

describe("CreatureQueue with a job that goes wrong", function()
	it("gives the place of one that never ends to the next one", function()
		local queue = CreatureQueue.new(1, 0.1)
		queue.add(slow("stuck"), false)
		queue.add(slow("next"), false)
		waitFor(2)
		expect(began).toEqual({ "stuck", "next" })
		open.stuck, open.next = true, true
	end)

	it("takes one place for each, however many times it is given back", function()
		local queue = CreatureQueue.new(1, LONG)
		queue.add(function(release: () -> ())
			release()
			release()
		end, false)
		queue.add(slow("a"), false)
		queue.add(slow("b"), false)
		task.wait()
		expect(began).toEqual({ "a" })
		open.a, open.b = true, true
	end)

	it("goes on after one that throws", function()
		local queue = CreatureQueue.new(1, LONG)
		queue.add(function()
			error("broken")
		end, false)
		queue.add(slow("next"), false)
		waitFor(1)
		expect(began).toEqual({ "next" })
		open.next = true
	end)
end)
