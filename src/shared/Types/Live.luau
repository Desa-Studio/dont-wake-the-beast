--!strict
-- Live: a source of what the team changes with the game running, the live config of Roblox (Infra/LiveConfig).
local Packages = require(script.Parent.Packages)

export type Source = {
	-- What is published now. Yields and may throw.
	-- Reason: whoever edits the live config may write anything there; who reads it checks it.
	read read: () -> unknown,
	-- Fires when something new was published.
	read Changed: Packages.Signal<>,
}

return {}
