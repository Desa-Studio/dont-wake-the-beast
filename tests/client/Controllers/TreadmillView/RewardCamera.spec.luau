--!strict
-- Tests for the camera of a rebirth: it shows the new treadmill while it is put up and comes back; whoever
-- moves, or is busy, keeps their own.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TreadmillEffects = require(ReplicatedStorage.Shared.Config.TreadmillEffects)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local LOOK = TreadmillEffects.Reward
local PLOT = WorldLayout.plot(1)
local TREADMILL = Vector3.new(PLOT.treadmill.x, 0, PLOT.treadmill.z)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
-- Where the camera is put, or "own" while it is Roblox's; whether it lets itself be moved.
local camera: CFrame | "own"
local obeys: boolean
-- How many the player has.
local rebirths: number

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	camera, obeys, rebirths = "own", true, 0
	-- Reason: the context is read only for the game; a test gives it a camera.
	local open = ctx :: any
	open.deps.film = function(at: CFrame?): boolean
		if at and not obeys then
			return false
		end
		camera = at or "own"
		return true
	end
	harness.ownPosition = Steps.home
	Steps.push(harness, { plot = 1, pen = {}, rebirths = 0 })
	ClientHarness.advance(harness, 0.1)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Fires frames for `seconds`.
local function pass(seconds: number)
	for _ = 1, math.round(seconds * 20) do
		ClientHarness.advance(harness, 0.05)
	end
end

local function rebirth()
	rebirths += 1
	Steps.push(harness, { rebirths = rebirths })
end

local function clear(key: string)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = {}, cleared = { key } })
end

describe("RewardCamera", function()
	it("looks at the face of the new treadmill while it is put up", function()
		rebirth()
		pass(LOOK.Glide + 0.1)
		local at = camera :: CFrame
		expect(at).never.toBe("own")
		-- The beast faces the pen, and the camera is on that side.
		expect(at.Position.Z).toBeGreaterThan(TREADMILL.Z + 5)
		local seen = at:PointToObjectSpace(TREADMILL + Vector3.yAxis * LOOK.Look.Y)
		expect(seen.Z).toBeLessThan(-5)
		expect(math.abs(seen.X)).toBeLessThan(-seen.Z / 2)
	end)

	it("lasts about two seconds, the time the treadmill takes and little more", function()
		rebirth()
		pass(TreadmillEffects.MountSeconds + 0.1)
		expect(camera).never.toBe("own")
		pass(LOOK.Seconds - TreadmillEffects.MountSeconds)
		expect(camera).toBe("own")
		expect(LOOK.Seconds).toBeLessThanOrEqual(2.3)
	end)

	it("leaves the camera to a film that takes it over, without giving it back", function()
		rebirth()
		pass(LOOK.Glide + 0.1)
		local Film = require(StarterPlayer.StarterPlayerScripts.Client.UI.Hud.Film)
		jest.spyOn(Film, "isShooting").mockReturnValue(true)
		local ofFilm = CFrame.new(1, 2, 3)
		camera = ofFilm

		pass(LOOK.Seconds)
		expect(camera).toBe(ofFilm)
	end)

	it("comes back to where it was before it lets go", function()
		local own = (workspace.CurrentCamera :: Camera).CFrame
		rebirth()
		local last: CFrame? = nil
		for _ = 1, 60 do
			ClientHarness.advance(harness, 0.05)
			last = if camera == "own" then last else camera :: CFrame
		end
		expect(camera).toBe("own")
		expect(((last :: CFrame).Position - own.Position).Magnitude).toBeLessThan(
			(TREADMILL + LOOK.From - own.Position).Magnitude / 4
		)
	end)
end)

describe("RewardCamera and the window", function()
	it("waits for it to close, but not for long", function()
		ctx.PanelControls.open("Rebirth")
		rebirth()
		pass(0.1)
		expect(camera).toBe("own")
		ctx.PanelControls.close()
		pass(0.1)
		expect(camera).never.toBe("own")

		pass(3)
		ctx.PanelControls.open("Rebirth")
		rebirth()
		pass(1)
		ctx.PanelControls.close()
		pass(0.5)
		expect(camera).toBe("own")
	end)
end)

describe("RewardCamera and the player", function()
	it("lets go at once of who walks", function()
		rebirth()
		pass(0.5)
		expect(camera).never.toBe("own")
		harness.ownPosition = Steps.home + Vector3.xAxis
		pass(0.05)
		expect(camera).toBe("own")
	end)

	it("lets go at once of who presses or looks around, and does not come again", function()
		rebirth()
		pass(0.5)
		expect(camera).never.toBe("own")
		ClientHarness.take(harness)
		expect(camera).toBe("own")
		pass(0.5)
		expect(camera).toBe("own")
	end)

	it("does not begin for who pressed while it waited", function()
		ctx.PanelControls.open("Rebirth")
		rebirth()
		pass(0.1)
		ClientHarness.take(harness)
		ctx.PanelControls.close()
		pass(0.3)
		expect(camera).toBe("own")
	end)

	it("lets go at once of who starts to train", function()
		rebirth()
		pass(0.5)
		Steps.push(harness, { training = { speed = 0, at = 1000, rate = 5, boostedUntil = 0 } })
		expect(camera).toBe("own")
	end)
end)

describe("RewardCamera and who is busy", function()
	it("does not begin for who carries, trains or is out", function()
		local cases: { [string]: () -> () } = {
			trip = function()
				Steps.push(harness, Steps.trip(1))
			end,
			training = function()
				local training = { speed = 0, at = 1000, rate = 5, boostedUntil = 0 }
				Steps.push(harness, { training = training })
			end,
			out = function()
				harness.ownPosition = Steps.wild
			end,
		}
		for name, busy in cases do
			busy()
			pass(0.1)
			rebirth()
			pass(0.5)
			expect(`{name} {camera == "own"}`).toBe(`{name} true`)
			for _, key in { "trip", "cart", "training" } do
				clear(key)
			end
			harness.ownPosition = Steps.home
			pass(1)
		end
	end)

	it("does nothing for who asked for less motion", function()
		obeys = false
		rebirth()
		pass(0.5)
		expect(camera).toBe("own")
	end)

	it("does nothing for the rebirths a player comes with", function()
		clear("rebirths")
		pass(0.1)
		Steps.push(harness, { rebirths = 4 })
		pass(0.5)
		expect(camera).toBe("own")
	end)
end)

describe("RewardCamera and a Legendary", function()
	local NEWS = { species = "meadow_legendary", biome = "Meadow" }

	it("leaves the camera to its scene", function()
		rebirth()
		pass(0.5)
		Steps.push(harness, { legendary = NEWS })
		expect(camera).toBe("own")
		pass(0.5)
		expect(camera).toBe("own")
	end)

	it("does not begin while that scene may be on", function()
		Steps.push(harness, { legendary = NEWS })
		pass(1)
		rebirth()
		pass(0.5)
		expect(camera).toBe("own")

		pass(6)
		rebirth()
		pass(0.5)
		expect(camera).never.toBe("own")
	end)
end)
