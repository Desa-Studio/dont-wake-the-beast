--!strict
-- CartDrawing: what a drawn cart is made of, whether of blocks (CartBlocks) or of meshes (CartMeshes),
-- and where each piece of it goes: on the body, turning with the road, or from the cart to the hands
-- of who pulls it (decision D11 of spec 005). CartView owns the drawings.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)

-- What turns: round which point of the cart, and how big it is.
export type Roll = { read pivot: Vector3, read radius: number }

-- One part, where it sits from the middle of the body, and how it turns if it does.
export type Piece = { read part: BasePart, read at: CFrame, read roll: Roll? }

-- A part that takes the tone of danger while something is awake in the cart, and its own colour.
export type Lit = { read part: BasePart, read color: Color3 }

-- The bar in the hands and the tongue that joins it to the cart, each from its own origin.
export type Handle = {
	read grip: BasePart,
	read gripAt: CFrame,
	read tongue: BasePart,
	read tongueAt: CFrame,
}

export type Drawing = {
	read model: Model,
	read size: Vector3,
	-- How it leans as it rolls: see Config/CartLooks.
	read sway: number,
	read swayStuds: number,
	read pieces: { Piece },
	read lit: { Lit },
	-- Only meshes have one: the tongue of the blocks is one more piece of their body.
	read handle: Handle?,
	-- What goes over it at each step of its damage, one at a time and out of the world till then, and the
	-- step it shows: 0 for a whole cage. Blocks have none.
	read damage: { Piece },
	wound: number,
	read isBlocks: boolean,
	-- Whether it stands on show, where its tongue would stick out of its stand.
	isOnShow: boolean,
}

-- How the tongue of a cart on show stands, and how high the middle of a bar on the ground is.
local RAISED = CFrame.Angles(math.rad(CartLooks.RestAngle), 0, 0)
local BAR_ON_GROUND = 0.25
-- The middle of the two hands, from the root of who pulls.
local HANDS = CFrame.new(0, CartLooks.HandAt.Y, CartLooks.HandAt.Z)

local CartDrawing = {}

-- Has `part` be only seen: it stops nothing and answers no ray.
function CartDrawing.onlySeen(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
end

-- How the tongue of `drawing` lies when nobody holds it: down to the ground or, on show, up against it.
local function restOf(drawing: Drawing): CFrame
	if drawing.isOnShow then
		return RAISED
	end
	local drop = drawing.size.Y / 2 + CartLooks.HitchHeight - BAR_ON_GROUND
	return CFrame.Angles(-math.asin(drop / CartLooks.TongueLength), 0, 0)
end

-- Puts the handle between the cart at `base` and the hands of `root`, or at rest when nobody holds it.
local function placeHandle(drawing: Drawing, handle: Handle, base: CFrame, root: CFrame?)
	local hitch = base * CFrame.new(0, CartLooks.HitchHeight, -drawing.size.Z / 2)
	local hands = if root then root * HANDS else nil
	local length = if hands then (hands.Position - hitch.Position).Magnitude else 0
	if hands and length > 0.1 and length <= CartLooks.LongestPull then
		handle.grip.CFrame = hands * handle.gripAt
		handle.tongue.CFrame = CFrame.lookAt(hitch.Position, hands.Position) * handle.tongueAt
	else
		local rest = hitch * restOf(drawing)
		handle.grip.CFrame = rest * CFrame.new(0, 0, -CartLooks.TongueLength) * handle.gripAt
		handle.tongue.CFrame = rest * handle.tongueAt
	end
end

-- Puts every part of `drawing` on `base`, the frame of the body, after `rolled` studs of road, with its
-- handle in the hands of the character whose root is at `root`, if anyone pulls it.
function CartDrawing.place(drawing: Drawing, base: CFrame, rolled: number, root: CFrame?)
	-- It leans about the ground under it; its wheels do not leave the road.
	local lean = math.rad(drawing.sway) * math.sin(rolled / drawing.swayStuds * 2 * math.pi)
	local ground = CFrame.new(0, -drawing.size.Y / 2, 0)
	local swayed = base * ground * CFrame.Angles(0, 0, lean) * ground:Inverse()
	for _, piece in drawing.pieces do
		local roll = piece.roll
		if roll then
			-- Rolling towards the front (-Z) turns the top of a wheel to the front: a negative turn on X.
			local axle = CFrame.new(roll.pivot)
			local turn = CFrame.Angles(-rolled / roll.radius, 0, 0)
			piece.part.CFrame = base * axle * turn * axle:Inverse() * piece.at
		else
			piece.part.CFrame = swayed * piece.at
		end
	end
	local wound = drawing.damage[drawing.wound]
	if wound then
		wound.part.CFrame = swayed * wound.at
	end
	if drawing.handle then
		placeHandle(drawing, drawing.handle, base, root)
	end
end

-- Shows step `step` of the damage of `drawing`, 0 for none, where `place` last put it.
function CartDrawing.setWound(drawing: Drawing, step: number, base: CFrame)
	local before, after = drawing.damage[drawing.wound], drawing.damage[step]
	drawing.wound = step
	if before then
		before.part.Parent = nil
	end
	if after then
		after.part.CFrame = base * after.at
		after.part.Parent = drawing.model
	end
end

-- Takes `drawing` out of the world for good, the damage it does not show too.
function CartDrawing.destroy(drawing: Drawing)
	drawing.model:Destroy()
	for _, piece in drawing.damage do
		piece.part:Destroy()
	end
end

-- Paints what is lit of `drawing` `alpha` of the way from its own colour to `tone`.
function CartDrawing.light(drawing: Drawing, tone: Color3, alpha: number)
	for _, lit in drawing.lit do
		lit.part.Color = lit.color:Lerp(tone, alpha)
	end
end

-- Moves the parts of `drawing` into `model`, which had another drawing in it: that one is destroyed.
function CartDrawing.moveInto(drawing: Drawing, before: Drawing, model: Model)
	for _, part in drawing.model:GetChildren() do
		part.Parent = model
	end
	model.PrimaryPart = drawing.pieces[1].part
	for _, piece in before.pieces do
		piece.part:Destroy()
	end
	drawing.model:Destroy()
end

return CartDrawing
