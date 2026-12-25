--!strict
-- Refusals: what the player reads when the server refuses something, by who asks and then by the code
-- of the refusal (Infra/Net/RefusalCodes). UI/Refusal has the words for a code that is not here.

local Refusals: { [string]: { [string]: string } } = {
	-- A capture. `locked` is for a beast whose biome this client does not know.
	Capture = {
		not_available = "Someone else caught it!",
		locked = "Unlock its biome first!",
		too_far = "Get closer to it!",
		no_room = "No room left! Take them home first.",
		vanished = "It vanished!",
		noticed = "It heard you! Walk, don't run.",
		lost_it = "It got away from you!",
		no_capture = "Almost! Hold it again.",
		too_soon = "Hold it a little longer!",
	},
	Calm = {
		not_available = "Nobody to calm here.",
		busy = "One Calm at a time!",
		no_charges = "Out of Calm! Go home to refill it.",
		nothing_to_calm = "Everyone's asleep already!",
		too_far = "Get closer to help!",
	},
	-- A sale or an upgrade.
	Economy = {
		no_coins = "Not enough coins!",
		max_level = "Already maxed out!",
		needs_cart = "You need a cart for that.",
		no_such_beast = "That beast is gone. Try again.",
		too_far = "Go to your pen to choose.",
		still_full = "Still no room. Sell the new beast instead.",
		nothing_waiting = "That beast is gone.",
		-- The Dream Bed.
		asleep = "Shh, it's asleep! Wake it up first.",
		bed_taken = "Someone's asleep in there!",
		bed_closed = "The bed is closed for now!",
		no_growth = "It's as big as it gets!",
		not_asleep = "It's awake already!",
	},
	-- The treadmill, the Energy Drink and the rebirth.
	Progress = {
		no_coins = "Not enough coins!",
		needs_coins = "Not enough coins!",
		needs_speed = "Train more Speed first.",
		carrying = "Drop off your beast first.",
		training = "Step off the treadmill first.",
		max_rebirths = "Max rebirths reached!",
		too_far = "Step onto your treadmill first.",
	},
	Cart = {
		no_cart = "You don't have a cart yet.",
		broken = "Your cart is broken.",
		not_broken = "Your cart is fine.",
		too_far = "Go to your plot first.",
		carrying = "Drop off your beast first.",
		no_coins = "Not enough coins!",
	},
	Biomes = {
		already_open = "Already open!",
		needs_previous = "Unlock the biome before it first.",
		not_available = "Coming soon!",
		no_coins = "Not enough coins!",
		not_ready = "Still loading. Try again.",
	},
	-- The reward of a biome.
	Collection = {
		incomplete = "Catch every beast there first!",
		already_claimed = "You already got this reward.",
		not_ready = "Still loading. Try again.",
	},
	-- The coins of a goal after the tutorial.
	Goals = {
		incomplete = "Almost! Not done yet.",
		wrong_goal = "You already got this one.",
	},
	-- The beast of the pen that follows the player.
	Companion = {
		no_such_beast = "That beast is gone. Try again.",
	},
	-- A gift code.
	Codes = {
		unknown_code = "That code doesn't work.",
		expired = "That code is over!",
		already_redeemed = "You already used it!",
		too_many = "Too many tries! Wait a minute.",
	},
	-- The night peddler.
	Peddler = {
		peddler_gone = "He just left! Try next time.",
		too_far = "Get closer to him!",
		carrying = "Drop off your beast first.",
		sold_out = "You already got that one!",
		pen_full = "Your pen is full! Sell a beast first.",
		no_coins = "Not enough coins!",
	},
	-- The giant that wakes up.
	Giant = {
		too_far = "Get closer to the giant!",
		carrying = "Drop off your beast first.",
		not_available = "It's asleep already!",
	},
	-- What is paid with Robux. The button of a window that closed went with it.
	Shop = {
		coming_soon = "Coming soon!",
		busy = "Finish your other purchase first.",
		needs_previous = "Get the step before it first.",
		already_owned = "You already have it!",
		cart_fine = "Your cart is fine.",
		calm_full = "Your Calm is already full.",
		no_window = "Too late this time!",
	},
	-- What anything can answer, for a group without words of its own.
	Common = {
		not_ready = "Still loading. Try again.",
		rate_limited = "Slow down! Try again.",
		in_progress = "Slow down! Try again.",
	},
}
for _, texts in Refusals do
	table.freeze(texts)
end
table.freeze(Refusals)

return Refusals
