--!strict
-- Hand-made store of the best scores, with what Infra/ScoreStore promises: `raise` keeps the higher
-- of the two and returns it. It answers at once unless a test breaks it or leaves it without answer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Deps = require(ReplicatedStorage.Shared.Types.Deps)

type Mode = "works" | "throws" | "hangs"

type Fields = {
	-- What the store holds, by key.
	saved: { [string]: number },
	-- Every score it was asked to keep, in order, whatever became of it.
	asked: { { key: string, score: number } },
	-- What it does from now on.
	mode: Mode,
}

local FakeScoreStore = {}
FakeScoreStore.__index = FakeScoreStore

export type FakeScoreStore = typeof(setmetatable({} :: Fields, FakeScoreStore))

-- Creates an empty store that works.
function FakeScoreStore.new(): FakeScoreStore
	return setmetatable({ saved = {}, asked = {}, mode = "works" :: Mode }, FakeScoreStore)
end

-- Returns this fake typed as what `ctx.deps.bestSpeeds` holds.
function FakeScoreStore.asStore(self: FakeScoreStore): Deps.ScoreStore
	return {
		raise = function(key: string, score: number): number
			table.insert(self.asked, { key = key, score = score })
			if self.mode == "throws" then
				error("FakeScoreStore: told to fail")
			elseif self.mode == "hangs" then
				coroutine.yield()
			end
			local kept = math.max(self.saved[key] or 0, score)
			self.saved[key] = kept
			return kept
		end,
	}
end

return FakeScoreStore
