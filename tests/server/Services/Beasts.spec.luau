--!strict
-- Tests for Beasts: the beasts of the world, their place and where each is in its life.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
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

	it("keeps the mutation it is given in the beast's record, and rolls none itself", function()
		boot(false)

		local golden = Beasts.spawn(SPECIES, Vector3.zero, "Golden")
		local plain = Beasts.spawn(SPECIES, Vector3.zero)

		expect(assert(Beasts.get(golden)).mutation).toBe("Golden")
		expect(assert(Beasts.get(plain)).mutation).toBeNil()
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

	it("says on the model when the beast was born, in the time everybody shares", function()
		boot(true)
		local harness = assert(h, "expected the services")
		harness.clock:advance(40)
		local id = Beasts.spawn(SPECIES, Vector3.zero)
		local model = assert(root:FindFirstChild(id, true), "expected a model for the beast")
		expect(model:GetAttribute("BornAt")).toBe((harness.ctx.deps.serverTime :: any)())

		local bornAt = model:GetAttribute("BornAt")
		harness.clock:advance(40)
		Beasts.moveTo(id, Vector3.new(5, 0, 0))
		expect(model:GetAttribute("BornAt")).toBe(bornAt)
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

describe("Beasts bodies", function()
	it("is solid while it sleeps, but in the group that carts go through", function()
		boot(true)
		local body = bodyOf(Beasts.spawn(SPECIES, Vector3.zero))
		ServerHarness.run(assert(h, "expected the services"), 4)

		expect(body.CanCollide).toBe(true)
		expect(body.CollisionGroup).toBe(WorldConfig.BeastGroup)
	end)

	it("stops being solid once somebody takes it", function()
		boot(true)
		local id = Beasts.spawn(SPECIES, Vector3.zero)
		ServerHarness.run(assert(h, "expected the services"), 4)
		expect(bodyOf(id).CanCollide).toBe(true)

		Beasts.apply(id, "Captured")

		expect(bodyOf(id).CanCollide).toBe(false)
	end)
end)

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

	it("clears the Carrier of a loose beast, which blocks nobody", function()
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
		expect({ body.CanCollide, body.CanTouch, body.CanQuery }).toEqual({ false, true, true })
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
	it("streams a sleeping beast and keeps a carried one streamed to every client", function()
		boot(true)
		local id = Beasts.spawn(SPECIES, Vector3.zero)
		local model = root:FindFirstChild(id, true)
		assert(model and model:IsA("Model"), "expected a model for the beast")
		expect(model.ModelStreamingMode).toBe(Enum.ModelStreamingMode.Default)

		Beasts.apply(id, "Captured")
		expect(model.ModelStreamingMode).toBe(Enum.ModelStreamingMode.Persistent)
	end)
end)

describe("Beasts before anyone notices or loses them", function()
	it("has no notice for a sleeping beast and cannot release one that does not exist", function()
		boot(false)
		local id = Beasts.spawn(SPECIES, Vector3.new(0, 3, -200))

		expect(Beasts.noticedUntil(id, 8000000001)).toBeNil()
		expect(Beasts.release("beast-unknown", Vector3.new(0, 3, -200))).toBe(false)
	end)
end)

describe("Beasts.mutate", function()
	it("gives a sleeping beast a mutation, on its model too", function()
		boot(true)
		local id = Beasts.spawn(SPECIES, Vector3.new(10, 1, -100))

		expect(Beasts.mutate(id, "Crystal")).toBe(true)

		expect(assert(Beasts.get(id)).mutation).toBe("Crystal")
		local model = assert(root:FindFirstChild(id, true), "expected its model")
		expect(model:GetAttribute("Mutation")).toBe("Crystal")
	end)

	it("changes no beast that has one, that does not sleep or that does not exist", function()
		boot(false)
		local golden = Beasts.spawn(SPECIES, Vector3.zero, "Golden")
		local carried = Beasts.spawn(SPECIES, Vector3.zero)
		Beasts.apply(carried, "Captured")

		expect(Beasts.mutate(golden, "Shadow")).toBe(false)
		expect(Beasts.mutate(carried, "Shadow")).toBe(false)
		expect(Beasts.mutate("nobody", "Shadow")).toBe(false)
		expect(assert(Beasts.get(golden)).mutation).toBe("Golden")
		expect(assert(Beasts.get(carried)).mutation).toBeNil()
	end)

	it("takes the one of a beast that sleeps away, and of no other", function()
		boot(false)
		local golden = Beasts.spawn(SPECIES, Vector3.zero, "Golden")
		local carried = Beasts.spawn(SPECIES, Vector3.zero, "Golden")
		Beasts.apply(carried, "Captured")
		expect({ Beasts.mutate(golden, nil), Beasts.mutate(carried, nil) }).toEqual({ true, false })
		expect(assert(Beasts.get(golden)).mutation).toBeNil()
		expect(assert(Beasts.get(carried)).mutation).toBe("Golden")
	end)
end)

describe("Beasts that come and go", function()
	it("tells of each one that comes to sleep and of each one that stops", function()
		boot(false)
		local born: { string }, ended: { string } = {}, {}
		Beasts.Born:Connect(function(record: Beast.Record)
			table.insert(born, `{record.id} {record.mutation}`)
		end)
		Beasts.SleepEnded:Connect(function(id: string)
			table.insert(ended, id)
		end)

		local caught = Beasts.spawn(SPECIES, Vector3.zero, "Shadow")
		local gone = Beasts.spawn(SPECIES, Vector3.zero)
		expect(born).toEqual({ `{caught} Shadow`, `{gone} nil` })

		Beasts.apply(caught, "Captured")
		Beasts.apply(gone, "Vanished")
		-- What happens to it later is not about its sleep.
		Beasts.apply(caught, "Escaped")
		expect(ended).toEqual({ caught, gone })
	end)
end)
