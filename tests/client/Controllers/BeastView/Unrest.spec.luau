--!strict
-- Tests for Unrest: a carried beast lets see how near it is to waking up, in the arms and in a cart, and one
-- that heard the player sprint looks at them for as long as it knows about them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local FakeSleeper = require(ReplicatedStorage.Tests.fakes.FakeSleeper)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local OTHER = 8000000002

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.creatures = { meadow_uncommon = FakeSleeper, meadow_legendary = FakeSleeper }
	ctx = ClientHarness.boot(harness)
	task.wait()
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function drawingOf(model: Model): Model
	return assert(harness.viewRoot:FindFirstChild(model.Name, true), "it is not drawn") :: Model
end

-- A beast of `species` in the arms of `carrier`.
local function carried(species: string, carrier: number): Model
	local model = ClientHarness.beast(harness, "Carried", Vector3.new(40, 0, 0))
	model:SetAttribute("Species", species)
	model:SetAttribute("Carrier", carrier)
	ClientHarness.character(harness, carrier, harness.here)
	ClientHarness.check(harness)
	return model
end

-- Has the server say that the bar of `model`, the player's own, stands at `value`.
local function setBar(model: Model, value: number)
	local listener = assert(harness.stateListener, "ClientState is not listening")
	local bar = {
		id = model.Name,
		species = model:GetAttribute("Species"),
		value = value,
		at = harness.clock:now(),
		rate = 0,
	}
	listener({ values = { trip = { bar } }, cleared = {} })
end

-- How much `drawing` turns at most in three seconds, in degrees, from how it was held.
local function shakeOf(drawing: Model): number
	harness.frame:Fire(1 / 60)
	local before, most = drawing:GetPivot().Rotation, 0
	for _ = 1, 180 do
		harness.frame:Fire(1 / 60)
		local _, angle = before:ToObjectSpace(drawing:GetPivot().Rotation):ToAxisAngle()
		most = math.max(most, math.deg(math.abs(angle)))
	end
	return most
end

local function eyeOf(drawing: Model): BasePart?
	local eye = drawing:FindFirstChild("OpenEye")
	return if eye and eye:IsA("BasePart") and eye.Transparency < 1 then eye else nil
end

describe("Unrest of a beast the player carries", function()
	for _, species in { "meadow_common", "meadow_uncommon" } do
		it(`has a {species} say the same as its bar`, function()
			local model = carried(species, harness.userId)
			local drawing = drawingOf(model)

			setBar(model, 80)
			expect(shakeOf(drawing)).toBeLessThan(0.5)
			expect(eyeOf(drawing)).toBeNil()

			setBar(model, 45)
			expect(shakeOf(drawing)).toBeGreaterThan(2)
			expect(eyeOf(drawing)).toBeNil()

			setBar(model, 20)
			shakeOf(drawing)
			local half = assert(eyeOf(drawing), "expected an eye").Size.Y

			setBar(model, 5)
			expect(shakeOf(drawing)).toBeGreaterThan(9)
			expect(assert(eyeOf(drawing), "expected an eye").Size.Y).toBeGreaterThan(half * 1.5)

			setBar(model, 60)
			harness.frame:Fire(1 / 60)
			expect(eyeOf(drawing)).toBeNil()
		end)
	end
end)

describe("Unrest of an ear", function()
	it("moves an ear of one that has them", function()
		local model = carried("meadow_common", harness.userId)
		local drawing = drawingOf(model)
		local ear = drawing:FindFirstChild("LeftEar") :: BasePart
		local rest, most = drawing:GetPivot():ToObjectSpace(ear.CFrame), 0
		setBar(model, 45)
		for _ = 1, 180 do
			harness.frame:Fire(1 / 60)
			local now = drawing:GetPivot():ToObjectSpace(ear.CFrame)
			local _, angle = rest:ToObjectSpace(now):ToAxisAngle()
			most = math.max(most, math.deg(math.abs(angle)))
		end
		expect(most).toBeGreaterThan(20)

		setBar(model, 90)
		harness.frame:Fire(1 / 60)
		expect(drawing:GetPivot():ToObjectSpace(ear.CFrame):FuzzyEq(rest, 1e-2)).toBe(true)
	end)

	it("moves the tip with the ear", function()
		local model = carried("volcano_common", harness.userId)
		local drawing = drawingOf(model)
		local ear = drawing:FindFirstChild("LeftEar") :: BasePart
		local tip = drawing:FindFirstChild("LeftEarTip") :: BasePart
		local before = ear.CFrame:ToObjectSpace(tip.CFrame)
		setBar(model, 45)

		for _ = 1, 60 do
			harness.frame:Fire(1 / 60)
			expect(ear.CFrame:ToObjectSpace(tip.CFrame):FuzzyEq(before, 1e-2)).toBe(true)
		end
	end)
end)

describe("Unrest of the beast of another player", function()
	it("shows the mood the server tells", function()
		local model = carried("meadow_uncommon", OTHER)
		local drawing = drawingOf(model)
		expect(shakeOf(drawing)).toBeLessThan(0.5)

		model:SetAttribute("Mood", "Restless")
		task.wait()
		expect(shakeOf(drawing)).toBeGreaterThan(2)
		expect(eyeOf(drawing)).never.toBeNil()
	end)
end)

describe("Unrest of a beast that is up in a cart", function()
	it("has nothing left to tell when it is a creature", function()
		local model = carried("meadow_uncommon", OTHER)
		local drawing = drawingOf(model)
		model:SetAttribute("CartSlot", 1)
		model:SetAttribute("Mood", "Awake")
		task.wait()

		expect(shakeOf(drawing)).toBeLessThan(0.5)
		expect(eyeOf(drawing)).toBeNil()
	end)
end)

local function rest(seconds: number)
	for _ = 1, math.round(seconds * 60) do
		harness.frame:Fire(1 / 60)
	end
end

-- Has the player sprint where they are.
local function run()
	local root = ClientHarness.character(harness, harness.userId, harness.here)
	root.AssemblyLinearVelocity = Vector3.new(0, 0, 22)
	ctx.Input.ActionBegan:Fire("Sprint")
	ClientHarness.check(harness)
	rest(0.7)
end

-- A sleeping beast `studs` to the side of the player, who sprints by.
local function heard(species: string, studs: number): (Model, Model)
	local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(studs, 0, 0))
	model:SetAttribute("Species", species)
	ClientHarness.check(harness)
	run()
	return model, drawingOf(model)
end

describe("Unrest of a beast that heard the player", function()
	for _, species in { "meadow_common", "meadow_uncommon" } do
		it(`has a {species} open an eye and turn to them, until it forgets`, function()
			expect(ctx.TripControls.sprinting()).toBe(false)
			local model, drawing = heard(species, 8)
			expect(eyeOf(drawing)).never.toBeNil()
			local head = drawing:FindFirstChild("Head") :: BasePart
			local body = assert(model.PrimaryPart, "it has no body")
			local shown = if species == "meadow_common" then head.CFrame else drawing:GetPivot()
			-- The player is on its left, along -X.
			expect(shown.LookVector.X).toBeLessThan(-0.15)

			ctx.Input.ActionEnded:Fire("Sprint")
			harness.clock:advance(TripConfig.NoticeSeconds + 1)
			for _ = 1, 60 do
				harness.frame:Fire(1 / 60)
			end
			expect(eyeOf(drawing)).toBeNil()
			expect(drawing:GetPivot():FuzzyEq(body.CFrame, 1e-2)).toBe(true)
		end)
	end
end)

describe("Unrest of a beast that heard them before", function()
	it("opens the same eye again, and not one more", function()
		local _, drawing = heard("meadow_common", 8)
		ctx.Input.ActionEnded:Fire("Sprint")
		harness.clock:advance(TripConfig.NoticeSeconds + 1)
		rest(1)
		ctx.Input.ActionBegan:Fire("Sprint")
		rest(1)

		expect(eyeOf(drawing)).never.toBeNil()
		local eyes = 0
		for _, part in drawing:GetChildren() do
			eyes += if part.Name == "OpenEye" then 1 else 0
		end
		expect(eyes).toBe(1)
	end)

	it("goes back to sleep when the player it heard dies", function()
		local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(8, 0, 0))
		ClientHarness.check(harness)
		local drawing = drawingOf(model)
		local head = drawing:FindFirstChild("Head") :: BasePart
		local before = head.CFrame
		run()
		expect(eyeOf(drawing)).never.toBeNil()

		harness.ownPosition = nil
		rest(2)

		expect(eyeOf(drawing)).toBeNil()
		expect(head.CFrame:FuzzyEq(before, 1e-2)).toBe(true)
	end)
end)

describe("Unrest of a beast that is born as the player runs by", function()
	it("leaves it on the ground once it has grown", function()
		run()
		local model =
			ClientHarness.beast(harness, "Gone", Vector3.new(8, 0, 0), harness.clock:now())
		model:SetAttribute("Species", "meadow_uncommon")
		model:SetAttribute("State", "Sleeping")
		task.wait()
		local drawing = drawingOf(model)
		expect(drawing:GetScale() < 1).toBe(true)
		-- The next check of who hears the player comes while it still grows.
		harness.frame:Fire(0.05)
		harness.frame:Fire(BeastLook.ViewCheckSeconds)
		rest(1.5)

		local body = assert(model.PrimaryPart, "it has no body")
		expect(drawing:GetPivot().Position.Y).toBeCloseTo(body.Position.Y, 3)
		-- It heard them all the same.
		expect(ctx.BeastView.hasHeard(body)).toBe(true)
	end)
end)

describe("Unrest of a beast by who holds Sprint and stands", function()
	it("hears them, as the server says: it would not let them take it", function()
		local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(5, 0, 0))
		model:SetAttribute("Species", "meadow_common")
		ClientHarness.check(harness)
		ClientHarness.character(harness, harness.userId, harness.here)
		ctx.Input.ActionBegan:Fire("Sprint")
		rest(0.5)
		local body = assert(model.PrimaryPart, "it has no body")
		expect(ctx.BeastView.hasHeard(body)).toBe(true)
	end)
end)

describe("Unrest of a beast too far to hear", function()
	it("lets it sleep", function()
		local _, drawing = heard("meadow_common", TripConfig.NoticeDistance + 3)
		expect(eyeOf(drawing)).toBeNil()
	end)
end)

describe("Unrest of a sleeping colossus", function()
	it("turns to the player where it lies, as big as it is", function()
		local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(8, 0, 0))
		model:SetAttribute("Species", "meadow_legendary")
		model.Parent = nil
		task.wait()
		model.Parent = harness.serverRoot
		ClientHarness.check(harness)
		local drawing = drawingOf(model)
		local before, scale = drawing:GetPivot(), drawing:GetScale()
		expect(scale).toBeGreaterThan(1)
		run()

		local now = drawing:GetPivot()
		expect(eyeOf(drawing)).never.toBeNil()
		expect((now.Position - before.Position).Magnitude).toBeLessThan(1e-3)
		expect(now.LookVector.X).toBeLessThan(-0.15)
		expect(drawing:GetScale()).toBe(scale)
	end)

	it("struggles while it shrinks into the arms, and ends as big as it is held", function()
		local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(4, 0, 0))
		model:SetAttribute("Species", "meadow_legendary")
		model.Parent = nil
		task.wait()
		model.Parent = harness.serverRoot
		ClientHarness.check(harness)
		ClientHarness.character(harness, harness.userId, harness.here)
		model:SetAttribute("Carrier", harness.userId)
		model:SetAttribute("State", "Carried")
		setBar(model, 5)
		ClientHarness.check(harness)

		local drawing = drawingOf(model)
		local first = drawing:GetScale()
		expect(shakeOf(drawing)).toBeGreaterThan(9)
		expect(drawing:GetScale()).toBeLessThan(first)
		expect(eyeOf(drawing)).never.toBeNil()
	end)
end)
