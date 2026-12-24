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
-- What glows stands a hair off what it lies on.
local SLACK = 2e-2
-- The beast of every level, from 0 to 10, and how many heads close their eyes when it is not one.
local LAST_LEVEL = 10
local NAMES = "Pup Tortoise Gator Ram Owl Mammoth Scorpion Stag Horned Pack Dragon"
local HEADS: { [number]: number } = { [9] = 3 }
local BELT_TOP = 0.9
local RUNNER_TALL = 5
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

-- Whether something else of `model` moves the way `lids` do, so that they stay on it.
local function hasHost(model: TreadmillModel, lids: TreadmillModel.Moving): boolean
	for _, part in model.Moving do
		if
			part.Name ~= "Lids"
			and part.Pivot == lids.Pivot
			and part.Motion == lids.Motion
			and part.Amp == lids.Amp
			and part.Speed == lids.Speed
			and part.Phase == lids.Phase
		then
			return true
		end
	end
	return false
end

-- What the treadmill of `level` has to keep.
local function keeps(level: number, model: TreadmillModel)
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

	it("closes its eyes with lids that move with the head they lie on", function()
		local lids = 0
		for _, part in model.Moving do
			if part.Name == "Lids" then
				lids += 1
				expect({ level, lids, hasHost(model, part) }).toEqual({ level, lids, true })
			end
		end
		expect(lids).toBe(HEADS[level] or 1)
	end)

	it("has its belt at the height of every other and its face above the runner's head", function()
		expect(model.Belt.Center.Y + model.Belt.Size.Y / 2).toBeCloseTo(BELT_TOP)
		expect(model.Head.Y).toBeGreaterThan(BELT_TOP + RUNNER_TALL)
		expect(math.abs(model.Head.X)).toBeLessThan(0.1)
		expect(math.abs(model.Head.Z)).toBeLessThan(ROOM.Z / 4)
	end)
end

-- What is wrong with the pairs of `model`: a left part and its right one swing alike, half a turn apart.
local function unevenPairs(model: TreadmillModel): { string }
	local wrong = {}
	for _, left in model.Moving do
		local pair = string.match(left.Name, "^(.+)L$")
		if pair then
			local found = false
			for _, right in model.Moving do
				found = found
					or right.Name == `{pair}R`
						and right.Glow == left.Glow
						and right.Motion == left.Motion
						and right.Amp == left.Amp
						and right.Speed == left.Speed
						and math.abs(math.abs(right.Phase - left.Phase) - 0.5) < 1e-3
			end
			if not found then
				table.insert(wrong, left.Name)
			end
		end
	end
	return wrong
end

describe("TreadmillModels", function()
	it("has the beast of every level in its place", function()
		local names = {}
		for level = 0, LAST_LEVEL do
			local model = TreadmillModels[level]
			table.insert(names, if model then model.Name else "none")
		end
		expect(table.concat(names, " ")).toBe(NAMES)
	end)

	it("shares no mesh and no texture between levels", function()
		local owners: { [string]: number } = {}
		for level, model in TreadmillModels do
			for _, each in meshes(model) do
				for _, id in { each.mesh.MeshId, each.mesh.TextureId } do
					if id ~= "" then
						expect({ id, owners[id] or level }).toEqual({ id, level })
						owners[id] = level
					end
				end
			end
		end
	end)

	it("swings the two parts of a pair alike and half a turn apart", function()
		for level, model in TreadmillModels do
			expect({ level, unevenPairs(model) } :: { any }).toEqual({ level, {} } :: { any })
		end
	end)

	for level, model in TreadmillModels do
		describe(`level {level}`, function()
			keeps(level, model)
		end)
	end
end)
