--!strict
-- Tests for BeastView: it draws the beasts the server tags in the world and knows which one the
-- local player can capture.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Where the local character stands and where the camera is, unless a test moves them: off the
-- map of WorldLayout, far from every plot and biome.
local HERE = Vector3.new(3000, 3, 3000)

local BeastView: ClientContext.BeastViewController
-- What the server put in the world, and where BeastView draws.
local serverRoot: Folder
local viewRoot: Folder
local frame: Packages.Signal<number>
local ownPosition: Vector3?
local cameraPosition: Vector3?
local made = 0

local function boot()
	local deps: ClientContext.ClientDeps = {
		net = {
			invokeAction = function(): unknown
				return nil
			end,
			onState = function()
				return function() end
			end,
			onNotice = function()
				return function() end
			end,
		},
		frame = frame,
		worldRoot = viewRoot,
		ownPosition = function()
			return ownPosition
		end,
		cameraPosition = function()
			return cameraPosition
		end,
	}
	Lifecycle.run({ BeastView }, deps)
end

-- A beast's model as the server builds it, `offset` studs from HERE. Without a body it is a
-- model whose parts have not streamed in yet.
local function beast(state: string, offset: Vector3, withBody: boolean?): Model
	made += 1
	local model = Instance.new("Model")
	model.Name = `test-beast-{made}`
	if withBody ~= false then
		local body = Instance.new("Part")
		body.Name = "Body"
		body.Anchored = true
		body.Position = HERE + offset
		body.Parent = model
		model.PrimaryPart = body
	end
	model:SetAttribute("BeastId", model.Name)
	model:SetAttribute("Species", "meadow_common")
	model:SetAttribute("State", state)
	CollectionService:AddTag(model, "Beast")
	model.Parent = serverRoot
	return model
end

-- Lets the deferred signals run and then one check of the view loop.
local function settle()
	task.wait()
	frame:Fire(BeastLook.ViewCheckSeconds)
end

local function drawingOf(model: Model): Instance?
	return viewRoot:FindFirstChild(model.Name, true)
end

beforeEach(function()
	jest.resetModules()
	BeastView = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.BeastView)
	serverRoot = Instance.new("Folder")
	serverRoot.Parent = Workspace
	viewRoot = Instance.new("Folder")
	viewRoot.Parent = Workspace
	frame = Signal.new()
	ownPosition, cameraPosition = HERE, HERE
	boot()
end)

afterEach(function()
	-- Destroying the models takes their tags out of CollectionService.
	serverRoot:Destroy()
	viewRoot:Destroy()
end)

describe("BeastView.nearestCapturable", function()
	it("nearestCapturable returns the closest Sleeping beast within 8 studs", function()
		beast("Sleeping", Vector3.new(6, 0, 0))
		local closest = beast("Sleeping", Vector3.new(0, 0, 3))
		beast("Sleeping", Vector3.new(-7, 0, 0))
		settle()

		expect(BeastView.nearestCapturable()).toBe(closest.Name)

		ownPosition = HERE + Vector3.new(0, 0, 40)
		expect(BeastView.nearestCapturable()).toBeNil()
	end)

	it("nearestCapturable ignores Carried and Penned beasts", function()
		beast("Carried", Vector3.new(1, 0, 0))
		beast("Penned", Vector3.new(0, 0, 2))
		local loose = beast("Loose", Vector3.new(5, 0, 0))
		settle()

		expect(BeastView.nearestCapturable()).toBe(loose.Name)
		expect(BeastView.stateOf(loose.Name)).toBe("Loose")
	end)
end)

describe("BeastView with streaming", function()
	it("survives a tagged model whose children have not streamed in yet", function()
		local model = beast("Sleeping", Vector3.zero, false)
		settle()

		expect(BeastView.nearestCapturable()).toBeNil()
		expect(drawingOf(model)).toBeNil()

		local body = Instance.new("Part")
		body.Name = "Body"
		body.Anchored = true
		body.Position = HERE + Vector3.new(2, 0, 0)
		body.Parent = model
		settle()

		expect(BeastView.nearestCapturable()).toBe(model.Name)
		expect(drawingOf(model)).never.toBeNil()
	end)

	it("knows nothing of a beast while the local character is missing", function()
		beast("Sleeping", Vector3.new(1, 0, 0))
		ownPosition = nil
		settle()

		expect(BeastView.nearestCapturable()).toBeNil()
	end)
end)

describe("BeastView drawing", function()
	it("draws blocks where the server's body is and hides that body locally", function()
		local model = beast("Sleeping", Vector3.new(20, 0, 0))
		settle()

		local drawing = drawingOf(model)
		assert(drawing and drawing:IsA("Model"), "expected a drawn model")
		local body = model:FindFirstChild("Body") :: BasePart
		expect(#drawing:GetChildren() >= #BeastLook.Blocks).toBe(true)
		expect((drawing:GetPivot().Position - body.Position).Magnitude < 0.01).toBe(true)
		expect(body.LocalTransparencyModifier).toBe(1)
	end)

	it("drops the drawing when the beast is carried or its tag goes", function()
		local carried = beast("Sleeping", Vector3.new(4, 0, 0))
		local untagged = beast("Sleeping", Vector3.new(-4, 0, 0))
		settle()

		carried:SetAttribute("State", "Carried")
		CollectionService:RemoveTag(untagged, "Beast")
		settle()

		expect(drawingOf(carried)).toBeNil()
		expect(drawingOf(untagged)).toBeNil()
	end)
end)

describe("BeastView letters", function()
	it("puts no Zzz over a sleeping beast", function()
		local model = beast("Sleeping", Vector3.new(5, 0, 0))
		settle()
		settle()

		local views = assert(viewRoot:FindFirstChild("BeastViews"), "no BeastViews folder")
		expect(views:FindFirstChild(model.Name)).never.toBeNil()
		expect(views:FindFirstChildWhichIsA("BillboardGui", true)).toBeNil()
	end)
end)

describe("BeastView.carried", function()
	it("lists the carried beasts with their carrier", function()
		local model = beast("Carried", Vector3.new(4, 0, 0))
		model:SetAttribute("Carrier", 8000000001)
		beast("Carried", Vector3.new(-4, 0, 0))
		settle()

		expect(BeastView.carried()).toEqual({ [model] = 8000000001 })
	end)
end)

describe("BeastView.sleepingNear", function()
	it("lists no beast when none sleeps within the radius", function()
		expect(BeastView.sleepingNear(TripConfig.CalmDistance)).toEqual({})
	end)

	it("sleepingNear lists the sleeping beasts within the radius with their species", function()
		local near = beast("Sleeping", Vector3.new(0, 0, 9))
		near:SetAttribute("Species", "meadow_rare")
		near:SetAttribute("Size", "Large")
		beast("Sleeping", Vector3.new(11, 0, 0))
		beast("Carried", Vector3.new(2, 0, 0))
		beast("Sleeping", Vector3.new(1, 0, 0), false)
		settle()

		ownPosition = HERE + Vector3.new(0, 0, 40)
		local body = near:FindFirstChild("Body") :: BasePart
		expect(BeastView.sleepingNear(10)).toEqual({
			{
				id = near.Name,
				species = "meadow_rare",
				size = "Large",
				position = body.Position,
				body = body,
				-- The tip of its horn, 3.2 studs over the middle of a normal one.
				top = expect.closeTo(4, 2),
			},
		})
	end)
end)

describe("BeastView.sleepingNear within a frame", function()
	it("looks the beasts up once, whatever the radius each asks for", function()
		beast("Sleeping", Vector3.new(0, 0, 9))
		beast("Sleeping", Vector3.new(0, 0, 30))
		settle()

		local close, all = BeastView.sleepingNear(10), BeastView.sleepingNear(100)
		expect(#close).toBe(1)
		expect(#all).toBe(2)
		expect(table.find(all, close[1])).never.toBeNil()
	end)

	it("forgets one as soon as somebody takes it, and sees one that comes", function()
		local taken = beast("Sleeping", Vector3.new(0, 0, 9))
		settle()
		expect(#BeastView.sleepingNear(100)).toBe(1)

		taken:SetAttribute("State", "Carried")
		task.wait()
		expect(BeastView.sleepingNear(100)).toEqual({})

		beast("Sleeping", Vector3.new(0, 0, 12))
		task.wait()
		expect(#BeastView.sleepingNear(100)).toBe(1)
	end)
end)
