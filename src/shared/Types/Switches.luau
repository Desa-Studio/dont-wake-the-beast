--!strict
-- Switches: what the team may turn off or turn down with the game running (spec 011, AD), as Rules/SwitchRules
-- reads it from the live config.
local Packages = require(script.Parent.Packages)

export type Values = {
	-- Whether mothers run after who takes their beasts, and how often, from 0 to 1; nil as Config/Guards says.
	read mother: boolean,
	read motherChance: number?,
	-- Whether the night peddler comes.
	read sam: boolean,
	-- Whether the Dream Bed takes beasts.
	read bed: boolean,
	-- Whether there is a Golden Hour every week.
	read goldenHour: boolean,
}

-- What the service of the switches offers its peers.
export type SwitchesApi = {
	-- What is on now: as the game comes until the live config answers.
	read values: () -> Values,
	-- Fires after the live config was read, whether that changed anything or not.
	read Changed: Packages.Signal<>,
}

-- What is off that a client shows: the state key `switchedOff`. Empty with everything on.
export type Off = { read Sam: boolean?, read Bed: boolean? }

return {}
