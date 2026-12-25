--!strict
-- Tests for PlotView: every pen wears the look of its owner's rebirths and the player's own shows a piece
-- of the look to come (spec 007, P1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local PlotLooks = require(ReplicatedStorage.Shared.Config.PlotLooks)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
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

describe("PlotView looks", function()
	it("puts on every pen the look of its owner's rebirths", function()
		for index, rebirths in { 0, 1, 3, 5, 8, 10 } do
			PlotScene.plot(harness, index, OTHER + index, rebirths)
		end
		PlotScene.plot(harness, 7, nil, nil)
		boot()
		PlotScene.frames(harness, 0.5)

		for index = 1, 6 do
			expect(PlotScene.looksOn(harness, index)).toEqual({ `Look{index}` })
		end
		expect(PlotScene.looksOn(harness, 7)).toEqual({ "Look1" })
		-- As the pen always was.
		local first = PlotScene.lookOn(harness, 1):GetChildren()
		expect(#first).toBe(1)
		expect(first[1].Name).toBe("PenBody")
	end)

	it("puts it on its plot, where nobody bumps into it", function()
		PlotScene.plot(harness, 3, OTHER, 9)
		boot()
		PlotScene.frames(harness, 0.5)

		local x = WorldLayout.plot(3).origin.x
		local parts = 0
		for _, part in PlotScene.lookOn(harness, 3):QueryDescendants("BasePart") do
			assert(part:IsA("BasePart"), "expected a part")
			parts += 1
			expect({ part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch }).toEqual({
				true,
				false,
				false,
				false,
			})
			expect(math.abs(part.Position.X - x) <= 24).toBe(true)
		end
		expect(parts > 0).toBe(true)
	end)
end)

describe("PlotView colours", function()
	it("hangs pennants of the colour of the plot", function()
		PlotScene.plot(harness, 2, OTHER, 1)
		boot()
		PlotScene.frames(harness, 0.5)

		local x = WorldLayout.plot(2).origin.x
		local pennant = PlotScene.lookOn(harness, 2):FindFirstChild("PenTimberTintBody") :: BasePart
		for _, landmark in Landmarks do
			if landmark.Piece == "PenTint" and landmark.At.X == x and landmark.Tint then
				expect(pennant.Color:ToHex()).toBe(landmark.Tint:ToHex())
				return
			end
		end
		error("expected the colour of the plot")
	end)
end)

describe("PlotView when the plot changes hands", function()
	it(
		"changes the look at once for an owner who comes in, and takes it off when they leave",
		function()
			local plot = PlotScene.plot(harness, 1, OTHER, 0)
			boot()
			PlotScene.frames(harness, 0.5)

			plot:SetAttribute("Rebirths", 7)
			PlotScene.frames(harness, 0.1)
			expect(PlotScene.looksOn(harness, 1)).toEqual({ "Look5" })

			plot:SetAttribute("OwnerUserId", nil)
			plot:SetAttribute("Rebirths", nil)
			PlotScene.frames(harness, 0.1)
			expect(PlotScene.looksOn(harness, 1)).toEqual({ "Look1" })

			-- One rebirth more, but somebody else's.
			plot:SetAttribute("OwnerUserId", OTHER)
			plot:SetAttribute("Rebirths", 1)
			PlotScene.frames(harness, 0.1)
			expect(PlotScene.looksOn(harness, 1)).toEqual({ "Look2" })
		end
	)

	it("takes everything down with the plot", function()
		local plot = PlotScene.plot(harness, 1, OWN, 3)
		boot()
		PlotScene.frames(harness, 0.5)
		expect(#PlotScene.views(harness):GetChildren()).toBe(2)

		plot:Destroy()
		PlotScene.frames(harness, 0.1)
		expect(#PlotScene.views(harness):GetChildren()).toBe(0)
	end)
end)

describe("PlotView promises", function()
	it(
		"shows only on the player's own pen what the next look brings, and with which rebirth",
		function()
			PlotScene.plot(harness, 1, OWN, 2)
			PlotScene.plot(harness, 2, OTHER, 2)
			boot()
			PlotScene.frames(harness, 0.5)

			local shown = assert(PlotScene.token(harness), "expected the piece of the next look")
			expect(math.abs(shown:GetPivot().X - WorldLayout.plot(1).origin.x) < 20).toBe(true)
			local label = assert(shown:FindFirstChild("Text", true), "expected its text")
			local texts = {}
			for _, text in shown:QueryDescendants("TextLabel") do
				table.insert(texts, (text :: TextLabel).Text)
			end
			expect(label ~= nil and table.find(texts, "New pen at Rebirth 4") ~= nil).toBe(true)
		end
	)

	it("promises the one after once it is there, and nothing past the last", function()
		local plot = PlotScene.plot(harness, 1, OWN, 8)
		boot()
		PlotScene.frames(harness, 0.5)
		expect(PlotScene.token(harness) ~= nil).toBe(true)

		plot:SetAttribute("Rebirths", 9)
		PlotScene.frames(harness, 0.5)
		-- It waits, as the pen does.
		expect(PlotScene.token(harness)).toBeNil()
		ctx.PlotView.grow()
		PlotScene.frames(harness, PlotLooks.GrowSeconds + 0.5)
		expect(PlotScene.looksOn(harness, 1)).toEqual({ "Look6" })
		expect(PlotScene.token(harness)).toBeNil()
	end)
end)
