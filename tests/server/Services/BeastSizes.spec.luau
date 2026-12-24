--!strict
-- Tests for the size of the beasts of the world (decision D96): a beast is born with it, shows it on
-- a body that stands on the ground, weighs by it and keeps it wherever it goes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local COMMON, RARE = "meadow_common", "meadow_rare"
-- Where the players stand, far from every plot and from the beasts of Meadow's spots.
local SPOT = Vector3.new(60, 3, -200)
local A, B = 8000000001, 8000000002
-- A seed that gives the world beasts of the three sizes and one with a mutation.
local SEED = 3
-- How many Legendaries a test looks at: with the chances of the others, some would not be normal.
local LEGENDARIES = 40

local h: ServerHarness.Harness
-- Required again after each reset of the modules, so a spy reaches the copy the services use.
local SizeRules: typeof(require(ReplicatedStorage.Shared.Rules.SizeRules))

local function boot(seed: number?)
	jest.resetModules()
	SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
	h = ServerHarness.boot({ world = true, seed = seed })
end

beforeEach(function()
	boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function modelOf(beastId: string): Model
	local model = h.root:FindFirstChild(beastId, true)
	assert(model and model:IsA("Model"), "expected the beast's model")
	return model
end

local function bodyOf(beastId: string): BasePart
	return assert(modelOf(beastId).PrimaryPart, "expected the body of the beast")
end

-- How high the feet of `beastId` are.
local function feetOf(beastId: string): number
	local body = bodyOf(beastId)
	return body.Position.Y - body.Size.Y / 2
end

-- The size of the record and of the model of `beastId`.
local function sizesOf(beastId: string): { unknown }
	local record = assert(h.ctx.Beasts.get(beastId), "expected the beast")
	return { record.size, modelOf(beastId):GetAttribute("Size") }
end

-- The player `userId` enters at SPOT; the beast `beastId` ends in their arms after `seconds`.
local function take(session: Session, beastId: string, seconds: number)
	local args = { beastId = beastId }
	assert(ServerHarness.act(h, session, "CaptureStart", args).ok, "expected a capture")
	h.clock:advance(seconds)
	assert(ServerHarness.act(h, session, "CaptureFinish", args).ok, "expected a capture")
end

-- What `read` says of every beast of the world, in the order they were made; "none" for nil.
local function everyBeast(read: (record: Beast.Record) -> unknown): { unknown }
	local list = {}
	for index, record in h.ctx.Beasts.all() do
		local value = read(record)
		list[index] = if value == nil then "none" else value
	end
	return list
end

local function sizeOf(record: Beast.Record): unknown
	return record.size
end

describe("Beast sizes on the model", function()
	it("shows the size on the model", function()
		local large = h.ctx.Beasts.spawn(COMMON, SPOT, nil, "Large")
		local small = h.ctx.Beasts.spawn(COMMON, SPOT, "Golden", "Small")
		local normal = h.ctx.Beasts.spawn(COMMON, SPOT)

		expect(sizesOf(large)).toEqual({ "Large", "Large" })
		expect(sizesOf(small)).toEqual({ "Small", "Small" })
		expect(sizesOf(normal)).toEqual({ nil, nil } :: { unknown })
		expect(bodyOf(normal).Size).toEqual(Vector3.new(3, 2, 4))
		expect(bodyOf(large).Size).toEqual(Vector3.new(3.75, 2.5, 5))
		expect((bodyOf(small).Size - Vector3.new(2.4, 1.6, 3.2)).Magnitude < 1e-4).toBe(true)
	end)

	it("has the size as soon as it is made, and never changes it", function()
		local id = h.ctx.Beasts.spawn(COMMON, SPOT, nil, "Large")
		-- Read before any yield: a client gets the model as it is at the end of this frame.
		expect(modelOf(id):GetAttribute("Size")).toBe("Large")
		local changed = false
		modelOf(id):GetAttributeChangedSignal("Size"):Connect(function()
			changed = true
		end)
		h.ctx.Beasts.apply(id, "Captured")
		h.ctx.Beasts.release(id, SPOT, A)
		task.wait()

		expect(changed).toBe(false)
	end)

	it("stands every size on the ground", function()
		for _, record in h.ctx.Beasts.all() do
			expect(math.abs(feetOf(record.id)) < 1e-4).toBe(true)
		end
		for _, size in Beast.Sizes do
			local id = h.ctx.Beasts.spawn(COMMON, SPOT, nil, size)
			h.ctx.Beasts.moveTo(id, SPOT)
			expect(math.abs(feetOf(id)) < 1e-4).toBe(true)

			h.ctx.Beasts.apply(id, "Captured")
			h.ctx.Beasts.release(id, SPOT, A)
			expect(math.abs(feetOf(id)) < 1e-4).toBe(true)
		end
	end)
end)

describe("Beast sizes on a trip", function()
	it("keeps the size through capture, escape and recapture", function()
		local first, a = ServerHarness.enter(h, A, SPOT)
		local id = h.ctx.Beasts.spawn(COMMON, SPOT + Vector3.new(0, 0, 2), nil, "Large")
		take(a, id, TripConfig.CaptureHoldSeconds)
		expect(sizesOf(id)).toEqual({ "Large", "Large" })

		ServerHarness.die(h, first)
		expect(sizesOf(id)).toEqual({ "Large", "Large" })

		local _, b = ServerHarness.enter(h, B, SPOT + Vector3.new(4, 0, 0))
		take(b, id, TripConfig.LooseHoldSeconds)
		expect(sizesOf(id)).toEqual({ "Large", "Large" })
		expect(h.ctx.Trip.loadOf(b).weight).toBe(SizeRules.weight(COMMON, "Large"))
	end)

	it("slows the carrier by the weight of the size", function()
		for index, case in
			{
				{ weight = 28, size = "Small" :: Beast.Size? },
				{ weight = 35, size = nil :: Beast.Size? },
				{ weight = 43.75, size = "Large" :: Beast.Size? },
			}
		do
			local at = SPOT + Vector3.new(20 * index, 0, 0)
			local player, session = ServerHarness.enter(h, A + index, at)
			local id = h.ctx.Beasts.spawn(RARE, at + Vector3.new(0, 0, 2), nil, case.size)
			take(session, id, TripConfig.CaptureHoldSeconds)
			ServerHarness.run(h, 0.2)

			expect(h.ctx.Trip.loadOf(session).weight).toBe(case.weight)
			local character = assert(player.Character, "expected a character")
			local humanoid = assert(character:FindFirstChildOfClass("Humanoid"), "a Humanoid")
			local pace = { speed = 0, weight = case.weight, sprinting = false, restless = false }
			local speed = MovementConfig.BaseWalkSpeed * MovementRules.walkFactor(pace)
			expect(humanoid.WalkSpeed).toBeCloseTo(speed, 3)
		end
	end)
end)

describe("Beast sizes in the population", function()
	it("rolls the sizes of the world from the seed of the server", function()
		ServerHarness.destroy(h)
		boot(SEED)
		local first = everyBeast(sizeOf)
		ServerHarness.destroy(h)
		boot(SEED)

		expect(everyBeast(sizeOf)).toEqual(first)
		for _, size in { "Small", "Large", "none" } do
			expect(table.find(first, size)).never.toBeNil()
		end
	end)

	it("does not change what mutation each beast rolls", function()
		ServerHarness.destroy(h)
		boot(SEED)
		-- What the generator of the server gives when nothing but mutations comes out of it.
		local rng, expected, mutated = Random.new(SEED), {}, 0
		-- The server may have started after a Golden Moon.
		local factor = h.ctx.Night.mutationFactor()
		for index in h.ctx.Beasts.all() do
			expected[index] = SpawnRules.rollMutation(rng, factor) or "none"
			mutated += if expected[index] == "none" then 0 else 1
		end

		expect(everyBeast(function(record: Beast.Record): unknown
			return record.mutation
		end)).toEqual(expected)
		-- With none, a world that rolls no mutation at all would pass.
		expect(mutated > 0).toBe(true)
	end)
end)

describe("Beast sizes of the beasts that come later", function()
	it("rolls a size for the beast that refills a spot", function()
		jest.spyOn(SizeRules, "sizeFor").mockReturnValue("Large")
		local taken = h.ctx.Beasts.all()[1]
		h.ctx.Beasts.apply(taken.id, "Captured")
		local before = #h.ctx.Beasts.all()
		ServerHarness.step(h, TripConfig.RespawnSeconds + 0.5)

		local all = h.ctx.Beasts.all()
		expect(#all).toBe(before + 1)
		expect(all[#all].size).toBe("Large")
	end)

	it("never spawns a large Legendary", function()
		for _ = 1, LEGENDARIES do
			local id = assert(h.ctx.Legendary.spawnNow(), "expected a Legendary")
			expect(sizesOf(id)).toEqual({ nil, nil } :: { unknown })
		end
	end)
end)
