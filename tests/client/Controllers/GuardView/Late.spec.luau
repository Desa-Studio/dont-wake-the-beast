--!strict
-- Tests for GuardView when the meshes of a mother arrive while she runs: she leaves her blocks at once, as
-- she is then (spec 009, L).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local FakeCreature = require(ReplicatedStorage.Tests.fakes.FakeCreature)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local SPECIES = "meadow_rare"

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.creatures = { [SPECIES] = FakeCreature }
	ctx = ClientHarness.boot(harness)
	task.wait()
	ClientHarness.character(harness, harness.userId, harness.here)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- A mother in `state`, 12 studs behind the local player, and `seconds` of it.
local function guard(state: string, seconds: number)
	local model, body = Instance.new("Model"), Instance.new("Part")
	body.Anchored = true
	body.Position = harness.here - Vector3.new(0, 0, 12)
	body.Parent = model
	model.PrimaryPart = body
	model:SetAttribute("Species", SPECIES)
	model:SetAttribute("Prey", harness.userId)
	model:SetAttribute("State", state)
	CollectionService:AddTag(model, "Guard")
	model.Parent = harness.serverRoot
	task.wait()
	for _ = 1, math.round(seconds * 60) do
		harness.frame:Fire(1 / 60)
	end
end

local function drawings(): { Model }
	local found: { Model } = {}
	for _, child in assert(harness.viewRoot:FindFirstChild("GuardViews")):GetChildren() do
		if child:IsA("Model") then
			table.insert(found, child)
		end
	end
	return found
end

-- The clip `drawing` plays: the one asked for may come after getting up.
local function clipOf(drawing: Model): string?
	local Views = StarterPlayer.StarterPlayerScripts.Client.Controllers.BeastView
	return require(Views.CreatureDrawings).clipOf(drawing)
end

-- Whether the meshes of every creature are there, from now on.
local function meshes(areThere: boolean)
	jest.spyOn(ctx.BeastView, "isCreature").mockReturnValue(areThere)
end

describe("GuardView when her meshes arrive late", function()
	it("draws her again where she runs, furious, and only once", function()
		meshes(false)
		guard("Run", 0.5)
		local blocks = drawings()[1]
		local before = blocks:GetPivot().Position
		harness.frame:Fire(1 / 60)
		expect(drawings()).toEqual({ blocks })

		meshes(true)
		local faces = jest.spyOn(ctx.BeastView, "faceDrawing")
		harness.frame:Fire(1 / 60)

		local now = drawings()
		expect(#now).toBe(1)
		expect(now[1]).never.toBe(blocks)
		expect(blocks.Parent).toBeNil()
		expect((now[1]:GetPivot().Position - before).Magnitude < 3).toBe(true)
		expect(faces.mock.calls).toEqual({ { now[1], "Furious" } })
		-- Running already, and not getting up again on the way.
		expect(clipOf(now[1])).toBe("Run")
		harness.frame:Fire(1 / 60)
		expect(drawings()).toEqual(now)
	end)

	it("keeps her up if she was getting up", function()
		meshes(false)
		guard("Rise", 0.6)
		meshes(true)
		local clips = jest.spyOn(ctx.BeastView, "playDrawing")
		harness.frame:Fire(1 / 60)
		expect(clips.mock.calls).toEqual({ { drawings()[1], "Awake" } })
	end)
end)
