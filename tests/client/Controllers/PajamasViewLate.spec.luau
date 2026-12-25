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

-- A hat or a shoe of the avatar's own.
local function own(character: Model, kind: Enum.AccessoryType): BasePart
	local accessory = Instance.new("Accessory")
	accessory.AccessoryType = kind
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Parent = accessory
	accessory.Parent = character
	return handle
end

-- Has the mesh `meshId` fail the first `times` times it is asked for; returns how many it was.
local function failing(meshId: string, times: number): () -> number
	local asked = 0
	harness.createMeshPart = function(wanted: string): BasePart
		if wanted == meshId then
			asked += 1
			if asked <= times then
				error("no network")
			end
		end
		return Instance.new("Part")
	end
	return function()
		return asked
	end
end

local function later(seconds: number)
	harness.frame:Fire(seconds)
	task.wait()
	look()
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

describe("A body with a surface of its own", function()
	it(
		"shows the clothes: only the hands, the feet and the head keep it, until they are off",
		function()
			local player = enter(OTHER, true)
			local character = Avatars.r15(harness, OTHER)
			local surfaces: { [string]: SurfaceAppearance } = {}
			for _, name in { "UpperTorso", "LeftLowerArm", "RightUpperLeg", "LeftHand", "Head" } do
				-- Only a mesh has a surface: one takes the place of the block.
				local block = character:FindFirstChild(name) :: BasePart
				local mesh = Instance.new("MeshPart")
				mesh.Name, mesh.Size, mesh.CFrame = name, block.Size, block.CFrame
				block:Destroy()
				mesh.Parent = character
				local surface = Instance.new("SurfaceAppearance")
				surface.Parent = mesh
				surfaces[name] = surface
			end
			local function shown(): { [string]: boolean }
				local found = {}
				for name, surface in surfaces do
					found[name] = surface.Parent == character:FindFirstChild(name)
				end
				return found
			end
			start()
			expect(shown()).toEqual({
				UpperTorso = false,
				LeftLowerArm = false,
				RightUpperLeg = false,
				LeftHand = true,
				Head = true,
			})

			player:SetAttribute(Config.Attribute, false)
			look()
			for _, isShown in shown() do
				expect(isShown).toBe(true)
			end
		end
	)
end)

describe("A body out of the sight of its own player", function()
	it("gets the pieces out of sight too", function()
		enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER);
		(character:FindFirstChild("Head") :: BasePart).LocalTransparencyModifier = 1
		start()

		local cap = character:FindFirstChild("PajamaCap") :: BasePart
		local slipper = character:FindFirstChild("PajamaLeft") :: BasePart
		expect(cap.LocalTransparencyModifier).toBe(1)
		expect(slipper.LocalTransparencyModifier).toBe(0)
	end)
end)

describe("A mesh that does not come", function()
	it("leaves the clothes and the other pieces on, and is asked for again", function()
		failing(Config.Pieces.Slipper.MeshId, 1)
		enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER)
		start()

		expect(piecesOf(character)).toEqual({ "PajamaCap", "PajamaTail" })
		expect((character:FindFirstChildOfClass("Shirt") :: Shirt).ShirtTemplate).toBe(Config.Shirt)
		later(Config.RetrySeconds)

		expect(piecesOf(character)).toEqual(PIECES)
	end)

	it("is asked for all the session, less often after a few times", function()
		local asked = failing(Config.Pieces.Cap.MeshId, Config.Tries)
		enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER)
		start()
		for _ = 2, Config.Tries do
			later(Config.RetrySeconds)
		end
		expect(asked()).toBe(Config.Tries)

		later(Config.RetrySeconds)
		expect(asked()).toBe(Config.Tries)
		later(Config.LateRetrySeconds)

		expect(piecesOf(character)).toEqual(PIECES)
	end)
end)

describe("What the avatar wears where a piece goes", function()
	it("stays until the piece is on", function()
		failing(Config.Pieces.Cap.MeshId, 1)
		enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER)
		local hat = own(character, Enum.AccessoryType.Hat)
		start()
		expect(hat.Transparency).toBe(0)

		later(Config.RetrySeconds)
		expect(hat.Transparency).toBe(1)
	end)

	it("stays on a head and a foot the pieces do not fit", function()
		enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER)
		local sizes: { [string]: Vector3 } =
			{ Head = Vector3.one * 4, LeftFoot = Vector3.new(4, 1, 1) }
		for name, size in sizes do
			(character:FindFirstChild(name) :: BasePart).Size = size
		end
		local hat = own(character, Enum.AccessoryType.Hat)
		local left = own(character, Enum.AccessoryType.LeftShoe)
		local right = own(character, Enum.AccessoryType.RightShoe)
		start()

		expect(piecesOf(character)).toEqual({ "PajamaRight" })
		expect({ hat.Transparency, left.Transparency, right.Transparency }).toEqual({ 0, 0, 1 })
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

	it("do not fly again and again, nor far from the camera", function()
		local near, far = enter(OTHER, false), enter(OTHER + 1, false)
		Avatars.r15(harness, OTHER)
		Avatars.r15(harness, OTHER + 1)
		harness.here = harness.roots[OTHER].Position
		harness.roots[OTHER + 1].CFrame += Vector3.new(Config.CheerStuds + 1, 0, 0)
		local ctx = start()
		local cheers = jest.spyOn(ctx.Effects, "cheer")
		local function putOn(player: Instance)
			player:SetAttribute(Config.Attribute, false)
			look()
			player:SetAttribute(Config.Attribute, true)
			look()
		end

		putOn(far)
		expect(cheers).never.toHaveBeenCalled()
		putOn(near)
		putOn(near)
		expect(cheers).toHaveBeenCalledTimes(1)

		harness.clock:advance(Config.CheerSeconds)
		putOn(near)
		expect(cheers).toHaveBeenCalledTimes(2)
	end)
end)
