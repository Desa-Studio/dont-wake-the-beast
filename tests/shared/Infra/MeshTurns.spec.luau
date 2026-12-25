--!strict
-- Tests for MeshTurns: the meshes of the map come first and the rest take turns, so a cheap phone does
-- not stop while everything is made at once (spec 010, line T).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local MeshTurns = require(ReplicatedStorage.Shared.Infra.MeshTurns)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local PIECES = {
	Tree = { MeshId = "tree", GlowMeshId = "" },
	Gate = { MeshId = "gate", GlowMeshId = "gate glow" },
}
local MOST = 2
local PATIENCE = 0.2

-- The meshes being made now, in the order in which they were asked of the engine, each with its thread.
local making: { { id: string, thread: thread } }
local make: (meshId: string) -> BasePart

-- What the engine does: it yields until `finish`.
local function engine(meshId: string): BasePart
	table.insert(making, { id = meshId, thread = coroutine.running() })
	local failure = coroutine.yield()
	if failure then
		error(failure, 0)
	end
	local part = Instance.new("Part")
	part.Name = meshId
	return part
end

local function ids(): { string }
	local found = {}
	for _, one in making do
		table.insert(found, one.id)
	end
	return found
end

local function finish(meshId: string, failure: string?)
	for index, one in making do
		if one.id == meshId then
			table.remove(making, index)
			task.spawn(one.thread, failure)
			task.wait()
			return
		end
	end
	error(`nobody is making {meshId}`)
end

-- Asks for each of `list`, one after another, in a thread of its own.
local function ask(list: { string })
	task.spawn(function()
		for _, meshId in list do
			make(meshId)
		end
	end)
end

beforeEach(function()
	making = {}
	make = MeshTurns.new(engine, PIECES, MOST, PATIENCE)
end)

describe("MeshTurns", function()
	it("makes those of the map at once and leaves the rest for when they are here", function()
		ask({ "beast" })
		ask({ "tree" })
		ask({ "gate", "gate glow" })
		task.wait()
		expect(ids()).toEqual({ "tree", "gate" })

		finish("tree")
		finish("gate")
		expect(ids()).toEqual({ "gate glow" })

		finish("gate glow")
		expect(ids()).toEqual({ "beast" })
	end)

	it("makes a few of the rest at a time, and the drawing that asked first ends first", function()
		ask({ "a1", "a2", "a3" })
		ask({ "b1", "b2" })
		ask({ "c1" })
		task.wait()
		expect(ids()).toEqual({ "a1", "b1" })

		finish("a1")
		expect(ids()).toEqual({ "b1", "a2" })
		finish("b1")
		expect(ids()).toEqual({ "a2", "b2" })
		finish("b2")
		expect(ids()).toEqual({ "a2", "c1" })
	end)
end)

describe("MeshTurns and what the engine says", function()
	it(
		"gives back what the engine made, and throws what it throws without losing the turn",
		function()
			local part: BasePart?, isOk: boolean?, thrown: unknown = nil, nil, nil
			task.spawn(function()
				part = make("a")
			end)
			task.spawn(function()
				isOk, thrown = pcall(make, "b")
			end)
			ask({ "c" })
			ask({ "d" })
			task.wait()

			finish("a")
			finish("b", "no such mesh")

			expect((part :: BasePart).Name).toBe("a")
			expect(isOk).toBe(false)
			expect(thrown).toBe("no such mesh")
			expect(ids()).toEqual({ "c", "d" })
		end
	)
end)

describe("MeshTurns and the map", function()
	it("does not wait for ever for a mesh of the map that never comes", function()
		ask({ "tree" })
		ask({ "beast" })
		task.wait(PATIENCE + 0.1)

		expect(ids()).toEqual({ "tree", "beast" })
	end)

	it("lets the rest go on once the map was here, even if it asks again for one", function()
		ask({ "tree" })
		task.wait()
		finish("tree")
		ask({ "gate" })
		ask({ "beast" })
		task.wait()

		expect(ids()).toEqual({ "gate", "beast" })
	end)
end)
