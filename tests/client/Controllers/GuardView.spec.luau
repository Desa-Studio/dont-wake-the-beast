--!strict
-- Tests for GuardView: each client draws the mother that runs after who took her beast, bigger than it,
-- and who she runs after feels her steps and the dark behind them; nobody else does (spec 009, L).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local GuardLook = require(ReplicatedStorage.Shared.Config.GuardLook)
local Guards = require(ReplicatedStorage.Shared.Config.Guards)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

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
	ctx = ClientHarness.boot(harness)
	ClientHarness.character(harness, harness.userId, harness.here)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- A guard as Services/Guards builds it, `behind` studs from the local player, after `prey`.
local function guard(behind: number, prey: number, state: string): (Model, Part)
	local model, body = Instance.new("Model"), Instance.new("Part")
	body.Anchored = true
	body.Position = harness.here - Vector3.new(0, 0, behind)
	body.Parent = model
	model.PrimaryPart = body
	model:SetAttribute("Species", "meadow_rare")
	model:SetAttribute("Prey", prey)
	model:SetAttribute("State", state)
	CollectionService:AddTag(model, "Guard")
	model.Parent = harness.serverRoot
	task.wait()
	return model, body
end

local function drawing(): Model?
	local views = harness.viewRoot:FindFirstChild("GuardViews")
	local found = views and views:FindFirstChildOfClass("Model")
	return found
end

-- Moves `body` `speed` studs per second towards +Z for `seconds`, and returns the steps that were told.
local function chase(body: Part, speed: number, seconds: number): { number }
	local steps: { number } = {}
	local told = ctx.GuardView.Stepped:Connect(function(close: number)
		table.insert(steps, close)
	end)
	for _ = 1, math.round(seconds * 30) do
		body.Position += Vector3.new(0, 0, speed / 30)
		ClientHarness.advance(harness, 1 / 30)
	end
	told:Disconnect()
	return steps
end

describe("GuardView", function()
	it("draws her bigger than her beast, going where the server has her", function()
		local _, body = guard(40, harness.userId, "Run")
		local made = assert(drawing(), "expected a drawing")
		expect(made:GetScale() >= GuardLook.LeastTimes).toBe(true)

		chase(body, 15, 1)

		local at = made:GetPivot()
		expect(math.abs(at.Position.Z - body.Position.Z) < 3).toBe(true)
		expect(at.LookVector.Z > 0.9).toBe(true)
	end)

	it("never covers who she catches, and lets them see through her", function()
		local _, body = guard(20, harness.userId, "Run")
		chase(body, 20, 1)
		local made = assert(drawing(), "expected a drawing")
		local gap = (made:GetPivot().Position - harness.here) * Vector3.new(1, 0, 1)
		expect(gap.Magnitude > 3).toBe(true)

		-- The camera behind her, looking at the player.
		harness.ownPosition = harness.here
		local prey = harness.roots[harness.userId]
		prey.Position = harness.here + Vector3.new(0, 0, 14)
		body.Position = harness.here + Vector3.new(0, 0, 7)
		for _ = 1, 30 do
			ClientHarness.advance(harness, 1 / 30)
		end
		local part = assert(made.PrimaryPart, "expected its body")
		expect(part.LocalTransparencyModifier).toBeCloseTo(GuardLook.Between, 2)
	end)

	it("takes the drawing away with her", function()
		local model = guard(40, harness.userId, "Run")
		model:Destroy()
		task.wait()
		expect(drawing()).toBeNil()
	end)
end)

describe("GuardView of who she runs after", function()
	it("tells her steps to who she runs after, closer and closer", function()
		local _, body = guard(40, harness.userId, "Run")

		local steps = chase(body, 15, 2)

		expect(#steps >= 3).toBe(true)
		expect(steps[#steps] > steps[1]).toBe(true)
		expect(ctx.GuardView.behind() > 0.5).toBe(true)
	end)

	it("tells nothing to the others", function()
		local _, body = guard(40, OTHER, "Run")

		expect(chase(body, 15, 2)).toEqual({})
		expect(ctx.GuardView.behind()).toBe(0)
	end)

	it("is no danger any more once she goes back to sleep", function()
		local model = guard(Guards.ReachStuds, harness.userId, "Run")
		ClientHarness.advance(harness, 1 / 30)
		expect(ctx.GuardView.behind() > 0.9).toBe(true)

		model:SetAttribute("State", "Leave")
		ClientHarness.advance(harness, 1 / 30)

		expect(ctx.GuardView.behind()).toBe(0)
	end)
end)

-- Two frames: the screen reads in one what the view worked out in the one before.
local function play()
	for _ = 1, 2 do
		ClientHarness.advance(harness, 1 / 30)
	end
end

describe("GuardBehind", function()
	it("darkens the foot of the screen the closer she is, and clears it after", function()
		local stage = Stage.mount()
		local Client = StarterPlayer.StarterPlayerScripts.Client
		local screen = require(Client.UI.Hud.GuardBehind).build(stage, ctx)
		local band = screen.instance :: Frame
		play()
		expect(band.Visible).toBe(false)

		local model, body = guard(30, harness.userId, "Run")
		play()
		local far = band.BackgroundTransparency
		expect(band.Visible).toBe(true)
		chase(body, 20, 1)
		expect(band.BackgroundTransparency < far).toBe(true)

		model:SetAttribute("State", "Leave")
		play()
		expect(band.Visible).toBe(false)
		screen.destroy()
		stage:Destroy()
	end)
end)
