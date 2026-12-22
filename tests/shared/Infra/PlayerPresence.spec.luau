--!strict
-- Tests for PlayerPresence: whoever waits for a player to see the game is called once, at once if
-- the player already does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local PlayerPresence = require(ReplicatedStorage.Shared.Infra.PlayerPresence)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Reason: Enum.PlayerPresence is newer than the types of the analyzer.
local PRESENCE = (Enum :: any).PlayerPresence

-- A player with that presence, and what changes it as the engine does.
local function newPlayer(presence: unknown)
	local changed = Signal.new()
	local fields = { Presence = presence }
	function fields.GetPropertyChangedSignal(_: unknown, name: string)
		assert(name == "Presence", "expected to follow Presence")
		return changed
	end
	-- Reason: a test cannot create a real Player; PlayerPresence reads only these fields.
	return (fields :: any) :: Player,
		function(now: unknown)
			fields.Presence = now
			changed:Fire()
		end
end

describe("PlayerPresence.whenConnected", function()
	it("calls at once for a player who already sees the game", function()
		local player = newPlayer(PRESENCE.Connected)
		local calls = 0
		PlayerPresence.whenConnected(player, function()
			calls += 1
		end)

		expect(calls).toBe(1)
	end)

	it("waits for a player who is loading and calls once", function()
		local player, set = newPlayer(PRESENCE.Loading)
		local calls = 0
		PlayerPresence.whenConnected(player, function()
			calls += 1
		end)
		expect(calls).toBe(0)

		set(PRESENCE.Connected)
		set(PRESENCE.Connected)
		expect(calls).toBe(1)
	end)

	it("does not call once it was told to stop", function()
		local player, set = newPlayer(PRESENCE.Loading)
		local calls = 0
		local stop = PlayerPresence.whenConnected(player, function()
			calls += 1
		end)

		stop()
		set(PRESENCE.Connected)
		expect(calls).toBe(0)
	end)
end)
