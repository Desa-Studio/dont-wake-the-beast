--!strict
-- Tests for MeshParts: the part of a mesh of a model, which is only seen, and a mesh that fails asked for
-- again.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local MeshParts = require(ReplicatedStorage.Shared.Infra.MeshParts)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local MESH = table.freeze({
	MeshId = "mesh://Body",
	TextureId = "rbxassetid://7",
	Size = Vector3.new(2, 3, 4),
	Offset = Vector3.new(0, 1.5, -1),
})

local function meshPart(): BasePart
	return Instance.new("MeshPart")
end

describe("MeshParts.make", function()
	it("makes a part that is only seen, in its size, place and texture", function()
		local asked = ""
		local part = MeshParts.make(function(meshId: string): BasePart
			asked = meshId
			return meshPart()
		end, "Body", MESH, false)

		expect(asked).toBe(MESH.MeshId)
		expect(part.Name).toBe("Body")
		expect(part.Size).toEqual(MESH.Size)
		expect(part.Position).toEqual(MESH.Offset)
		expect({ part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery }).toEqual({
			true,
			false,
			false,
			false,
		})
		expect((part :: MeshPart).TextureID).toBe(MESH.TextureId)
	end)

	it("makes what glows of neon, without a texture or a shadow", function()
		local part = MeshParts.make(meshPart, "Glow", MESH, true)

		expect(part.Material).toBe(Enum.Material.Neon)
		expect((part :: MeshPart).TextureID).toBe("")
		expect(part.CastShadow).toBe(false)
	end)
end)

describe("MeshParts.obtain", function()
	it("returns what it built without hearing of a failure", function()
		local failures = 0
		local built = MeshParts.obtain(function(): string
			return "done"
		end, function()
			failures += 1
		end)

		expect(built).toBe("done")
		expect(failures).toBe(0)
	end)

	it("asks again after a failure and tells the first one", function()
		local tries, told = 0, ""
		local built = MeshParts.obtain(function(): number
			tries += 1
			if tries == 1 then
				error("not yet")
			end
			return tries
		end, function(failure)
			told ..= failure
		end)

		expect(built).toBe(2)
		expect(string.find(told, "not yet") ~= nil).toBe(true)
	end)
end)
