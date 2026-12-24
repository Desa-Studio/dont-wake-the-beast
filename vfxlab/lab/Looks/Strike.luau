--!strict
-- Strike: the bolt of a Shadow: a ring shuts where it will fall, it falls whole, dips once and thins out;
-- a wide wave, smoke along the ground and a violet column that stays. Recipe 2.
local Kit = require(script.Parent.Parent.Kit)
local column = require(script.Parent.Column)

local HEIGHT, POINTS, REACH = 150, 9, 8

type Piece = {
	part: Part,
	from: Vector3,
	to: Vector3,
	width: number,
	kind: "Trunk" | "Halo" | "Branch",
}

local function path(
	random: Random,
	from: Vector3,
	to: Vector3,
	count: number,
	reach: number
): { Vector3 }
	local points = {}
	for index = 0, count - 1 do
		local way = index / (count - 1)
		local off =
			Vector3.new(random:NextNumber(-reach, reach), 0, random:NextNumber(-reach, reach))
		table.insert(points, from:Lerp(to, way) + off * math.sin(math.pi * way))
	end
	return points
end

return function(folder: Folder, options: Kit.Options): Kit.Look
	local colors, low = Kit.Colors.Shadow, options.low
	local ground = options.at.Position
	local random = Random.new(7)
	local trunk = path(random, ground + Vector3.new(0, HEIGHT, 0), ground, POINTS, REACH)
	local pieces: { Piece } = {}
	local function add(from: Vector3, to: Vector3, width: number, kind: any)
		local color = if kind == "Halo" then colors[2] else colors[1]
		local part = Kit.piece(folder, Enum.PartType.Block, color, low)
		table.insert(pieces, { part = part, from = from, to = to, width = width, kind = kind })
	end
	for index = 1, POINTS - 1 do
		local width = Kit.lerp(1.8, 1, index / (POINTS - 1))
		add(trunk[index], trunk[index + 1], width, "Trunk")
		if not low then
			add(trunk[index], trunk[index + 1], width * 2.4, "Halo")
		end
	end
	for _, start in if low then {} else { 3, 5 } do
		local from = trunk[start]
		local away = Vector3.new(random:NextNumber(-1, 1), 0, random:NextNumber(-1, 1)).Unit * 26
		local points = path(random, from, from + away - Vector3.new(0, 38, 0), 4, 5)
		for index = 1, 3 do
			add(points[index], points[index + 1], 0.9 - 0.2 * index, "Branch")
		end
	end
	local show = column(folder, options.at, colors, low, 6)
	local closing = Kit.closing(folder, options.at, 12, 2, colors[2])
	local wave = Kit.ring(folder, options.at, 40, 3.4, colors[2], 60)
	local deep = Kit.ring(folder, options.at, 26, 2.4, colors[3], -40)
	local host = Kit.host(folder, options.at + Vector3.new(0, 1, 0), Vector3.new(6, 1, 6))
	local smoke = Kit.emitter(host, Kit.SMOKE, {
		Color = ColorSequence.new(Color3.fromRGB(70, 34, 120), colors[3]),
		Lifetime = NumberRange.new(0.7, 1.2),
		Size = Kit.sequence(3, 7, 9),
		Transparency = Kit.sequence(0.25, 0.5, 1),
		Speed = NumberRange.new(16, 30),
		SpreadAngle = Vector2.new(85, 85),
		Drag = 4,
		Acceleration = Vector3.new(0, 6, 0),
		RotSpeed = NumberRange.new(-60, 60),
		Rotation = NumberRange.new(0, 360),
	})
	return {
		lead = 0.8,
		seconds = 6.4,
		cues = if low then {} else { { at = 0, emitter = smoke, count = 10 } },
		streams = {},
		step = function(t: number, eye: Vector3)
			closing(Kit.part(t, -0.8, 0))
			wave((t - 0.05) / 1.05)
			if not low then
				deep((t - 0.17) / 0.9)
			end
			show(if t < 0.3 then -1 else t - 0.3, eye)
			local thin = 1 - Kit.into(Kit.part(t, 0.26, 0.4))
			local isDip = t >= 0.1 and t < 0.16
			for _, one in pieces do
				local isOn = t >= 0 and t < 0.4 and (one.kind ~= "Branch" or t < 0.1)
				local width = one.width * thin
				one.part.Transparency = if not isOn
					then 1
					elseif one.kind == "Halo" then 0.55
					elseif isDip then 0.5
					else 0
				if isOn then
					local length = (one.to - one.from).Magnitude
					one.part.Size = Vector3.new(width, width, length + width * 0.6)
					one.part.CFrame = CFrame.lookAt((one.from + one.to) / 2, one.to)
				end
			end
		end,
	}
end
