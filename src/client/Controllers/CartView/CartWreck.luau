--!strict
-- CartWreck: what is left of a cart for a moment (spec 005): the chips that jump when its cage takes a
-- step of damage and, when it breaks, its wheels rolling off, its body down on the ground and boards all
-- around, which then shrink away. Nothing of it touches anybody. CartView owns it.
local CartDrawing = require(script.Parent.CartDrawing)

-- How a part leaves the cart. `spin` is the axis of the world it turns about, as long as the radians it
-- turns in a second; `ground` is the height its middle lands on, and `lying` how it lies there, if it
-- matters.
type Flight = {
	read velocity: Vector3,
	read spin: Vector3,
	read ground: number,
	read lying: CFrame?,
	read lasts: number,
}

-- A part in the air or on the ground, its size at first and how long it has been there.
type Shard = {
	part: BasePart,
	size: Vector3,
	at: Vector3,
	turn: CFrame,
	velocity: Vector3,
	flight: Flight,
	age: number,
}

-- What a cart was when it lost something: where its body was, how big it is and the colour of its boards.
export type Source = { read base: CFrame, read size: Vector3, read color: Color3 }

-- How a wheel leaves its axle.
type Hop = { read velocity: Vector3, read spin: Vector3 }

local GRAVITY = 60
local CHIP_SIZE = Vector3.new(0.25, 0.25, 1.1)
local CHIP_SECONDS = 0.9
local WRECK_SECONDS = 2.4
local SHRINK_SECONDS = 0.4
local CHIPS_OF_WRECK = 14
-- How far down and over the body of a broken cart falls: as if its axles were gone.
local FALL = 0.7
-- How far from the ground the middle of a wheel lies on its face, and how fast it turns to get there.
local LYING = 0.5
local WHEEL_SPIN = 3.2
local LEAN = CFrame.Angles(math.rad(-3), 0, math.rad(7))

local CartWreck = {}

local shards: { Shard } = {}
local rng = Random.new()

-- Lets go of `part` where it is, to move as `flight` says.
local function throw(part: BasePart, flight: Flight)
	table.insert(shards, {
		part = part,
		size = part.Size,
		at = part.Position,
		turn = part.CFrame.Rotation,
		velocity = flight.velocity,
		flight = flight,
		age = 0,
	})
end

-- Throws `count` chips from the cage of the cart `source`.
function CartWreck.chips(parent: Instance, source: Source, count: number)
	local base, size = source.base, source.size
	for _ = 1, count do
		local side = Vector3.new(rng:NextNumber(-0.5, 0.5), 0.5, rng:NextNumber(-0.5, 0.5))
		local chip = Instance.new("Part")
		chip.Name = "Chip"
		chip.Size = CHIP_SIZE
		chip.Color = source.color
		chip.Material = Enum.Material.Plastic
		chip.CastShadow = false
		CartDrawing.onlySeen(chip)
		chip.CFrame = base
			* CFrame.new(side * size + Vector3.yAxis)
			* CFrame.Angles(0, rng:NextNumber(0, 6), 0)
		chip.Parent = parent
		local out = base:VectorToWorldSpace(side * Vector3.new(14, 0, 14))
		throw(chip, {
			velocity = out + Vector3.new(0, rng:NextNumber(10, 18), 0),
			spin = rng:NextUnitVector() * 12,
			ground = base.Y - size.Y / 2 + 0.15,
			lasts = CHIP_SECONDS,
		})
	end
end

-- How the wheel at `pivot` of a cart at `base` hops off to its side, to fall flat on its face.
local function hopOf(pivot: Vector3, base: CFrame): Hop
	local side = math.sign(pivot.X)
	local out = base:VectorToWorldSpace(Vector3.new(side * 9, 0, rng:NextNumber(-5, 5)))
	return {
		velocity = out + Vector3.new(0, 13, 0),
		spin = base:VectorToWorldSpace(Vector3.new(0, 0, -side * WHEEL_SPIN)),
	}
end

-- Lets the body of a broken cart, or the damage over it, down where it was.
local function drop(parent: Instance, piece: CartDrawing.Piece, base: CFrame)
	local part = piece.part
	part.Parent = parent
	part.CFrame = base * CFrame.new(0, -FALL, 0) * LEAN * piece.at
	throw(part, {
		velocity = Vector3.zero,
		spin = Vector3.zero,
		ground = part.Position.Y,
		lasts = WRECK_SECONDS,
	})
end

-- Has the bar and the tongue of a broken cart tumble to `floor`.
local function dropHandle(parent: Instance, handle: CartDrawing.Handle, floor: number)
	for _, part in { handle.grip, handle.tongue } do
		part.Parent = parent
		throw(part, {
			velocity = Vector3.new(0, 10, 0),
			spin = rng:NextUnitVector() * 5,
			ground = floor + 0.3,
			lasts = WRECK_SECONDS,
		})
	end
end

-- Breaks `drawing`, that of the cart `source`, into `parent`: from now on its parts are the wreck's.
function CartWreck.start(parent: Instance, drawing: CartDrawing.Drawing, source: Source)
	local base = source.base
	local floor = base.Y - source.size.Y / 2
	-- What glows on a wheel goes where the wheel goes.
	local hops: { [Vector3]: Hop } = {}
	for _, piece in drawing.pieces do
		local part, roll = piece.part, piece.roll
		if roll then
			local hop = hops[roll.pivot] or hopOf(roll.pivot, base)
			hops[roll.pivot] = hop
			part.Parent = parent
			throw(part, {
				velocity = hop.velocity,
				spin = hop.spin,
				ground = floor + LYING,
				-- However long the frames were, it ends on its face.
				lying = CFrame.fromAxisAngle(hop.spin.Unit, math.pi / 2) * part.CFrame.Rotation,
				lasts = WRECK_SECONDS,
			})
		else
			drop(parent, piece, base)
		end
	end
	for k, piece in drawing.damage do
		if k == #drawing.damage then
			drop(parent, piece, base)
		else
			piece.part:Destroy()
		end
	end
	if drawing.handle then
		dropHandle(parent, drawing.handle, floor)
	end
	CartWreck.chips(parent, source, CHIPS_OF_WRECK)
	drawing.model:Destroy()
end

-- Moves `shard` on; returns false once it has gone.
local function move(shard: Shard, seconds: number): boolean
	shard.age += seconds
	local left = shard.flight.lasts - shard.age
	if left <= 0 or shard.part.Parent == nil then
		shard.part:Destroy()
		return false
	end
	if shard.velocity ~= Vector3.zero then
		shard.velocity -= Vector3.new(0, GRAVITY * seconds, 0)
		shard.at += shard.velocity * seconds
		local turned = shard.flight.spin.Magnitude * seconds
		if turned > 0 then
			shard.turn = CFrame.fromAxisAngle(shard.flight.spin.Unit, turned) * shard.turn
		end
		if shard.at.Y <= shard.flight.ground and shard.velocity.Y < 0 then
			shard.at = Vector3.new(shard.at.X, shard.flight.ground, shard.at.Z)
			shard.velocity = Vector3.zero
			shard.turn = shard.flight.lying or shard.turn
		end
		shard.part.CFrame = CFrame.new(shard.at) * shard.turn
	end
	if left < SHRINK_SECONDS then
		shard.part.Size = shard.size * math.max(left / SHRINK_SECONDS, 0.02)
	end
	return true
end

-- Moves everything that was thrown, and takes away what has been there long enough.
function CartWreck.step(seconds: number)
	for k = #shards, 1, -1 do
		if not move(shards[k], seconds) then
			table.remove(shards, k)
		end
	end
end

return CartWreck
