--!strict
-- Tests for StandRules: where the stands of a plot are, and when standing in their circle opens and
-- closes their window.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)
local CartModels = require(ReplicatedStorage.Shared.Config.CartModels)
local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local Stands = require(ReplicatedStorage.Shared.Config.Stands)
local World = require(ReplicatedStorage.Shared.Config.World)
local LandmarkRules = require(ReplicatedStorage.Shared.Rules.LandmarkRules)
local StandRules = require(ReplicatedStorage.Shared.Rules.StandRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local InputTypes = require(ReplicatedStorage.Shared.Types.Input)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Zone = WorldLayout.Zone
type PanelName = InputTypes.PanelName

local PANELS: { PanelName } = { "Upgrades", "Rebirth", "Pen", "Biomes" }
-- The treadmill of spec 005 (decision D08), whatever the layout has today.
local TREADMILL = { x = 9, z = 14 }
local TREADMILL_DEPTH = 0.29
-- How close to a treadmill its Train button shows (Config/Treadmill.MountReach).
local REACH = 2

local function spotOf(plot: number, panel: PanelName): Zone
	return assert(StandRules.spot(plot, panel), `expected the stand of {panel}`)
end

local function touches(one: Zone, other: Zone): boolean
	return math.abs(one.center.x - other.center.x) < (one.size.x + other.size.x) / 2
		and math.abs(one.center.z - other.center.z) < (one.size.z + other.size.z) / 2
end

-- What a stand of plot `index` may not touch, by name.
local function taken(index: number): { [string]: Zone }
	local plot = WorldLayout.plot(index)
	local treadmill = { x = plot.origin.x, z = World.PlotDepth * TREADMILL_DEPTH }
	return {
		delivery = plot.delivery,
		plate = plot.plate,
		pen = { center = plot.pen, size = plot.penSize },
		cart = { center = plot.cart, size = plot.cartSize },
		treadmill = {
			center = treadmill,
			size = { x = TREADMILL.x + 2 * REACH, z = TREADMILL.z + 2 * REACH },
		},
		spawn = { center = plot.spawn, size = { x = 6, z = 4 } },
	}
end

describe("StandRules.spot", function()
	it("gives each of the four stands a place, and no other panel", function()
		for _, panel in PANELS do
			expect(spotOf(1, panel).size).toEqual({ x = Stands.Size, z = Stands.Size })
		end
		expect(StandRules.spot(1, "Shop")).toBeNil()
		expect(StandRules.spot(1, "FullPen")).toBeNil()
	end)

	it("has none on a plot that does not exist", function()
		expect(StandRules.spot(0, "Pen")).toBeNil()
		expect(StandRules.spot(World.PlotCount + 1, "Pen")).toBeNil()
		expect(StandRules.spot(1.5, "Pen")).toBeNil()
	end)

	it("keeps every stand inside its plot, off what is there and off the other stands", function()
		local wrong: { string } = {}
		for index = 1, World.PlotCount do
			local plot = WorldLayout.plot(index)
			for at, panel in PANELS do
				local spot = spotOf(index, panel)
				local half = (World.PlotWidth - spot.size.x) / 2
				local front = spot.center.z - spot.size.z / 2
				if math.abs(spot.center.x - plot.origin.x) > half or front < 0 then
					table.insert(wrong, `{panel} leaves plot {index}`)
				end
				for name, zone in taken(index) do
					if touches(spot, zone) then
						table.insert(wrong, `{panel} touches the {name} of plot {index}`)
					end
				end
				for other = at + 1, #PANELS do
					if touches(spot, spotOf(index, PANELS[other])) then
						table.insert(wrong, `{panel} touches {PANELS[other]} on plot {index}`)
					end
				end
			end
		end
		expect(wrong).toEqual({})
	end)
end)

describe("StandRules.spot and the map", function()
	it("keeps every stand off what is solid of the map", function()
		local wrong: { string } = {}
		for _, solid in LandmarkRules.solids(nil, Landmarks, MapPieces) do
			for index = 1, World.PlotCount do
				for _, panel in PANELS do
					if touches(spotOf(index, panel), solid) then
						table.insert(wrong, `{panel} of plot {index}`)
					end
				end
			end
		end
		expect(wrong).toEqual({})
	end)
end)

describe("StandRules.spot and who walks or parks", function()
	it("keeps every circle off the handle of any parked cart", function()
		local wrong: { string } = {}
		local cart = WorldLayout.plot(1).cart
		for index, model in CartModels do
			local look = assert(CartLooks.Looks[index], "expected the look of the cart")
			local length = CartLooks.TongueLength + model.Grip.Size.Z
			local front = cart.z - look.Size.Z / 2
			local handle: Zone = {
				center = { x = cart.x, z = front - length / 2 },
				size = { x = model.Grip.Size.X, z = length },
			}
			for _, panel in PANELS do
				if touches(spotOf(1, panel), handle) then
					table.insert(wrong, `{panel} and cart {index}`)
				end
			end
		end
		expect(wrong).toEqual({})
	end)

	it("leaves the straight way from the mouth to the delivery and to the plate free", function()
		-- A player who walks through a circle for less than OpenSeconds opens nothing.
		local plot = WorldLayout.plot(3)
		local mouth = { x = plot.origin.x, z = 0 }
		for _, goal in { plot.delivery.center, plot.plate.center } do
			for step = 0, 100 do
				local share = step / 100
				local x = mouth.x + (goal.x - mouth.x) * share
				local z = mouth.z + (goal.z - mouth.z) * share
				for _, panel in PANELS do
					local center = spotOf(3, panel).center
					local gap = Vector2.new(x - center.x, z - center.z).Magnitude
					expect(gap).toBeGreaterThanOrEqual(Stands.Size / 2)
				end
			end
		end
	end)
end)

-- A look at who stands in the circle of `panel` of plot 1, or away from all of them with nil.
local function look(now: number, panel: PanelName?, more: { [string]: unknown }?): StandRules.Look
	local center = if panel then spotOf(1, panel).center else { x = 0, z = -40 }
	local made: { [string]: unknown } = { plot = 1, at = center, now = now, isBusy = false }
	for key, value in more or {} do
		made[key] = value
	end
	-- Reason: the fields of a Look, put together by name.
	return made :: any
end

-- What each of `looks` asks for, one after another from nobody in a circle; "-" for nothing.
local function acts(looks: { StandRules.Look }): { string }
	local state, found = StandRules.away, {}
	for _, at in looks do
		local act: StandRules.Act?
		state, act = StandRules.step(state, at)
		table.insert(found, act or "-")
	end
	return found
end

local WAIT = Stands.OpenSeconds

describe("StandRules.step", function()
	it("opens for who stays in the circle, once, and closes when they leave", function()
		expect(acts({
			look(0, "Pen"),
			look(WAIT, "Pen"),
			look(WAIT + 1, "Pen", { current = "Pen" }),
			look(WAIT + 2, nil, { current = "Pen" }),
			look(WAIT + 3, nil),
		})).toEqual({ "-", "open", "-", "close", "-" })
	end)

	it("opens nothing for who runs across", function()
		expect(acts({ look(0, "Pen"), look(WAIT / 2, "Pen"), look(WAIT, nil) })).toEqual({
			"-",
			"-",
			"-",
		})
	end)

	it("does not open again for who closed the window, until they leave and come back", function()
		expect(acts({
			look(0, "Rebirth"),
			look(1, "Rebirth"),
			look(2, "Rebirth", { current = "Rebirth" }),
			look(3, "Rebirth"),
			look(9, "Rebirth"),
			look(10, nil),
			look(11, "Rebirth"),
			look(12, "Rebirth"),
		})).toEqual({ "-", "open", "-", "-", "-", "-", "-", "open" })
	end)
end)

-- What is asked for, besides nothing, of who walks at `speed` studs per second through the middle of the
-- circle of `panel`, and stops there for `pause` seconds.
local function crossing(panel: PanelName, speed: number, pause: number): { string }
	local center, frame = spotOf(1, panel).center, 1 / 60
	local state, found, now, z = StandRules.away, {}, 0, -Stands.Size
	local current: PanelName? = nil
	while z < Stands.Size do
		now += frame
		if z < 0 or pause <= 0 then
			z += speed * frame
		else
			pause -= frame
		end
		local act: StandRules.Act?
		state, act = StandRules.step(state, {
			plot = 1,
			at = { x = center.x, z = center.z + z },
			now = now,
			isBusy = false,
			current = current,
		})
		if act then
			current = if act == "open" then panel else nil
			table.insert(found, act)
		end
	end
	return found
end

describe("StandRules.step for who walks", function()
	it("opens nothing for who walks through the middle, as slow as the game has it", function()
		for _, speed in { 10, 16, 24, 60 } do
			expect({ speed = speed, acts = crossing("Upgrades", speed, 0) }).toEqual({
				speed = speed,
				acts = {},
			})
		end
	end)

	it("opens for who stops in it, and closes when they go on", function()
		expect(crossing("Upgrades", 16, 1)).toEqual({ "open", "close" })
	end)
end)

describe("StandRules.step for who is busy", function()
	it("never opens for who carries, pulls the cart or trains, nor when they stop", function()
		expect(acts({
			look(0, "Pen", { isBusy = true }),
			look(1, "Pen", { isBusy = true }),
			look(2, "Pen"),
			look(9, "Pen"),
		})).toEqual({ "-", "-", "-", "-" })
	end)

	it("closes for who takes a beast with the window open", function()
		expect(acts({
			look(0, "Pen"),
			look(1, "Pen"),
			look(2, "Pen", { current = "Pen", isBusy = true }),
			look(3, "Pen"),
		})).toEqual({ "-", "open", "close", "-" })
	end)

	it("leaves alone a window it did not open", function()
		-- Open before they came, and another one opened over its own.
		expect(acts({
			look(0, "Pen", { current = "Shop" }),
			look(1, "Pen", { current = "Shop" }),
			look(2, "Pen"),
			look(3, nil, { current = "Shop" }),
			look(4, "Biomes"),
			look(5, "Biomes"),
			look(6, "Biomes", { current = "Index" }),
			look(7, nil, { current = "Index" }),
		})).toEqual({ "-", "-", "-", "-", "-", "open", "-", "-" })
	end)
end)

describe("StandRules.step at the edges", function()
	it("does not flicker for who stands on the edge", function()
		local spot = spotOf(1, "Upgrades")
		local edge = spot.size.x / 2
		local function at(now: number, out: number, current: PanelName?): StandRules.Look
			local place = { x = spot.center.x + edge + out, z = spot.center.z }
			return { plot = 1, at = place, now = now, isBusy = false, current = current }
		end
		expect(acts({
			at(0, -0.1),
			at(1, -0.1),
			at(2, Stands.LeaveMargin / 2, "Upgrades"),
			at(3, Stands.LeaveMargin + 0.1, "Upgrades"),
		})).toEqual({ "-", "open", "-", "close" })
	end)

	it("closes for who loses their character or their plot", function()
		local gone = look(2, nil, { current = "Pen" })
		local dead = { plot = 1, at = nil, now = gone.now, isBusy = false, current = gone.current }
		expect(acts({ look(0, "Pen"), look(1, "Pen"), dead :: any })).toEqual({
			"-",
			"open",
			"close",
		})
	end)

	it("only answers to the stands of the own plot", function()
		expect(acts({ look(0, "Pen", { plot = 2 }), look(1, "Pen", { plot = 2 }) })).toEqual({
			"-",
			"-",
		})
		expect(StandRules.step(StandRules.away, { now = 0, isBusy = false } :: any)).toEqual(
			StandRules.away
		)
	end)
end)
