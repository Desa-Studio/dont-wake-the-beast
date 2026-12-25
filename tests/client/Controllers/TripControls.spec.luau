--!strict
-- Tests for TripControls: what the trip HUD reads and asks for.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Two other players, each carrying a beast.
local NEAR = 8000000002
local FAR = 8000000003
-- One bar as the server sends it in the trip state.
local BAR =
	table.freeze({ id = "beast-1", species = "meadow_common", value = 100, at = 1000, rate = 2 })

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	-- The controllers keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Delivers a state message with `values` to the client, the way the server's state sync does.
local function pushState(target: ClientHarness.Harness, values: { [string]: unknown })
	local listener = assert(target.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = {} })
end

-- A beast that the player `userId` carries, standing `offset` studs from the local character.
local function carrierAt(target: ClientHarness.Harness, userId: number, offset: Vector3): Model
	local model = ClientHarness.beast(target, "Carried", offset)
	model:SetAttribute("Carrier", userId)
	ClientHarness.character(target, userId, target.here + offset)
	return model
end

-- The arguments of the last request named `name`, or nil when there was none.
local function sentArgs(target: ClientHarness.Harness, name: string): Context.ActionArgs?
	local found: Context.ActionArgs? = nil
	for _, sent in target.sent do
		found = if sent.name == name then sent.args else found
	end
	return found
end

describe("TripControls before the server says anything", function()
	it("carries nothing, has no Calm going, does not sprint and helps nobody", function()
		local TripControls = ctx.TripControls

		expect(TripControls.cargo()).toEqual({})
		expect(TripControls.calmCharges()).toBe(0)
		expect(TripControls.calm()).toBeNil()
		expect(TripControls.sprinting()).toBe(false)
		expect(TripControls.helpTarget()).toBeNil()
	end)
end)

describe("TripControls state", function()
	it("reads the carried beasts' bars from the trip state", function()
		pushState(harness, { trip = { BAR }, calmCharges = 2, calm = { endsAt = 1002 } })

		expect(ctx.TripControls.cargo()).toEqual({ BAR })
		expect(ctx.TripControls.calmCharges()).toBe(2)
		expect(ctx.TripControls.calm()).toEqual({ endsAt = 1002 })
	end)

	it("ignores a trip state that is not a list of bars", function()
		pushState(harness, { trip = { BAR } })

		pushState(harness, { trip = { { id = "beast-2", value = "full" } } })
		pushState(harness, { trip = "beast-3", calmCharges = "two", calm = { endsAt = "soon" } })

		expect(ctx.TripControls.cargo()).toEqual({ BAR })
		expect(ctx.TripControls.calmCharges()).toBe(0)
		expect(ctx.TripControls.calm()).toBeNil()
	end)

	it("ignores a trip state with a number that is not finite", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		pushState(harness, { trip = { BAR } })

		for _, field in { "value", "at", "rate" } do
			for _, broken in { 0 / 0, math.huge, -math.huge } do
				-- Reason: a copy of the bar, written field by field to break one of them.
				local bar: { [string]: unknown } = table.clone(BAR) :: any
				bar[field] = broken
				pushState(harness, { trip = { bar } })
			end
		end

		expect(ctx.TripControls.cargo()).toEqual({ BAR })
		expect(#warn.mock.calls).toBe(9)
	end)
end)

describe("TripControls and the other players", function()
	it("reads who helps the player, and that nobody does any more", function()
		local heard = 0
		ctx.TripControls.HelperChanged:Connect(function()
			heard += 1
		end)
		pushState(harness, { helper = { name = "Kid2", endsAt = 1002 } })
		expect(ctx.TripControls.helper()).toEqual({ name = "Kid2", endsAt = 1002 })
		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		listener({ values = {}, cleared = { "helper" } })
		expect({ heard, ctx.TripControls.helper() == nil }).toEqual({ 2, true })
	end)

	it("may help with a charge, or once the help that takes none is back", function()
		local now = harness.clock:now()
		pushState(harness, { calmCharges = 0, freeHelp = now + 10 })
		expect({ ctx.TripControls.canHelp(), ctx.TripControls.freeHelpIn() }).toEqual({ false, 10 })
		pushState(harness, { calmCharges = 1 })
		expect(ctx.TripControls.canHelp()).toBe(true)
		pushState(harness, { calmCharges = 0 })
		harness.clock:advance(10)
		expect({ ctx.TripControls.canHelp(), ctx.TripControls.freeHelpIn() }).toEqual({ true, 0 })
	end)

	it("helpTarget is the nearest other carrier within 8 studs, and nil beyond", function()
		carrierAt(harness, ctx.deps.userId or 0, Vector3.new(1, 0, 0))
		carrierAt(harness, FAR, Vector3.new(6, 0, 0))
		carrierAt(harness, NEAR, Vector3.new(0, 0, 4))
		ClientHarness.check(harness)
		expect(ctx.TripControls.helpTarget()).toBe(NEAR)
		-- One the player may help goes before a nearer one they have to wait for.
		local at = harness.clock:now() + 28
		pushState(harness, { helpPauses = { { userId = NEAR, at = at } } })
		ClientHarness.check(harness)
		expect(ctx.TripControls.helpTarget()).toBe(FAR)
		local both = { { userId = NEAR, at = at }, { userId = FAR, at = at } }
		pushState(harness, { helpPauses = both })
		ClientHarness.check(harness)
		expect(ctx.TripControls.helpTarget()).toBe(NEAR)

		harness.ownPosition = harness.here - Vector3.new(0, 0, 9)
		ClientHarness.check(harness)
		expect(ctx.TripControls.helpTarget()).toBeNil()
	end)
end)

describe("TripControls intents", function()
	it("sends SprintSet on when Sprint begins and off when it ends", function()
		ctx.Input.ActionBegan:Fire("Sprint")
		expect(sentArgs(harness, "SprintSet")).toEqual({ on = true })
		expect(ctx.TripControls.sprinting()).toBe(true)

		ctx.Input.ActionEnded:Fire("Sprint")
		expect(sentArgs(harness, "SprintSet")).toEqual({ on = false })
		expect(ctx.TripControls.sprinting()).toBe(false)
	end)

	it("lets go of Sprint when the character dies", function()
		ctx.Input.ActionBegan:Fire("Sprint")

		harness.ownPosition = nil
		ClientHarness.check(harness)

		expect(sentArgs(harness, "SprintSet")).toEqual({ on = false })
		expect(ctx.TripControls.sprinting()).toBe(false)
	end)
end)

describe("TripControls Calm", function()
	it("Calm with cargo sends CalmStart with no target", function()
		pushState(harness, { trip = { BAR }, calmCharges = 2 })
		carrierAt(harness, NEAR, Vector3.new(0, 0, 4))
		ClientHarness.check(harness)

		ctx.Input.ActionBegan:Fire("Calm")

		expect(sentArgs(harness, "CalmStart")).toEqual({})
	end)

	it("Calm without cargo next to a carrying player sends CalmStart for that player", function()
		pushState(harness, { calmCharges = 2 })
		carrierAt(harness, NEAR, Vector3.new(0, 0, 4))
		ClientHarness.check(harness)

		ctx.Input.ActionBegan:Fire("Calm")

		expect(sentArgs(harness, "CalmStart")).toEqual({ targetUserId = NEAR })
	end)

	it("Calm with no charges left asks for nothing", function()
		pushState(harness, { trip = { BAR }, calmCharges = 0 })

		ctx.Input.ActionBegan:Fire("Calm")

		expect(ClientHarness.sentNames(harness)).toEqual({})
	end)

	it(
		"Calm while a Calm is in progress asks for nothing: it goes on, of theirs or of another",
		function()
			pushState(harness, { trip = { BAR }, calmCharges = 1, calm = { endsAt = 1002 } })
			ctx.Input.ActionBegan:Fire("Calm")
			pushState(harness, { trip = {}, calm = { endsAt = 1002, targetUserId = 8000000002 } })
			ctx.Input.ActionBegan:Fire("Calm")

			expect(ClientHarness.sentNames(harness)).toEqual({})
		end
	)
end)

describe("TripControls when a Calm cannot be", function()
	it("tells why the server refused a Calm, and nothing when it took it", function()
		local codes: { string } = {}
		ctx.TripControls.CalmRefused:Connect(function(code: string)
			table.insert(codes, code)
		end)
		pushState(harness, { trip = { BAR }, calmCharges = 1 })
		ctx.Input.ActionBegan:Fire("Calm")
		expect(codes).toEqual({})

		harness.answers.CalmStart = function()
			return { ok = false, code = "nothing_to_calm" }
		end
		ctx.Input.ActionBegan:Fire("Calm")

		expect(codes).toEqual({ "nothing_to_calm" })
	end)

	it("tells who has something to calm and no charges, and nobody else", function()
		local codes: { string } = {}
		ctx.TripControls.CalmRefused:Connect(function(code: string)
			table.insert(codes, code)
		end)
		ctx.Input.ActionBegan:Fire("Calm")
		expect(codes).toEqual({})

		pushState(harness, { trip = { BAR }, calmCharges = 0 })
		ctx.Input.ActionBegan:Fire("Calm")

		expect(codes).toEqual({ "no_charges" })
	end)

	it("asks for no Calm in the escape window, when the server takes none", function()
		local escape = { openedAt = 1000, endsAt = 1005, requested = false }
		pushState(harness, { trip = { BAR }, calmCharges = 1, escape = escape })

		ctx.Input.ActionBegan:Fire("Calm")

		expect(ClientHarness.sentNames(harness)).toEqual({})
	end)
end)
