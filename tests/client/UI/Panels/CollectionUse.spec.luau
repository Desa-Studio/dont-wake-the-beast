--!strict
-- Tests for CollectionPanel in use: the tabs it turns to, a claim that waits, its cameras and the room
-- it leaves between what a finger presses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Device = require(ReplicatedStorage.Tests.client.Device)
local Touches = require(ReplicatedStorage.Tests.client.Touches)
local CollectionStage = require(ReplicatedStorage.Tests.client.UI.Panels.CollectionStage)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local BLACK = Color3.new(0, 0, 0)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local screen: ClientContext.ScreenHandle
local mounted: CollectionStage.Mounted

local function mount()
	mounted = CollectionStage.mount(harness)
	ctx, screen = mounted.ctx, mounted.screen
end

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	mount()
end)

afterEach(function()
	CollectionStage.destroy(mounted)
end)

local function push(count: number, claimed: { [string]: boolean }?, form: string?)
	CollectionStage.push(mounted, count, claimed, form)
end

local function find(name: string, parent: Instance?): GuiObject
	return CollectionStage.find(mounted, name, parent)
end

local function drawingOf(species: string): ViewportFrame
	return CollectionStage.drawingOf(mounted, species)
end

local function drawings(): number
	return CollectionStage.drawings(mounted)
end

local function press(piece: string)
	CollectionStage.press(mounted, piece)
end

describe("CollectionPanel tabs", function()
	it("throws away the drawings of the tab it leaves", function()
		push(2)

		press("SwampTab")

		expect(drawings()).toBe(4)
		expect(screen.instance:FindFirstChild("meadow_commonCard", true)).toBeNil()
		expect(screen.instance:FindFirstChild("swamp_commonCard", true)).never.toBeNil()
	end)

	it("turns to the reward that comes with the state", function()
		ctx.PanelControls.close()
		require(UI.Panels.CollectionPanel).turnTo("Canyon")
		Stage.waitFor(function()
			return screen.instance:FindFirstChild("WaitingCard", true) == nil
		end)
		ctx.PanelControls.open("Index")
		task.wait()

		push(4)

		expect(find("meadow_commonCard").Visible).toBe(true)
	end)

	it("stays on the tab the player pressed when the state comes", function()
		press("SwampTab")

		push(4)

		expect(find("swamp_commonCard").Visible).toBe(true)
	end)
end)

describe("CollectionPanel tabs and rewards", function()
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

local answer: (result: unknown) -> ()

-- Has the reward of Meadow asked for, and the server hold its answer.
local function ask()
	harness.answers.ClaimCollectionReward = function(): unknown
		local waiting = coroutine.running()
		answer = function(result: unknown)
			task.spawn(waiting, result)
		end
		return coroutine.yield()
	end
	push(4)
	press("RewardButton")
end

-- What the button of the reward says and whether it can be pressed.
local function reward(): { any }
	local text = Probe.buttonText(screen.instance, "RewardButton")
	return { text, Probe.isEnabled(screen.instance, "RewardButton") }
end

describe("CollectionPanel while a claim waits", function()
	beforeEach(ask)

	it("says so until the state shows it collected", function()
		local asked = reward()
		answer(Result.ok(5000))
		local paid = reward()
		push(4, { Meadow = true })

		expect(asked).toEqual({ Copy.Collection.Claiming, false })
		expect(paid).toEqual({ Copy.Collection.Claiming, false })
		expect(find("Claimed").Visible).toBe(true)
	end)

	it("still says so back from another tab", function()
		press("SwampTab")
		press("MeadowTab")
		local back = reward()

		answer(Result.fail("internal"))

		expect(back).toEqual({ Copy.Collection.Claiming, false })
		expect(reward()).toEqual({ "Claim +5,000", true })
	end)

	it("takes an answer that comes with the panel closed", function()
		ctx.PanelControls.close()
		Stage.waitFor(function()
			return drawings() == 0
		end)
		answer(Result.ok(5000))
		push(4, { Meadow = true })

		ctx.PanelControls.open("Index")
		task.wait()

		expect(find("Claimed").Visible).toBe(true)
		expect(find("RewardButton").Visible).toBe(false)
		expect(drawings()).toBe(4)
	end)
end)

describe("CollectionPanel requests", function()
	it("sends one request for a double tap", function()
		harness.answers.ClaimCollectionReward = function()
			return Result.fail("internal")
		end
		push(4)

		press("RewardButton")
		ClientHarness.advance(harness, 0.1)
		press("RewardButton")

		expect(#harness.sent).toBe(1)
	end)

	it("lets the player try again after a refusal", function()
		harness.answers.ClaimCollectionReward = function()
			return Result.fail("internal")
		end
		push(4)

		press("RewardButton")
		ClientHarness.advance(harness, 1)
		expect(reward()).toEqual({ "Claim +5,000", true })
		press("RewardButton")

		expect(#harness.sent).toBe(2)
	end)

	it("ignores a broken state", function()
		Probe.muteLog()
		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		listener({ values = { collection = { obtained = 0 / 0 } }, cleared = {} })
		local early = Probe.shows(screen.instance, Copy.Collection.Loading)
		push(2)

		listener({ values = { collection = { obtained = {}, claimed = "all" } }, cleared = {} })

		expect(early).toBe(true)
		expect(Probe.shows(screen.instance, "2/4")).toBe(true)
	end)
end)

describe("CollectionPanel cameras", function()
	it("aims a drawing again only when its shape changes", function()
		push(1)
		task.wait()
		local view = drawingOf("meadow_common")
		local camera = assert(view.CurrentCamera, "expected a camera")
		camera.CFrame = CFrame.identity
		local size = view.AbsoluteSize

		local scale = Instance.new("UIScale")
		scale.Scale = 0.5
		scale.Parent = mounted.stage
		local shrank = Stage.waitFor(function()
			return view.AbsoluteSize.X < size.X * 0.6
		end)
		-- A signal of a property may come a frame after it.
		Stage.pass(6)
		local same = camera.CFrame
		find("meadow_commonCard").Size = UDim2.fromOffset(300, 170)
		local moved = Stage.waitFor(function()
			return camera.CFrame ~= CFrame.identity
		end)

		expect(shrank).toBe(true)
		expect(same).toBe(CFrame.identity)
		expect(moved).toBe(true)
	end)
end)

describe("CollectionPanel and the fingers", function()
	for _, name in { "Phone", "Notch", "Tablet" } do
		it(`leaves 8 real px between its buttons on {name}`, function()
			jest.resetModules()
			local device = Device.mount(ClientHarness.new(), Device.Screens[name])
			local listener = assert(device.harness.stateListener, "expected ClientState")
			local collection = { obtained = {}, claimed = {} }
			listener({ values = { collection = collection }, cleared = {} })
			device.ctx.PanelControls.open("Index")
			Stage.still(device.area)
			local near = "nothing measured"
			Stage.waitFor(function()
				near = Touches.near(device, 8)
				return Device.isShown(device, "meadow_epicCard") and near == ""
			end)
			device.destroy()

			expect(near).toBe("")
		end)
	end
end)
