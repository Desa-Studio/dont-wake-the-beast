--!strict
-- Crowns: the shape at the feet of a mutated beast of a pen (Config/CrownLooks), all of it on one part that
-- turns: one write per frame. It keeps its color at night and stays in `Low`. Effects/Auras owns them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CrownLooks = require(ReplicatedStorage.Shared.Config.CrownLooks)
local Ribbons = require(script.Parent.Ribbons)

type Shape = CylinderHandleAdornment | ConeHandleAdornment
export type Crown = {
	read spot: Part,
	read look: CrownLooks.CrownLook,
	read shapes: { Shape },
	-- How high the ground it lies on is.
	ground: number,
}

local NAME = "MutantCrown"
local THICK = 0.14

local Crowns = {}

local function build(piece: CrownLooks.Piece): Shape
	if piece.Shape == "Ring" then
		local ring = Instance.new("CylinderHandleAdornment")
		ring.Height, ring.Angle = THICK, piece.Angle
		return ring
	end
	return Instance.new("ConeHandleAdornment")
end

-- A new crown of `mutation` under `folder`, out.
function Crowns.build(mutation: string, folder: Instance): Crown
	local look = CrownLooks.Looks[mutation]
	local spot = Ribbons.spot(NAME)
	local shapes = {}
	for _, piece in look.Pieces do
		local shape = build(piece)
		shape.Color3, shape.Transparency = piece.Color, piece.Clear
		shape.Visible = false
		shape.Adornee, shape.Parent = spot, spot
		table.insert(shapes, shape)
	end
	spot.Parent = folder
	return { spot = spot, look = look, shapes = shapes, ground = 0 }
end

-- Shows `crown` for a beast whose body reaches `reach` studs from its middle, on the ground at `ground`.
function Crowns.show(crown: Crown, reach: number, ground: number)
	local size = math.clamp(reach / CrownLooks.Reach, CrownLooks.Least, CrownLooks.Most)
	crown.ground = ground
	for index, shape in crown.shapes do
		local piece = crown.look.Pieces[index]
		shape.CFrame = piece.At.Rotation + piece.At.Position * size
		shape.Radius = piece.Radius * size
		if shape:IsA("CylinderHandleAdornment") then
			shape.InnerRadius = (piece.Radius - piece.Long) * size
		else
			shape.Height = piece.Long * size
		end
		shape.Visible = true
	end
end

-- Puts `crown` under `at`, `clock` seconds into its turn.
function Crowns.place(crown: Crown, at: Vector3, clock: number)
	local look = crown.look
	local up = look.Floats * math.sin(clock * math.pi * 2 / look.FloatSeconds)
	crown.spot.CFrame = CFrame.new(at.X, crown.ground + up, at.Z)
		* CFrame.Angles(0, math.rad(CrownLooks.Turn * clock), 0)
end

-- Puts `crown` out.
function Crowns.hide(crown: Crown)
	for _, shape in crown.shapes do
		shape.Visible = false
	end
end

return Crowns
