--!strict
-- Tests for CompanionView: every client draws the beast that follows each player, small and behind them,
-- while they do not carry, and it sleeps, cheers and answers a tap (spec 007, M1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Companions)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local FakeCreature = require(ReplicatedStorage.Tests.fakes.FakeCreature)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local OWN = 8000000001
local OTHER = 8000000002
local NAMES = Config.Attributes
-- From the camera to a player who stands as far as the game puts it.
local AWAY = Vector3.new(0, 0, -12)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- A player `offset` from the camera, whom the server gave the companion `key`.
local function enter(userId: number, key: string?, offset: Vector3?): (Instance, BasePart)
	local player = Instance.new("Folder")
	player.Parent = harness.serverRoot
	player:SetAttribute(NAMES.Key, key)
	player:SetAttribute(NAMES.Cheers, 0)
	harness.players[userId] = player
	return player, ClientHarness.character(harness, userId, harness.here + (offset or AWAY))
end

local function start()
	ctx = ClientHarness.boot(harness)
	ClientHarness.check(harness)
end

local function views(): Instance
	return assert(harness.viewRoot:FindFirstChild("CompanionViews"), "expected the folder")
end

local function find(userId: number): Model?
	return views():FindFirstChild(`Companion{userId}`) :: Model?
end

local function drawn(userId: number): Model
	local model = find(userId)
	assert(model, `expected the companion of {userId}`)
	return model
end

local function play(seconds: number)
	for _ = 1, math.round(seconds * 60) do
		harness.frame:Fire(1 / 60)
	end
end

local function groundStuds(model: Model, root: BasePart): number
	local off = model:GetPivot().Position - root.Position
	return Vector2.new(off.X, off.Z).Magnitude
end

describe("The companion of a player", function()
	it("is drawn behind them, small, for them and for the others", function()
		local _, own = enter(OWN, "meadow_common")
		local _, other = enter(OTHER, "meadow_epic:Shadow", Vector3.new(20, 0, -20))
		start()
		play(0.5)

		for userId, root in { [OWN] = own, [OTHER] = other } do
			local model = drawn(userId)
			expect(groundStuds(model, root)).toBeCloseTo(Config.FollowStuds, 1)
			local tall = model:GetExtentsSize().Y
			expect(tall).toBeGreaterThan(Config.TallLeast * 0.8)
			expect(tall).toBeLessThan(Config.TallMost * 1.1)
		end
		expect(drawn(OTHER):FindFirstChild("MutationBand")).never.toBeNil()
		expect(drawn(OWN):FindFirstChild("MutationBand")).toBeNil()
	end)

	it("goes after them", function()
		local _, root = enter(OWN, "meadow_common")
		start()
		for _ = 1, 120 do
			root.Position += Vector3.new(16 / 60, 0, 0)
			harness.frame:Fire(1 / 60)
		end

		expect(groundStuds(drawn(OWN), root)).toBeLessThan(Config.LeashStuds + 0.1)
		expect(drawn(OWN):GetPivot().Position.X).toBeLessThan(root.Position.X - 1.5)
	end)

	it("moves as its creature once its meshes are there", function()
		harness.creatures = { meadow_common = FakeCreature }
		local _, root = enter(OWN, "meadow_common")
		start()
		play(0.5)
		local before = drawn(OWN):GetPivot().Position
		for _ = 1, 120 do
			root.Position += Vector3.new(16 / 60, 0, 0)
			harness.frame:Fire(1 / 60)
		end

		expect(ctx.BeastView.standingBox(drawn(OWN))).never.toBeNil()
		expect(drawn(OWN):GetPivot().Position.X).toBeGreaterThan(before.X + 20)
	end)
end)

describe("The companions of a client that shows less", function()
	it("are the own one and those near the camera, until it shows all again", function()
		local far = Vector3.new(0, 0, -(Config.LowReachStuds + Config.ReachMargin + 10))
		local own = enter(OWN, "meadow_common")
		enter(OTHER, "meadow_common", Vector3.new(6, 0, -10))
		enter(8000000003, "meadow_common", far)
		start()
		play(0.5)
		expect(find(8000000003)).never.toBeNil()

		ctx.CompanionView.setDetail("Low")
		play(0.5)
		expect(find(8000000003)).toBeNil()
		expect(find(OTHER)).never.toBeNil()

		ClientHarness.character(harness, OWN, harness.here + far)
		play(0.5)
		expect(own.Parent).never.toBeNil()
		expect(find(OWN)).never.toBeNil()

		ctx.CompanionView.setDetail("High")
		play(0.5)
		expect(find(8000000003)).never.toBeNil()
	end)
end)

describe("The drawing of a companion", function()
	it("moves its legs faster to keep up with them, and at their pace once it stands", function()
		harness.creatures = { meadow_common = FakeCreature }
		local _, root = enter(OWN, "meadow_common")
		start()
		local paces: { [Model]: number } = {}
		-- Reason: the interface of a peer is read-only; the spy goes in the module itself.
		local view = ctx.BeastView :: any
		view.paceDrawing = function(drawing: Model, pace: number)
			paces[drawing] = pace
		end
		play(0.5)
		for _ = 1, 60 do
			root.Position += Vector3.new(16 / 60, 0, 0)
			harness.frame:Fire(1 / 60)
		end
		expect(paces[drawn(OWN)]).toBeGreaterThan(1.5)

		play(2)
		expect(paces[drawn(OWN)]).toBe(1)
	end)

	it("is not moved again while it sits still", function()
		harness.creatures = { meadow_common = FakeCreature }
		enter(OWN, "meadow_common")
		start()
		play(5)
		local touch = assert(views():FindFirstChild("Touch"), "expected its box") :: BasePart
		touch.CFrame *= CFrame.new(0, 5, 0)
		local nudged = touch.CFrame
		play(1)

		expect(touch.CFrame).toBe(nudged)
	end)
end)

describe("Which companion is drawn", function()
	it("is another one when the server says so, and none without a key or a player", function()
		local player = enter(OWN, "meadow_common")
		start()
		local first = drawn(OWN)

		player:SetAttribute(NAMES.Key, "meadow_common:Golden")
		ClientHarness.check(harness)
		expect(drawn(OWN)).never.toBe(first)
		expect(drawn(OWN):FindFirstChild("MutationBand")).never.toBeNil()
		player:SetAttribute(NAMES.Key, nil)
		ClientHarness.check(harness)
		expect(find(OWN)).toBeNil()

		enter(OTHER, "meadow_common")
		ClientHarness.check(harness)
		expect(find(OTHER)).never.toBeNil()
		harness.players[OTHER] = nil
		ClientHarness.check(harness)
		expect(find(OTHER)).toBeNil()
	end)

	it("is not drawn for a key the game does not have", function()
		enter(OWN, "nobody:Shadow")
		start()

		expect(#views():GetChildren()).toBe(0)
	end)
end)

describe("When a companion goes", function()
	it("is while its player carries, and it comes back beside them", function()
		local player, root = enter(OWN, "meadow_common")
		start()

		player:SetAttribute(NAMES.Mood, "Away")
		ClientHarness.check(harness)
		expect(#views():GetChildren()).toBe(0)
		root.Position += Vector3.new(15, 0, 0)
		player:SetAttribute(NAMES.Mood, nil)
		ClientHarness.check(harness)

		expect(groundStuds(drawn(OWN), root)).toBeCloseTo(Config.FollowStuds, 1)
	end)

	it("is while the camera is close to its own player, and only that one", function()
		enter(OWN, "meadow_common", Vector3.new(0, 0, -3))
		enter(OTHER, "meadow_common", Vector3.new(0, 0, -3))
		start()

		expect(find(OWN)).toBeNil()
		expect(find(OTHER)).never.toBeNil()
	end)

	it("does not flicker with the camera at that distance", function()
		enter(OWN, "meadow_common", Vector3.new(0, 0, -Config.CloseStuds + 0.5))
		start()
		expect(find(OWN)).toBeNil()

		harness.here += Vector3.new(0, 0, 1)
		ClientHarness.check(harness)
		expect(find(OWN)).toBeNil()
		harness.here += Vector3.new(0, 0, Config.CloseMargin)
		ClientHarness.check(harness)
		expect(find(OWN)).never.toBeNil()
	end)
end)

describe("A companion nobody could see", function()
	it("is not drawn, too far from the camera", function()
		enter(OTHER, "meadow_common", Vector3.new(0, 0, -Config.ReachStuds - 1))
		start()
		expect(find(OTHER)).toBeNil()

		harness.here += Vector3.new(0, 0, -4)
		ClientHarness.check(harness)
		expect(find(OTHER)).never.toBeNil()
		-- At the edge it does not flicker.
		harness.here += Vector3.new(0, 0, 4)
		ClientHarness.check(harness)
		expect(find(OTHER)).never.toBeNil()
	end)

	it("is not drawn while its player has no character", function()
		enter(OWN, "meadow_common")
		start()

		harness.roots[OWN] = nil
		ClientHarness.check(harness)

		expect(find(OWN)).toBeNil()
	end)
end)

describe("What a companion feels", function()
	it("sleep, beside its player, while they train", function()
		harness.creatures = { meadow_common = FakeCreature }
		local player, root = enter(OWN, "meadow_common")
		start()
		player:SetAttribute(NAMES.Mood, "Asleep")
		ClientHarness.check(harness)
		play(3)

		local at = drawn(OWN):GetPivot().Position
		expect(math.abs(at.X - (root.Position.X + Config.BedStuds))).toBeLessThan(0.5)
		expect(math.abs(at.Z - root.Position.Z)).toBeLessThan(0.5)
	end)

	it("joy, for each delivery and not for the old ones", function()
		local player = enter(OWN, "meadow_common")
		player:SetAttribute(NAMES.Cheers, 4)
		start()
		play(0.5)
		local ground = drawn(OWN):GetPivot().Position.Y

		play(Config.JoySeconds / 2)
		expect(drawn(OWN):GetPivot().Position.Y).toBeCloseTo(ground, 2)
		player:SetAttribute(NAMES.Cheers, 5)
		ClientHarness.check(harness)
		local highest = 0
		for _ = 1, 60 do
			harness.frame:Fire(1 / 60)
			highest = math.max(highest, drawn(OWN):GetPivot().Position.Y)
		end

		expect(highest).toBeGreaterThan(ground + Config.JoyStuds * 0.8)
	end)
end)

describe("A delivery nobody saw", function()
	it("is not cheered later, when the cart is parked", function()
		local player = enter(OWN, "meadow_common")
		player:SetAttribute(NAMES.Mood, "Away")
		start()
		player:SetAttribute(NAMES.Cheers, 3)
		ClientHarness.check(harness)

		player:SetAttribute(NAMES.Mood, nil)
		ClientHarness.check(harness)
		local highest = 0
		for _ = 1, 60 do
			harness.frame:Fire(1 / 60)
			highest = math.max(highest, drawn(OWN):GetPivot().Position.Y)
		end

		expect(highest).toBeLessThan(Config.JoyStuds * 0.8)
	end)
end)

describe("A tap on a companion", function()
	it("has it jump, with a heart that goes away", function()
		enter(OWN, "meadow_common")
		start()
		play(3)
		local ground = drawn(OWN):GetPivot().Position.Y
		local touch = assert(views():FindFirstChild("Touch"), "expected a box to tap") :: BasePart
		expect(touch.CanQuery).toBe(true)
		expect(touch:FindFirstChildOfClass("ClickDetector")).never.toBeNil()

		ctx.CompanionView.pat(OWN)
		play(Config.JoySeconds / 2)
		expect(drawn(OWN):GetPivot().Position.Y).toBeGreaterThan(ground + 0.5)
		expect(views():FindFirstChild("Heart")).never.toBeNil()
		play(Config.Heart.Seconds + 1)

		expect(views():FindFirstChild("Heart")).toBeNil()
		expect(drawn(OWN):GetPivot().Position.Y).toBeCloseTo(ground, 2)
	end)

	it("does nothing on nobody", function()
		start()

		ctx.CompanionView.pat(OTHER)

		expect(#views():GetChildren()).toBe(0)
	end)
end)
