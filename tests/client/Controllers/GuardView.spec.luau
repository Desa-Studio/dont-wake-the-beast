--!strict
-- Tests for GuardView: each client draws the mother that runs after who took her beast, bigger than it,
-- and who she runs after feels her steps and the dark behind them; nobody else does (spec 009, L).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local GuardLook = require(ReplicatedStorage.Shared.Config.GuardLook)
local Guards = require(ReplicatedStorage.Shared.Config.Guards)
local World = require(ReplicatedStorage.Shared.Config.World)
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

local function wait(seconds: number)
	for _ = 1, math.round(seconds * 60) do
		harness.frame:Fire(1 / 60)
	end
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

	it("never covers who she catches", function()
		local _, body = guard(20, harness.userId, "Run")
		chase(body, 20, 1)
		local made = assert(drawing(), "expected a drawing")
		local gap = (made:GetPivot().Position - harness.here) * Vector3.new(1, 0, 1)
		expect(gap.Magnitude > 3).toBe(true)
	end)

	it("lets who she sits behind see through her", function()
		-- The camera is where they were; she sits between.
		harness.roots[harness.userId].Position = harness.here + Vector3.new(0, 0, 24)
		guard(-12, harness.userId, "Sit")
		local made = assert(drawing(), "expected a drawing")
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

-- The faces she was asked to have, in order, once each.
local function faces(): () -> { string }
	local asked = jest.spyOn(ctx.BeastView, "faceDrawing")
	return function(): { string }
		local names: { string } = {}
		for _, call in asked.mock.calls do
			if names[#names] ~= call[2] then
				table.insert(names, call[2])
			end
		end
		return names
	end
end

describe("GuardView waking her up", function()
	it("has her open an eye, stand up furious and calm down at the end", function()
		local asked = faces()
		local model = guard(20, harness.userId, "Rise")
		wait(Guards.LeastRiseSeconds)
		model:SetAttribute("State", "Run")
		wait(0.1)
		expect(asked()).toEqual({ "Peek", "Furious" })
		model:SetAttribute("State", "Leave")
		wait(0.1)
		expect(asked()).toEqual({ "Peek", "Furious", "Plain" })
	end)
end)

describe("GuardView looking back", function()
	it(
		"shows her to who she runs after, and gives the camera back in less than a second",
		function()
			guard(20, harness.userId, "Rise")
			wait(1.5)

			local most, seen = 0, harness.glances
			for _, glance in seen do
				most = math.max(most, glance.share)
			end
			expect(most).toBe(1)
			expect(#seen > 30 and #seen < 60).toBe(true)
			expect(harness.isGlancing).toBe(false)
			-- She got up on the side of -Z.
			expect(seen[1].at.LookVector.Z < -0.8).toBe(true)
		end
	)

	it("gives the camera back when she goes, or runs, in the middle of it", function()
		local model = guard(20, harness.userId, "Rise")
		wait(0.4)
		expect(harness.isGlancing).toBe(true)
		model:Destroy()
		task.wait()
		expect(harness.isGlancing).toBe(false)

		local other = guard(20, harness.userId, "Rise")
		wait(0.4)
		other:SetAttribute("State", "Run")
		wait(0.05)
		expect(harness.isGlancing).toBe(false)
	end)

	it("moves the camera of nobody else, nor of who wants less motion", function()
		guard(20, OTHER, "Rise")
		wait(1)
		expect(#harness.glances).toBe(0)

		jest.spyOn(require(ReplicatedStorage.Shared.Infra.CameraShot), "isStill")
			.mockReturnValue(true)
		guard(20, harness.userId, "Rise")
		wait(1)
		expect(#harness.glances).toBe(0)
	end)
end)

-- Where `made` is from the player, on the ground.
local function gap(made: Model): Vector3
	return (made:GetPivot().Position - harness.here) * Vector3.new(1, 0, 1)
end

describe("GuardView as she gets near", function()
	it("has her come up beside who she runs after, not hidden behind them", function()
		local _, body = guard(40, harness.userId, "Run")
		local made = assert(drawing(), "expected a drawing")
		chase(body, 1, 0.5)
		expect(math.abs(gap(made).X) < 1).toBe(true)

		chase(body, 8, 4)
		expect(math.abs(gap(made).X) > GuardLook.Aside.Room).toBe(true)
		expect(gap(made).Z < 0).toBe(true)
	end)

	it("comes out on the other side of what is solid", function()
		-- A rock of the map on the side she would come out, with the player next to it.
		local biome, rock = Instance.new("Model"), Instance.new("Part")
		rock.Name, rock.Anchored = "Rock", true
		rock.Size = Vector3.new(80, 6, 80)
		biome.Name = "Meadow"
		rock.Parent, biome.Parent = biome, harness.serverRoot
		CollectionService:AddTag(biome, "Biome")
		local _, body = guard(40, harness.userId, "Run")
		local made = assert(drawing(), "expected a drawing")
		local side = if harness.here.X > 0 then -1 else 1
		rock.Position = harness.here + Vector3.new(side * 46, 0, 0)
		body.Position = harness.here - Vector3.new(0, 0, 12)
		chase(body, 0, 1.5)
		expect(gap(made).X * side < -GuardLook.Aside.Room).toBe(true)
	end)

	it("keeps to her side when they turn round and pass her", function()
		local _, body = guard(12, harness.userId, "Run")
		local made = assert(drawing(), "expected a drawing")
		chase(body, 0, 1.5)
		local before = gap(made).X
		body.Position += Vector3.new(0, 0, 24)
		chase(body, 0, 1)
		expect(math.abs(before) > 3 and math.sign(gap(made).X) == math.sign(before)).toBe(true)
	end)
end)

describe("GuardView beside who she runs after", function()
	it("keeps up with who runs fast", function()
		local _, body = guard(10, harness.userId, "Run")
		local made = assert(drawing(), "expected a drawing")
		chase(body, 0, 1.5)
		local still = gap(made).Z
		local prey = harness.roots[harness.userId]
		local from = prey.Position
		for _ = 1, 60 do
			prey.Position += Vector3.new(0, 0, 0.8)
			body.Position += Vector3.new(0, 0, 0.8)
			ClientHarness.advance(harness, 1 / 60)
		end
		local run = gap(made).Z - (prey.Position - from).Z
		expect(math.abs(run - still) < 1).toBe(true)
	end)
end)

describe("GuardView among what is solid", function()
	-- Puts something solid of `size` in the biome, at `off` from the player.
	local function rockAt(off: Vector3, size: Vector3): Model
		local biome, rock = Instance.new("Model"), Instance.new("Part")
		rock.Name, rock.Anchored, rock.Size = "Rock", true, size
		rock.Position = harness.here + off
		rock.Parent, biome.Parent = biome, harness.serverRoot
		CollectionService:AddTag(biome, "Biome")
		return biome
	end

	it("never goes through them as the rock beside them ends", function()
		local rock = rockAt(Vector3.zero, Vector3.new(80, 6, 80))
		local _, body = guard(7, harness.userId, "Run")
		local made = assert(drawing(), "expected a drawing")
		chase(body, 0, 1.5)
		expect(math.abs(gap(made).X) < 0.5).toBe(true)
		rock:Destroy()
		for _ = 1, 90 do
			ClientHarness.advance(harness, 1 / 60)
			local at = gap(made)
			expect(math.abs(at.X) > 2.5 or math.abs(at.Z) > 5.5).toBe(true)
		end
		expect(math.abs(gap(made).X) > GuardLook.Aside.Room).toBe(true)
	end)

	it("stays inside the walls of the map", function()
		local edge = World.StageWidth / 2
		local prey = harness.roots[harness.userId]
		local _, body = guard(12, harness.userId, "Run")
		local made = assert(drawing(), "expected a drawing")
		-- She comes out towards the middle, and then they cross to the other edge.
		prey.Position = Vector3.new(-10, 3, -200)
		body.Position = Vector3.new(-10, 3, -212)
		chase(body, 0, 1.5)
		for x = -10, edge - 5, 2 do
			prey.Position = Vector3.new(x, 3, -200)
			body.Position = Vector3.new(x, 3, -212)
			ClientHarness.advance(harness, 1 / 30)
		end
		chase(body, 0, 1)
		expect(made:GetPivot().Position.X < edge - 2).toBe(true)
	end)
end)

describe("GuardView when she stops being beside them", function()
	it("is not carried along when they appear somewhere else", function()
		local _, body = guard(12, harness.userId, "Run")
		local made = assert(drawing(), "expected a drawing")
		chase(body, 0, 1.5)
		local before = made:GetPivot().Position
		harness.roots[harness.userId].Position += Vector3.new(0, 0, 300)
		ClientHarness.advance(harness, 1 / 60)
		expect((made:GetPivot().Position - before).Magnitude < 100).toBe(true)
	end)

	it("sits still where she was", function()
		local model, body = guard(12, harness.userId, "Run")
		local made = assert(drawing(), "expected a drawing")
		chase(body, 0, 1.5)
		model:SetAttribute("State", "Sit")
		local before = made:GetPivot().Position * Vector3.new(1, 0, 1)
		harness.roots[harness.userId].Position += Vector3.new(0, 0, 2)
		chase(body, 0, 1)
		local moved = made:GetPivot().Position * Vector3.new(1, 0, 1) - before
		expect(moved.Magnitude < 0.5).toBe(true)
	end)
end)

describe("GuardView before she gets there", function()
	it("has her shadow reach them first", function()
		local _, body = guard(GuardLook.Shadow.Full, harness.userId, "Run")
		chase(body, 0.5, 1)
		local views = assert(harness.viewRoot:FindFirstChild("GuardViews"))
		local shadow = views:FindFirstChild("GuardShadow") :: Part
		local seen = shadow.CFrame:PointToObjectSpace(harness.here * Vector3.new(1, 0, 1))
		expect(math.abs(seen.Z) < shadow.Size.Z / 2).toBe(true)
		expect(math.abs(seen.X) < shadow.Size.X / 2).toBe(true)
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
