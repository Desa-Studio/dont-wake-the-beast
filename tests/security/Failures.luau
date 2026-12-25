--!strict
-- Failures: hears everything the services count and keeps what says that one of them had to give something
-- up, of any module, also one that comes later. A refusal, a warning about a player and a request that
-- waits are counted too, and are no failure.

-- The counts that are a failure without saying `failed`.
local OTHERS: { [string]: true } = {
	server_error = true,
	missing_handler = true,
	bad_speed = true,
	profile_unreadable = true,
	profile_mended = true,
	note_lost = true,
	save_unconfirmed = true,
	store_error = true,
	store_overwrite = true,
	store_silent = true,
	absence_incomplete = true,
	unknown_product = true,
}

local Failures = {}

-- From now on notes, in the list it returns, each failure that is counted in `log`: the copy of Infra/Log
-- the services of this test write on. `also` has more counts that are a failure for this test.
-- Reason: `log` is required after `jest.resetModules`, which gives it no type.
function Failures.listen(log: any, also: { [string]: true }?): { string }
	local heard: { string } = {}
	local count = log.count
	log.count = function(scope: string, key: string)
		if OTHERS[key] or (also and also[key]) or string.find(key, "failed", 1, true) then
			table.insert(heard, `{scope} {key}`)
		end
		count(scope, key)
	end
	return heard
end

return Failures
