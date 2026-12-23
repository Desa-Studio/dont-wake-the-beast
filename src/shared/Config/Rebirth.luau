--!strict
-- Rebirth: what each rebirth asks for and whether it gives a cart (decision D73). The carts come
-- from the spec; docs/balance.md says where the Speed and the coins come from (decision D117).

-- One rebirth: the Speed the player needs and the coins it takes, the whole balance going with
-- them, and whether it gives a cart.
export type RebirthStep = { read Speed: number, read Coins: number, read Cart: boolean }

export type RebirthConfig = { read Steps: { RebirthStep } } -- Steps[n] is rebirth n

local Rebirth: RebirthConfig = table.freeze({
	Steps = table.freeze({
		table.freeze({ Speed = 2000, Coins = 20000, Cart = false }),
		table.freeze({ Speed = 9000, Coins = 150000, Cart = true }),
		table.freeze({ Speed = 20000, Coins = 500000, Cart = false }),
		table.freeze({ Speed = 40000, Coins = 1500000, Cart = true }),
		table.freeze({ Speed = 75000, Coins = 4000000, Cart = false }),
		table.freeze({ Speed = 130000, Coins = 10000000, Cart = true }),
		table.freeze({ Speed = 220000, Coins = 25000000, Cart = false }),
		table.freeze({ Speed = 350000, Coins = 60000000, Cart = true }),
		table.freeze({ Speed = 600000, Coins = 140000000, Cart = false }),
		table.freeze({ Speed = 1250000, Coins = 320000000, Cart = true }),
	}),
})

return Rebirth
