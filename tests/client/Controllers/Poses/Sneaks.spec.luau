--!strict
-- Tests for Sneaks, the part of Poses that tells who tiptoes: whoever walks near a sleeping beast and has
-- nothing else to do, and for how long they have stood there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Movement = require(ReplicatedStorage.Shared.Config.Movement)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PoseSteps = require(ReplicatedStorage.Tests.client.Controllers.Poses.PoseSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local WALKER = PoseSteps.Player
local WALK = Movement.BaseWalkSpeed

local harness: ClientHarness.Harness
local root: BasePart
local Sneaks: any
local runs = false

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ClientHarness.boot(harness)
	root = ClientHarness.character(harness, WALKER, harness.here)
	harness.players[WALKER] = Instance.new("Folder")
	-- Reason: a submodule of Poses, with no type of its own outside it.
	Sneaks = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.Poses.Sneaks) :: any
	runs = false
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- A beast that sleeps `studs` from the walker.
local function sleeper(studs: number)
	local at = root.Position + Vector3.new(studs, 0, 0)
	return { { id = "b", species = "meadow_common", position = at, body = root, top = 1 } }
end

-- What the walker does after `seconds` at `pace`, with `studs` to the nearest beast, `busy` or not.
local function actAfter(studs: number, pace: number, seconds: number, busy: string?): string?
	root.AssemblyLinearVelocity = Vector3.new(0, 0, pace)
	Sneaks.look(sleeper(studs), harness.players, function(userId: number)
		return harness.roots[userId]
	end)
	local acts: { [number]: string } = {}
	for _ = 1, math.round(seconds / 0.1) do
		table.clear(acts)
		acts[WALKER] = busy
		Sneaks.read(acts, 0.1, function()
			return runs
		end, function()
			return WALK
		end)
	end
	return acts[WALKER]
end

describe("Sneaks", function()
	it("has who walks by a sleeping beast tiptoe, and nobody farther", function()
		expect(actAfter(20, 10, 0.1)).toBe("sneak")
		expect(actAfter(40, 10, 0.1)).toBeNil()
	end)

	it("counts the way on the ground, not the height", function()
		root.CFrame += Vector3.new(0, 20, 0)
		local beasts = sleeper(20)
		beasts[1].position -= Vector3.new(0, 20, 0)
		root.AssemblyLinearVelocity = Vector3.new(0, 0, 10)
		Sneaks.look(beasts, harness.players, function(userId: number)
			return harness.roots[userId]
		end)
		local acts: { [number]: string } = {}
		Sneaks.read(acts, 0.1, function()
			return false
		end, function()
			return WALK
		end)

		expect(acts[WALKER]).toBe("sneak")
	end)

	it("lets who sprints run", function()
		expect(actAfter(10, WALK * 1.4, 0.1)).toBeNil()
		runs = true
		expect(actAfter(10, WALK, 0.1)).toBeNil()
	end)

	it("leaves alone who has something else to do", function()
		expect(actAfter(10, 10, 0.1, "carry")).toBe("carry")
	end)

	it("asks for silence once they have stood there for two seconds", function()
		expect(actAfter(10, 0, 1.8)).toBe("sneak")
		expect(actAfter(10, 0, 0.4)).toBe("hush")
		expect(actAfter(10, 10, 0.1)).toBe("sneak")
	end)

	it("forgets who has no character", function()
		actAfter(10, 10, 0.1)
		harness.roots[WALKER] = nil :: any
		expect(actAfter(10, 10, 0.1)).toBeNil()
	end)
end)
