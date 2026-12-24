--!strict
-- Tests for World/TreadmillShow: the solid body of the treadmill of each plot, with its owner's
-- level (Config/TreadmillLooks) and who trains on it; and the plot set free even when
-- what it shows throws. The first player to enter gets plot 1, whose treadmill is at x = -161,
-- z = 14.5.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.World)
local Looks = require(ReplicatedStorage.Shared.Config.TreadmillLooks)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local OWNER, NEXT = 8000000001, 8000000002
-- Somewhere on the plaza, away from every treadmill.
local AWAY = Vector3.new(0, 3, -30)
-- On the own treadmill of plot 1, short of its centre.
local ON_FIRST = Vector3.new(-161, 3, 12)
-- How far a part may reach past the rectangle, for the precision of a part's position.
local CLOSE = 0.001

local h: ServerHarness.Harness
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))

-- The treadmill on plot `index` in the map the harness built.
local function treadmillOf(index: number): Model
	local map = assert(h.root:FindFirstChild("World"), "expected the map under the root")
	local plot = assert(map:FindFirstChild(`Plot{index}`), "expected the plot's model")
	local treadmill = plot:FindFirstChild("Treadmill")
	assert(treadmill and treadmill:IsA("Model"), "expected the model Treadmill on the plot")
	return treadmill
end

local function partsNamed(model: Model, name: string): { BasePart }
	local found = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item.Name == name then
			table.insert(found, item)
		end
	end
	return found
end

local function only(model: Model, name: string): BasePart
	local found = partsNamed(model, name)
	assert(#found == 1, `expected one {name}, found {#found}`)
	return found[1]
end

-- Whether `part`, which stands square, lies inside the treadmill rectangle of plot `index`.
local function isInside(part: BasePart, index: number): boolean
	local plot = WorldLayout.plot(index)
	local center, size = plot.treadmill, plot.treadmillSize
	return math.abs(part.Position.X - center.x) + part.Size.X / 2 <= size.x / 2 + CLOSE
		and math.abs(part.Position.Z - center.z) + part.Size.Z / 2 <= size.z / 2 + CLOSE
end

-- Expects the treadmill to be of `level`, in its colour.
local function expectLook(treadmill: Model, level: number)
	expect(treadmill:GetAttribute("Level")).toBe(level)
	expect(only(treadmill, "Frame").Color == Looks.Levels[level + 1].Frame).toBe(true)
end

-- A player who enters at `position`, with `fields` saved over the template when given.
local function enter(
	userId: number,
	position: Vector3,
	fields: PenSteps.Saved?
): (Player, Context.Session)
	if fields then
		h.store:seed(PenSteps.keyOf(userId), PenSteps.profile(fields))
	end
	return ServerHarness.enter(h, userId, position)
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	h = ServerHarness.boot({ world = true })
	-- With the fake clock still, one frame builds the whole map.
	ServerHarness.step(h, 0)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("World/TreadmillShow look", function()
	it("builds a treadmill on every plot at the spot of WorldLayout", function()
		for index = 1, Config.PlotCount do
			local treadmill = treadmillOf(index)
			local spot = WorldLayout.plot(index).treadmill
			local frame = only(treadmill, "Frame")
			expect(frame.Position.X).toBeCloseTo(spot.x, 3)
			expect(frame.Position.Z).toBeCloseTo(spot.z, 3)
			expect(only(treadmill, "Belt").Color == Looks.BeltColor).toBe(true)
			expectLook(treadmill, 0)
			for _, item in treadmill:GetDescendants() do
				if item:IsA("BasePart") then
					expect({ item.Anchored, item.CanQuery, item.CanTouch }).toEqual({
						true,
						false,
						false,
					})
					expect(isInside(item, index)).toBe(true)
				end
			end
		end
	end)

	it("is a low body that a character steps on and a cart goes through", function()
		local parts = treadmillOf(1):GetChildren()

		expect(#parts).toBe(2)
		for _, item in parts do
			assert(item:IsA("BasePart"), "expected only parts")
			expect(item.CanCollide).toBe(true)
			expect(item.CollisionGroup).toBe(Config.FurnitureGroup)
			-- On the ground, and never higher than a character steps up without a jump.
			expect(item.Position.Y - item.Size.Y / 2).toBeCloseTo(0, 3)
			expect(item.Size.Y <= 1).toBe(true)
		end
	end)
end)

describe("World/TreadmillShow owner", function()
	it("shows the owner's level and the new one on a rebirth, on the same body", function()
		local _, session = enter(OWNER, AWAY, { rebirths = 3 })
		local treadmill = treadmillOf(1)
		expectLook(treadmill, 3)
		local frame = only(treadmill, "Frame")

		local profile = assert(session.profile, "expected a loaded profile")
		profile.rebirths = 4
		h.ctx.Rebirth.Rebirthed:Fire(session, 4)

		expectLook(treadmill, 4)
		-- Who stands on it keeps the ground under their feet.
		expect(only(treadmill, "Frame")).toBe(frame)
	end)
end)

describe("World/TreadmillShow levels", function()
	it("wears the colour of the last level above it", function()
		local TreadmillShow = require(ServerScriptService.Server.Services.World.TreadmillShow)
		local treadmill = treadmillOf(1)

		TreadmillShow.write(1, { level = #Looks.Levels + 1, trainingUserId = nil })

		local last = Looks.Levels[#Looks.Levels]
		expect(only(treadmill, "Frame").Color == last.Frame).toBe(true)
	end)
end)

describe("World/TreadmillShow runner", function()
	it("marks who trains and clears it when they stop", function()
		local _, session = enter(OWNER, ON_FIRST)
		local treadmill = treadmillOf(1)
		local frame = only(treadmill, "Frame")

		expect(ServerHarness.act(h, session, "TreadmillMount", {}).ok).toBe(true)

		expect(treadmill:GetAttribute("TrainingUserId")).toBe(OWNER)
		-- The same level: the pieces stay as they were.
		expect(only(treadmill, "Frame")).toBe(frame)

		expect(ServerHarness.act(h, session, "TreadmillDismount", {}).ok).toBe(true)

		expect(treadmill:GetAttribute("TrainingUserId")).toBeNil()
	end)

	it("shows level 0 on a free plot", function()
		local player, session = enter(OWNER, ON_FIRST, { rebirths = 3 })
		expect(ServerHarness.act(h, session, "TreadmillMount", {}).ok).toBe(true)
		expectLook(treadmillOf(2), 0)

		h.players:leave(player)

		local treadmill = treadmillOf(1)
		expectLook(treadmill, 0)
		expect(treadmill:GetAttribute("TrainingUserId")).toBeNil()
	end)
end)

describe("World/TreadmillShow release", function()
	it("frees the plot even when what it shows throws", function()
		local player = enter(OWNER, AWAY)
		local World = ServerScriptService.Server.Services.World
		-- The copies World loaded: the modules were reset before this test.
		local PenShow = require(World.PenShow)
		local TreadmillShow = require(World.TreadmillShow)
		local before = Log.counter("World", "release_failed")
		local penWrite = jest.spyOn(PenShow, "write").mockImplementation(function()
			error("the pen broke")
		end)
		local treadmillWrite = jest.spyOn(TreadmillShow, "write").mockImplementation(function()
			error("the treadmill broke")
		end)

		h.players:leave(player)
		penWrite:mockRestore()
		treadmillWrite:mockRestore()

		expect(Log.counter("World", "release_failed")).toBe(before + 2)
		local _, session = enter(NEXT, AWAY)
		expect(h.ctx.World.plotOf(session)).toBe(1)
		expect(treadmillOf(1):GetAttribute("Level")).toBe(0)
	end)

	it("frees the plot of a session whose first show threw", function()
		local TreadmillShow = require(ServerScriptService.Server.Services.World.TreadmillShow)
		local write = jest.spyOn(TreadmillShow, "write").mockImplementation(function()
			error("the treadmill broke")
		end)
		-- World hears of the new session in a thread of its own, which the throw ends.
		local player = h.players:join(OWNER)
		write:mockRestore()

		h.players:leave(player)

		local _, session = enter(NEXT, AWAY)
		expect(h.ctx.World.plotOf(session)).toBe(1)
	end)
end)
