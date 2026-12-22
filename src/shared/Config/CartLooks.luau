--!strict
-- CartLooks: how each client draws each cart over the server's body of it: blocks with neon
-- accents (decisions D17 and D77). Starting values, pending the team's approval.

-- One cart's look: its name, the colour of its body and of its neon accents, its size in studs
-- and how many wheels it has.
export type CartLook = {
	read Name: string,
	read Body: Color3,
	read Accent: Color3,
	read Size: Vector3,
	read Wheels: number,
}

export type CartLooksConfig = {
	read Looks: { CartLook }, -- Looks[n] is the look of Config/Carts.Carts[n]
	-- How far, in studs, and how fast, in radians per second, a restless cart shakes.
	read ShakeStuds: number,
	read ShakeSpeed: number,
	-- The size of a wheel, in studs.
	read WheelSize: number,
}

local CartLooks: CartLooksConfig = table.freeze({
	Looks = table.freeze({
		table.freeze({
			Name = "Rickety Wagon",
			Body = Color3.fromRGB(120, 86, 60),
			Accent = Color3.fromRGB(255, 200, 60),
			Size = Vector3.new(5, 1.2, 7),
			Wheels = 4,
		}),
		table.freeze({
			Name = "Farm Cart",
			Body = Color3.fromRGB(90, 110, 70),
			Accent = Color3.fromRGB(120, 255, 120),
			Size = Vector3.new(5.5, 1.2, 8),
			Wheels = 4,
		}),
		table.freeze({
			Name = "Iron Hauler",
			Body = Color3.fromRGB(70, 75, 85),
			Accent = Color3.fromRGB(80, 200, 255),
			Size = Vector3.new(6, 1.4, 9),
			Wheels = 6,
		}),
		table.freeze({
			Name = "Neon Cruiser",
			Body = Color3.fromRGB(40, 40, 60),
			Accent = Color3.fromRGB(255, 60, 220),
			Size = Vector3.new(6.5, 1.4, 10),
			Wheels = 6,
		}),
		table.freeze({
			Name = "Beast Barge",
			Body = Color3.fromRGB(30, 30, 30),
			Accent = Color3.fromRGB(255, 160, 0),
			Size = Vector3.new(7, 1.6, 11),
			Wheels = 8,
		}),
	}),
	ShakeStuds = 0.15,
	ShakeSpeed = 30,
	WheelSize = 1.6,
})

return CartLooks
