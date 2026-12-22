--!strict
-- Confirm: a save whose caller waits to know that the store kept what they wrote (decision D86). It
-- believes only the data the store reports, never that a save was started: a save on its way may
-- carry older data, and one that failed says nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Persistence)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type StoredProfile = Context.StoredProfile

local SCOPE = "Persistence"

local Confirm = {}

-- Starts a save. One that throws counts as a save that failed: the wait goes on.
local function trySave(saveNow: () -> boolean)
	local ok, failure = pcall(saveNow)
	if not ok then
		Log.count(SCOPE, "save_failed")
		Log.warn(SCOPE, `a save to confirm failed: {tostring(failure)}`)
	end
end

-- Saves `stored` with `saveNow` and answers whether the store kept data that `isSaved` accepts,
-- saving again every ConfirmSeconds, ConfirmAttempts saves in all. The wait does not end with the
-- profile session: `saveNow` then does nothing, but the last save counts too. Yields.
function Confirm.save(
	stored: StoredProfile,
	isSaved: (saved: any) -> boolean, -- Reason: saved data, of any shape.
	saveNow: () -> boolean,
	clock: () -> number
): boolean
	local confirmed = false
	-- Reason: as in `isSaved`.
	local function look(saved: any)
		-- An `isSaved` that throws did not find what it looked for.
		local ok, answer = pcall(isSaved, saved)
		if not ok then
			Log.warn(SCOPE, `cannot check the saved data: {tostring(answer)}`)
		end
		confirmed = confirmed or (ok and answer == true)
	end
	local connection = stored.OnAfterSave:Connect(look)
	for _ = 1, Config.ConfirmAttempts do
		trySave(saveNow)
		-- What the store already had counts: the save of an earlier wait may have landed late.
		look(stored.LastSavedData)
		local retryAt = clock() + Config.ConfirmSeconds
		while not confirmed and clock() < retryAt do
			task.wait()
		end
		if confirmed then
			break
		end
	end
	connection:Disconnect()
	if not confirmed then
		Log.count(SCOPE, "save_unconfirmed")
	end
	return confirmed
end

return Confirm
