--!strict
-- Tests for FilmWay: from which side a film is seen, with the map in between.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local Hud = StarterPlayer.StarterPlayerScripts.Client.UI.Hud
local Film = require(Hud.Film)
local FilmWay = require(Hud.FilmWay)

local AT = Vector3.new(30, 0, -900)
local WAY: Film.Way = { From = -40, To = 25, Far = 36, Near = 21, Height = 10, Look = 5 }

-- A tall piece of the map `share` of the way from where the beast lies to where a film `way` has its camera
-- in the middle of it.
local function standing(way: Film.Way, share: number, width: number): BasePart
	local camera = Film.cameraAt(AT, 0.5, way).Position
	local part = Instance.new("Part")
	part.Size = Vector3.new(width, 40, 4)
	local place = AT:Lerp(Vector3.new(camera.X, AT.Y, camera.Z), share)
	part.CFrame = CFrame.lookAt(place, Vector3.new(camera.X, place.Y, camera.Z))
	return part
end

describe("FilmWay", function()
	it("leaves the way as it is when nothing stands in it", function()
		expect(FilmWay.clear(AT, WAY, {})).toEqual(WAY)
		local behind = standing(WAY, -1, 30)
		expect(FilmWay.clear(AT, WAY, { behind })).toEqual(WAY)
	end)

	it("does not mind what is low on the ground", function()
		local grass = standing(WAY, 0.5, 60)
		grass.Size = Vector3.new(60, 2, 60)
		expect(FilmWay.clear(AT, WAY, { grass })).toEqual(WAY)
	end)

	it("goes round to a side from where the beast is seen all along", function()
		local cone = standing(WAY, 0.6, 14)
		local way = FilmWay.clear(AT, WAY, { cone })
		expect(way.From).never.toBe(WAY.From)
		expect(way.To - way.From).toBe(WAY.To - WAY.From)
		expect(way.Far).toBe(WAY.Far)
		for share = 0, 1, 0.1 do
			local camera = Film.cameraAt(AT, share, way)
			local away = cone.CFrame:PointToObjectSpace(camera.Position)
			-- The camera is not on the side of the beast where the cone is.
			expect(away.Z > -cone.Size.Z / 2 or math.abs(away.X) > cone.Size.X / 2).toBe(true)
		end
	end)

	it("takes the side where the least is in the way when there is no clear one", function()
		local walls: { BasePart } = {}
		local function wallAt(angle: number, width: number)
			local around = table.clone(WAY) :: any
			around.From, around.To = angle, angle
			table.insert(walls, standing(around, 0.5, width))
		end
		-- Walls all round but for the side a quarter of a turn away, where there is only a post.
		for angle = 0, 345, 15 do
			if angle < 20 or angle > 145 then
				wallAt(angle, 14)
			end
		end
		wallAt(82, 2)
		expect(FilmWay.clear(AT, WAY, walls).From).toBe(WAY.From + 90)
	end)
end)
