--!strict
-- Tests for EdgePlace: where on the edge of the screen a pin goes for something the camera may not see.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local EdgePlace = require(StarterPlayer.StarterPlayerScripts.Client.UI.Hud.EdgePlace)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- A useful area of 800 x 400 whose middle is at 500, 300.
local AREA = Rect.new(100, 100, 900, 500)

describe("EdgePlace.of", function()
	it("goes to the right edge for what is out at the right, and points there", function()
		local place = EdgePlace.of(AREA, Vector3.new(50, 0, -10), Vector2.new(5000, 300))
		expect(place.at).toEqual(Vector2.new(900, 300))
		expect(place.pointing).toEqual(Vector2.new(1, 0))
	end)

	it("goes to the left edge for what is behind at the left", function()
		local place = EdgePlace.of(AREA, Vector3.new(-80, -10, 20), nil)
		expect(place.at.X).toBe(100)
		expect(place.at.Y).toBeCloseTo(350, 3)
		expect(place.pointing.X).toBeLessThan(-0.9)
	end)

	it("goes to the bottom for what is right behind, even for a camera that looks up", function()
		for _, height in { -30, 30 } do
			local place = EdgePlace.of(AREA, Vector3.new(0, height, 60), nil)
			expect(place.at).toEqual(Vector2.new(500, 500))
			expect(place.pointing).toEqual(Vector2.new(0, 1))
		end
	end)

	it("goes over what is inside, and points down at it", function()
		local place = EdgePlace.of(AREA, Vector3.new(0, 0, -200), Vector2.new(420, 240))
		expect(place.at).toEqual(Vector2.new(420, 240))
		expect(place.pointing).toEqual(Vector2.new(0, 1))
	end)

	it("still goes somewhere for what is where the camera is", function()
		local place = EdgePlace.of(AREA, Vector3.zero, nil)
		expect(place.at).toEqual(Vector2.new(500, 500))
	end)
end)

describe("EdgePlace.clear", function()
	it("stays where nothing covers it", function()
		local at = EdgePlace.clear(AREA, Vector2.new(900, 300), Vector2.one * 40, {})
		expect(at).toEqual(Vector2.new(900, 300))
	end)

	it("counts the tip only on the side it is", function()
		local button = Rect.new(800, 325, 920, 400)
		local at, size, right = Vector2.new(900, 300), Vector2.one * 40, Vector2.new(30, 0)
		expect(EdgePlace.clear(AREA, at, size, { button }, right)).toEqual(at)
		expect(EdgePlace.clear(AREA, at, size, { button }, Vector2.new(0, 30))).never.toEqual(at)
	end)

	it("comes in towards the middle until no piece of the HUD is under it", function()
		local button = Rect.new(820, 250, 920, 350)
		local at = EdgePlace.clear(AREA, Vector2.new(900, 300), Vector2.one * 40, { button })
		expect(at.Y).toBe(300)
		expect(at.X).toBeLessThanOrEqual(800)
		expect(at.X).toBeGreaterThan(798)
	end)

	it("goes on past a piece that is behind the first one", function()
		local pieces = { Rect.new(700, 250, 790, 350), Rect.new(820, 250, 920, 350) }
		local at = EdgePlace.clear(AREA, Vector2.new(900, 300), Vector2.one * 40, pieces)
		expect(at.X).toBeLessThanOrEqual(680)
		expect(at.X).toBeGreaterThan(678)
	end)

	it("stays at the edge when the HUD leaves no room at all", function()
		local at = Vector2.new(900, 300)
		local whole = Rect.new(0, 0, 1000, 600)
		expect(EdgePlace.clear(AREA, at, Vector2.one * 40, { whole })).toEqual(at)
	end)
end)
