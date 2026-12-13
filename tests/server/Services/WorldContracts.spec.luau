--!strict
-- Tests for the contracts of the sprint 5 services (R001-T059): Biomes, Carts, WildBeasts and
-- Legendary boot after Rebirth, and the small real pieces other tasks need before their owner:
-- Biomes.isOpen/open, Rebirth.grant, World.isInOwnPlot, Beasts.setSlot, Hazards.bump and
-- Movement.Teleported. What each new service does is tested by the tasks that fill them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local FakeTrip = require(ReplicatedStorage.Tests.fakes.FakeTrip)
local HarnessModules = require(ReplicatedStorage.Tests.server.HarnessModules)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER_ID = 5901
local OTHER_ID = 5902
local SPAWN = Vector3.new(0, 3, 0)
-- Long enough for PlayerStateSync to send again to the same player.
local SEND_SECONDS = 0.1

local h: ServerHarness.Harness?

-- Boots fresh modules with `options`, kept for afterEach to take down.
local function boot(options: ServerHarness.Options?): ServerHarness.Harness
	jest.resetModules()
	local harness = ServerHarness.boot(options)
	h = harness
	return harness
end

afterEach(function()
	if h then
		ServerHarness.destroy(h)
		h = nil
	end
end)

describe("Biomes", function()
	it("opens Meadow to everyone and Swamp only to whoever has it in the profile", function()
		local harness = boot()
		local owner, bought = PenSteps.seeded(harness, USER_ID, { biomes = { "Swamp" } })
		local _, fresh = PenSteps.seeded(harness, OTHER_ID, {})
		local biomes = harness.ctx.Biomes

		expect(biomes.isOpen(bought, "Meadow")).toBe(true)
		expect(biomes.isOpen(bought, "Swamp")).toBe(true)
		expect(biomes.isOpen(fresh, "Meadow")).toBe(true)
		expect(biomes.isOpen(fresh, "Swamp")).toBe(false)
		expect(biomes.ownedOf(bought)).toEqual({ "Meadow", "Swamp" })
		expect(ServerHarness.lastState(harness, owner, "biomes")).toEqual({ "Meadow", "Swamp" })
	end)

	it("opens nothing while the profile is not loaded", function()
		local harness = boot()
		local player = harness.players:join(USER_ID)
		local session = assert(harness.ctx.PlayerSession.get(player), "expected a session")

		expect(harness.ctx.Biomes.isOpen(session, "Meadow")).toBe(false)
		expect(harness.ctx.Biomes.open(session, "Swamp")).toBe(false)
	end)

	it("opens nothing that is not in Config.Biomes", function()
		local harness = boot()
		local player, session = PenSteps.seeded(harness, USER_ID, {})
		local opened = 0
		harness.ctx.Biomes.BiomeOpened:Connect(function()
			opened += 1
		end)
		local saves = assert(harness.store:active(PenSteps.keyOf(USER_ID))).saves

		-- Canyon stays out of Config.Biomes until R001-T066.
		expect(harness.ctx.Biomes.open(session, "Canyon")).toBe(false)
		expect(harness.ctx.Biomes.open(session, "Meadow")).toBe(false)
		PenSteps.flush(harness)
		expect(ServerHarness.lastState(harness, player, "biomes")).toEqual({ "Meadow" })
		expect(opened).toBe(0)
		expect(assert(harness.store:active(PenSteps.keyOf(USER_ID))).saves).toBe(saves)
	end)
end)

describe("Rebirth.grant", function()
	it("grants a rebirth that charges and resets nothing but the Calm charges", function()
		local harness = boot()
		local player, session = PenSteps.seeded(harness, USER_ID, { coins = 500, speed = 100 })
		local heard: { number } = {}
		harness.ctx.Rebirth.Rebirthed:Connect(function(_, rebirths: number)
			table.insert(heard, rebirths)
		end)

		harness.ctx.Rebirth.grant(session)
		ServerHarness.step(harness, SEND_SECONDS)
		expect(harness.ctx.Rebirth.rebirthsOf(session)).toBe(1)
		expect(harness.ctx.Wallet.balanceOf(session)).toBe(500)
		expect(harness.ctx.Treadmill.speedOf(session)).toBe(100)
		expect(ServerHarness.lastState(harness, player, "carts")).toBe(0)

		harness.ctx.Rebirth.grant(session)
		ServerHarness.step(harness, SEND_SECONDS)
		expect(harness.ctx.Rebirth.rebirthsOf(session)).toBe(2)
		expect(ServerHarness.lastState(harness, player, "rebirths")).toBe(2)
		expect(ServerHarness.lastState(harness, player, "carts")).toBe(1)
		expect(heard).toEqual({ 1, 2 })
	end)
end)

describe("World.isInOwnPlot", function()
	it("knows whether a position is inside the own plot", function()
		local harness = boot()
		local _, session = ServerHarness.enter(harness, USER_ID, SPAWN)

		expect(harness.ctx.World.plotOf(session)).toBe(1)
		expect(harness.ctx.World.isInOwnPlot(session, Vector3.new(-161, 3, 25))).toBe(true)
		expect(harness.ctx.World.isInOwnPlot(session, Vector3.new(-115, 3, 25))).toBe(false)
	end)
end)

describe("Beasts.setSlot", function()
	it("writes the cart slot of a carried beast and clears it when it leaves the arms", function()
		local harness = boot({ world = true })
		local beasts = harness.ctx.Beasts
		local id = beasts.spawn("meadow_common", Vector3.new(0, 3, -100))
		local model = assert(harness.root:FindFirstChild(id, true), "expected the beast's model")

		beasts.setSlot(id, 2)
		expect(model:GetAttribute("CartSlot")).toBeNil()
		expect(beasts.apply(id, "Captured")).toBe(true)
		beasts.setSlot(id, 2)
		expect(model:GetAttribute("CartSlot")).toBe(2)
		beasts.setSlot(id, nil)
		expect(model:GetAttribute("CartSlot")).toBeNil()
		beasts.setSlot(id, 1)
		expect(beasts.release(id, Vector3.new(0, 3, -90), nil, false)).toBe(true)
		expect(model:GetAttribute("CartSlot")).toBeNil()
	end)
end)

describe("Hazards.bump and Movement.Teleported", function()
	it("fires Bumped for a bump only while the player carries", function()
		local trip = FakeTrip.new()
		-- Hazards reads what the player carries from Trip; the fake says it.
		local harness = boot({
			modules = {
				"PlayerSession",
				"NetRouter",
				"PlayerStateSync",
				"Persistence",
				"Movement",
				"World",
				"Hazards",
				trip,
			},
		})
		local _, session = ServerHarness.enter(harness, USER_ID, SPAWN)
		local heard: { string } = {}
		harness.ctx.Hazards.Bumped:Connect(function(_, hazard: string)
			table.insert(heard, hazard)
		end)

		harness.ctx.Hazards.bump(session, "ram")
		trip.setLoad(session, { weight = 8, restless = false })
		harness.ctx.Hazards.bump(session, "rock")

		expect(heard).toEqual({ "rock" })
		expect(harness.ctx.Hazards.inMud(session)).toBe(false)
	end)

	it("fires Teleported after a teleport", function()
		local harness = boot()
		local _, session = ServerHarness.enter(harness, USER_ID, SPAWN)
		local heard: { Context.Session } = {}
		local where: Vector3? = nil
		harness.ctx.Movement.Teleported:Connect(function(moved: Context.Session)
			table.insert(heard, moved)
			where = harness.ctx.Movement.positionOf(moved)
		end)

		harness.ctx.Movement.teleport(session, CFrame.new(10, 3, -40))

		expect(#heard).toBe(1)
		expect(heard[1]).toBe(session)
		expect(where).toEqual(Vector3.new(10, 3, -40))
	end)
end)

describe("Sprint 5 services", function()
	it("boots twenty modules with the four new ones as fillers", function()
		local modules = HarnessModules.withDevTools()
		local harness = boot({ modules = modules, devTools = true })
		local _, session = ServerHarness.enter(harness, USER_ID, SPAWN)
		local names = {}
		for name in harness.ctx :: any do
			if name ~= "deps" then
				table.insert(names, name)
			end
		end

		expect(#names).toBe(20)
		expect(harness.ctx.WildBeasts.name).toBe("WildBeasts")
		expect(harness.ctx.Carts.slotsOf(session)).toBe(1)
		expect(harness.ctx.Carts.viewOf(session)).toBeNil()
		expect(harness.ctx.Carts.isOut(session)).toBe(false)
		expect(harness.ctx.Carts.repair(session)).toBe(false)
		expect(harness.ctx.Legendary.current()).toBeNil()
		expect(harness.ctx.Legendary.spawnNow()).toBeNil()
	end)
end)
