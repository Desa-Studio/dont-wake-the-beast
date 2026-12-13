--!strict
-- Tests for World: who gets which plot, where a delivery counts and how the map gets built.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Signal = require(ReplicatedStorage.Packages.Signal)
local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.World)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

-- More frames than the map needs, at the pace of the fake clock below.
local FRAMES_TO_FINISH = 400

local World: Context.WorldService
local PlayerSession: Context.PlayerSessionService
local players: FakePlayers.FakePlayers
local frame: Packages.Signal<number>
local root: Folder
local now: number
local clockCost: number

local function sessionOf(player: Player): Session
	local session = PlayerSession.get(player)
	assert(session, "expected an open session for the player")
	return session
end

-- Boots the services. `withRoot` is false for the tests that need no map.
local function boot(withRoot: boolean)
	Lifecycle.run({ PlayerSession, World }, {
		players = players:asService(),
		-- Every look at the clock costs `clockCost`: at a millisecond, a slice of 3 ms is a few parts.
		clock = function(): number
			now += clockCost
			return now
		end,
		frame = frame,
		worldRoot = if withRoot then root else nil,
	})
end

local function finishBuilding()
	for _ = 1, FRAMES_TO_FINISH do
		frame:Fire(1 / 60)
	end
end

local function at(point: WorldLayout.Point): Vector3
	return Vector3.new(point.x, 3, point.z)
end

-- The text on the sign of plot `index`, or nil while that sign does not exist.
local function signText(index: number): string?
	local plot = root:FindFirstChild(`Plot{index}`, true)
	local label = plot and plot:FindFirstChildWhichIsA("TextLabel", true)
	return if label then label.Text else nil
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	PlayerSession = require(ServerScriptService.Server.Services.PlayerSession)
	World = require(ServerScriptService.Server.Services.World)
	players = FakePlayers.new()
	frame = Signal.new()
	root = Instance.new("Folder")
	now = 0
	clockCost = 0.001
end)

afterEach(function()
	root:Destroy()
end)

describe("World plots", function()
	it("assigns the first free plot and frees it when the player leaves", function()
		boot(false)
		local first = players:join(8000000001)
		local second = players:join(8000000002)
		expect(World.plotOf(sessionOf(first))).toBe(1)
		expect(World.plotOf(sessionOf(second))).toBe(2)

		players:leave(first)
		local third = players:join(8000000003)

		expect(World.plotOf(sessionOf(third))).toBe(1)
		expect(World.plotOf(sessionOf(second))).toBe(2)
	end)

	it("knows the plot of a session inside a listener that hears of the session first", function()
		boot(false)
		local seen: { number? } = {}
		-- The Signal library runs the newest connection first: this one runs before World's.
		PlayerSession.SessionAdded:Connect(function(session: Session)
			table.insert(seen, World.plotOf(session))
		end)

		players:join(8000000001)
		players:join(8000000002)

		expect(seen).toEqual({ 1, 2 })
	end)

	it("has no plot for a session that already closed", function()
		boot(false)
		local player = players:join(8000000001)
		local session = sessionOf(player)
		players:leave(player)

		expect(World.plotOf(session)).toBeNil()
		expect(World.plotOf(sessionOf(players:join(8000000002)))).toBe(1)
	end)

	it("has no plot for a player beyond the last one", function()
		boot(false)
		for index = 1, Config.PlotCount do
			players:join(8000000000 + index)
		end

		local extra = players:join(8000000099)

		expect(World.plotOf(sessionOf(extra))).toBeNil()
	end)
end)

describe("World places", function()
	it("isInDeliveryZone is true only inside the owner's own delivery zone", function()
		boot(false)
		local owner = sessionOf(players:join(8000000001))
		local neighbour = sessionOf(players:join(8000000002))
		local mine, theirs = WorldLayout.plot(1).delivery, WorldLayout.plot(2).delivery

		expect(World.isInDeliveryZone(owner, at(mine.center))).toBe(true)
		expect(World.isInDeliveryZone(owner, at(theirs.center))).toBe(false)
		expect(World.isInDeliveryZone(neighbour, at(mine.center))).toBe(false)
		local outside = { x = mine.center.x, z = mine.center.z + mine.size.z }
		expect(World.isInDeliveryZone(owner, at(outside))).toBe(false)
	end)

	it("has no delivery zone for a player without a plot", function()
		boot(false)
		for index = 1, Config.PlotCount do
			players:join(8000000000 + index)
		end
		local extra = sessionOf(players:join(8000000099))

		expect(World.isInDeliveryZone(extra, at(WorldLayout.plot(1).delivery.center))).toBe(false)
	end)

	it("puts a new character on the spawn of its owner's plot", function()
		boot(false)
		local first = players:join(8000000001)
		players:join(8000000002)
		local third = players:join(8000000003)

		local character = players:spawn(third)

		local spawn = WorldLayout.plot(3).spawn
		local position = character:GetPivot().Position
		expect(position.X).toBeCloseTo(spawn.x, 3)
		expect(position.Z).toBeCloseTo(spawn.z, 3)
		expect(World.plotOf(sessionOf(first))).toBe(1)
	end)
end)

describe("World map", function()
	it("builds nothing where it is given no root", function()
		boot(false)
		finishBuilding()

		expect(#root:GetChildren()).toBe(0)
	end)

	it("has ground between one plot and the next, so nobody falls through the row", function()
		boot(true)
		local first, second = WorldLayout.plot(1), WorldLayout.plot(2)
		local gap = Vector3.new((first.origin.x + second.origin.x) / 2, 0, first.origin.z)

		local covered = false
		for _, item in root:GetDescendants() do
			if item:IsA("BasePart") then
				local offset = gap - item.Position
				local top = item.Position.Y + item.Size.Y / 2
				covered = covered
					or (
						math.abs(offset.X) <= item.Size.X / 2
						and math.abs(offset.Z) <= item.Size.Z / 2
						and math.abs(top) < 0.1
					)
			end
		end
		expect(covered).toBe(true)
	end)

	it("has ground under the plaza and every plot before the first frame", function()
		boot(true)

		local map = root:FindFirstChild("World")
		assert(map, "expected the map under the root")
		expect(map:FindFirstChild("Plaza")).never.toBeNil()
		for index = 1, Config.PlotCount do
			local plot = map:FindFirstChild(`Plot{index}`)
			expect(plot and plot:FindFirstChild("Ground")).never.toBeNil()
		end
	end)
end)

describe("World map pace", function()
	it("builds a few parts per frame, and all of them in the end", function()
		boot(true)
		local atStart = #root:GetDescendants()
		frame:Fire(1 / 60)
		local afterOne = #root:GetDescendants()
		frame:Fire(1 / 60)
		local afterTwo = #root:GetDescendants()

		finishBuilding()

		local map = root:FindFirstChild("World")
		assert(map, "expected the map under the root")
		expect(afterOne > atStart).toBe(true)
		expect(afterOne - atStart < 12).toBe(true)
		expect(afterTwo > afterOne).toBe(true)
		expect(map:FindFirstChild("Meadow")).never.toBeNil()
		for index = 1, Config.PlotCount do
			local plot = map:FindFirstChild(`Plot{index}`)
			assert(plot, "expected every plot")
			for _, name in { "Pen", "Delivery", "Treadmill", "Sign" } do
				expect(plot:FindFirstChild(name)).never.toBeNil()
			end
		end
		for _, item in map:GetDescendants() do
			if item:IsA("BasePart") then
				expect(item.Anchored).toBe(true)
			end
		end
	end)

	it("keeps building, one step per frame, when every frame is already late", function()
		-- Each look at the clock costs more than a whole slice.
		clockCost = 0.005
		boot(true)

		finishBuilding()

		local map = root:FindFirstChild("World")
		expect(map and map:FindFirstChild("Meadow")).never.toBeNil()
	end)
end)

describe("World signs", function()
	it("writes the owner's name on the sign, and clears it when the owner leaves", function()
		boot(true)
		finishBuilding()
		expect(signText(1)).toBe("Free plot")

		local player = players:join(8000000001)
		expect(signText(1)).toBe("Player8000000001")
		expect(signText(2)).toBe("Free plot")

		players:leave(player)
		expect(signText(1)).toBe("Free plot")
	end)

	it("signs the plot of a player who was here before the map was done", function()
		boot(true)
		players:join(8000000001)

		finishBuilding()

		expect(signText(1)).toBe("Player8000000001")
	end)
end)
