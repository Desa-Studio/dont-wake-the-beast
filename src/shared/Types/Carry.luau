--!strict
-- Carry: what the controller of the arms offers its peers; ClientContext wraps it.
local Packages = require(script.Parent.Packages)

type Signal<T...> = Packages.Signal<T...>

export type CarryApi = {
	-- How many more beasts the local player's arms can take.
	read freeSlots: () -> number,
	-- What the Capture action does: pressing starts a capture of the nearest capturable beast,
	-- releasing before the hold is over cancels it.
	read beginCapture: () -> (),
	read endCapture: () -> (),
	-- Whether Capture has something to do: a capture in progress, or a beast in reach and a free arm.
	read canCapture: () -> boolean,
	-- Whether the local player holds Capture next to a beast right now.
	read isCapturing: () -> boolean,
	-- The middle of the carried beast with that id as this client draws it, in the arms or in the cart; nil while it
	-- does not.
	read placeOf: (beastId: string) -> Vector3?,
	read CapturableChanged: Signal<boolean>,
	-- Fires with how much of the hold is done, from 0 to 1, and with 0 when a capture ends.
	read CaptureProgress: Signal<number>,
	-- Fires with why a capture is refused, a code of the server, and the beast.
	read CaptureRefused: Signal<string, string>,
}

return {}
