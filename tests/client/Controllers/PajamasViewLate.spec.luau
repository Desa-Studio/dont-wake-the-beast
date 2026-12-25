--!strict
-- Tests for PajamasView when something is missing, late or far: a part that does not show, a mesh that does not
-- come, a body that goes away, a profile that has not come (spec 012, AL). The rest is in PajamasView.spec.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Pajamas)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Avatars = require(ReplicatedStorage.Tests.client.Avatars)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local OTHER = 8000000002
local PIECES = { "PajamaCap", "PajamaTail", "PajamaLeft", "PajamaRight" }

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- The player `userId`, who wears the pajamas or not.
local function enter(userId: number, isWorn: boolean): Instance
	local player = Instance.new("Folder")
	player.Parent = harness.serverRoot
	player:SetAttribute(Config.Attribute, isWorn)
	harness.players[userId] = player
	return player
end

local function look()
	ClientHarness.check(harness)
end

local function start(): ClientContext.ClientContext
	local ctx = ClientHarness.boot(harness)
	look()
	return ctx
end

-- The names of the pieces `character` wears, in order.
local function piecesOf(character: Model): { string }
	local found = {}
	for _, name in PIECES do
		if character:FindFirstChild(name) then
			table.insert(found, name)
		end
	end
	return found
end

describe("A part of the body that does not show", function()
	it("wears nothing either", function()
		enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER)
		for _, name in { "Head", "RightFoot" } do
			(character:FindFirstChild(name) :: BasePart).Transparency = 1
		end
		start()

		expect(piecesOf(character)).toEqual({ "PajamaLeft" })
	end)
end)

describe("A mesh that does not come", function()
	it("leaves the clothes and the other pieces on, and is asked for again", function()
		local asked = 0
		harness.createMeshPart = function(meshId: string): BasePart
			if meshId == Config.Pieces.Slipper.MeshId then
				asked += 1
				if asked == 1 then
					error("no network")
				end
			end
			return Instance.new("Part")
		end
		enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER)
		start()

		expect(piecesOf(character)).toEqual({ "PajamaCap", "PajamaTail" })
		expect((character:FindFirstChildOfClass("Shirt") :: Shirt).ShirtTemplate).toBe(Config.Shirt)
		harness.frame:Fire(Config.RetrySeconds)
		task.wait()
		look()

		expect(piecesOf(character)).toEqual(PIECES)
	end)
end)

describe("A character that goes far away", function()
	it("is dressed again when it comes back", function()
		enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER)
		start()
		local root = harness.roots[OTHER]

		harness.roots[OTHER] = nil
		look()
		expect(piecesOf(character)).toEqual({})

		harness.roots[OTHER] = root
		look()
		expect(piecesOf(character)).toEqual(PIECES)
	end)
end)

describe("The papers that fly", function()
	it("are for who puts them on, not for who comes in with them", function()
		local new, old = enter(OTHER, false), enter(OTHER + 1, false)
		old:SetAttribute(Config.Attribute, nil)
		Avatars.r15(harness, OTHER)
		Avatars.r15(harness, OTHER + 1)
		local ctx = start()
		local cheers = jest.spyOn(ctx.Effects, "cheer")

		old:SetAttribute(Config.Attribute, true)
		look()
		expect(cheers).never.toHaveBeenCalled()

		new:SetAttribute(Config.Attribute, true)
		look()
		expect(cheers).toHaveBeenCalledTimes(1)
	end)
end)
