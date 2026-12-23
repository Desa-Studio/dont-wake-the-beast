--!strict
-- Touches: how far from each other the buttons of a window are on a device (third criterion of
-- decision D106).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Device = require(ReplicatedStorage.Tests.client.Device)

-- Halves of a px that the scale of the layer leaves.
local ROUNDING = 0.05

local Touches = {}

-- The pairs of buttons of the open window of `device` with less than `px` real px between them, or "".
function Touches.near(device: Device.Device, px: number): string
	local found: { string } = {}
	local buttons: { Device.Piece } = {}
	for _, piece in Device.pieces(device) do
		if piece.group ~= "Window" or not piece.isButton then
			continue
		end
		for _, other in buttons do
			local mine, its = piece.rect, other.rect
			local across = math.max(mine.Min.X - its.Max.X, its.Min.X - mine.Max.X)
			local along = math.max(mine.Min.Y - its.Max.Y, its.Min.Y - mine.Max.Y)
			local gap = math.max(across, along)
			if gap < px - ROUNDING then
				table.insert(
					found,
					string.format("%s %.1f px from %s", piece.name, gap, other.name)
				)
			end
		end
		table.insert(buttons, piece)
	end
	return table.concat(found, " | ")
end

return Touches
