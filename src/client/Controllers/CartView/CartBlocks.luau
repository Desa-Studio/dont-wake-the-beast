--!strict
-- CartBlocks: builds the local drawing of a cart in its look of Config/CartLooks (a bed, the steps
-- its beasts sit on, side boards with neon rails, a tongue and wheels), and puts it on the server's body of the cart.
-- Only the client sees what this builds. CartView owns it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)
local CartsConfig = require(ReplicatedStorage.Shared.Config.Carts)
local CartSeats = require(ReplicatedStorage.Shared.Rules.CartSeats)

-- A cart's drawing: every part, where it sits on the body, and which of them are wheels or rails.
export type Drawing = {
	model: Model,
	parts: { BasePart },
	offsets: { CFrame },
	wheels: { [BasePart]: boolean },
	rails: { BasePart },
	look: CartLooks.CartLook,
}

-- The drawing's own proportions, in studs: side boards, rails on top of them, wheels and tongue.
local BOARD_THICKNESS = 0.3
local BOARD_HEIGHT = 0.8
local RAIL_THICKNESS = 0.25
local WHEEL_THICKNESS = 0.4
local TONGUE_SIZE = 0.3
local WHEEL_COLOR = Color3.fromRGB(40, 36, 34)
-- The spoke of a wheel: how far it stands out of both faces, its length as a share of the
-- wheel's diameter, and its width.
local SPOKE_PROUD = 0.1
local SPOKE_SHARE = 0.85
local SPOKE_WIDTH = 0.25
-- How much lighter than the bed its steps are, so they read apart.
local STEP_TINT = 0.12

local CartBlocks = {}

-- A block that is only seen, in the color of the cart's wood, `at` from the middle of the body.
local function block(drawing: Drawing, name: string, size: Vector3, at: CFrame): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = drawing.look.Body
	part.Material = Enum.Material.WoodPlanks
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	table.insert(drawing.parts, part)
	table.insert(drawing.offsets, at)
	return part
end

-- A neon rail along the top of a board.
local function rail(drawing: Drawing, name: string, size: Vector3, at: CFrame)
	local part = block(drawing, name, size, at)
	part.Color = drawing.look.Accent
	part.Material = Enum.Material.Neon
	part.CastShadow = false
	table.insert(drawing.rails, part)
end

-- The bed, the two side boards and the back board, each with its rail, and the tongue.
local function buildBody(drawing: Drawing)
	local size = drawing.look.Size
	local top = size.Y / 2 + BOARD_HEIGHT / 2
	local railY = top + BOARD_HEIGHT / 2 + RAIL_THICKNESS / 2
	local sideX = size.X / 2 - BOARD_THICKNESS / 2
	local backZ = size.Z / 2 - BOARD_THICKNESS / 2
	block(drawing, "Bed", size, CFrame.identity)
	for _, side in { -1, 1 } do
		local name = if side < 0 then "Left" else "Right"
		local board = Vector3.new(BOARD_THICKNESS, BOARD_HEIGHT, size.Z)
		block(drawing, `Board{name}`, board, CFrame.new(side * sideX, top, 0))
		local along = Vector3.new(RAIL_THICKNESS, RAIL_THICKNESS, size.Z)
		rail(drawing, `Rail{name}`, along, CFrame.new(side * sideX, railY, 0))
	end
	local back = Vector3.new(size.X, BOARD_HEIGHT, BOARD_THICKNESS)
	block(drawing, "BoardBack", back, CFrame.new(0, top, backZ))
	local across = Vector3.new(size.X, RAIL_THICKNESS, RAIL_THICKNESS)
	rail(drawing, "RailBack", across, CFrame.new(0, railY, backZ))
	local tongue = Vector3.new(TONGUE_SIZE, TONGUE_SIZE, CartsConfig.HitchLength)
	local front = -size.Z / 2 - CartsConfig.HitchLength / 2
	block(drawing, "Tongue", tongue, CFrame.new(0, 0, front))
end

-- The steps on the bed that lift the rows of `slots` beasts, between the side boards.
local function buildSteps(drawing: Drawing, slots: number)
	local size = drawing.look.Size
	for index, step in CartSeats.steps(size, slots) do
		local shape = Vector3.new(size.X - 2 * BOARD_THICKNESS, step.height, step.depth)
		local at = CFrame.new(0, size.Y / 2 + step.height / 2, step.z)
		local part = block(drawing, `Step{index}`, shape, at)
		part.Color = part.Color:Lerp(Color3.new(1, 1, 1), STEP_TINT)
	end
end

-- `Wheels` wheels in pairs, one of each pair on each side, spread along the bed and resting on
-- the ground under it.
local function buildWheels(drawing: Drawing)
	local look = drawing.look
	local size, diameter = look.Size, CartLooks.WheelSize
	local pairsCount = math.max(math.ceil(look.Wheels / 2), 1)
	local y = -size.Y / 2 + diameter / 2
	local x = size.X / 2 + WHEEL_THICKNESS / 2
	local each = size.Z / pairsCount
	for k = 1, look.Wheels do
		local side = if k % 2 == 1 then -1 else 1
		local z = -size.Z / 2 + (math.ceil(k / 2) - 0.5) * each
		local shape = Vector3.new(WHEEL_THICKNESS, diameter, diameter)
		local wheel = block(drawing, `Wheel{k}`, shape, CFrame.new(side * x, y, z))
		wheel.Shape = Enum.PartType.Cylinder
		wheel.Color = WHEEL_COLOR
		wheel.Material = Enum.Material.Slate
		drawing.wheels[wheel] = true
		-- A neon bar across the wheel's face, which turns with it so the rolling shows.
		local bar = Vector3.new(WHEEL_THICKNESS + SPOKE_PROUD, diameter * SPOKE_SHARE, SPOKE_WIDTH)
		local spoke = block(drawing, `Spoke{k}`, bar, CFrame.new(side * x, y, z))
		spoke.Color = look.Accent
		spoke.Material = Enum.Material.Neon
		spoke.CastShadow = false
		drawing.wheels[spoke] = true
	end
end

-- Builds the drawing of a cart of `look` with `slots` slots, named `name` and without a parent: the
-- caller places it and owns it.
function CartBlocks.build(look: CartLooks.CartLook, slots: number, name: string): Drawing
	local model = Instance.new("Model")
	model.Name = name
	local drawing: Drawing =
		{ model = model, parts = {}, offsets = {}, wheels = {}, rails = {}, look = look }
	buildBody(drawing)
	buildSteps(drawing, slots)
	buildWheels(drawing)
	for _, part in drawing.parts do
		part.Parent = model
	end
	model.PrimaryPart = drawing.parts[1]
	return drawing
end

-- Puts every part of `drawing` on `base`, the body's frame, with its wheels turned `spin` radians.
function CartBlocks.place(drawing: Drawing, base: CFrame, spin: number)
	local turn = CFrame.Angles(spin, 0, 0)
	for at, part in drawing.parts do
		local offset = drawing.offsets[at]
		part.CFrame = if drawing.wheels[part] then base * offset * turn else base * offset
	end
end

-- Paints the rails of `drawing` in `color`.
function CartBlocks.paintRails(drawing: Drawing, color: Color3)
	for _, part in drawing.rails do
		part.Color = color
	end
end

return CartBlocks
