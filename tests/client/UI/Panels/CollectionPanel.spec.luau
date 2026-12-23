--!strict
-- Tests for CollectionPanel: what the player has of each biome, what they miss and the reward of
-- having it all (decision D95).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Device = require(ReplicatedStorage.Tests.client.Device)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local FakeCreature = require(ReplicatedStorage.Tests.fakes.FakeCreature)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local MEADOW = { "meadow_common", "meadow_uncommon", "meadow_rare", "meadow_epic" }

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local watch: Probe.Watch

local function mount()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	watch = Probe.watch()
	screen = require(UI.Panels.CollectionPanel).build(stage, ctx)
	ctx.PanelControls.open("Index")
	task.wait()
end

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	mount()
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- Sends a collection with the first `count` species of Meadow, and `claimed` biomes.
local function push(count: number, claimed: { [string]: boolean }?, form: string?)
	local obtained = {}
	for index = 1, count do
		obtained[MEADOW[index]] = { [form or "Normal"] = true }
	end
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	local collection = { obtained = obtained, claimed = claimed or {} }
	listener({ values = { collection = collection }, cleared = {} })
end

local function find(name: string, parent: Instance?): GuiObject
	local found = (parent or screen.instance):FindFirstChild(name, true)
	assert(found and found:IsA("GuiObject"), `expected a piece named {name}`)
	return found
end

local function drawingOf(species: string): ViewportFrame
	local view = find("Drawing", find(`{species}Card`))
	assert(view:IsA("ViewportFrame"), "expected a drawing")
	return view
end

-- How many drawings of beasts the panel holds.
local function drawings(): number
	local count = 0
	for _, piece in screen.instance:GetDescendants() do
		count += if piece:IsA("ViewportFrame") and piece.Name == "Drawing" then 1 else 0
	end
	return count
end

local function press(name: string)
	Probe.handlers(watch, screen.instance, name).activate(nil)
end

describe("CollectionPanel before the state", function()
	it("says it is loading before the state arrives", function()
		local loading = Probe.shows(screen.instance, Copy.Collection.Loading)
		local hidden = not find("Reward").Visible and not find("ProgressBar").Visible
		local waiting = screen.instance:FindFirstChild("WaitingCard", true)

		push(1)

		expect({ loading = loading, hidden = hidden }).toEqual({ loading = true, hidden = true })
		expect(waiting).never.toBeNil()
		expect(screen.instance:FindFirstChild("WaitingCard", true)).toBeNil()
		expect(Probe.shows(screen.instance, Copy.Collection.Loading)).toBe(false)
		expect(Probe.shows(screen.instance, "1/4")).toBe(true)
	end)
end)

describe("CollectionPanel cards", function()
	it("shows a silhouette for a species the player never had", function()
		push(1)

		local has, misses = find("meadow_commonCard"), find("meadow_epicCard")
		expect(drawingOf("meadow_common").ImageColor3).toBe(WHITE)
		expect(Probe.shows(has, "Meadow Snoozer")).toBe(true)
		expect(Probe.shows(has, "1/s")).toBe(true)
		expect(drawingOf("meadow_epic").ImageColor3).toBe(BLACK)
		expect(Probe.shows(misses, "?")).toBe(true)
		expect(Probe.shows(misses, "Epic")).toBe(true)
		expect(Probe.shows(misses, "Thundernap")).toBe(false)
		expect(find("Missing", misses).Visible).toBe(true)
	end)

	it("lights the mutation the player got", function()
		push(1, nil, "Golden")

		local card = find("meadow_commonCard")
		local lit = {}
		for _, mutation in { "Golden", "Crystal", "Shadow" } do
			local gem = find(mutation, card)
			lit[mutation] = find("Stone", gem).Visible and not find("Hole", gem).Visible
		end
		expect(lit).toEqual({ Golden = true, Crystal = false, Shadow = false })
	end)

	it("shows the real chance of each mutation", function()
		local CollectionPanel = require(UI.Panels.CollectionPanel)
		for mutation, config in Mutations :: { [Beast.Mutation]: Mutations.MutationConfig } do
			local text = CollectionPanel.chanceOf(mutation)
			local number = assert(string.match(text, "([%d%.]+)%%$"), "expected a percentage")
			expect(tonumber(number)).toBeCloseTo(config.Chance * 100)
			expect(string.sub(text, 1, #mutation)).toBe(mutation)
			expect(Probe.shows(find("Legend"), text)).toBe(true)
		end
	end)
end)

describe("CollectionPanel cards and taps", function()
	it("has a beast the player has hop, and not a shadow", function()
		push(1)
		local mine = find("Beast", find("meadow_commonCard"))
		local other = find("Beast", find("meadow_rareCard"))

		press("meadow_rareCard")
		press("meadow_commonCard")

		expect(Stage.waitFor(function()
			return mine.Position.Y.Offset < -5
		end)).toBe(true)
		expect(other.Position.Y.Offset).toBe(0)
	end)
end)

describe("CollectionPanel reward", function()
	it("offers the reward only with four of four", function()
		local claim = jest.spyOn(ctx.CollectionControls, "claim").mockImplementation(function() end)
		push(3)
		local short = Probe.buttonText(screen.instance, "RewardButton")
		local enabled = Probe.isEnabled(screen.instance, "RewardButton")
		press("RewardButton")
		local early = #claim.mock.calls

		push(4)
		press("RewardButton")

		expect({ short, enabled, early } :: { any }).toEqual({ "Catch 1 more", false, 0 })
		expect(Probe.buttonText(screen.instance, "RewardButton")).toBe("Claim +5,000")
		expect(claim).toHaveBeenCalledWith("Meadow")
	end)

	it("marks a claimed reward", function()
		push(4, { Meadow = true })

		expect(find("RewardButton").Visible).toBe(false)
		expect(Probe.shows(screen.instance, Copy.Collection.Claimed)).toBe(true)
	end)

	it("offers nothing for the Legendary beasts", function()
		push(4)

		press("LegendaryTab")

		expect(find("Reward").Visible).toBe(false)
		expect(Probe.shows(screen.instance, Copy.Collection.LegendaryNote)).toBe(true)
		expect(Probe.shows(screen.instance, "0/3")).toBe(true)
	end)
end)

describe("CollectionPanel answers", function()
	-- The toasts asked for from now on, as "tone: text".
	local function toasts(): { string }
		local shown: { string } = {}
		jest.spyOn(require(UI.Primitives.Toast), "show")
			.mockImplementation(function(text: string, tone: string)
				table.insert(shown, `{tone}: {text}`)
			end)
		return shown
	end

	it("tells why a claim was refused", function()
		local shown = toasts()
		harness.answers.ClaimCollectionReward = function()
			return Result.fail("already_claimed")
		end
		push(4)

		press("RewardButton")

		expect(shown).toEqual({ "bad: You already got this reward." })
		expect(Probe.isEnabled(screen.instance, "RewardButton")).toBe(true)
	end)

	it("celebrates the coins of a reward", function()
		local shown = toasts()
		harness.answers.ClaimCollectionReward = function()
			return Result.ok(5000)
		end
		push(4)

		press("RewardButton")

		expect(shown).toEqual({ "good: +5,000 coins!" })
		expect(find("Burst").Visible).toBe(true)
	end)
end)

describe("CollectionPanel tabs", function()
	it("opens on the biome whose reward waits", function()
		push(4)
		press("SwampTab")
		local other = screen.instance:FindFirstChild("swamp_commonCard", true)
		ctx.PanelControls.close()
		Stage.waitFor(function()
			return drawings() == 0
		end)

		ctx.PanelControls.open("Index")
		task.wait()

		expect(other).never.toBeNil()
		expect(find("meadow_commonCard").Visible).toBe(true)
	end)

	it("lets the player look at a closed biome and leads to the biomes", function()
		push(0)

		press("SwampTab")

		expect(drawingOf("swamp_common").ImageColor3).toBe(BLACK)
		expect(Probe.shows(screen.instance, "Unlock Swamp to find these")).toBe(true)
		press("RewardButton")
		expect(ctx.PanelControls.current()).toBe("Biomes")
	end)
end)

describe("CollectionPanel drawings", function()
	it("destroys its drawings when it closes", function()
		push(2)
		local open = drawings()

		ctx.PanelControls.close()

		expect(open).toBe(4)
		expect(Stage.waitFor(function()
			return drawings() == 0
		end)).toBe(true)
	end)

	it("takes no animated place from the beasts of the world", function()
		screen.destroy()
		stage:Destroy()
		ClientHarness.destroy(harness)
		jest.resetModules()
		harness = ClientHarness.new()
		harness.creatures = { meadow_common = FakeCreature }
		mount()
		push(4)

		local Drawings = require(
			StarterPlayer.StarterPlayerScripts.Client.Controllers.BeastView.CreatureDrawings
		)
		local model = assert(drawingOf("meadow_common"):FindFirstChildOfClass("Model"), "no beast")
		expect(ctx.BeastView.isCreature("meadow_common")).toBe(true)
		-- One that moves has a clip.
		expect(Drawings.clipOf(model)).toBeNil()
	end)
end)

describe("CollectionPanel and a creature that comes late", function()
	it("changes the blocks of a beast for its creature when it arrives", function()
		screen.destroy()
		stage:Destroy()
		ClientHarness.destroy(harness)
		jest.resetModules()
		harness = ClientHarness.new()
		harness.creatures = { meadow_common = FakeCreature }
		local arrived = false
		harness.createMeshPart = function(meshId: string): BasePart
			while not arrived do
				task.wait()
			end
			local part = Instance.new("Part")
			part.Name = meshId
			return part
		end
		mount()
		push(1)
		local early = drawingOf("meadow_common"):FindFirstChild("FarSleep", true)

		arrived = true

		expect(early).toBeNil()
		expect(Stage.waitFor(function()
			ClientHarness.check(harness)
			return drawingOf("meadow_common"):FindFirstChild("FarSleep", true) ~= nil
		end)).toBe(true)
		expect(drawings()).toBe(4)
	end)
end)

describe("CollectionPanel on a phone", function()
	it("shows the reward button without scrolling on the phone", function()
		jest.resetModules()
		local device = Device.mount(ClientHarness.new(), Device.Screens.Phone)
		local listener = assert(device.harness.stateListener, "expected ClientState")
		local collection = { obtained = {}, claimed = {} }
		listener({ values = { collection = collection }, cleared = {} })
		device.ctx.PanelControls.open("Index")
		local button: Device.Piece? = nil
		Stage.waitFor(function()
			for _, piece in Device.pieces(device) do
				if string.find(piece.name, "RewardButton$") then
					button = piece
				end
			end
			return button ~= nil and not button.spills
		end)
		device.destroy()

		local found = assert(button, "expected the button of the reward")
		expect(found.scrolls).toBe(false)
		expect(found.spills).toBe(false)
		expect(found.seen).toEqual(found.rect)
	end)
end)
