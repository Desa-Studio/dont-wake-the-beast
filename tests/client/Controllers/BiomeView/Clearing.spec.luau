--!strict
-- Tests for Clearing: how far around a beast that lies nothing grows. It is as far as its creature reaches,
-- as big as it is drawn there, or its blocks for a species without one.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Creatures = require(ReplicatedStorage.Shared.Config.Creatures)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local BlockParts = require(ReplicatedStorage.Shared.Infra.BlockParts)
local ColossusRules = require(ReplicatedStorage.Shared.Rules.ColossusRules)

local afterEach = JestGlobals.afterEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Reason: a submodule of a controller, which its peers do not see.
local Clearing =
	require(StarterPlayer.StarterPlayerScripts.Client.Controllers.BiomeView.Clearing) :: any

-- How much farther than `reach` the plant that stays is, and how much nearer the one that goes.
local HAIR = 0.05

local ME = 8000000001

local beast: Model? = nil

local function leave()
	if beast then
		beast:Destroy()
		beast = nil
	end
	Clearing.check(nil, ME)
end

afterEach(leave)

-- Has a beast of `species` lie in the world, in `state` and of `size`.
local function lay(species: string, state: string, size: string?)
	local model, body = Instance.new("Model"), Instance.new("Part")
	body.Anchored = true
	body.Position = Vector3.zero
	body.Parent = model
	model.PrimaryPart = body
	model:SetAttribute("Species", species)
	model:SetAttribute("State", state)
	model:SetAttribute(CreatureView.SizeAttribute, size)
	CollectionService:AddTag(model, "Beast")
	model.Parent = workspace
	beast = model
end

-- Whether what grows `studs` from the middle of the beast is hidden.
local function hides(studs: number, creatures: unknown): boolean
	local biome = Instance.new("Model")
	local thing = { x = studs, z = 0, room = 0, parts = {}, beasts = 0 }
	Clearing.plant(biome, { thing })
	Clearing.check(creatures, ME)
	-- Before the plant goes, which leaves it without beasts.
	local isHidden = thing.beasts > 0
	Clearing.plant(biome, nil)
	return isHidden
end

local function expectReach(reach: number, creatures: unknown)
	expect(hides(reach - HAIR, creatures)).toBe(true)
	expect(hides(reach + HAIR, creatures)).toBe(false)
end

-- How far the creature of `species` reaches lying down, at its own size.
local function reachOf(species: string): number
	local at, size = Creatures[species].FarSleepOffset, Creatures[species].FarSleepSize
	return math.max(math.abs(at.X) + size.X / 2, math.abs(at.Z) + size.Z / 2)
end

describe("Clearing", function()
	it("reaches as far as the creature that lies there", function()
		for _, species in { "frost_uncommon", "canyon_common" } do
			lay(species, "Sleeping")
			expectReach(reachOf(species), Creatures)
			leave()
		end
	end)

	it("reaches farther for a Large one", function()
		lay("frost_uncommon", "Sleeping", "Large")
		expectReach(reachOf("frost_uncommon") * CreatureView.Sizes.Large, Creatures)
	end)

	it("reaches as far as a colossus asleep, and as a normal one once it is loose", function()
		local species = "canyon_legendary"
		local times = ColossusRules.scale("Legendary", Creatures[species].FarSleepSize)
		expect(times).toBeGreaterThan(1)

		lay(species, "Sleeping")
		expectReach(reachOf(species) * times, Creatures)
		leave()

		lay(species, "Loose")
		expectReach(reachOf(species), Creatures)
	end)

	it("goes by the blocks of a species without a creature", function()
		lay("frost_uncommon", "Sleeping")
		expectReach(BlockParts.footprint(BeastLook.Species.frost_uncommon.Blocks), nil)
	end)

	it("leaves what grows where a beast sleeps for somebody else", function()
		lay("frost_uncommon", "Sleeping")
		assert(beast, "expected a beast"):SetAttribute("LaidFor", ME + 1)
		expect(hides(0, nil)).toBe(false)
		leave()

		lay("frost_uncommon", "Sleeping")
		assert(beast, "expected a beast"):SetAttribute("LaidFor", ME)
		expect(hides(0, nil)).toBe(true)
	end)
end)
