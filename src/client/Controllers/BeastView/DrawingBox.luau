--!strict
-- DrawingBox: how much room what shows of a drawing of a beast takes, for who holds it (Carry/Follow) or
-- draws it bigger (BeastView).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

local DrawingBox = {}

-- The least and the greatest corners of the parts of `drawing`, from its pivot along its axes.
function DrawingBox.of(drawing: Model): ClientContext.Box
	local pivot = drawing:GetPivot()
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, part in drawing:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local at, half = pivot:ToObjectSpace(part.CFrame), part.Size / 2
			local x, y, z = at.XVector * half.X, at.YVector * half.Y, at.ZVector * half.Z
			local reach = x:Abs() + y:Abs() + z:Abs()
			low = low:Min(at.Position - reach)
			high = high:Max(at.Position + reach)
		end
	end
	return { low = low, high = high }
end

return DrawingBox
