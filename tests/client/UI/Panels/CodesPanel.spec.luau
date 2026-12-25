--!strict
-- Tests for CodesPanel (spec 007, I1): the code goes to the server and the panel says what came of it;
-- the card of the friends is there for who may invite. The codes here are made up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local root: Instance
local watch: Probe.Watch

local function build()
	ctx = ClientHarness.boot(harness)
	screen = require(UI.Panels.CodesPanel).build(stage, ctx)
	root = screen.instance
	ctx.PanelControls.open("Codes")
end

local function box(): TextBox
	local found = root:FindFirstChildWhichIsA("TextBox", true)
	return assert(found, "expected the box of the code")
end

local function redeem(code: string)
	box().Text = code
	Probe.handlers(watch, root, "RedeemButton").activate(nil)
end

beforeEach(function()
	jest.resetModules()
	watch = Probe.watch()
	harness = ClientHarness.new()
	stage = Stage.mount()
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

describe("CodesPanel", function()
	it("says what the code gave and empties the box", function()
		build()
		local gifts = {
			{ { coins = 1500, chances = 0 }, "+1,500 coins!" },
			{ { coins = 0, chances = 1 }, "+1 Second Chance!" },
			{ { coins = 0, chances = 2 }, "+2 Second Chances!" },
			{ { coins = 200, chances = 1 }, "+200 coins and a Second Chance!" },
			{ { coins = 200, chances = 2 }, "+200 coins and 2 Second Chances!" },
		}
		for index, case in gifts :: { { any } } do
			harness.answers.RedeemCode = function()
				return { ok = true, value = case[1] }
			end
			redeem(`FAKECODE{index}`)
			expect({ case[2], Probe.shows(root, case[2]), box().Text }).toEqual({
				case[2],
				true,
				"",
			})
		end
	end)

	it("says why a code gave nothing and leaves it in the box", function()
		build()
		harness.answers.RedeemCode = function()
			return { ok = false, code = "already_redeemed" }
		end
		redeem("FAKEONE")
		expect(Probe.shows(root, "You already used it!")).toBe(true)
		expect(box().Text).toBe("FAKEONE")
	end)
end)

describe("CodesPanel and its box", function()
	it("forgets the last answer when it opens again", function()
		build()
		redeem("nope")
		expect(Probe.shows(root, "That code doesn't work.")).toBe(true)
		ctx.PanelControls.close()
		ctx.PanelControls.open("Codes")
		expect(Probe.shows(root, "That code doesn't work.")).toBe(false)
	end)

	it("waits for the answer with the button off", function()
		build()
		harness.answers.RedeemCode = function(): unknown
			return coroutine.yield()
		end
		redeem("FAKEONE")
		expect(Probe.isEnabled(root, "RedeemButton")).toBe(false)
		expect(Probe.buttonText(root, "RedeemButton")).toBe("Checking…")
	end)

	it("cuts what is longer than any code", function()
		build()
		box().Text = string.rep("A", 500)
		task.wait()
		expect(#box().Text).toBeLessThanOrEqual(20)
	end)
end)

describe("CodesPanel and the keyboard of a phone", function()
	it("rises until the box shows, and comes back", function()
		build()
		local frame = root :: Frame
		local holder = assert(root:FindFirstChild("FieldHolder", true), "expected the box") :: Frame
		local function keyboardAt(top: number?)
			for listener in table.clone(harness.keyboardListeners) do
				-- Roblox tells twice in a row: that it is there and where it is.
				listener(top)
				listener(top)
			end
			-- Longer than it takes to rise.
			Stage.playOut(0.3)
		end
		local bottom = holder.AbsolutePosition.Y + holder.AbsoluteSize.Y

		keyboardAt(bottom + 50)
		expect(frame.Position.Y.Offset).toBe(0)
		keyboardAt(bottom - 40)
		local risenBottom = holder.AbsolutePosition.Y + holder.AbsoluteSize.Y
		expect(risenBottom).toBeLessThan(bottom - 40)
		expect(risenBottom).toBeGreaterThan(bottom - 50)
		keyboardAt(nil)
		expect(frame.Position.Y.Offset).toBe(0)
		screen.destroy()
		expect(next(harness.keyboardListeners)).toBe(nil)
	end)
end)

describe("CodesPanel and the friends", function()
	it("counts them and opens the window of Roblox", function()
		build()
		ShopSteps.pushRaw(harness, { friends = 3 })
		expect(Probe.shows(root, "3/10")).toBe(true)
		Probe.handlers(watch, root, "InviteButton").activate(nil)
		expect(harness.invites.opened).toBe(1)
	end)

	it("says that all of them came", function()
		build()
		ShopSteps.pushRaw(harness, { friends = 10 })
		expect(Probe.shows(root, "Wow! All your friends came.")).toBe(true)
	end)

	it("shows nothing of it to who may not invite", function()
		harness.invites.canInvite = function()
			return false
		end
		build()
		expect(Probe.shows(root, "Bring a friend!")).toBe(false)
		expect(Probe.shows(root, "Got a code?")).toBe(true)
	end)
end)
