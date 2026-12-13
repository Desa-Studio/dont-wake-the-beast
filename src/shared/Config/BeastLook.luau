--!strict
-- BeastLook: how the client draws a beast, in studs: its blocks around the server's body, the
-- Zzz over a sleeping one and where it sits in its carrier's arms.

-- One block of the drawing. `Offset` is from the center of the server's body.
export type Block = {
	read Name: string,
	read Size: Vector3,
	read Offset: Vector3,
	read Color: Color3,
}

export type BeastLookConfig = {
	read Blocks: { Block },
	read Material: Enum.Material,
	-- How close to the camera a sleeping beast shows its Zzz.
	read ZzzDistance: number,
	-- How far above the body the Zzz floats, and its size.
	read ZzzLift: number,
	read ZzzSize: Vector2,
	read ZzzFont: Font,
	read ZzzColor: Color3,
	read ZzzStroke: Color3,
	read ZzzStrokeThickness: number,
	-- How often the client looks again at which beasts snore and which one is in reach.
	read ViewCheckSeconds: number,
	-- Where a carried beast sits, from its carrier's root part: up at the chest, in front.
	read CarryOffset: Vector3,
}

local GREEN = Color3.fromRGB(126, 196, 98)
local DARK = Color3.fromRGB(78, 140, 64)
local PINK = Color3.fromRGB(240, 170, 170)

local Blocks: { Block } = {
	table.freeze({
		Name = "Torso",
		Size = Vector3.new(3, 2, 4),
		Offset = Vector3.zero,
		Color = GREEN,
	}),
	table.freeze({
		Name = "Head",
		Size = Vector3.new(2.2, 2, 2),
		Offset = Vector3.new(0, 0.6, -2.4),
		Color = GREEN,
	}),
	table.freeze({
		Name = "Snout",
		Size = Vector3.new(1.2, 0.8, 0.6),
		Offset = Vector3.new(0, 0.2, -3.6),
		Color = PINK,
	}),
	table.freeze({
		Name = "LeftEar",
		Size = Vector3.new(0.5, 0.8, 0.4),
		Offset = Vector3.new(-0.7, 1.9, -2.4),
		Color = DARK,
	}),
	table.freeze({
		Name = "RightEar",
		Size = Vector3.new(0.5, 0.8, 0.4),
		Offset = Vector3.new(0.7, 1.9, -2.4),
		Color = DARK,
	}),
	table.freeze({
		Name = "Tail",
		Size = Vector3.new(0.6, 0.6, 1.2),
		Offset = Vector3.new(0, 0.5, 2.5),
		Color = DARK,
	}),
}
table.freeze(Blocks)

-- Provisional: a first look for the grey world, until the art pass.
local BeastLook: BeastLookConfig = table.freeze({
	Blocks = Blocks,
	Material = Enum.Material.SmoothPlastic,
	ZzzDistance = 60,
	ZzzLift = 3,
	ZzzSize = Vector2.new(3, 1.5),
	-- The font and colors of the HUD, so the Zzz reads as part of the interface.
	ZzzFont = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy),
	ZzzColor = Color3.fromRGB(255, 255, 255),
	ZzzStroke = Color3.fromRGB(12, 20, 26),
	ZzzStrokeThickness = 2,
	ViewCheckSeconds = 0.25,
	CarryOffset = Vector3.new(0, 0.5, -3),
})

return BeastLook
