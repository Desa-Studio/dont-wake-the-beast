--!strict
-- Carts: what each cart holds and what its cage takes, and how a cart behaves (decision D77).
-- The rebirths, slots and cages come from the spec; the repair prices are starting values.

-- One cart: the rebirth that gives it, its slots, the life of its cage and the coins that bring
-- it back at once when it is broken.
export type CartRow = {
	read Rebirth: number,
	read Slots: number,
	read Cage: number,
	read RepairPrice: number,
}

export type CartsConfig = {
	read Carts: { CartRow }, -- Carts[n] is the n-th cart a player gets
	-- How much the weight of the load in a cart counts, as a share of it.
	read WeightFactor: number,
	-- How much faster the other sleep bars drain while a beast in the cart is awake.
	read AwakeDrainFactor: number,
	-- Seconds after its owner reaches their plot before a broken cart comes back.
	read RespawnSeconds: number,
	-- Seconds between two passes of the loop of Services/Carts.
	read CheckSeconds: number,
	-- How many studs are left between the treadmill and a cart that waited parked and comes back.
	read TreadmillClear: number,
	-- Studs of the stiff tongue that hitches the cart to its owner.
	read HitchLength: number,
	-- How the cart swings to the back of an owner who turns (spec 007, J2): up to so many radians per second,
	-- with so much torque, and how readily. With less it swings late; with none its owner pushes it along.
	read TurnSpeed: number,
	read TurnTorque: number,
	read TurnResponse: number,
	-- What the body of every cart weighs, the load aside: that of the first cart, the one of trial
	-- D40. A player barely pulls twice as much, and does not move three times as much.
	read BodyMass: number,
	-- The collision group of every cart: carts hit neither characters nor other carts (D31).
	read CollisionGroup: string,
}

local Carts: CartsConfig = table.freeze({
	Carts = table.freeze({
		table.freeze({ Rebirth = 2, Slots = 2, Cage = 100, RepairPrice = 7500 }),
		table.freeze({ Rebirth = 4, Slots = 3, Cage = 150, RepairPrice = 60000 }),
		table.freeze({ Rebirth = 6, Slots = 4, Cage = 200, RepairPrice = 180000 }),
		table.freeze({ Rebirth = 8, Slots = 5, Cage = 250, RepairPrice = 450000 }),
		table.freeze({ Rebirth = 10, Slots = 6, Cage = 300, RepairPrice = 600000 }),
	}),
	WeightFactor = 0.5,
	AwakeDrainFactor = 1.5,
	RespawnSeconds = 20,
	CheckSeconds = 0.2,
	TreadmillClear = 1,
	HitchLength = 4,
	TurnSpeed = 6,
	TurnTorque = 60000,
	TurnResponse = 45,
	BodyMass = 21,
	CollisionGroup = "Carts",
})

return Carts
