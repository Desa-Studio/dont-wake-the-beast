--!strict
-- Progress: the shared types of the treadmill, the Speed it trains and the rebirths, and what the
-- controller of the progress offers its peers.
local Packages = require(script.Parent.Packages)

type Signal<T...> = Packages.Signal<T...>

-- Speed while a player trains, as a function of time (decision D71): `at` and `boostedUntil` are
-- server time; until `boostedUntil` the player gains DrinkFactor times `rate`.
export type Training = {
	read speed: number,
	read at: number,
	read rate: number,
	read boostedUntil: number,
}

-- Why a rebirth was refused, in the order the server checks (decision D73).
export type RebirthRefusal =
	"max_rebirths"
	| "carrying"
	| "training"
	| "needs_speed"
	| "needs_coins"

-- What the progress HUD and the rebirth panel read and ask for: the Speed, the training, the
-- Energy Drink and the rebirths. The requests are fire and forget; a refusal comes back through
-- Refused with its code. ClientContext wraps it.
export type ProgressControlsApi = {
	-- The Speed as the server last credited it.
	read speed: () -> number,
	-- The Speed at `now`, server time, as the training in progress makes it grow (decision D71).
	read speedAt: (now: number) -> number,
	-- The training in progress, or nil while the player does not train.
	read training: () -> Training?,
	read rebirths: () -> number,
	read carts: () -> number,
	-- When the Energy Drink ends, in server time, or nil while there is none.
	read drinkUntil: () -> number?,
	-- Since when the bubbles of the training are counted, in server time (Rules/BubbleRules); nil while the
	-- player does not train.
	read bubblesFrom: () -> number?,
	-- Whether they have to say that they are there to be popped: the player never popped one.
	read needsBubbleTip: () -> boolean,
	-- Asks for what bubble `bubble` gives. A refusal says nothing: it came too late.
	read popBubble: (bubble: number) -> (),
	-- Fires when the player pops one, before the server answers, with whether it was golden.
	read BubblePopped: Signal<boolean>,
	read mount: () -> (),
	read dismount: () -> (),
	read buyDrink: () -> (),
	read rebirth: () -> (),
	-- Whether the server already sent the rebirths.
	read isLoaded: () -> boolean,
	-- Whether an action waits for its answer. WaitingChanged fires when one starts and when it ends.
	read isWaiting: (action: string) -> boolean,
	read WaitingChanged: Signal<>,
	read SpeedChanged: Signal<number>,
	read TrainingChanged: Signal<Training?>,
	read RebirthsChanged: Signal<number>,
	read DrinkChanged: Signal<number?>,
	-- Fires with the code of the server's refusal of a request.
	read Refused: Signal<string>,
}

return {}
