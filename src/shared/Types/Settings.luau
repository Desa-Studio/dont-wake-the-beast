--!strict
-- Settings: what a player chose about the sound, the music, the effects, their pajamas and the vibration, and
-- what the controller of the settings offers its peers (decision D98; specs 012, AL, and 013).
local Creature = require(script.Parent.Creature)
local Packages = require(script.Parent.Packages)

type Signal<T...> = Packages.Signal<T...>

-- `Auto` lets the client pick, by how the device runs.
export type EffectsChoice = "Auto" | "High" | "Low"

-- State key `settings`, and the field of the profile.
export type Settings = {
	read sound: boolean,
	read music: boolean,
	read effects: EffectsChoice,
	-- Whether they wear the pajamas, once they earn them (Config/Pajamas).
	read pajamas: boolean,
	-- Whether their phone or their gamepad vibrates (spec 013). Who never chose has none saved: it does.
	read vibration: boolean?,
}

-- What a client's settings controller reads and changes; ClientContext wraps it. A change applies
-- at once and sends the server its own field alone, never the others: until `isLoaded` those are
-- the defaults, and the server saves what comes over what the player had.
export type SettingsControlsApi = {
	-- Whether the server already sent the settings.
	read isLoaded: () -> boolean,
	read get: () -> Settings,
	read setSound: (on: boolean) -> (),
	read setMusic: (on: boolean) -> (),
	read setEffects: (choice: EffectsChoice) -> (),
	read setPajamas: (on: boolean) -> (),
	read setVibration: (on: boolean) -> (),
	-- How much of the drawings and effects shows now: the choice, or what Auto means at the moment.
	read detail: () -> Creature.Detail,
	read Changed: Signal<>,
}

-- What the service of the settings offers its peers; Context wraps it.
export type SettingsApi<Session> = {
	-- Fires after a player changed some of their settings.
	read Changed: Signal<Session>,
}

-- Every choice of effects, in the order the panel lists them.
local EffectsChoices: { EffectsChoice } = { "Auto", "High", "Low" }
table.freeze(EffectsChoices)

return { EffectsChoices = EffectsChoices }
