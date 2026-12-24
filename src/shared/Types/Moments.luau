--!strict
-- Moments: what is worth celebrating, as Controllers/Moments tells it to Audio and Effects.
-- ClientContext wraps it.
local Beast = require(script.Parent.Beast)
local Packages = require(script.Parent.Packages)

type Signal<T...> = Packages.Signal<T...>

export type MomentsApi = {
	-- The species that entered the cargo.
	read Captured: Signal<string>,
	-- It left the cargo and the pen has it.
	read Delivered: Signal<string, Beast.Size?>,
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
}

return {}
