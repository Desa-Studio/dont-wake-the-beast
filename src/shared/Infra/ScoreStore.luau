--!strict
-- ScoreStore: keeps the best score of each player in an OrderedDataStore, the only kind Roblox's
-- lists read (decision D140). It takes neither the UserIds nor the metadata of other stores, so the
-- key says whose the score is.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Deps = require(ReplicatedStorage.Shared.Types.Deps)

local SCOPE = "ScoreStore"

local ScoreStore = {}

-- Returns the store that `open` gives, opened at its first use because the engine may throw there. Every failure reaches whoever called; with `warns`, the first one is written
-- in the log too.
function ScoreStore.through(open: () -> OrderedDataStore, warns: boolean): Deps.ScoreStore
	local opened: OrderedDataStore? = nil
	local warned = not warns
	local function raise(key: string, score: number): number
		local store = opened or open()
		opened = store
		local kept = score
		-- What goes in place of `saved`: nil writes nothing.
		local function higher(saved: number?): number?
			kept = math.max(saved or score, score)
			return if saved == nil or score > saved then score else nil
		end
		-- Reason: the type of the engine leaves out the nil that its documentation allows.
		store:UpdateAsync(key, higher :: any)
		return kept
	end
	return table.freeze({
		raise = function(key: string, score: number): number
			local ok, answer = pcall(raise, key, score)
			if ok then
				return answer
			end
			if not warned then
				warned = true
				Log.warn(SCOPE, `a score was not saved: {tostring(answer)}`)
			end
			error(answer, 0)
		end,
	})
end

-- Returns the store of the game named `name`. Main leaves it out of Studio, whose shortcuts would put a
-- made-up Speed in the lists that everybody reads.
function ScoreStore.live(name: string): Deps.ScoreStore
	return ScoreStore.through(function()
		return DataStoreService:GetOrderedDataStore(name)
	end, true)
end

return ScoreStore
