--!strict
-- Tests for where a cart that is out appears: clear of everything solid the map builds, from any
-- point of any plot, with any cart (R001-T070). The map is the real one, asked by the engine.
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CartsConfig = require(ReplicatedStorage.Shared.Config.Carts)
local Config = require(ReplicatedStorage.Shared.Config.World)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(script.Parent.CartSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local A = 8000000001
-- More frames than the map needs to be whole.
local FRAMES_TO_FINISH = 1000
-- The root of a character on the ground and on the belt of a treadmill.
local ON_GROUND, ON_BELT = 2.7, 3.5
-- How near an edge of the plot a character stands: its own half width.
local EDGE = 1
-- How far a player stands from the middle of the plot beside the fence, in front of the stable, and how
-- far from the back of the plot behind the pen.
local INSIDE = { x = 17.5, z = 36 }
local FENCE = 3
local TURNS = 8

local h: ServerHarness.Harness

-- Boots the server with the whole map of `seed`, which the engine answers about.
local function build(seed: number?)
	h = ServerHarness.boot({ world = true, seed = seed })
	for _ = 1, FRAMES_TO_FINISH do
		h.frame:Fire(1 / 60)
	end
	-- The engine only answers for what is in the Workspace and lets itself be asked about.
	h.root.Parent = workspace
	for _, item in h.root:GetDescendants() do
		if item:IsA("BasePart") and item.CanCollide then
			item.CanQuery = true
		end
	end
end

beforeEach(function()
	jest.resetModules()
	build()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- The solid parts of the map that `body` stands in, and "outside" when it is off the map. Those a
-- cart goes through count too: one that appears drawn inside a treadmill looks broken (R001-T121).
local function hits(body: BasePart): { string }
	local asked = OverlapParams.new()
	asked.FilterType = Enum.RaycastFilterType.Include
	local map = assert(h.root:FindFirstChild("World"), "expected the map")
	asked.FilterDescendantsInstances = { map }
	asked.CollisionGroup = "Default"
	asked.RespectCanCollide = true
	local names = {}
	for _, part in workspace:GetPartsInPart(body, asked) do
		table.insert(names, part.Name)
	end
	if not WorldLayout.isInside({ x = body.Position.X, z = body.Position.Z }) then
		table.insert(names, "outside")
	end
	return names
end

-- Where a player may be on plot `index` when a cart comes to them, by name.
local function spotsOf(index: number): { [string]: Vector3 }
	local plot = WorldLayout.plot(index)
	local x, wide = plot.origin.x, Config.PlotWidth / 2 - EDGE
	local function on(point: WorldLayout.Point): Vector3
		return Vector3.new(point.x, ON_GROUND, point.z)
	end
	return {
		spawn = on(plot.spawn),
		treadmill = Vector3.new(plot.treadmill.x, ON_BELT, plot.treadmill.z),
		parked = on(plot.cart),
		delivery = on(plot.delivery.center),
		plate = on(plot.plate.center),
		pen = on(plot.pen),
		sign = on({ x = plot.sign.x, z = plot.sign.z + 1.5 }),
		frontLeft = on({ x = x - wide, z = EDGE }),
		frontRight = on({ x = x + wide, z = EDGE }),
		-- As far back as the fence, the stable and the bales of the pen let a player go.
		backLeft = on({ x = x - INSIDE.x, z = INSIDE.z }),
		backRight = on({ x = x + INSIDE.x, z = INSIDE.z }),
		backMiddle = on({ x = x, z = Config.PlotDepth - FENCE }),
	}
end

-- What the cart of `session` stands in from every spot of every plot, facing every way.
local function sweep(session: Context.Session, cart: number): { string }
	local found = {}
	for index = 1, Config.PlotCount do
		for name, spot in spotsOf(index) do
			for turn = 0, TURNS - 1 do
				local yaw = turn * 360 / TURNS
				local to = CFrame.new(spot) * CFrame.Angles(0, math.rad(yaw), 0)
				h.ctx.Movement.teleport(session, to)
				local body = CartSteps.body(h)
				body.Anchored = true
				for _, hit in hits(body) do
					table.insert(found, `cart {cart}, plot {index}, {name}, {yaw} deg: {hit}`)
				end
			end
		end
	end
	return found
end

describe("Carts out on a plot", function()
	for cart = 1, #CartsConfig.Carts do
		it(`never puts cart {cart} inside something solid`, function()
			local _, session = CartSteps.enter(h, A, { rebirths = CartsConfig.Carts[cart].Rebirth })

			expect(table.concat(sweep(session, cart), "; ")).toBe("")
		end)
	end
end)

describe("Carts among the rocks of Canyon", function()
	-- A spot where the last cart fits on none of its twelve sides, facing most ways, and where a rock
	-- is behind whoever faces +z. In 40 maps there is only this one.
	local SEED = 4
	local POCKET = Vector3.new(-162.1, ON_GROUND, -911.4)

	it("never puts the middle of the cart inside a rock, even with rocks all around", function()
		ServerHarness.destroy(h)
		jest.resetModules()
		build(SEED)
		local last = CartsConfig.Carts[#CartsConfig.Carts]
		local _, session = CartSteps.enter(h, A, { rebirths = last.Rebirth })
		local rocks = SpawnRules.rocks(SEED, "Canyon")
		local touched, inside = 0, {}
		for turn = 0, TURNS - 1 do
			local yaw = math.rad(turn * 360 / TURNS)
			h.ctx.Movement.teleport(session, CFrame.new(POCKET) * CFrame.Angles(0, yaw, 0))
			local body = CartSteps.body(h)
			body.Anchored = true
			touched += #hits(body)
			for _, rock in rocks do
				local at = { x = body.Position.X, z = body.Position.Z }
				if WorldLayout.inRectangle(at, rock.center, rock.size) then
					table.insert(inside, turn)
				end
			end
		end

		-- The spot is what it says: the cart does touch a rock there.
		expect(touched > 0).toBe(true)
		expect(inside).toEqual({})
	end)
end)

describe("Carts taken out and parked", function()
	it("stands on the ground of the plot while it is parked, and clear when taken out", function()
		local _, session = CartSteps.enter(h, A)
		CartSteps.toPlot(h, session)

		assert(ServerHarness.act(h, session, "CartPark", {}).ok, "expected it parked")
		local body = CartSteps.body(h)
		expect(body.Position.Y - body.Size.Y / 2).toBeCloseTo(0, 3)

		h.clock:advance(2)
		assert(ServerHarness.act(h, session, "CartTakeOut", {}).ok, "expected it out")
		expect(hits(body)).toEqual({})
	end)
end)

describe("Carts and what stands on a plot", function()
	it("goes through all of it, so nothing on the way home holds its owner", function()
		local map = assert(h.root:FindFirstChild("World"), "expected the map")
		local held = {}
		for index = 1, Config.PlotCount do
			local plot = assert(map:FindFirstChild(`Plot{index}`), "expected the plot")
			for _, part in plot:GetDescendants() do
				if not (part:IsA("BasePart") and part.CanCollide) or part.Name == "Ground" then
					continue
				end
				local group = CartsConfig.CollisionGroup
				if PhysicsService:CollisionGroupsAreCollidable(part.CollisionGroup, group) then
					table.insert(held, `plot {index}: {part.Name}`)
				end
			end
		end

		expect(held).toEqual({})
	end)

	it("keeps the treadmill solid for its runner and the sign for nobody", function()
		local map = assert(h.root:FindFirstChild("World"), "expected the map")
		local plot = assert(map:FindFirstChild("Plot1"), "expected the plot")
		local belt = assert(plot:FindFirstChild("Belt", true), "expected the belt") :: BasePart
		local sign = assert(plot:FindFirstChild("Sign"), "expected the sign") :: BasePart
		local onBelt =
			PhysicsService:CollisionGroupsAreCollidable(belt.CollisionGroup, "Characters")

		expect({ belt.CanCollide, onBelt, sign.CanCollide }).toEqual({ true, true, false })
	end)
end)
