--!strict
-- Tests for WorldLayout: where each plot, the plaza and the biomes are, in numbers only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local Game = require(ReplicatedStorage.Shared.Config.Game)
local Config = require(ReplicatedStorage.Shared.Config.World)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("WorldLayout.plot", function()
	it("gives eight plots in a row that do not overlap", function()
		expect(Config.PlotCount).toBe(8)
		for index = 2, Config.PlotCount do
			local before, plot = WorldLayout.plot(index - 1), WorldLayout.plot(index)

			expect(plot.origin.z).toBe(before.origin.z)
			expect(plot.origin.x - before.origin.x).toBe(Config.PlotWidth + Config.PlotGap)
		end
	end)

	it("centers the row on the middle of the world", function()
		local first, last = WorldLayout.plot(1), WorldLayout.plot(Config.PlotCount)

		expect(first.origin.x).toBe(-last.origin.x)
	end)

	it("puts the treadmill spot in front of the pen, between the pen and the plaza", function()
		for index = 1, Config.PlotCount do
			local plot = WorldLayout.plot(index)

			expect(plot.treadmill.x).toBe(plot.pen.x)
			-- The plaza is on the side of the smaller z, from the front edge of the row at z = 0.
			expect(plot.treadmill.z < plot.pen.z).toBe(true)
			expect(plot.treadmill.z > 0).toBe(true)
		end
	end)
end)

describe("WorldLayout.plot limits", function()
	it("keeps every spot of a plot inside the plot", function()
		for index = 1, Config.PlotCount do
			local plot = WorldLayout.plot(index)
			local spots = { plot.pen, plot.delivery.center, plot.treadmill, plot.sign, plot.spawn }

			for _, spot in spots do
				expect(math.abs(spot.x - plot.origin.x) <= Config.PlotWidth / 2).toBe(true)
				expect(spot.z >= 0 and spot.z <= Config.PlotDepth).toBe(true)
			end
		end
	end)

	it("throws for plot 0 and plot 9", function()
		expect(function()
			WorldLayout.plot(0)
		end).toThrow("plot")
		expect(function()
			WorldLayout.plot(9)
		end).toThrow("plot")
		expect(function()
			WorldLayout.plot(1.5)
		end).toThrow("plot")
	end)
end)

describe("WorldLayout.plot zones", function()
	it("keeps the treadmill, the delivery zone and the pen inside the plot and apart", function()
		for index = 1, Config.PlotCount do
			local plot = WorldLayout.plot(index)
			-- From the front of the plot to its back.
			local zones = {
				{ center = plot.treadmill, size = plot.treadmillSize },
				{ center = plot.delivery.center, size = plot.delivery.size },
				{ center = plot.pen, size = plot.penSize },
			}
			local edge = 0
			for _, zone in zones do
				expect(zone.size.x <= Config.PlotWidth).toBe(true)
				expect(zone.center.z - zone.size.z / 2 >= edge).toBe(true)
				edge = zone.center.z + zone.size.z / 2
			end
			expect(edge <= Config.PlotDepth).toBe(true)
		end
	end)

	it("puts the collect plate beside the delivery zone, inside its plot", function()
		local plot = WorldLayout.plot(1)
		local plate = plot.plate

		expect(plate.center).toEqual({ x = plot.origin.x + 16, z = 25 })
		expect(plate.size).toEqual({ x = 6, z = 6 })
		-- Two rectangles are apart when they are apart along x or along z.
		local function apart(a: WorldLayout.Zone, b: WorldLayout.Zone): boolean
			local dx = math.abs(a.center.x - b.center.x) - (a.size.x + b.size.x) / 2
			local dz = math.abs(a.center.z - b.center.z) - (a.size.z + b.size.z) / 2
			return dx > 0 or dz > 0
		end
		expect(apart(plate, plot.delivery)).toBe(true)
		expect(apart(plate, { center = plot.treadmill, size = plot.treadmillSize })).toBe(true)
		expect(math.abs(plate.center.x - plot.origin.x) + plate.size.x / 2 <= Config.PlotWidth / 2).toBe(
			true
		)
		expect(plate.center.z - plate.size.z / 2 >= 0).toBe(true)
		expect(plate.center.z + plate.size.z / 2 <= Config.PlotDepth).toBe(true)
	end)

	it("has a plot for every player of a full server", function()
		expect(Game.MaxPlayers <= Config.PlotCount).toBe(true)
	end)
end)

describe("WorldLayout.plot treadmill", function()
	it("leaves the treadmill 9 by 14 studs (decision D08 of spec 005)", function()
		local plot = WorldLayout.plot(1)

		expect(plot.treadmillSize.x).toBeCloseTo(9, 6)
		expect(plot.treadmillSize.z).toBeCloseTo(14, 6)
		expect(plot.treadmill.z).toBeCloseTo(14.5, 6)
		-- The runner is put where they always were, on the belt: the walks of the balance stay the same.
		expect(plot.runner).toEqual({ x = plot.origin.x, z = 15 })
		expect(WorldLayout.inRectangle(plot.runner, plot.treadmill, plot.treadmillSize)).toBe(true)
		-- Whoever appears on the plot is not on the treadmill yet.
		local reach = 2 * Treadmill.MountReach
		local grown = { x = plot.treadmillSize.x + reach, z = plot.treadmillSize.z + reach }
		expect(WorldLayout.inRectangle(plot.spawn, plot.treadmill, grown)).toBe(false)
	end)
end)

describe("WorldLayout.plot cart", function()
	it(
		"puts the cart spot beside the treadmill, inside the plot and clear of the other zones",
		function()
			for index = 1, Config.PlotCount do
				local plot = WorldLayout.plot(index)
				local cart: WorldLayout.Zone = { center = plot.cart, size = plot.cartSize }

				expect(plot.cart).toEqual({ x = plot.origin.x - 12, z = 15 })
				expect(plot.cartSize).toEqual({ x = 8, z = 12.5 })
				-- Beside the treadmill, to its left; the biggest cart (7 by 11) fits.
				expect(plot.cart.x < plot.treadmill.x).toBe(true)
				expect(plot.cartSize.x >= 7 and plot.cartSize.z >= 11).toBe(true)
				expect(
					math.abs(plot.cart.x - plot.origin.x) + plot.cartSize.x / 2
						<= Config.PlotWidth / 2
				).toBe(true)
				expect(plot.cart.z - plot.cartSize.z / 2 >= 0).toBe(true)
				local others: { WorldLayout.Zone } = {
					{ center = plot.treadmill, size = plot.treadmillSize },
					plot.delivery,
					plot.plate,
					{ center = plot.pen, size = plot.penSize },
				}
				for _, zone in others do
					local dx = math.abs(cart.center.x - zone.center.x)
						- (cart.size.x + zone.size.x) / 2
					local dz = math.abs(cart.center.z - zone.center.z)
						- (cart.size.z + zone.size.z) / 2
					expect(dx > 0 or dz > 0).toBe(true)
				end
				for _, point in { plot.spawn, plot.sign } do
					expect(WorldLayout.inRectangle(point, cart.center, cart.size)).toBe(false)
				end
			end
		end
	)
end)

describe("WorldLayout.penSpots", function()
	it("lays out 30 pen spots inside the pen, no two closer than 3 studs", function()
		for _, index in { 1, Config.PlotCount } do
			local plot = WorldLayout.plot(index)
			local spots = WorldLayout.penSpots(index)

			expect(#spots).toBe(Config.PenColumns * Config.PenRows)
			expect(#spots).toBe(30)
			for at, spot in spots do
				expect(WorldLayout.inRectangle(spot, plot.pen, plot.penSize)).toBe(true)
				for other = at + 1, #spots do
					local dx, dz = spots[other].x - spot.x, spots[other].z - spot.z
					expect(math.sqrt(dx * dx + dz * dz) >= 3).toBe(true)
				end
			end
			-- In rows: the first PenColumns spots share their depth.
			expect(spots[Config.PenColumns].z).toBe(spots[1].z)
			expect(spots[Config.PenColumns + 1].z ~= spots[1].z).toBe(true)
		end
	end)
end)

describe("WorldLayout.biome", function()
	it("starts Meadow where the plaza ends", function()
		local meadow = WorldLayout.biome("Meadow")

		expect(meadow.start).toBe(Config.PlazaDepth)
		expect(meadow.length).toBe(Biomes.Meadow.Length)
	end)

	it("makes every stage 200 studs wide, narrower than the row of plots", function()
		expect(WorldLayout.rowWidth()).toBe(368)
		for _, name in WorldLayout.biomes() do
			expect(WorldLayout.biome(name).width).toBe(200)
		end
	end)

	it("throws for a biome that the world does not have", function()
		expect(function()
			WorldLayout.biome("Atlantis")
		end).toThrow("biome")
	end)
end)

describe("WorldLayout.bounds", function()
	it("bounds cover the row, the plaza and every biome", function()
		local bounds = WorldLayout.bounds()
		local order = WorldLayout.biomes()
		local farthest = WorldLayout.biome(order[#order])
		local last = WorldLayout.plot(Config.PlotCount)
		local corners = {
			{ x = last.origin.x + Config.PlotWidth / 2, z = Config.PlotDepth },
			{ x = -farthest.width / 2, z = -Config.PlazaDepth / 2 },
			{ x = farthest.width / 2, z = -(farthest.start + farthest.length) },
		}

		for _, corner in corners do
			expect(WorldLayout.inRectangle(corner, bounds.center, bounds.size)).toBe(true)
		end
		local far = farthest.start + farthest.length
		expect(bounds.size).toEqual({ x = 368, z = Config.PlotDepth + far })
	end)
end)

describe("WorldLayout base and stages", function()
	it("is as wide as the row up to the end of the plaza and 200 from there on", function()
		expect(WorldLayout.base()).toEqual({
			center = { x = 0, z = -5 },
			size = { x = 368, z = 110 },
		})
		expect(WorldLayout.stages()).toEqual({
			center = { x = 0, z = -1060 },
			size = { x = 200, z = 2000 },
		})
	end)

	it("leaves the ground beside the stages out of the map", function()
		expect(WorldLayout.isInside({ x = 150, z = -59 })).toBe(true)
		expect(WorldLayout.isInside({ x = 150, z = -61 })).toBe(false)
		expect(WorldLayout.isInside({ x = 100, z = -61 })).toBe(true)
		expect(WorldLayout.isInside({ x = 0, z = -2061 })).toBe(false)
	end)

	it("says which ground beside the stages is outside, without their edges", function()
		local outside = WorldLayout.outside()
		expect(#outside).toBe(2)
		for _, side in { -1, 1 } do
			local function isOutside(x: number, z: number): boolean
				for _, zone in outside do
					if WorldLayout.inRectangle({ x = side * x, z = z }, zone.center, zone.size) then
						return true
					end
				end
				return false
			end
			expect(isOutside(101, -61)).toBe(true)
			expect(isOutside(183, -1259)).toBe(true)
			expect(isOutside(100, -61)).toBe(false)
			expect(isOutside(150, -60)).toBe(false)
		end
	end)
end)

describe("WorldLayout.inRectangle", function()
	it("is true inside and on the edge, false outside", function()
		local center, size = { x = 10, z = 20 }, { x = 8, z = 4 }

		expect(WorldLayout.inRectangle({ x = 10, z = 20 }, center, size)).toBe(true)
		expect(WorldLayout.inRectangle({ x = 14, z = 22 }, center, size)).toBe(true)
		expect(WorldLayout.inRectangle({ x = 14.1, z = 20 }, center, size)).toBe(false)
		expect(WorldLayout.inRectangle({ x = 10, z = 17.9 }, center, size)).toBe(false)
		expect(WorldLayout.inRectangle({ x = 0 / 0, z = 20 }, center, size)).toBe(false)
	end)
end)
