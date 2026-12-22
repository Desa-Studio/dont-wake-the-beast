--!strict
-- CartSeats: where the beasts of a cart sit, from the middle of its body: two side by side, in rows
-- that climb towards the front, so whoever walks behind the cart sees every one of them (R001-T069).
-- It is only a matter of looks: what a cart holds is in Config/Carts.
local CartLooks = require(script.Parent.Parent.Config.CartLooks)

-- One seat: its floor from the middle of the body, and the room its beast is drawn in.
export type Seat = { read at: Vector3, read room: Vector3 }

-- The step a row stands on: the middle of the row along the cart, how long and how high it is.
export type Step = { read z: number, read depth: number, read height: number }

-- How many beasts sit side by side.
local COLUMNS = 2

local CartSeats = {}

-- How many rows `slots` beasts take.
local function rowsOf(slots: number): number
	return math.ceil(slots / COLUMNS)
end

-- Row `row` of the `rows` of a cart of `size`, the first in front.
local function rowAt(size: Vector3, row: number, rows: number): Step
	local depth = size.Z / rows
	return {
		z = -size.Z / 2 + (row - 0.5) * depth,
		depth = depth,
		height = CartLooks.FloorRise + (rows - row) * CartLooks.StepRise,
	}
end

-- Returns the seats of a cart of `size` with `slots` slots, from the front to the back. With an odd
-- number of them, the first one has the front row for itself.
function CartSeats.of(size: Vector3, slots: number): { Seat }
	local rows = rowsOf(slots)
	local seats: { Seat } = {}
	for row = 1, rows do
		local step = rowAt(size, row, rows)
		local count = if row == 1 then slots - COLUMNS * (rows - 1) else COLUMNS
		local width = size.X / COLUMNS
		for column = 1, count do
			table.insert(seats, {
				at = Vector3.new(
					(column - (count + 1) / 2) * width,
					size.Y / 2 + step.height,
					step.z
				),
				room = Vector3.new(
					width * CartLooks.SeatSpill,
					CartLooks.SeatHeight,
					step.depth * CartLooks.SeatSpill
				),
			})
		end
	end
	return seats
end

-- Returns the steps to draw on the bed of a cart of `size` with `slots` slots, one under each row.
function CartSeats.steps(size: Vector3, slots: number): { Step }
	local rows = rowsOf(slots)
	local steps: { Step } = {}
	for row = 1, rows do
		table.insert(steps, rowAt(size, row, rows))
	end
	return steps
end

return CartSeats
