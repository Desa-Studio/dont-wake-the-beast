--!strict
-- Tests for ScoreStore: a score in the OrderedDataStore only goes up, and a store that fails is told
-- to whoever asked. Studio has no store, so this is the only place that sees the call before the game
-- is published.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ScoreStore = require(ReplicatedStorage.Shared.Infra.ScoreStore)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local KEY = "Player_7"

type Write = { key: string, score: number }

-- A stand-in of an OrderedDataStore over `saved`, and every write it made. As the real one, it writes
-- nothing when the callback returns nil.
local function newStore(saved: { [string]: number }): (OrderedDataStore, { Write })
	local writes: { Write } = {}
	local fake = {}
	function fake.UpdateAsync(_self: unknown, key: string, transform: (old: number?) -> number?)
		local score = transform(saved[key])
		if score then
			saved[key] = score
			table.insert(writes, { key = key, score = score })
		end
		return score
	end
	-- Reason: a test cannot create a store of the engine; ScoreStore calls only this method.
	return (fake :: any) :: OrderedDataStore, writes
end

-- The ScoreStore over a store that holds `saved`, and the writes of that store.
local function over(
	saved: { [string]: number }
): (typeof(ScoreStore.through(nil :: any, false)), { Write })
	local store, writes = newStore(saved)
	return ScoreStore.through(function()
		return store
	end, false), writes
end

describe("ScoreStore.raise", function()
	it("writes a score above the one it holds", function()
		local scores, writes = over({ [KEY] = 40 })

		expect(scores.raise(KEY, 90)).toBe(90)
		expect(writes).toEqual({ { key = KEY, score = 90 } })
	end)

	it("leaves a higher one alone and says which it is", function()
		local scores, writes = over({ [KEY] = 40 })

		expect(scores.raise(KEY, 12)).toBe(40)
		expect(scores.raise(KEY, 40)).toBe(40)
		expect(writes).toEqual({})
	end)

	it("gives an entry to a player who has none, also with 0", function()
		local scores, writes = over({})

		expect(scores.raise(KEY, 0)).toBe(0)
		expect(writes).toEqual({ { key = KEY, score = 0 } })
	end)

	it("throws when the store cannot be opened, and tries again the next time", function()
		local store = newStore({})
		local isPublished = false
		local scores = ScoreStore.through(function(): OrderedDataStore
			assert(isPublished, "You must publish this place to the web to access DataStore.")
			return store
		end, false)

		expect(function()
			scores.raise(KEY, 5)
		end).toThrow("publish this place")
		isPublished = true
		expect(scores.raise(KEY, 5)).toBe(5)
	end)
end)
