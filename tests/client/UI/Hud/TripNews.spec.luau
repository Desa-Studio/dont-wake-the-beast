--!strict
-- Tests for TripNews (spec 007, J2): what the player reads when a trip ends, one thing at a time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Trove = require(ReplicatedStorage.Packages.Trove)
local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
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
local root: Frame

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	screen = require(UI.Hud.TripNews).build(stage, ctx)
	root = screen.instance :: Frame
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- What the player reads now, or "" when nothing shows.
local function reads(): string
	return if root.Visible then table.concat(Probe.texts(root), " | ") else ""
end

local function lose(cause: string, count: number, speed: number)
	ClientHarness.notice(harness, { kind = "lost", cause = cause, count = count, speed = speed })
end

describe("TripNews", function()
	it("says why the beast woke up, then what comforts the player, then nothing", function()
		lose("holes", 4, 50)
		expect(reads()).toBe("It woke up! | 4 holes on the way")
		ClientHarness.advance(harness, 3.1)
		expect(reads()).toBe("+50 Speed! | So close!")
		ClientHarness.advance(harness, 2.5)
		expect(reads()).toBe("")
	end)

	it("says each cause in words", function()
		local expected: { [string]: string } = {
			speed = "Too slow! Train more!",
			jumps = "Carry it, don't jump!",
			rams = "A wild beast hit you",
			holes = "1 hole on the way",
			rocks = "1 rock on the way",
		}
		for cause, line in expected do
			lose(cause, 1, 0)
			expect(reads()).toBe(`It woke up! | {line}`)
			ClientHarness.advance(harness, 3.1)
			expect(reads()).toBe("")
		end
	end)
end)

describe("TripNews of a mother", function()
	it("says that she woke up, and that she gave up with what it paid", function()
		ClientHarness.notice(harness, { kind = "guard", event = "woke" })
		expect(reads()).toBe("Mom woke up! | Stay ahead of her!")
		ClientHarness.advance(harness, 3)
		ClientHarness.notice(harness, { kind = "guard", event = "first" })
		expect(reads()).toBe("Mom woke up! | Sprint to get away!")
		ClientHarness.advance(harness, 3)
		ClientHarness.notice(harness, { kind = "guard", event = "outran", coins = 1200 })
		expect(reads()).toBe("You got away! | Mom is asleep again! +1,200")
		ClientHarness.advance(harness, 3)
		ClientHarness.notice(harness, { kind = "guard", event = "danced" })
		expect(reads()).toBe("")
	end)
end)

describe("TripNews of a trip that went well", function()
	it("says how close it was, and what it paid", function()
		local expected: { [number]: string } = {
			[0] = "Just in time! +30",
			[1] = "1 second left! +30",
			[3] = "3 seconds left! +30",
		}
		for seconds, line in expected do
			ClientHarness.notice(harness, { kind = "close", seconds = seconds, coins = 30 })
			expect(reads()).toBe(`Phew! | {line}`)
			ClientHarness.advance(harness, 3)
		end
	end)

	it("says for a second that a Calm saved the beast", function()
		ClientHarness.notice(harness, { kind = "saved" })
		expect(reads()).toBe("Saved it! | ")
		ClientHarness.advance(harness, 1.1)
		expect(reads()).toBe("")
	end)

	it("says nothing of a bump", function()
		ClientHarness.notice(harness, { kind = "bump", hazard = "rock" })
		ClientHarness.advance(harness, 0.1)
		expect(reads()).toBe("")
	end)
end)

local function meet(obstacle: string)
	ClientHarness.notice(harness, { kind = "watch", obstacle = obstacle })
end

describe("TripNews of what is on the ground", function()
	it("names each, and what it does", function()
		local expected: { [string]: string } = {
			pothole = "Watch the holes! | They wake your beast!",
			rock = "Watch the rocks! | They wake your beast!",
			mud = "Watch the mud! | It slows you down!",
			noise = "Running is loud! | Walk near sleeping beasts!",
		}
		for obstacle, words in expected do
			meet(obstacle)
			expect(reads()).toBe(words)
			ClientHarness.advance(harness, 3)
			expect(reads()).toBe("")
		end
	end)

	-- It is told once in a life, and the potholes are where a beast is about to wake up.
	it("waits for longer than the rest behind an order", function()
		ctx.PanelControls.open("Shop")
		meet("pothole")
		ClientHarness.advance(harness, 12)
		ctx.PanelControls.close()
		ClientHarness.advance(harness, 0.1)
		expect(reads()).toBe("Watch the holes! | They wake your beast!")
	end)
end)

describe("TripNews of what is on the ground and of more", function()
	it("gives way to why the beast woke up, which names them too", function()
		meet("pothole")
		lose("holes", 3, 0)
		ClientHarness.advance(harness, 0.1)
		expect(reads()).toBe("It woke up! | 3 holes on the way")
		ClientHarness.advance(harness, 3.1)
		expect(reads()).toBe("")
	end)

	it("is said after why the beast woke up, if that was something else", function()
		meet("mud")
		lose("jumps", 5, 0)
		ClientHarness.advance(harness, 0.1)
		expect(reads()).toBe("It woke up! | Carry it, don't jump!")
		ClientHarness.advance(harness, 3.1)
		expect(reads()).toBe("Watch the mud! | It slows you down!")
	end)

	it("lets a mother speak at once, and is said whole after her", function()
		meet("rock")
		ClientHarness.advance(harness, 1)
		ClientHarness.notice(harness, { kind = "guard", event = "woke" })
		ClientHarness.advance(harness, 0.1)
		expect(reads()).toBe("Mom woke up! | Stay ahead of her!")
		ClientHarness.advance(harness, 2.5)
		expect(reads()).toBe("Watch the rocks! | They wake your beast!")
	end)
end)

describe("TripNews of two players", function()
	it("asks who is helped to stand still, once, and then says who it was", function()
		local view = { name = "Kid2", endsAt = harness.clock:now() + 2 }
		ShopSteps.pushRaw(harness, { helper = view })
		expect(reads()).toBe("Stand still! | Kid2 is helping!")
		ShopSteps.pushRaw(harness, {}, { "helper" })
		ClientHarness.notice(harness, { kind = "helped", name = "Kid2", isLast = false })
		ClientHarness.advance(harness, 2.1)
		expect(reads()).toBe("Thanks! | Kid2 helped you!")
		ClientHarness.advance(harness, 2.9)
		expect(reads()).toBe("")
	end)

	it("says it was saved at the last moment, and by whom", function()
		ClientHarness.notice(harness, { kind = "helped", name = "Kid2", isLast = true })
		expect(reads()).toBe("Saved it! | Kid2 helped you!")
	end)

	it("thanks who helped, with the coins if there are any", function()
		ClientHarness.notice(harness, { kind = "thanked", name = "Kid1", coins = 1250 })
		expect(reads()).toBe("Thanks! | You helped Kid1! +1,250")
		ClientHarness.advance(harness, 2.9)
		ClientHarness.notice(harness, { kind = "thanked", name = "Kid1", coins = 0 })
		expect(reads()).toBe("Thanks! | You helped Kid1!")
	end)
end)

describe("TripNews and the order to stand still", function()
	it("comes at once, over what it was saying", function()
		ClientHarness.notice(harness, { kind = "thanked", name = "Kid1", coins = 20 })
		ClientHarness.advance(harness, 0.5)
		ShopSteps.pushRaw(harness, { helper = { name = "Kid2", endsAt = harness.clock:now() + 2 } })
		expect(reads()).toBe("Stand still! | Kid2 is helping!")
		ClientHarness.advance(harness, 2.1)
		expect(reads()).toBe("Thanks! | You helped Kid1! +20")
	end)
end)

describe("TripNews when help begins over and over", function()
	it("comes each time, so that who carries it always reads what to do", function()
		local order = require(UI.Hud.DangerOrder).build(stage, ctx)
		local bar = { id = "b1", species = "meadow_common", value = 25, at = 1000, rate = 5 }
		bar.at = harness.clock:now()
		ShopSteps.pushRaw(harness, { trip = { bar }, calmCharges = 0 })
		ClientHarness.advance(harness, 0.1)
		local function isTold(): { boolean }
			return { (order.instance :: Frame).Visible, root.Visible }
		end
		expect(isTold()).toEqual({ true, false })
		for _ = 1, 3 do
			local view = { name = "Kid2", endsAt = harness.clock:now() + 2 }
			ShopSteps.pushRaw(harness, { helper = view })
			ClientHarness.advance(harness, 0.4)
			expect(isTold()).toEqual({ false, true })
			expect(reads()).toBe("Stand still! | Kid2 is helping!")
			ShopSteps.pushRaw(harness, {}, { "helper" })
			ClientHarness.advance(harness, 0.4)
			expect(isTold()).toEqual({ true, false })
		end
		order.destroy()
	end)
end)

describe("TripNews and a help it already told of", function()
	it("says nothing new when the state tells of the same help again", function()
		local view = { name = "Kid2", endsAt = harness.clock:now() + 4 }
		ShopSteps.pushRaw(harness, { helper = view })
		ClientHarness.advance(harness, 2.1)
		expect(reads()).toBe("")
		ShopSteps.pushRaw(harness, { helper = table.clone(view) })
		ClientHarness.advance(harness, 0.1)
		expect(reads()).toBe("")
	end)

	it("says it of the last one to help, once", function()
		for _, name in { "Kid2", "Kid3" } do
			local view = { name = name, endsAt = harness.clock:now() + 4 }
			ShopSteps.pushRaw(harness, { helper = view })
			ClientHarness.advance(harness, 0.1)
		end
		expect(reads()).toBe("Stand still! | Kid3 is helping!")
		ClientHarness.advance(harness, 2.1)
		expect(reads()).toBe("")
	end)

	it("goes when the help stops halfway", function()
		ShopSteps.pushRaw(harness, { helper = { name = "Kid2", endsAt = harness.clock:now() + 2 } })
		ClientHarness.advance(harness, 0.5)
		ShopSteps.pushRaw(harness, {}, { "helper" })
		ClientHarness.advance(harness, 0.6)
		expect(reads()).toBe("")
	end)
end)

describe("TripNews and the rest of the screen", function()
	it("waits behind a panel, and says it whole after", function()
		ctx.PanelControls.open("Shop")
		lose("speed", 0, 0)
		ClientHarness.advance(harness, 2)
		expect(reads()).toBe("")
		ctx.PanelControls.close()
		ClientHarness.advance(harness, 0.1)
		expect(reads()).toBe("It woke up! | Too slow! Train more!")
		ClientHarness.advance(harness, 2.8)
		expect(root.Visible).toBe(true)
	end)

	it("forgets what nobody could read for long", function()
		ctx.PanelControls.open("Shop")
		lose("speed", 0, 0)
		ClientHarness.advance(harness, 9)
		ctx.PanelControls.close()
		ClientHarness.advance(harness, 0.1)
		expect(reads()).toBe("")
	end)

	it("lets the order of another beast in danger speak first", function()
		local order = require(UI.Hud.DangerOrder).build(stage, ctx)
		local now = harness.clock:now()
		local beast = { id = "b1", species = "meadow_common", value = 10, at = now, rate = 5 }
		ShopSteps.pushRaw(harness, { trip = { beast }, calmCharges = 1 })
		lose("speed", 0, 0)
		ClientHarness.advance(harness, 0.1)
		expect(reads()).toBe("")
		ShopSteps.pushRaw(harness, { trip = {} })
		ClientHarness.advance(harness, 0.1)
		expect(reads()).toBe("It woke up! | Too slow! Train more!")
		order.destroy()
	end)
end)

describe("TripNews and the films", function()
	local trove: Packages.Trove

	beforeEach(function()
		trove = Trove.new()
	end)

	afterEach(function()
		trove:Destroy()
	end)

	-- A film of the HUD plays, without the camera; returns what ends it.
	local function play(): () -> ()
		local hud = Instance.new("Frame")
		hud.Parent = stage
		local film = require(UI.Hud.Film)
		local handle = film.new(stage, ctx, { name = "Film", hud = hud, raysAt = 0.5 }, trove)
		expect(handle.open(nil, true)).toBe(true)
		return handle.close
	end

	it("waits for the end of one, and says it whole", function()
		local close = play()
		ClientHarness.notice(harness, { kind = "close", seconds = 3, coins = 30 })
		ClientHarness.advance(harness, 3)
		expect(reads()).toBe("")
		close()
		ClientHarness.advance(harness, 0.1)
		expect(reads()).toBe("Phew! | 3 seconds left! +30")
		ClientHarness.advance(harness, 2.4)
		expect(root.Visible).toBe(true)
	end)
end)

describe("TripNews and the offer of a Second Chance", function()
	it("never covers it, and speaks once it is gone", function()
		screen.destroy()
		local offer = require(UI.Hud.SecondChanceButton).build(stage, ctx)
		screen = require(UI.Hud.TripNews).build(stage, ctx)
		root = screen.instance :: Frame
		local now = harness.clock:now()
		local window = { openedAt = now, endsAt = now + 5, requested = false }
		ShopSteps.pushRaw(harness, { escape = window })
		ClientHarness.advance(harness, 0.1)
		expect((offer.instance :: GuiObject).Visible).toBe(true)
		lose("speed", 0, 0)
		ClientHarness.advance(harness, 0.1)
		expect(reads()).toBe("")
		ShopSteps.pushRaw(harness, {}, { "escape" })
		expect(Stage.waitFor(function()
			ClientHarness.advance(harness, 0.01)
			return not (offer.instance :: GuiObject).Visible
		end)).toBe(true)
		ClientHarness.advance(harness, 0.1)
		expect(reads()).toBe("It woke up! | Too slow! Train more!")
		offer.destroy()
	end)
end)
