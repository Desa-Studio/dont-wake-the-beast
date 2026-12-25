--!strict
-- Tests for LandmarkView and MapPieceView: each client draws the fixed pieces of the map from their
-- meshes, and goes on without the ones that fail (spec 003, T011).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CameraStops = require(ReplicatedStorage.Shared.Config.CameraStops)
local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)
local CartModels = require(ReplicatedStorage.Shared.Config.CartModels)
local Carts = require(ReplicatedStorage.Shared.Config.Carts)
local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local World = require(ReplicatedStorage.Shared.Config.World)
local LandmarkRules = require(ReplicatedStorage.Shared.Rules.LandmarkRules)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- More than the client waits for the meshes that do not come.
local TOO_LONG = 11
local FRAMES = 400

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.mapPieces = MapPieces
	-- Without a player nothing is too far to be drawn.
	harness.ownPosition = nil
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function frames(count: number)
	for _ = 1, count do
		ClientHarness.advance(harness, 1 / 60)
	end
end

local function drawn(): { Model }
	local folder = harness.viewRoot:FindFirstChild("LandmarkViews")
	return (if folder then folder:GetChildren() else {}) :: { any }
end

local function drawnAs(name: string): { Model }
	local found = {}
	for _, model in drawn() do
		if model.Name == name then
			table.insert(found, model)
		end
	end
	return found
end

describe("LandmarkView", function()
	it("draws every fixed piece", function()
		ClientHarness.boot(harness)
		task.wait()
		frames(FRAMES)

		for name, piece in MapPieces do
			if piece.Room > 0 or name == "Pen" then
				-- BiomeView plants it, and the pen is of PlotView.
				expect({ name, #drawnAs(name) }).toEqual({ name, 0 })
				continue
			end
			local places = {}
			for _, landmark in Landmarks do
				if landmark.Piece == name then
					table.insert(places, landmark)
				end
			end
			expect({ name, #drawnAs(name) }).toEqual({ name, #places })
		end
	end)

	it("puts a piece where its landmark says, turned as it is", function()
		ClientHarness.boot(harness)
		task.wait()
		frames(FRAMES)

		local tortoise = drawnAs("Tortoise")[1]
		for _, landmark in Landmarks do
			if landmark.Piece == "Tortoise" then
				local piece = MapPieces.Tortoise
				local body = tortoise:FindFirstChild("Body") :: BasePart
				local at = LandmarkRules.frameOf(landmark) * piece.Offset
				expect((body.Position - at).Magnitude < 0.01).toBe(true)
			end
		end
	end)
end)

describe("LandmarkView as the player comes in", function()
	-- How far each piece is from `place`, on the ground, in the order in which they are made.
	local function order(place: Vector3): { number }
		harness.ownPosition = place
		local ctx = ClientHarness.boot(harness)
		local away: { number } = {}
		jest.spyOn(ctx.MapPieceView, "keep").mockImplementation(function(model: any)
			local at = model:GetPivot().Position
			table.insert(away, Vector2.new(at.X - place.X, at.Z - place.Z).Magnitude)
		end)
		task.wait()
		frames(FRAMES)
		return away
	end

	it("makes first what is near them, wherever that is", function()
		for _, z in { 40, -1000 } do
			local away = order(Vector3.new(0, 3, z))
			expect(#away).toBeGreaterThan(500)
			local sorted = table.clone(away)
			table.sort(sorted)
			-- A cart goes with its stand, a hair from it.
			for index, distance in away do
				expect(math.abs(distance - sorted[index])).toBeLessThan(1)
			end
			ClientHarness.destroy(harness)
			jest.resetModules()
			harness = ClientHarness.new()
			harness.mapPieces = MapPieces
		end
	end)
end)

describe("LandmarkView and the pens", function()
	it("paints each pen in the colour of its plot", function()
		ClientHarness.boot(harness)
		task.wait()
		frames(FRAMES)

		local expected: { [string]: number }, seen: { [string]: number } = {}, {}
		for _, landmark in Landmarks do
			if landmark.Piece == "PenTint" and landmark.Tint then
				local hex = landmark.Tint:ToHex()
				expected[hex] = (expected[hex] or 0) + 1
			end
		end
		for _, model in drawnAs("PenTint") do
			local hex = (model:FindFirstChild("Body") :: BasePart).Color:ToHex()
			seen[hex] = (seen[hex] or 0) + 1
		end
		expect(next(expected) ~= nil).toBe(true)
		expect(seen).toEqual(expected)
	end)
end)

describe("LandmarkView and the players", function()
	it("draws nothing anybody can bump into", function()
		ClientHarness.boot(harness)
		task.wait()
		frames(FRAMES)

		expect(#drawn() > 0).toBe(true)
		for _, model in drawn() do
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") and part.Name ~= "CameraStop" then
					expect({ part.CanCollide, part.CanTouch, part.CanQuery, part.Anchored }).toEqual({
						false,
						false,
						false,
						true,
					})
				end
			end
		end
	end)

	it("shows each cart on its stand with the rebirth that gives it", function()
		ClientHarness.boot(harness)
		task.wait()
		frames(FRAMES)

		for index, cart in Carts.Carts do
			local shown = drawnAs(`Cart{index}`)[1]
			assert(shown, `expected cart {index} on show`)
			local wheels = 0
			for _, part in shown:GetChildren() do
				wheels += if string.match(part.Name, "^Wheel") then 1 else 0
			end
			-- A cart without a model is shown with blocks.
			local model = CartModels[index]
			local expected = if model then #model.Wheels else CartLooks.Looks[index].Wheels
			expect({ index, wheels }).toEqual({ index, expected })
			local label = shown:FindFirstChild("Rebirth", true)
			assert(label and label:IsA("TextLabel"), "expected its label")
			expect(label.Text).toBe(`Rebirth {cart.Rebirth}`)
		end
	end)
end)

describe("LandmarkView and the camera", function()
	it("stops it at the slope with what is opaque, solid and behind the wall of the map", function()
		ClientHarness.boot(harness)
		task.wait()
		frames(FRAMES)

		for name, stops in CameraStops do
			local found = 0
			for _, part in drawnAs(name)[1]:GetChildren() do
				if part.Name == "CameraStop" and part:IsA("BasePart") then
					found += 1
					expect({ part.Transparency, part.CanCollide, part.Anchored }).toEqual({
						0,
						true,
						true,
					})
					local mesh = part:FindFirstChildOfClass("SpecialMesh")
					assert(mesh, "expected the mesh that draws nothing")
					expect({ mesh.MeshType, mesh.MeshId }).toEqual({ Enum.MeshType.FileMesh, "" })
					expect(part.Position.Z - part.Size.Z / 2 >= World.PlotDepth).toBe(true)
				end
			end
			expect({ name, found }).toEqual({ name, #stops })
		end
	end)
end)

describe("LandmarkView without a mesh", function()
	it("draws the rest when it fails, and says so once", function()
		-- The one of the modules that boot now, not the one of the test before.
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local warned = jest.spyOn(Log, "warn").mockImplementation(function() end)
		harness.createMeshPart = function(meshId: string): BasePart
			if meshId == MapPieces.HillBack.MeshId then
				error("no such mesh")
			end
			return Instance.new("Part")
		end
		ClientHarness.boot(harness)
		task.wait()
		frames(FRAMES)

		expect(#drawnAs("HillBack")).toBe(0)
		expect(#drawnAs("PenTint")).toBe(8)
		expect(warned).toHaveBeenCalledTimes(1)
	end)
end)

describe("LandmarkView and the slow meshes", function()
	it("draws a mesh that comes late, once the rest already stands", function()
		local waiting: thread? = nil
		harness.createMeshPart = function(meshId: string): BasePart
			if meshId == MapPieces.Tortoise.MeshId then
				waiting = coroutine.running()
				coroutine.yield()
			end
			return Instance.new("Part")
		end
		ClientHarness.boot(harness)
		task.wait()
		ClientHarness.advance(harness, TOO_LONG)
		frames(FRAMES)
		expect(#drawnAs("Tortoise")).toBe(0)
		expect(#drawnAs("PenTint")).toBe(8)

		task.spawn(assert(waiting, "expected the mesh to be asked for"))
		frames(FRAMES)

		expect(#drawnAs("Tortoise")).toBe(1)
	end)

	it("does not wait for ever for a mesh that never comes", function()
		harness.createMeshPart = function(meshId: string): BasePart
			if meshId == MapPieces.HillBack.MeshId then
				coroutine.yield()
			end
			return Instance.new("Part")
		end
		ClientHarness.boot(harness)
		task.wait()
		frames(5)
		expect(#drawn()).toBe(0)

		ClientHarness.advance(harness, TOO_LONG)
		frames(FRAMES)

		expect(#drawnAs("Tortoise")).toBe(1)
	end)
end)
