--!strict
-- Tests for the gates of the biomes (D78): Biomes.open, the collision group of each character
-- by the biomes its player has open, the collision matrix of characters, carts and gates, and one
-- gate per biome after the first on the map.
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local CartsConfig = require(ReplicatedStorage.Shared.Config.Carts)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session
type BiomeTable = { [string]: Biomes.BiomeConfig }

local USER_ID = 6301
-- Long enough for PlayerStateSync to send again to the same player.
local SEND_SECONDS = 0.1
local CARTS = CartsConfig.CollisionGroup
-- More frames than the map needs, at the pace of the fake clock of `bootWithMap`.
local FRAMES_TO_FINISH = 2000
-- A world whose Canyon was cut (plan-s5.md, risks).
local WITHOUT_CANYON: BiomeTable = { Meadow = Biomes.Meadow, Swamp = Biomes.Swamp }

local h: ServerHarness.Harness?

-- Boots fresh modules with `options`, kept for afterEach to take down.
local function boot(options: ServerHarness.Options?): ServerHarness.Harness
	jest.resetModules()
	local harness = ServerHarness.boot(options)
	h = harness
	return harness
end

-- Boots World with a root for its map, a millisecond of clock per look, and builds the map.
local function bootWithMap(): ServerHarness.Harness
	local harness =
		boot({ modules = { "PlayerSession", "PlayerStateSync", "World" }, world = true })
	local now = 0
	jest.spyOn(harness.clock, "now").mockImplementation(function(): number
		now += 0.001
		return now
	end)
	for _ = 1, FRAMES_TO_FINISH do
		harness.frame:Fire(1 / 60)
	end
	return harness
end

-- Characters, required after the reset so it is the copy World uses.
local function characters()
	return require(ServerScriptService.Server.Services.World.Characters)
end

-- The collision group of every part of `character`, once each.
local function groupsOf(character: Model): { string }
	local groups: { string } = {}
	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") and not table.find(groups, item.CollisionGroup) then
			table.insert(groups, item.CollisionGroup)
		end
	end
	return groups
end

-- The character groups of the world `biomes`: Characters, then one more per biome after the first.
local function characterGroups(biomes: BiomeTable?): { { group: string, open: { string } } }
	local order = WorldLayout.biomes(biomes)
	local groups = {}
	for count = 1, #order do
		local open = table.move(order, 2, count, 1, {})
		table.insert(groups, { group = characters().groupFor(open, biomes), open = open })
	end
	return groups
end

-- Checks the whole matrix of the world `biomes` after registerGroup.
local function expectMatrix(biomes: BiomeTable?)
	local collidable = PhysicsService.CollisionGroupsAreCollidable
	local order, groups = WorldLayout.biomes(biomes), characterGroups(biomes)
	expect(#groups).toBe(#order)
	for _, a in groups do
		for _, b in groups do
			expect(collidable(PhysicsService, a.group, b.group)).toBe(false)
		end
		expect(collidable(PhysicsService, CARTS, a.group)).toBe(false)
		expect(collidable(PhysicsService, a.group, "Default")).toBe(true)
		expect(collidable(PhysicsService, a.group, WorldConfig.BeastGroup)).toBe(true)
	end
	expect(collidable(PhysicsService, CARTS, CARTS)).toBe(false)
	-- A beast asleep under a cart would hold it there like an anchor.
	expect(collidable(PhysicsService, CARTS, WorldConfig.BeastGroup)).toBe(false)
	for index = 2, #order do
		local gate = `Gate{order[index]}`
		expect(collidable(PhysicsService, CARTS, gate)).toBe(false)
		for _, character in groups do
			local passes = table.find(character.open, order[index]) ~= nil
			expect(collidable(PhysicsService, gate, character.group)).toBe(not passes)
		end
	end
end

afterEach(function()
	if h then
		ServerHarness.destroy(h)
		h = nil
	end
end)

describe("Biomes.open with Swamp", function()
	it("opens Swamp once, publishes it and saves soon", function()
		local harness = boot()
		local player, session = PenSteps.seeded(harness, USER_ID, {})
		local opened = 0
		harness.ctx.Biomes.BiomeOpened:Connect(function()
			opened += 1
		end)
		local saveSoon = jest.spyOn(harness.ctx.Persistence, "saveSoon")

		expect(harness.ctx.Biomes.open(session, "Swamp")).toBe(true)
		expect(harness.ctx.Biomes.open(session, "Swamp")).toBe(false)
		ServerHarness.step(harness, SEND_SECONDS)

		expect(ServerHarness.lastState(harness, player, "biomes")).toEqual({ "Meadow", "Swamp" })
		expect(opened).toBe(1)
		expect(saveSoon).toHaveBeenCalledTimes(1)
	end)
end)

describe("World/Characters groups", function()
	it("gives the group in the order of the biomes", function()
		local Characters = characters()

		expect(Characters.groupFor({ "Meadow" })).toBe("Characters")
		expect(Characters.groupFor({ "Swamp" })).toBe("CharactersSwamp")
		expect(Characters.groupFor({ "Canyon", "Swamp" })).toBe("CharactersSwampCanyon")
		expect(Characters.groupFor({ "Canyon" })).toBe("Characters")
		-- Without Canyon in the world, an open Canyon gives nothing more.
		expect(Characters.groupFor({ "Canyon", "Swamp" }, WITHOUT_CANYON)).toBe("CharactersSwamp")
	end)

	it(
		"lets no two character groups collide and no cart collide with a character or a gate",
		function()
			boot()
			expectMatrix(nil)

			characters().registerGroup(WITHOUT_CANYON)
			expectMatrix(WITHOUT_CANYON)
		end
	)
end)

describe("World/Characters at the gate", function()
	it("puts a player without Swamp in the group the Swamp gate stops", function()
		local harness = boot()
		local player = PenSteps.seeded(harness, USER_ID, {})

		expect(groupsOf(assert(player.Character, "expected a character"))).toEqual({ "Characters" })
		-- An unregistered group collides with everything: the gate's group must be there.
		expect(PhysicsService:IsCollisionGroupRegistered("GateSwamp")).toBe(true)
		expect(PhysicsService:CollisionGroupsAreCollidable("GateSwamp", "Characters")).toBe(true)
	end)

	it("moves a player to the open group when Swamp opens, without a new character", function()
		local harness = boot()
		local player, session = PenSteps.seeded(harness, USER_ID, {})
		local character = assert(player.Character, "expected a character")

		harness.ctx.Biomes.open(session, "Swamp")

		expect(groupsOf(character)).toEqual({ "CharactersSwamp" })
		local late = Instance.new("Part")
		late.Parent = character
		task.wait()
		expect(late.CollisionGroup).toBe("CharactersSwamp")
		expect(player.Character).toBe(character)
		expect(PhysicsService:CollisionGroupsAreCollidable("GateSwamp", "CharactersSwamp")).toBe(
			false
		)
	end)
end)

describe("World/Characters at the Canyon gate", function()
	it("keeps Canyon closed until Swamp and Canyon are open", function()
		local harness = boot()
		local player, session = PenSteps.seeded(harness, USER_ID, {})
		local character = assert(player.Character, "expected a character")
		-- Whether the gate of Canyon stops the group the character is in now.
		local function isStopped(): boolean
			local group = groupsOf(character)[1]
			return PhysicsService:CollisionGroupsAreCollidable("GateCanyon", group)
		end

		expect(isStopped()).toBe(true)
		harness.ctx.Biomes.open(session, "Swamp")
		expect(isStopped()).toBe(true)
		harness.ctx.Biomes.open(session, "Canyon")

		expect(groupsOf(character)).toEqual({ "CharactersSwampCanyon" })
		expect(isStopped()).toBe(false)
	end)
end)

describe("World/Characters after a load", function()
	it("forgets the group of a session that closed, even one set after", function()
		local harness = boot()
		local player, session = PenSteps.seeded(harness, USER_ID, { biomes = { "Swamp" } })
		local Characters = characters()
		expect(Characters.groupOf(session)).toBe("CharactersSwamp")

		harness.players:leave(player)
		Characters.setGroup(session, "CharactersSwamp")

		expect(Characters.groupOf(session)).toBeNil()
	end)

	it("keeps the group of a reloaded profile with Swamp", function()
		local harness = boot()
		local player = PenSteps.seeded(harness, USER_ID, { biomes = { "Swamp" } })

		expect(groupsOf(assert(player.Character, "expected a character"))).toEqual({
			"CharactersSwamp",
		})
		local respawned = harness.players:spawn(player)
		expect(groupsOf(respawned)).toEqual({ "CharactersSwamp" })
	end)

	it("gives the open group to a character that was there before the profile loaded", function()
		local harness = boot()
		harness.store:seed(PenSteps.keyOf(USER_ID), PenSteps.profile({ biomes = { "Swamp" } }))
		local player = harness.players:join(USER_ID)
		local character = harness.players:spawn(player)
		expect(groupsOf(character)).toEqual({ "Characters" })

		harness.store:answer()

		expect(groupsOf(character)).toEqual({ "CharactersSwamp" })
	end)
end)

describe("World/Strips gates", function()
	it("builds one gate per biome after the first", function()
		local harness = bootWithMap()
		local order = WorldLayout.biomes()
		local gates = {}
		for _, item in harness.root:GetDescendants() do
			if item:IsA("BasePart") and item.Name == "Gate" then
				table.insert(gates, item)
			end
		end

		expect(#gates).toBe(#order - 1)
		for _, gate in gates do
			local biome = string.sub(gate.CollisionGroup, #"Gate" + 1)
			local zone = WorldLayout.gate(biome)
			expect(table.find(order, biome) ~= nil and biome ~= order[1]).toBe(true)
			expect({ gate.Material, gate.Transparency, gate.CanCollide, gate.Anchored }).toEqual({
				Enum.Material.Neon,
				0.5,
				true,
				true,
			})
			expect({ gate.Position.X, gate.Position.Z }).toEqual({ zone.center.x, zone.center.z })
			expect({ gate.Size.X, gate.Size.Z }).toEqual({ zone.size.x, zone.size.z })
		end
	end)
end)
