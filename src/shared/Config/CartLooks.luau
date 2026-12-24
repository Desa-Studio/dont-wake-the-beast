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
	-- How far what is on the wheels leans to each side as it rolls, in degrees, and how many studs of road
	-- one lean and back takes.
	read Sway: number,
	read SwayStuds: number,
	-- How bright what glows on its model is, from 0 to 1. The one with lines of light all round it tires the
	-- eyes up close with that of the others.
	read Shine: number,
}

export type CartLooksConfig = {
	read Looks: { CartLook }, -- Looks[n] is the look of Config/Carts.Carts[n]
	-- How far, in studs, and how fast, in radians per second, a restless cart shakes.
	read ShakeStuds: number,
	read ShakeSpeed: number,
	-- The size of a wheel, in studs.
	read WheelSize: number,
	-- How high over the bed the last row of beasts sits, in studs: level with the boards round it, so
	-- they neither hide it nor cut through it.
	read FloorRise: number,
	-- How much higher each row of beasts sits than the one behind it, in studs. Little: the camera of
	-- the player rides over the cart, and higher rows hide the player from it.
	read StepRise: number,
	-- The room a beast is drawn in: how far past its share of the bed, as a share of it, and its
	-- height in studs, low enough to see the player over it. A bigger one is drawn smaller.
	read SeatSpill: number,
	read SeatHeight: number,
	-- How far, in degrees, a beast in the cart is turned from the front of it: its face to whoever
	-- walks behind, a little to the side.
	read SeatTurn: number,
	-- Where the hitch of a cart is over the middle of its front, as Services/Carts/Rig puts it.
	read HitchHeight: number,
	-- The right hand of who pulls a cart, from the root of their character; the left one mirrors it (D11).
	read HandAt: Vector3,
	-- The longest a tongue reaches, in studs: farther than that, as in the frames of a teleport, nobody
	-- holds it.
	read LongestPull: number,
	-- The share of its life a cage has left when each step of its damage shows, from the first crack.
	read DamageAt: { number },
	-- How far up the tongue of a cart on show stands, in degrees, and how long a tongue is, in studs.
	read RestAngle: number,
	read TongueLength: number,
	-- Where the player sees themselves pulling a cart from: how far, past the length of the cart, how many
	-- degrees up, and how long the camera takes to get there. From nearer, big beasts in it hide them.
	-- It waits Hold seconds for a cart that is gone before it comes back, more than BeastLook.ViewCheckSeconds.
	read Camera: {
		read Behind: number,
		read Pitch: number,
		read Seconds: number,
		read Hold: number,
	},
}

local CartLooks: CartLooksConfig = table.freeze({
	Looks = table.freeze({
		table.freeze({
			Name = "Rickety Wagon",
			Body = Color3.fromRGB(120, 86, 60),
			Accent = Color3.fromRGB(255, 200, 60),
			Size = Vector3.new(5, 1.2, 7),
			Wheels = 4,
			Sway = 1.4,
			SwayStuds = 12,
			Shine = 0.78,
		}),
		table.freeze({
			Name = "Farm Cart",
			Body = Color3.fromRGB(90, 110, 70),
			Accent = Color3.fromRGB(120, 255, 120),
			Size = Vector3.new(5.5, 1.2, 8),
			Wheels = 4,
			Sway = 0.7,
			SwayStuds = 15,
			Shine = 0.78,
		}),
		table.freeze({
			Name = "Iron Hauler",
			Body = Color3.fromRGB(70, 75, 85),
			Accent = Color3.fromRGB(80, 200, 255),
			Size = Vector3.new(6, 1.4, 9),
			Wheels = 6,
			Sway = 0.35,
			SwayStuds = 10,
			Shine = 0.78,
		}),
		table.freeze({
			Name = "Neon Cruiser",
			Body = Color3.fromRGB(40, 40, 60),
			Accent = Color3.fromRGB(255, 60, 220),
			Size = Vector3.new(6.5, 1.4, 10),
			Wheels = 6,
			Sway = 0.5,
			SwayStuds = 24,
			Shine = 0.64,
		}),
		table.freeze({
			Name = "Beast Barge",
			Body = Color3.fromRGB(30, 30, 30),
			Accent = Color3.fromRGB(255, 160, 0),
			Size = Vector3.new(7, 1.6, 11),
			Wheels = 8,
			Sway = 1.1,
			SwayStuds = 30,
			Shine = 0.78,
		}),
	}),
	ShakeStuds = 0.15,
	ShakeSpeed = 30,
	WheelSize = 1.6,
	FloorRise = 0.8,
	StepRise = 0.3,
	SeatSpill = 1.25,
	SeatHeight = 2.6,
	SeatTurn = 150,
	HitchHeight = 0.2,
	HandAt = Vector3.new(1.25, -0.4, 0.6),
	LongestPull = 6,
	DamageAt = table.freeze({ 0.75, 0.5, 0.25 }),
	RestAngle = 62,
	TongueLength = 4.25,
	Camera = table.freeze({ Behind = 10.5, Pitch = -24, Seconds = 0.8, Hold = 0.5 }),
})

return CartLooks
