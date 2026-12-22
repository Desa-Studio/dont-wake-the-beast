--!strict
-- Refusals: what the player reads when the server refuses something, by who asks and then by the code
-- of the refusal (Infra/Net/RefusalCodes). UI/Refusal has the words for a code that is not here.

local Refusals: { [string]: { [string]: string } } = {
	-- A sale or an upgrade.
	Economy = {
		no_coins = "Not enough coins!",
		max_level = "Already maxed out!",
		needs_cart = "You need a cart for that.",
		no_such_beast = "That beast is gone. Try again.",
		too_far = "Go to your pen to choose.",
		still_full = "Still no room. Sell the new beast instead.",
		nothing_waiting = "That beast is gone.",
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
		needs_previous = "Unlock Swamp first.",
		not_available = "Coming soon!",
		no_coins = "Not enough coins!",
		not_ready = "Still loading. Try again.",
	},
	-- The reward of a biome.
	Collection = {
		incomplete = "Catch all four species first!",
		already_claimed = "You already got this reward.",
		not_ready = "Still loading. Try again.",
	},
}
for _, texts in Refusals do
	table.freeze(texts)
end
table.freeze(Refusals)

return Refusals
