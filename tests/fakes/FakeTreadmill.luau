--!strict
-- FakeTreadmill: a treadmill of a body, a glow, a tail that swings, a wheel that turns, a head that goes
-- up and down and its lids, small enough to check where each part is by hand.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModelMesh = require(ReplicatedStorage.Shared.Types.ModelMesh)
local TreadmillModel = require(ReplicatedStorage.Shared.Types.TreadmillModel)

local function mesh(name: string, size: Vector3, offset: Vector3): ModelMesh.ModelMesh
	return table.freeze({
		MeshId = `mesh://{name}`,
		TextureId = "",
		Size = size,
		Offset = offset,
	})
end

local function moving(
	name: string,
	pivot: Vector3,
	offset: Vector3,
	motion: TreadmillModel.Motion,
	amp: number,
	speed: number
): TreadmillModel.Moving
	return table.freeze({
		Name = name,
		Mesh = mesh(name, Vector3.one, offset),
		Glow = false,
		Pivot = pivot,
		Motion = motion,
		Amp = amp,
		Speed = speed,
		Phase = 0,
	})
end

local FakeTreadmill: TreadmillModel.TreadmillModel = table.freeze({
	Name = "Test Beast",
	Body = table.freeze({ mesh("Body", Vector3.new(9, 6, 14), Vector3.new(0, 3, 0)) }),
	Glow = table.freeze({ mesh("Glow", Vector3.one, Vector3.new(0, 6, -3)) }),
	Moving = table.freeze({
		-- Half a second from one end of its swing to the middle.
		moving("Tail", Vector3.new(0, 1, -5), Vector3.new(0, 3, -5), "rockZ", 90, 0.5),
		moving("Wheel", Vector3.new(4, 1, 0), Vector3.new(4, 2, 0), "spinX", 90, 0),
		moving("Head", Vector3.new(0, 5, -4), Vector3.new(0, 5, -4), "bob", 0.5, 0.5),
		moving("Lids", Vector3.new(0, 5, -4), Vector3.new(0, 5, -3), "bob", 0.5, 0.5),
	}),
	Belt = table.freeze({
		TextureId = "rbxassetid://1",
		Tile = 2,
		Size = Vector3.new(4.8, 0.3, 9.9),
		Center = Vector3.new(0, 0.75, 1.35),
	}),
	Accent = Color3.fromRGB(64, 232, 255),
	Head = Vector3.new(0, 5, -4),
})

return FakeTreadmill
