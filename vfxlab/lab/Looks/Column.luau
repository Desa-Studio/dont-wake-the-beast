--!strict
-- Column: a thread falls from the sky, opens into a column of light and stays. Recipe 1.
local Kit = require(script.Parent.Parent.Kit)

local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)
local HEIGHT = 140
-- Roblox draws at least this far at the lowest quality: a farther column is drawn here, as big on screen.
local FARTHEST = 400

export type Column = (t: number, eye: Vector3) -> ()

-- The column alone, for the looks that end in one. `leaves` is when it closes. With `gap`, the thread is gone
-- that many seconds before the hit.
local function column(
	folder: Instance,
	at: CFrame,
	colors: { Color3 },
	low: boolean,
	leaves: number,
	gap: number?
): Column
	local lands = -(gap or 0)
	local core = Kit.piece(folder, Enum.PartType.Cylinder, colors[1], low)
	local body = Kit.piece(folder, Enum.PartType.Cylinder, colors[2], low)
	-- In `Low`, an adornment: a plain piece takes the light of the night and turns into a dark pipe.
	local plain = Instance.new("CylinderHandleAdornment")
	plain.Color3 = colors[2]
	plain.Adornee = body
	plain.Visible = false
	plain.Parent = body
	local ground = at.Position
	local function put(piece: Part, width: number, height: number, clear: number)
		piece.Transparency = if width < 0.06 or height < 0.1 then 1 else clear
		piece.Size =
			Vector3.new(math.max(0.1, height), math.max(0.05, width), math.max(0.05, width))
	end
	return function(t: number, eye: Vector3)
		local flat = (at.Position - eye) * Vector3.new(1, 0, 1)
		local far = flat.Magnitude
		local share = math.min(1, FARTHEST / far)
		ground = Vector3.new(eye.X, eye.Y, eye.Z) + (at.Position - eye) * share
		local tall = HEIGHT * share
		local width = math.max(far * 0.03, 4) * share
		-- Falling, opening, settling, leaving.
		local fall = Kit.into(Kit.part(t, lands - 0.35, lands))
		local open = Kit.lerp(0.5, width * 1.5, Kit.out(t / 0.12))
		if t > 0.12 then
			open = Kit.lerp(width * 1.5, width, Kit.out(Kit.part(t, 0.12, 0.7)))
		end
		local close = Kit.into(Kit.part(t, leaves, leaves + 0.35))
		open *= 1 - close
		local breath = 0.05 * math.sin((t - 0.7) * math.pi / 2) * Kit.part(t, 0.7, 1.7)
		local near = 1 - Kit.part(far, 15, 25)
		if t < 0 then
			local height = tall * fall
			put(core, if t < lands - 0.35 or (gap and t >= lands) then 0 else 0.5, height, 0.1)
			core.CFrame = CFrame.new(ground + Vector3.new(0, tall - height / 2, 0)) * UPRIGHT
			body.Transparency = 1
			return
		end
		local middle = CFrame.new(ground + Vector3.new(0, tall / 2, 0)) * UPRIGHT
		if low then
			core.Transparency, body.Transparency = 1, 1
			plain.Visible = open > 0.06
			plain.Transparency = Kit.lerp(0.35, 0.8, near)
			plain.Radius, plain.Height = open / 2, tall
			plain.CFrame = CFrame.Angles(0, math.pi / 2, 0)
		else
			put(core, open * 0.24, tall, Kit.lerp(0.35, 0.8, near))
			put(body, open, tall, math.min(0.95, Kit.lerp(0.75, 0.9, near) + breath))
		end
		core.CFrame, body.CFrame = middle, middle
	end
end

return column
