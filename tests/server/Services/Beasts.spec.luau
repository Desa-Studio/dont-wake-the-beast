--!strict
-- Tests for Beasts: the beasts of the world, their place and where each is in its life.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local SPECIES = "meadow_common"

local h: ServerHarness.Harness?
local Beasts: Context.BeastsService
local root: Folder

-- Boots the services; `withRoot` gives Beasts a folder to put its models in.
local function boot(withRoot: boolean)
	local harness =
		ServerHarness.boot({ modules = { "PlayerSession", "Beasts" }, world = withRoot })
	h = harness
	Beasts, root = harness.ctx.Beasts, harness.root
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = nil
end)

afterEach(function()
	if h then
		ServerHarness.destroy(h)
	end
end)

describe("Beasts.spawn", function()
	it("spawn creates a Sleeping beast and get returns it", function()
		boot(false)

		local id = Beasts.spawn(SPECIES, Vector3.new(10, 1, -100))

		expect(Beasts.get(id)).toEqual({
			id = id,
			species = SPECIES,
			state = "Sleeping",
			position = Vector3.new(10, 1, -100),
		})
	end)

	it("gives every beast its own id", function()
		boot(false)

		local first = Beasts.spawn(SPECIES, Vector3.zero)
		local second = Beasts.spawn(SPECIES, Vector3.zero)

		expect(first).never.toBe(second)
	end)

	it("throws for a species that the catalog does not have", function()
		boot(false)

		expect(function()
			Beasts.spawn("unicorn", Vector3.zero)
		end).toThrow("species")
	end)
end)

describe("Beasts models", function()
	it("puts a tagged model in the world, with the beast's id, species and state", function()
		boot(true)

		local id = Beasts.spawn(SPECIES, Vector3.new(10, 1, -100))

		local found: Instance? = nil
		for _, item in root:GetDescendants() do
			if item:GetAttribute("BeastId") == id then
				found = item
			end
		end
		assert(found and found:IsA("Model"), "expected a model for the beast")
		expect(CollectionService:HasTag(found, "Beast")).toBe(true)
		expect(found:GetAttribute("Species")).toBe(SPECIES)
		expect(found:GetAttribute("State")).toBe("Sleeping")
		expect(found:GetPivot().Position).toEqual(Vector3.new(10, 1, -100))
	end)

	it("hands out a copy: writing on it changes nothing", function()
		boot(false)
		local id = Beasts.spawn(SPECIES, Vector3.zero)
		local record = Beasts.get(id)
		assert(record, "expected the beast")
		-- Reason: the test writes through the read-only type on purpose.
		local writable = record :: any
		writable.state = "Gone"

		local again = Beasts.get(id)
		expect(again and again.state).toBe("Sleeping")
	end)
end)

describe("Beasts.apply", function()
	it("apply refuses a transition BeastFsm does not allow and changes nothing", function()
		boot(false)
		local id = Beasts.spawn(SPECIES, Vector3.zero)

		expect(Beasts.apply(id, "Delivered")).toBe(false)
		expect(Beasts.apply("no-such-beast", "Captured")).toBe(false)

		local record = Beasts.get(id)
		expect(record and record.state).toBe("Sleeping")
	end)

	it("moves the beast along a transition that BeastFsm allows, model included", function()
		boot(true)
		local id = Beasts.spawn(SPECIES, Vector3.zero)
		local model = root:FindFirstChild(id, true)
		assert(model, "expected a model for the beast")

		expect(Beasts.apply(id, "Captured")).toBe(true)

		local record = Beasts.get(id)
		expect(record and record.state).toBe("Carried")
		expect(model:GetAttribute("State")).toBe("Carried")
	end)

	it("puts the model back in the world when the beast is loose again", function()
		boot(true)
		local id = Beasts.spawn(SPECIES, Vector3.zero)
		local model = root:FindFirstChild(id, true)
		assert(model and model:IsA("Model"), "expected a model for the beast")
		Beasts.apply(id, "Captured")

		Beasts.moveTo(id, Vector3.new(7, 1, -80))
		expect(Beasts.apply(id, "Escaped")).toBe(true)

		expect(model.Parent).never.toBeNil()
		expect(model:GetAttribute("State")).toBe("Loose")
		expect(model:GetPivot().Position).toEqual(Vector3.new(7, 1, -80))
		local record = Beasts.get(id)
		expect(record and record.position).toEqual(Vector3.new(7, 1, -80))
	end)
end)

describe("Beasts penned", function()
	it("takes the model out of the world when the beast is penned", function()
		boot(true)
		local id = Beasts.spawn(SPECIES, Vector3.zero)
		local model = root:FindFirstChild(id, true)
		assert(model, "expected a model for the beast")
		Beasts.apply(id, "Captured")

		Beasts.apply(id, "Delivered")

		expect(model.Parent).toBeNil()
	end)
end)

-- The stand-in body of the beast of `id`, as the server built it.
local function bodyOf(id: string): BasePart
	local model = root:FindFirstChild(id, true)
	local body = model and model:FindFirstChild("Body")
	assert(body and body:IsA("BasePart"), "expected the body of the beast")
	return body
end

describe("Beasts carried", function()
	it("keeps a carried beast in the world with its Carrier, out of everyone's way", function()
		boot(true)
		local id = Beasts.spawn(SPECIES, Vector3.zero)
		local model = root:FindFirstChild(id, true)
		assert(model, "expected a model for the beast")
		Beasts.apply(id, "Captured")

		Beasts.setCarrier(id, 8000000001)

		local body = bodyOf(id)
		expect(model.Parent).never.toBeNil()
		expect(model:GetAttribute("Carrier")).toBe(8000000001)
		local record = Beasts.get(id)
		expect(record and record.carrier).toBe(8000000001)
		expect(body.CanCollide or body.CanTouch or body.CanQuery).toBe(false)
	end)

	it("clears the Carrier and restores the body when the beast is back on the ground", function()
		boot(true)
		local id = Beasts.spawn(SPECIES, Vector3.zero)
		local model = root:FindFirstChild(id, true)
		assert(model, "expected a model for the beast")
		Beasts.apply(id, "Captured")
		Beasts.setCarrier(id, 8000000001)

		Beasts.apply(id, "Escaped")

		local body = bodyOf(id)
		expect(model:GetAttribute("Carrier")).toBeNil()
		local record = Beasts.get(id)
		expect(record and record.carrier).toBeNil()
		expect(body.CanCollide and body.CanTouch and body.CanQuery).toBe(true)
	end)

	it("clears the Carrier when the beast goes into a pen", function()
		boot(true)
		local id = Beasts.spawn(SPECIES, Vector3.zero)
		local model = root:FindFirstChild(id, true)
		assert(model, "expected a model for the beast")
		Beasts.apply(id, "Captured")
		Beasts.setCarrier(id, 8000000001)

		Beasts.apply(id, "Delivered")

		expect(model:GetAttribute("Carrier")).toBeNil()
		local record = Beasts.get(id)
		expect(record and record.carrier).toBeNil()
	end)
end)

describe("Beasts carried streaming", function()
	it(
		"keeps a carried beast streamed to every client, and lets it stream again once down",
		function()
			boot(true)
			local id = Beasts.spawn(SPECIES, Vector3.zero)
			local model = root:FindFirstChild(id, true)
			assert(model and model:IsA("Model"), "expected a model for the beast")

			Beasts.apply(id, "Captured")
			expect(model.ModelStreamingMode).toBe(Enum.ModelStreamingMode.Persistent)

			Beasts.apply(id, "Escaped")
			expect(model.ModelStreamingMode).toBe(Enum.ModelStreamingMode.Default)
		end
	)
end)

describe("Beasts at start", function()
	it("puts six sleeping beasts of the sprint's species in Meadow", function()
		boot(false)

		local all = Beasts.all()

		expect(#all).toBe(6)
		for _, record in all do
			expect(record.species).toBe(SPECIES)
			expect(record.state).toBe("Sleeping")
			-- Meadow starts where the plaza ends and runs towards the smaller z.
			expect(record.position.Z < -WorldConfig.PlazaDepth).toBe(true)
			expect(record.position.Z > -(WorldConfig.PlazaDepth + WorldConfig.MeadowLength)).toBe(
				true
			)
			expect(math.abs(record.position.X) < WorldLayout.biome("Meadow").width / 2).toBe(true)
		end
	end)
end)

describe("Beasts before anyone notices or loses them", function()
	it("has no notice for a sleeping beast and cannot release one that does not exist", function()
		boot(false)
		local id = Beasts.spawn(SPECIES, Vector3.new(0, 3, -200))

		expect(Beasts.noticedUntil(id, 8000000001)).toBeNil()
		expect(Beasts.release("beast-unknown", Vector3.new(0, 3, -200), nil, false)).toBe(false)
	end)
end)
