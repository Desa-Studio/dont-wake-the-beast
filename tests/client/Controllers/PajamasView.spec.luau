--!strict
-- Tests for PajamasView: every client dresses who wears the pajamas, on whatever body they have, and gives them
-- back all of their own when they take them off (spec 012, AL).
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

-- Something of the avatar's own, of `kind`, over `part`.
local function wear(character: Model, kind: Enum.AccessoryType, size: Vector3?): BasePart
	local accessory = Instance.new("Accessory")
	accessory.Name = kind.Name
	accessory.AccessoryType = kind
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = size or Vector3.one
	handle.CFrame = (character:FindFirstChild("Head") :: BasePart).CFrame
	handle.Parent = accessory
	accessory.Parent = character
	return handle
end

local function dressUp(character: Model): (Shirt, Pants)
	local shirt, pants = Instance.new("Shirt"), Instance.new("Pants")
	shirt.ShirtTemplate, pants.PantsTemplate = "rbxassetid://1", "rbxassetid://2"
	shirt.Parent, pants.Parent = character, character
	return shirt, pants
end

describe("Who wears the pajamas", function()
	it("is dressed whole, in an R15 body and in an R6 one", function()
		enter(OTHER, true)
		enter(OTHER + 1, true)
		local modern, classic = Avatars.r15(harness, OTHER), Avatars.r6(harness, OTHER + 1)
		start()

		for _, character in { modern, classic } do
			expect(piecesOf(character)).toEqual(PIECES)
			local shirt = character:FindFirstChildOfClass("Shirt") :: Shirt
			local pants = character:FindFirstChildOfClass("Pants") :: Pants
			expect(shirt.ShirtTemplate).toBe(Config.Shirt)
			expect(pants.PantsTemplate).toBe(Config.Pants)
		end
	end)

	it("is nobody else", function()
		enter(OTHER, false)
		local character = Avatars.r15(harness, OTHER)
		local shirt = dressUp(character)
		start()

		expect(piecesOf(character)).toEqual({})
		expect(shirt.ShirtTemplate).toBe("rbxassetid://1")
	end)
end)

describe("The pieces of the pajamas", function()
	it("weigh nothing and touch nothing", function()
		enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER)
		start()

		for _, name in PIECES do
			local piece = character:FindFirstChild(name) :: BasePart
			expect({
				piece.Massless,
				piece.CanCollide,
				piece.CanTouch,
				piece.CanQuery,
				piece.Anchored,
			}).toEqual({
				true,
				false,
				false,
				false,
				false,
			})
		end
	end)

	it("go on the head and on each foot", function()
		enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER)
		start()

		local held: { [string]: string } = {}
		for _, name in PIECES do
			local weld = assert(
				(character:FindFirstChild(name) :: Instance):FindFirstChildOfClass("Weld"),
				"expected a weld"
			)
			held[name] = (weld.Part0 :: BasePart).Name
		end
		expect(held).toEqual({
			PajamaCap = "Head",
			PajamaTail = "Head",
			PajamaLeft = "LeftFoot",
			PajamaRight = "RightFoot",
		})
	end)
end)

describe("The avatar under the pajamas", function()
	it("hides what is over the clothes and keeps the hair, the face and the back", function()
		enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER)
		local hat, jacket =
			wear(character, Enum.AccessoryType.Hat), wear(character, Enum.AccessoryType.Jacket)
		local shoe = wear(character, Enum.AccessoryType.LeftShoe)
		local kept = {
			wear(character, Enum.AccessoryType.Hair),
			wear(character, Enum.AccessoryType.Face),
			wear(character, Enum.AccessoryType.Back),
		}
		start()

		expect({ hat.Transparency, jacket.Transparency, shoe.Transparency }).toEqual({ 1, 1, 1 })
		for _, handle in kept do
			expect(handle.Transparency).toBe(0)
		end
	end)

	it("hides what comes after the character does", function()
		enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER)
		start()

		local jacket = wear(character, Enum.AccessoryType.Jacket)
		local shirt = dressUp(character)
		look()

		expect(jacket.Transparency).toBe(1)
		expect(shirt.ShirtTemplate).toBe(Config.Shirt)
	end)
end)

describe("The avatar once the pajamas are off", function()
	it("is as it was", function()
		local player = enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER)
		local shirt, pants = dressUp(character)
		local hat = wear(character, Enum.AccessoryType.Hat)
		hat.Transparency = 0.25
		start()

		player:SetAttribute(Config.Attribute, false)
		look()

		expect(piecesOf(character)).toEqual({})
		expect(shirt.ShirtTemplate).toBe("rbxassetid://1")
		expect(pants.PantsTemplate).toBe("rbxassetid://2")
		expect(hat.Transparency).toBe(0.25)
	end)

	it("has no clothes of ours when it had none", function()
		local player = enter(OTHER, true)
		local character = Avatars.r6(harness, OTHER)
		start()

		player:SetAttribute(Config.Attribute, false)
		look()

		expect(character:FindFirstChildOfClass("Shirt")).toBeNil()
		expect(character:FindFirstChildOfClass("Pants")).toBeNil()
	end)
end)

describe("A body the pajamas do not fit", function()
	it("goes without the piece that does not, and with the rest", function()
		enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER)
		local foot = character:FindFirstChild("LeftFoot") :: BasePart
		foot.Size = Vector3.new(4, 1, 1)
		start()

		expect(piecesOf(character)).toEqual({ "PajamaCap", "PajamaTail", "PajamaRight" })
	end)

	it("waits for the head and the feet that have not come yet", function()
		enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER)
		local foot = character:FindFirstChild("RightFoot") :: BasePart
		foot.Parent = nil
		start()

		foot.Parent = character
		look()

		expect(piecesOf(character)).toEqual(PIECES)
	end)
end)

describe("A new character", function()
	it("comes dressed too", function()
		enter(OTHER, true)
		local first = Avatars.r15(harness, OTHER)
		start()
		first:Destroy()

		local second = Avatars.r15(harness, OTHER)
		look()

		expect(piecesOf(second)).toEqual(PIECES)
	end)

	it("leaves nothing behind when its player goes", function()
		enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER)
		start()

		harness.players[OTHER] = nil
		look()

		expect(piecesOf(character)).toEqual({})
	end)
end)

describe("The tail of the cap", function()
	it("swings for who walks", function()
		enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER)
		start()
		local tail = character:FindFirstChild("PajamaTail") :: BasePart
		local weld = tail:FindFirstChildOfClass("Weld") :: Weld
		local rest = weld.C0

		for _ = 1, 30 do
			character:PivotTo(character:GetPivot() + Vector3.new(0, 0, -16 / 60))
			harness.frame:Fire(1 / 60)
		end

		expect(weld.C0 == rest).toBe(false)
	end)
end)

describe("What an accessory wears", function()
	it("goes out with it, and comes back with it", function()
		local player = enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER)
		local hat = wear(character, Enum.AccessoryType.Hat)
		local effects: { any } = {}
		for _, class in
			{ "ParticleEmitter", "PointLight", "Fire", "Smoke", "Sparkles", "Trail", "Beam" }
		do
			-- Reason: each of these classes has Enabled.
			local effect = Instance.new(class :: any) :: any
			effect.Parent = hat
			table.insert(effects, effect)
		end
		start()
		for _, effect in effects do
			expect({ effect.ClassName, effect.Enabled }).toEqual({ effect.ClassName, false })
		end

		player:SetAttribute(Config.Attribute, false)
		look()

		for _, effect in effects do
			expect({ effect.ClassName, effect.Enabled }).toEqual({ effect.ClassName, true })
		end
	end)

	it("is hidden from a T-shirt too", function()
		enter(OTHER, true)
		local character = Avatars.r15(harness, OTHER)
		local graphic = Instance.new("ShirtGraphic")
		graphic.Graphic = "rbxassetid://3"
		graphic.Parent = character
		start()

		expect(graphic.Graphic).toBe("")
	end)
end)
