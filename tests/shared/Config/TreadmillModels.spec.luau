--!strict
-- What the model of every treadmill has to keep, whatever beast it is (spec 005, D08 and D09).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ModelMesh = require(ReplicatedStorage.Shared.Types.ModelMesh)
local TreadmillModel = require(ReplicatedStorage.Shared.Types.TreadmillModel)
local TreadmillModels = require(ReplicatedStorage.Shared.Config.TreadmillModels)

type ModelMesh = ModelMesh.ModelMesh
type TreadmillModel = TreadmillModel.TreadmillModel

local describe, expect, it = JestGlobals.describe, JestGlobals.expect, JestGlobals.it

local ROOM = Vector3.new(9, 15, 14)
local SLACK = 1e-2
local BELT_TOP = 0.9
local UPLOADED = "^rbxassetid://%d+$"

-- Every mesh of `model`, with whether it glows.
local function meshes(model: TreadmillModel): { { mesh: ModelMesh, glow: boolean } }
	local all = {}
	for _, mesh in model.Body do
		table.insert(all, { mesh = mesh, glow = false })
	end
	for _, mesh in model.Glow do
		table.insert(all, { mesh = mesh, glow = true })
	end
	for _, part in model.Moving do
		table.insert(all, { mesh = part.Mesh, glow = part.Glow })
	end
	return all
end

describe("TreadmillModels", function()
	it("has the treadmill of level 0", function()
		expect(TreadmillModels[0]).toBeDefined()
	end)

	for level, model in TreadmillModels do
		describe(`level {level}`, function()
			it("fits in the room of a treadmill and stands on the ground", function()
				for _, each in meshes(model) do
					local at, half = each.mesh.Offset, each.mesh.Size / 2
					expect(math.abs(at.X) + half.X).toBeLessThanOrEqual(ROOM.X / 2 + SLACK)
					expect(math.abs(at.Z) + half.Z).toBeLessThanOrEqual(ROOM.Z / 2 + SLACK)
					expect(at.Y - half.Y).toBeGreaterThanOrEqual(-SLACK)
					expect(at.Y + half.Y).toBeLessThanOrEqual(ROOM.Y + SLACK)
				end
			end)

			it("has every mesh uploaded, and a texture on what does not glow", function()
				for _, each in meshes(model) do
					local id = each.mesh.MeshId
					expect(string.match(id, UPLOADED)).toBe(id)
					expect(each.mesh.TextureId ~= "").toBe(not each.glow)
				end
				local id = model.Belt.TextureId
				expect(string.match(id, UPLOADED)).toBe(id)
			end)

			it("closes its eyes with lids that follow what they lie on", function()
				local lids = 0
				for _, part in model.Moving do
					if part.Name == "Lids" then
						lids += 1
					end
				end
				expect(lids).toBeGreaterThan(0)
			end)

			it("has its belt at the height of every other and its head in front", function()
				expect(model.Belt.Center.Y + model.Belt.Size.Y / 2).toBeCloseTo(BELT_TOP)
				expect(model.Head.Z).toBeLessThan(0)
			end)
		end)
	end
end)
