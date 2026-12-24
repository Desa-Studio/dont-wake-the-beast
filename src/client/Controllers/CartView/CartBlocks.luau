--!strict
-- CartBlocks: builds the drawing of a cart in its look of Config/CartLooks out of blocks: a bed, the
-- steps its beasts sit on, side boards with neon rails, a tongue and wheels. It stands in for the meshes
-- of Config/CartModels while they are on their way, or if they never come. CartView owns it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)
local CartsConfig = require(ReplicatedStorage.Shared.Config.Carts)
local CartSeats = require(ReplicatedStorage.Shared.Rules.CartSeats)
local CartDrawing = require(script.Parent.CartDrawing)

-- A cart being built, and what is known of it so far.
type Build = {
	look: CartLooks.CartLook,
	pieces: { CartDrawing.Piece },
	lit: { CartDrawing.Lit },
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

-- A block that is only seen, in the color of the cart's wood, `at` from the middle of the body. One that
-- `rolls` is a wheel round its own middle.
local function block(build: Build, name: string, size: Vector3, at: CFrame, rolls: boolean?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = build.look.Body
	part.Material = Enum.Material.WoodPlanks
	CartDrawing.onlySeen(part)
	local roll = if rolls then { pivot = at.Position, radius = CartLooks.WheelSize / 2 } else nil
	table.insert(build.pieces, { part = part, at = at, roll = roll })
	return part
end

-- A neon rail along the top of a board.
local function rail(build: Build, name: string, size: Vector3, at: CFrame)
	local part = block(build, name, size, at)
	part.Color = build.look.Accent
	part.Material = Enum.Material.Neon
	part.CastShadow = false
	table.insert(build.lit, { part = part, color = part.Color })
end

-- The bed, the two side boards and the back board, each with its rail, and the tongue.
local function buildBody(build: Build)
	local size = build.look.Size
	local top = size.Y / 2 + BOARD_HEIGHT / 2
	local railY = top + BOARD_HEIGHT / 2 + RAIL_THICKNESS / 2
	local sideX = size.X / 2 - BOARD_THICKNESS / 2
	local backZ = size.Z / 2 - BOARD_THICKNESS / 2
	block(build, "Bed", size, CFrame.identity)
	for _, side in { -1, 1 } do
		local name = if side < 0 then "Left" else "Right"
		local board = Vector3.new(BOARD_THICKNESS, BOARD_HEIGHT, size.Z)
		block(build, `Board{name}`, board, CFrame.new(side * sideX, top, 0))
		local along = Vector3.new(RAIL_THICKNESS, RAIL_THICKNESS, size.Z)
		rail(build, `Rail{name}`, along, CFrame.new(side * sideX, railY, 0))
	end
	local back = Vector3.new(size.X, BOARD_HEIGHT, BOARD_THICKNESS)
	block(build, "BoardBack", back, CFrame.new(0, top, backZ))
	local across = Vector3.new(size.X, RAIL_THICKNESS, RAIL_THICKNESS)
	rail(build, "RailBack", across, CFrame.new(0, railY, backZ))
	local tongue = Vector3.new(TONGUE_SIZE, TONGUE_SIZE, CartsConfig.HitchLength)
	local front = -size.Z / 2 - CartsConfig.HitchLength / 2
	block(build, "Tongue", tongue, CFrame.new(0, 0, front))
end

-- The steps on the bed that lift the rows of `slots` beasts, between the side boards.
local function buildSteps(build: Build, slots: number)
	local size = build.look.Size
	for index, step in CartSeats.steps(size, slots) do
		local shape = Vector3.new(size.X - 2 * BOARD_THICKNESS, step.height, step.depth)
		local at = CFrame.new(0, size.Y / 2 + step.height / 2, step.z)
		local part = block(build, `Step{index}`, shape, at)
		part.Color = part.Color:Lerp(Color3.new(1, 1, 1), STEP_TINT)
	end
end

-- `Wheels` wheels in pairs, one of each pair on each side, spread along the bed and resting on
-- the ground under it.
local function buildWheels(build: Build)
	local look = build.look
	local size, diameter = look.Size, CartLooks.WheelSize
	local pairsCount = math.max(math.ceil(look.Wheels / 2), 1)
	local y = -size.Y / 2 + diameter / 2
	local x = size.X / 2 + WHEEL_THICKNESS / 2
	local each = size.Z / pairsCount
	for k = 1, look.Wheels do
		local side = if k % 2 == 1 then -1 else 1
		local z = -size.Z / 2 + (math.ceil(k / 2) - 0.5) * each
		local shape = Vector3.new(WHEEL_THICKNESS, diameter, diameter)
		local wheel = block(build, `Wheel{k}`, shape, CFrame.new(side * x, y, z), true)
		wheel.Shape = Enum.PartType.Cylinder
		wheel.Color = WHEEL_COLOR
		wheel.Material = Enum.Material.Slate
		-- A neon bar across the wheel's face, which turns with it so the rolling shows.
		local bar = Vector3.new(WHEEL_THICKNESS + SPOKE_PROUD, diameter * SPOKE_SHARE, SPOKE_WIDTH)
		local spoke = block(build, `Spoke{k}`, bar, CFrame.new(side * x, y, z), true)
		spoke.Color = look.Accent
		spoke.Material = Enum.Material.Neon
		spoke.CastShadow = false
	end
end

-- Builds the drawing of a cart of `look` with `slots` slots, named `name` and without a parent: the
-- caller places it and owns it.
function CartBlocks.build(
	look: CartLooks.CartLook,
	slots: number,
	name: string
): CartDrawing.Drawing
	local build: Build = { look = look, pieces = {}, lit = {} }
	buildBody(build)
	buildSteps(build, slots)
	buildWheels(build)
	local model = Instance.new("Model")
	model.Name = name
	for _, piece in build.pieces do
		piece.part.Parent = model
	end
	model.PrimaryPart = build.pieces[1].part
	return {
		model = model,
		size = look.Size,
		sway = 0,
		swayStuds = look.SwayStuds,
		pieces = build.pieces,
		lit = build.lit,
		handle = nil,
		damage = {},
		wound = 0,
		isBlocks = true,
		isOnShow = false,
	}
end

return CartBlocks
