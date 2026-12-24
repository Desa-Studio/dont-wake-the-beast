--!strict
-- Tests for PlotView: every pen wears the look of its owner's rebirths, it is built again when they are
-- reborn, and the player's own shows a piece of the look to come (spec 007, P1).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local PlotLooks = require(ReplicatedStorage.Shared.Config.PlotLooks)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local OWN, OTHER = 8000000001, 8000000002
local FRAME = 1 / 60

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.mapPieces = MapPieces
	-- Without a player nothing is too far to be drawn.
	harness.ownPosition = nil
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Plot `index` as World/PenShow shows it.
local function plotOf(index: number, owner: number?, rebirths: number?): Model
	local model = Instance.new("Model")
	model.Name = `Plot{index}`
	model:SetAttribute("PlotIndex", index)
	model:SetAttribute("OwnerUserId", owner)
	model:SetAttribute("Rebirths", rebirths)
	CollectionService:AddTag(model, "Plot")
	model.Parent = harness.serverRoot
	return model
end

local function start()
	ctx = ClientHarness.boot(harness)
	task.wait()
end

local function frames(seconds: number)
	task.wait()
	for _ = 1, math.ceil(seconds / FRAME) do
		harness.frame:Fire(FRAME)
	end
end

local function views(): Folder
	return assert(harness.viewRoot:FindFirstChild("PlotViews"), "expected the looks") :: Folder
end

-- The looks that are now over plot `index`, by their names.
local function looksOn(index: number): { string }
	local names = {}
	for _, home in views():GetChildren() do
		if home.Name == `Plot{index}` then
			for _, child in home:GetChildren() do
				if child:IsA("Model") then
					table.insert(names, child.Name)
				end
			end
		end
	end
	table.sort(names)
	return names
end

local function lookOn(index: number): Model
	local home = assert(views():FindFirstChild(`Plot{index}`), "expected a look")
	return assert(home:FindFirstChildOfClass("Model"), "expected its model")
end

local function token(): Model?
	return views():FindFirstChild("NextLook") :: Model?
end

describe("PlotView looks", function()
	it("puts on every pen the look of its owner's rebirths", function()
		for index, rebirths in { 0, 1, 3, 5, 8, 10 } do
			plotOf(index, OTHER + index, rebirths)
		end
		plotOf(7, nil, nil)
		start()
		frames(0.5)

		for index = 1, 6 do
			expect(looksOn(index)).toEqual({ `Look{index}` })
		end
		expect(looksOn(7)).toEqual({ "Look1" })
		expect(#lookOn(1):GetChildren()).toBe(0)
	end)

	it("puts it on its plot, where nobody bumps into it", function()
		plotOf(3, OTHER, 9)
		start()
		frames(0.5)

		local x = WorldLayout.plot(3).origin.x
		local parts = 0
		for _, part in lookOn(3):QueryDescendants("BasePart") do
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
		plotOf(2, OTHER, 1)
		start()
		frames(0.5)

		local x = WorldLayout.plot(2).origin.x
		local pennant = lookOn(2):FindFirstChild("Pennant") :: BasePart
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
			local plot = plotOf(1, OTHER, 0)
			start()
			frames(0.5)

			plot:SetAttribute("Rebirths", 7)
			frames(0.1)
			expect(looksOn(1)).toEqual({ "Look5" })

			plot:SetAttribute("OwnerUserId", nil)
			plot:SetAttribute("Rebirths", nil)
			frames(0.1)
			expect(looksOn(1)).toEqual({ "Look1" })

			-- One rebirth more, but somebody else's.
			plot:SetAttribute("OwnerUserId", OTHER)
			plot:SetAttribute("Rebirths", 1)
			frames(0.1)
			expect(looksOn(1)).toEqual({ "Look2" })
		end
	)

	it("takes everything down with the plot", function()
		local plot = plotOf(1, OWN, 3)
		start()
		frames(0.5)
		expect(#views():GetChildren()).toBe(2)

		plot:Destroy()
		frames(0.1)
		expect(#views():GetChildren()).toBe(0)
	end)
end)

describe("PlotView after a rebirth", function()
	it("builds the pen of another player again before everybody's eyes", function()
		local plot = plotOf(1, OTHER, 1)
		start()
		frames(0.5)

		plot:SetAttribute("Rebirths", 2)
		frames(0.3)
		expect(looksOn(1)).toEqual({ "Look2", "Look3" })
		frames(PlotLooks.GrowSeconds)
		expect(looksOn(1)).toEqual({ "Look3" })
	end)

	it("puts up the front before the back, and leaves every part whole", function()
		local plot = plotOf(1, OTHER, 1)
		start()
		frames(0.5)
		plot:SetAttribute("Rebirths", 2)
		frames(PlotLooks.GrowSeconds / 2)

		local front, back = 0, 0
		local home = views():FindFirstChild("Plot1") :: Instance
		for _, child in views():GetChildren() do
			home = if child:FindFirstChild("Look3") then child else home
		end
		local model = assert(home:FindFirstChild("Look3"), "expected the new look") :: Model
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and part.Name == "Lamp" then
				front = part.Size.Y
			elseif part.Name == "MammothRibsBody" then
				back = (part :: BasePart).Size.Y
			end
		end
		expect(front > 0).toBe(false)
		expect(back < 1).toBe(true)
		frames(PlotLooks.GrowSeconds)
		expect(#lookOn(1):GetChildren() > 0).toBe(true)
	end)
end)

describe("PlotView after the player's rebirth", function()
	it("keeps the player's own pen as it was until the scene asks for it", function()
		local plot = plotOf(1, OWN, 1)
		start()
		frames(0.5)

		plot:SetAttribute("Rebirths", 2)
		frames(1)
		expect(looksOn(1)).toEqual({ "Look2" })
		ctx.PlotView.grow()
		frames(0.3)
		expect(looksOn(1)).toEqual({ "Look2", "Look3" })
	end)

	it("builds it by itself when no scene asks", function()
		local plot = plotOf(1, OWN, 1)
		start()
		frames(0.5)

		plot:SetAttribute("Rebirths", 2)
		frames(PlotLooks.HoldSeconds + 0.3)
		expect(looksOn(1)).toEqual({ "Look2", "Look3" })
	end)

	it("does not wait when the scene asked before the news came", function()
		local plot = plotOf(1, OWN, 1)
		start()
		frames(0.5)

		ctx.PlotView.grow()
		plot:SetAttribute("Rebirths", 2)
		frames(0.3)
		expect(looksOn(1)).toEqual({ "Look2", "Look3" })
	end)
end)

describe("PlotView after any rebirth", function()
	it("builds again a pen whose look does not change with this rebirth", function()
		local plot = plotOf(1, OTHER, 2)
		start()
		frames(0.5)

		plot:SetAttribute("Rebirths", 3)
		frames(0.3)
		expect(looksOn(1)).toEqual({ "Look3", "Look3" })
	end)

	it("changes at once with few effects", function()
		local plot = plotOf(1, OTHER, 1)
		start()
		local listener = assert(harness.stateListener, "expected ClientState to listen")
		local low = { sound = true, music = true, effects = "Low" }
		listener({ values = { settings = low }, cleared = {} })
		frames(0.5)

		plot:SetAttribute("Rebirths", 2)
		frames(0.1)
		expect(looksOn(1)).toEqual({ "Look3" })
	end)
end)

describe("PlotView promises", function()
	it(
		"shows only on the player's own pen what the next look brings, and with which rebirth",
		function()
			plotOf(1, OWN, 2)
			plotOf(2, OTHER, 2)
			start()
			frames(0.5)

			local shown = assert(token(), "expected the piece of the next look")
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
		local plot = plotOf(1, OWN, 8)
		start()
		frames(0.5)
		expect(token() ~= nil).toBe(true)

		plot:SetAttribute("Rebirths", 9)
		frames(0.5)
		-- It waits, as the pen does.
		expect(token()).toBeNil()
		ctx.PlotView.grow()
		frames(PlotLooks.GrowSeconds + 0.5)
		expect(looksOn(1)).toEqual({ "Look6" })
		expect(token()).toBeNil()
	end)
end)

describe("PlotView and the meshes", function()
	it("puts up what came and adds the rest when it comes", function()
		local waiting: thread? = nil
		harness.createMeshPart = function(meshId: string): BasePart
			if meshId == MapPieces.MammothRibs.MeshId then
				waiting = coroutine.running()
				coroutine.yield()
			end
			return Instance.new("Part")
		end
		plotOf(1, OTHER, 2)
		start()
		ClientHarness.advance(harness, 11)
		frames(0.5)
		expect(lookOn(1):FindFirstChild("MammothRibsBody")).toBeNil()
		expect(lookOn(1):FindFirstChild("Rail", true) == nil).toBe(true)

		task.spawn(assert(waiting, "expected the mesh to be asked for"))
		frames(0.5)
		expect(looksOn(1)).toEqual({ "Look3" })
		expect(lookOn(1):FindFirstChild("MammothRibsBody") ~= nil).toBe(true)
	end)
end)
