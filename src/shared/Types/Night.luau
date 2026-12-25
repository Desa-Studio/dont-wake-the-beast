--!strict
-- Night: what a night is, for NightRules, the service of the night and the clients (spec 007, J1).
local GoldenHour = require(script.Parent.GoldenHour)
local Packages = require(script.Parent.Packages)

type Signal<T...> = Packages.Signal<T...>

export type Kind = "Normal" | "Golden" | "Long"

-- Warning: about to fall. Falling: the dark sweeps the map; it is night already. Deep: the rest of the
-- night. Dawn: the light comes back; the new beasts are out since its first instant.
export type Phase = "Day" | "Warning" | "Falling" | "Deep" | "Dawn"

export type Moment = {
	-- The number of the night this instant belongs to: the one that is, the one whose dawn is, or the
	-- next one.
	read index: number,
	read kind: Kind,
	read phase: Phase,
	-- How much of the phase went by, from 0 to 1.
	read share: number,
	-- When that night starts and when it ends, which is when the new beasts come.
	read startsAt: number,
	read endsAt: number,
}

-- What a trial may jump to: the next night of a kind, the next one that brings a Legendary or the peddler, or the
-- first one of a Golden Hour.
export type Trial = Kind | "Legendary" | "Peddler" | "GoldenHour"

-- What a client's clock of the night tells its peers; ClientContext wraps it.
export type NightControlsApi = {
	-- The moment of the night it is now, as of the last frame.
	read moment: () -> Moment,
	-- Seconds of the clock of the night: the one shared with the server plus the shift of a trial.
	read now: () -> number,
	-- How many seconds are left to the start of the next night (at night, of the one after it), to the
	-- dawn of the one there is or comes, and to the next Legendary; never below 0.
	read toNight: () -> number,
	read toDawn: () -> number,
	read toLegendary: () -> number,
	-- Whether what is born now has the chances of a Golden Moon, from one to the next night, or better.
	read isGolden: () -> boolean,
	-- What part of the Golden Hour it is (spec 012, AS): nil with it switched off and until the day before it; and
	-- how many seconds are left to its start, or to its end once it is on.
	read hourPhase: () -> GoldenHour.Phase?,
	read toHour: () -> number,
	-- Fires with the moment in which a phase begins; never for the one the client starts in.
	read PhaseChanged: Signal<Moment>,
}

return {}
