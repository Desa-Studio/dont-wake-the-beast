--!strict
-- Tests for WonderControls: what the client knows of the rare beasts and of the star, and what of it is
-- news (spec 007, J4). Moments tells the same to who only wants to hear it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Wonders = require(ReplicatedStorage.Shared.Config.Wonders)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Wonder = require(ReplicatedStorage.Shared.Types.Wonder)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
-- What each signal told, in order.
local told: { string }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	told = {}
	local moments = ctx.Moments
	moments.WonderAppeared:Connect(function(view: Wonder.WonderView)
		table.insert(told, `appeared {view.id} {view.kind}`)
	end)
	moments.StarCalled:Connect(function(view: Wonder.StarView)
		table.insert(told, `called {view.biome}`)
	end)
	moments.StarFell:Connect(function(view: Wonder.StarView)
		table.insert(told, `fell {view.id} {view.kind}`)
	end)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function send(values: { [string]: unknown }, cleared: { string }?)
	local listener = assert(harness.stateListener, "expected ClientState to listen")
	listener({ values = values, cleared = cleared or {} })
end

local function wonder(id: string, kind: string, at: number): { [string]: unknown }
	return {
		id = id,
		species = "swamp_common",
		kind = kind,
		biome = "Swamp",
		x = 10,
		z = -300,
		at = at,
		fell = false,
	}
end

local function star(at: number, kind: string?, id: string?): { [string]: unknown }
	return {
		id = id or "beast-7",
		species = "swamp_common",
		biome = "Swamp",
		x = 10,
		z = -300,
		at = at,
		kind = kind,
	}
end

describe("WonderControls", function()
	it("tells once of each rare beast that comes", function()
		local now = harness.clock:now()
		send({ wonders = { wonder("a", "Shadow", now) } })
		send({ wonders = { wonder("a", "Shadow", now), wonder("b", "Crystal", now) } })

		expect(told).toEqual({ "appeared a Shadow", "appeared b Crystal" })
		expect(#ctx.WonderControls.all()).toBe(2)
	end)

	it("knows one that was there before the player, and it is no news", function()
		local old = harness.clock:now() - Wonders.FreshSeconds - 1
		send({ wonders = { wonder("a", "Shadow", old) } })

		expect(told).toEqual({})
		expect(ctx.WonderControls.all()[1].id).toBe("a")
	end)

	it("forgets one that is not there any more", function()
		send({ wonders = { wonder("a", "Shadow", harness.clock:now()) } })
		send({ wonders = {} })
		expect(ctx.WonderControls.all()).toEqual({})
	end)

	it("keeps out what is not a rare beast", function()
		local now = harness.clock:now()
		local bad = wonder("b", "Shadow", now)
		bad.x = "10"
		send({ wonders = { bad, wonder("c", "Rainbow", now), 7, wonder("a", "Crystal", now) } })
		expect(#ctx.WonderControls.all()).toBe(1)

		send({ wonders = "nonsense" })
		expect(ctx.WonderControls.all()).toEqual({})
	end)
end)

describe("WonderControls star", function()
	it("tells that it was called and that it fell, once each", function()
		local at = harness.clock:now() + 10
		send({ star = star(at) })
		-- It turned to another beast.
		send({ star = star(at, nil, "beast-9") })
		expect((ctx.WonderControls.star() :: Wonder.StarView).id).toBe("beast-9")
		harness.clock:advance(10)
		send({ star = star(at, "Crystal", "beast-9") })
		send({ star = star(at, "Crystal", "beast-9") })
		send({}, { "star" })

		expect(told).toEqual({ "called Swamp", "fell beast-9 Crystal" })
		expect(ctx.WonderControls.star()).toBeNil()
	end)

	it("tells of the next one too", function()
		local at = harness.clock:now() + 10
		send({ star = star(at) })
		send({}, { "star" })
		send({ star = star(at + 600) })
		expect(told).toEqual({ "called Swamp", "called Swamp" })
	end)

	it("keeps out what is not a star", function()
		send({ star = { biome = "Swamp" } })
		expect(ctx.WonderControls.star()).toBeNil()
		expect(told).toEqual({})
	end)
end)
