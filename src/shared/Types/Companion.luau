--!strict
-- Companion: what the controllers of the beast that follows each player offer their peers (spec 007, M1);
-- ClientContext makes a controller of each. A companion is named by the key of Rules/CompanionRules.
local Creature = require(script.Parent.Creature)
local Economy = require(script.Parent.Economy)
local Packages = require(script.Parent.Packages)

export type CompanionControlsApi = {
	-- The one that follows the player now, or nil without any.
	read current: () -> string?,
	-- The one that was asked for and waits for the server, or nil.
	read waiting: () -> string?,
	-- Asks the server to have a beast like `entry` follow.
	read choose: (entry: Economy.PenEntry) -> (),
	-- Fires when either of the two may be another one.
	read Changed: Packages.Signal<>,
	-- Fires with the code of the server's refusal of a choice.
	read Refused: Packages.Signal<string>,
}

export type CompanionViewApi = {
	-- How much of them shows from now on.
	read setDetail: (detail: Creature.Detail) -> (),
	-- What a tap on the companion of the player with that UserId does, on this client alone.
	read pat: (userId: number) -> (),
}

return {}
