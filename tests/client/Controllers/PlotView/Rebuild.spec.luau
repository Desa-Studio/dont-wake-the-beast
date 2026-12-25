--!strict
-- Tests for PlotView after a rebirth: the pen is built again from the front to the back, the player's own when
-- the scene of their rebirth asks (spec 007, P1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local PlotLooks = require(ReplicatedStorage.Shared.Config.PlotLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PlotScene = require(ReplicatedStorage.Tests.client.Controllers.PlotView.PlotScene)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local OWN, OTHER = PlotScene.Own, PlotScene.Other

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = PlotScene.new()
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function boot()
	ctx = PlotScene.boot(harness)
end

describe("PlotView after a rebirth", function()
	it("builds the pen of another player again before everybody's eyes", function()
		local plot = PlotScene.plot(harness, 1, OTHER, 1)
		boot()
		PlotScene.frames(harness, 0.5)

		plot:SetAttribute("Rebirths", 2)
		PlotScene.frames(harness, 0.3)
		expect(PlotScene.looksOn(harness, 1)).toEqual({ "Look2", "Look3" })
		PlotScene.frames(harness, PlotLooks.GrowSeconds)
		expect(PlotScene.looksOn(harness, 1)).toEqual({ "Look3" })
	end)

	it("puts up the front before the back, and leaves every part whole", function()
		local plot = PlotScene.plot(harness, 1, OTHER, 1)
		boot()
		PlotScene.frames(harness, 0.5)
		plot:SetAttribute("Rebirths", 2)
		PlotScene.frames(harness, PlotLooks.GrowSeconds / 2)

		local rising: Model? = nil
		for _, home in PlotScene.views(harness):GetChildren() do
			rising = rising or home:FindFirstChild("Look3") :: Model?
		end
		local model = assert(rising, "expected the new look")
		local sizes = {}
		for _, name in { "PenBoneGateBody", "PenBoneSlopeBody" } do
			sizes[name] = (model:FindFirstChild(name) :: BasePart).Size.Y
		end
		expect(sizes.PenBoneGateBody > 20).toBe(true)
		expect(sizes.PenBoneSlopeBody < 0.1).toBe(true)
		PlotScene.frames(harness, PlotLooks.GrowSeconds)
		local slope = PlotScene.lookOn(harness, 1):FindFirstChild("PenBoneSlopeBody") :: BasePart
		expect(slope.Size).toEqual(MapPieces.PenBoneSlope.Size)
	end)

	it("takes the fence that stood out of the way before the new one runs out", function()
		local plot = PlotScene.plot(harness, 1, OTHER, 0)
		boot()
		PlotScene.frames(harness, 0.5)
		local old = PlotScene.lookOn(harness, 1):FindFirstChild("PenBody") :: BasePart
		plot:SetAttribute("Rebirths", 1)
		PlotScene.frames(harness, PlotLooks.RiseSeconds)
		expect(old.LocalTransparencyModifier).toBe(1)
	end)
end)

describe("PlotView after the player's rebirth", function()
	it("keeps the player's own pen as it was until the scene asks for it", function()
		local plot = PlotScene.plot(harness, 1, OWN, 1)
		boot()
		PlotScene.frames(harness, 0.5)

		plot:SetAttribute("Rebirths", 2)
		PlotScene.frames(harness, 1)
		expect(PlotScene.looksOn(harness, 1)).toEqual({ "Look2" })
		ctx.PlotView.grow()
		PlotScene.frames(harness, 0.3)
		expect(PlotScene.looksOn(harness, 1)).toEqual({ "Look2", "Look3" })
	end)

	it("builds it by itself when no scene asks", function()
		local plot = PlotScene.plot(harness, 1, OWN, 1)
		boot()
		PlotScene.frames(harness, 0.5)

		plot:SetAttribute("Rebirths", 2)
		PlotScene.frames(harness, PlotLooks.HoldSeconds + 0.3)
		expect(PlotScene.looksOn(harness, 1)).toEqual({ "Look2", "Look3" })
	end)

	it("does not wait when the scene asked before the news came", function()
		local plot = PlotScene.plot(harness, 1, OWN, 1)
		boot()
		PlotScene.frames(harness, 0.5)

		ctx.PlotView.grow()
		plot:SetAttribute("Rebirths", 2)
		PlotScene.frames(harness, 0.3)
		expect(PlotScene.looksOn(harness, 1)).toEqual({ "Look2", "Look3" })
	end)
end)

describe("PlotView after any rebirth", function()
	it("builds again a pen whose look does not change with this rebirth", function()
		local plot = PlotScene.plot(harness, 1, OTHER, 2)
		boot()
		PlotScene.frames(harness, 0.5)

		plot:SetAttribute("Rebirths", 3)
		PlotScene.frames(harness, 0.3)
		expect(PlotScene.looksOn(harness, 1)).toEqual({ "Look3", "Look3" })
	end)

	it("changes at once with few effects", function()
		local plot = PlotScene.plot(harness, 1, OTHER, 1)
		boot()
		local listener = assert(harness.stateListener, "expected ClientState to listen")
		local low = { sound = true, music = true, effects = "Low", pajamas = true }
		listener({ values = { settings = low }, cleared = {} })
		PlotScene.frames(harness, 0.5)

		plot:SetAttribute("Rebirths", 2)
		PlotScene.frames(harness, 0.1)
		expect(PlotScene.looksOn(harness, 1)).toEqual({ "Look3" })
	end)
end)
