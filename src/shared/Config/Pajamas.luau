--!strict
-- Pajamas: the starry pajamas a player earns with their first rebirth (spec 012, AL): how many rebirths, and
-- what they are made of, as assets/pajamas/make.py draws it. Lengths are studs.

-- One mesh, its size and where its middle is, on a head 1.25 studs wide or over the sole of a foot of 1 x 1.
export type Piece = { read MeshId: string, read Size: Vector3, read Middle: Vector3 }

export type PajamasConfig = {
	-- The attribute of the Player that tells every client who wears them.
	read Attribute: string,
	-- How many rebirths earn them.
	read Rebirths: number,
	-- The flat templates of the clothes, which Roblox fits to each body.
	read Shirt: string,
	read Pants: string,
	read Pieces: { read Cap: Piece, read Tail: Piece, read Slipper: Piece },
	-- Where the tail of the cap hangs from.
	read Hinge: Vector3,
	-- The papers that fly when somebody puts them on.
	read Glitter: Color3,
	-- Farther from the camera than this the tail hangs still.
	read SwingStuds: number,
	-- Papers fly this near to the camera, and once in so long for each player: they are shared with the rewards.
	read CheerStuds: number,
	read CheerSeconds: number,
	-- A mesh that did not come is asked for again after this long; after so many times, only every `LateRetrySeconds`.
	read RetrySeconds: number,
	read Tries: number,
	read LateRetrySeconds: number,
}

local Pajamas: PajamasConfig = table.freeze({
	Attribute = "Pajamas",
	Rebirths = 1,
	Shirt = "rbxassetid://113677394996286",
	Pants = "rbxassetid://112185531011852",
	Pieces = table.freeze({
		Cap = table.freeze({
			MeshId = "rbxassetid://123308357746072",
			Size = Vector3.new(1.78, 1.3677, 1.753),
			Middle = Vector3.new(0, 1.0587, 0.02),
		}),
		Tail = table.freeze({
			MeshId = "rbxassetid://131702235273723",
			Size = Vector3.new(1.3971, 1.76, 0.7998),
			Middle = Vector3.new(0.7551, 0.89, -0.0077),
		}),
		Slipper = table.freeze({
			MeshId = "rbxassetid://109446402109633",
			Size = Vector3.new(1.14, 1.2585, 1.54),
			Middle = Vector3.new(0, 0.6292, -0.22),
		}),
	}),
	Hinge = Vector3.new(0.42, 1.42, 0.04),
	Glitter = Color3.fromHex("FFD23E"),
	SwingStuds = 70,
	CheerStuds = 60,
	CheerSeconds = 20,
	RetrySeconds = 5,
	Tries = 6,
	LateRetrySeconds = 60,
})

return Pajamas
