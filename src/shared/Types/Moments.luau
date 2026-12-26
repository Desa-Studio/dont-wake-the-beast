--!strict
-- Moments: what is worth celebrating, as Controllers/Moments tells it to Audio and Effects.
-- ClientContext wraps it.
local Beast = require(script.Parent.Beast)
local Economy = require(script.Parent.Economy)
local Packages = require(script.Parent.Packages)
local Wonder = require(script.Parent.Wonder)

type Signal<T...> = Packages.Signal<T...>

-- What a delivery is worth telling (Rules/PartyRules): its best beast, what that one adds to the pen each
-- second and what all of them do, whether the best is the first of its kind, and whether the player had never
-- brought any beast home.
export type Party = {
	read best: Economy.PenEntry,
	read coins: number,
	read total: number,
	read isPremiere: boolean,
	read isFirst: boolean,
	-- The coins its new species and mutations paid as it came; 0 when they wait in the collection.
	read found: number,
}

export type MomentsApi = {
	-- The species that entered the cargo.
	read Captured: Signal<string>,
	-- It left the cargo and the pen has it.
	read Delivered: Signal<string, Beast.Size?>,
	-- One for all that went into the pen at once, after the Delivered of each.
	read Partied: Signal<Party>,
	-- The coins of the plate, or of a beast sold at the door, and `inPerson`: whether the player took
	-- them at their own plate, or selling at the door. It is false when the Auto Collect pass brings
	-- them, every Config/Shop.AutoCollectSeconds and wherever the player is: a sound or an effect
	-- that played then would play all session long.
	read Collected: Signal<number, boolean>,
	-- The upgrade that went up.
	read Upgraded: Signal<string>,
	-- A mark of Config/Effects.SpeedMarks was passed.
	read SpeedStep: Signal<number>,
	-- How many the player has now.
	read Rebirthed: Signal<number>,
	-- The weather that began round the player, a Config/Weather.Kind, or nil when it is over.
	read WeatherTurned: Signal<string?>,
	-- A rare beast has just come somewhere of the map: a Crystal, a Shadow or a Legendary (spec 007, J4).
	read WonderAppeared: Signal<Wonder.WonderView>,
	-- A star was called, and it fell on its beast.
	read StarCalled: Signal<Wonder.StarView>,
	read StarFell: Signal<Wonder.StarView>,
}

return {}
