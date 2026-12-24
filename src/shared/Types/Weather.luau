--!strict
-- Weather: what the view of the weather tells its peers (spec 007, W1). ClientContext makes a controller
-- of it.
local Creature = require(script.Parent.Creature)
local Packages = require(script.Parent.Packages)

export type WeatherViewApi = {
	-- With "Low" only its light and a few drops are left.
	read setDetail: (detail: Creature.Detail) -> (),
	-- Fires with the weather the player walked into, or that began round them, and with nil when it is over.
	read Changed: Packages.Signal<string?>,
}

return {}
