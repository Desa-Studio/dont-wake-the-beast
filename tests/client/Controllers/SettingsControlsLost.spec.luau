--!strict
-- Tests for SettingsControls when the answer of the server gets lost (decision D129): the change goes
-- again, and the server is heard again once it answers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local harness: ClientHarness.Harness
local settings: ClientContext.SettingsControlsController

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	settings = ClientHarness.boot(harness).SettingsControls
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Every setting, with the pajamas on.
local function whole(sound: boolean, music: boolean, effects: string): { [string]: unknown }
	return { sound = sound, music = music, effects = effects, pajamas = true }
end

-- The server says what the player has saved.
local function arrive(sound: boolean, music: boolean, effects: string)
	local listener = assert(harness.stateListener, "expected ClientState to listen")
	local values = { settings = whole(sound, music, effects) }
	listener({ values = values, cleared = {} })
end

-- What each request for the settings carried, in order.
local function sent(): { unknown }
	local all = {}
	for _, request in harness.sent do
		if request.name == "SetSettings" then
			table.insert(all, request.args)
		end
	end
	return all
end

local function advance(seconds: number)
	ClientHarness.advance(harness, seconds)
end

-- The server takes no notice of any change until the returned function is called.
local function lose(): () -> ()
	harness.answers.SetSettings = function(): unknown
		return coroutine.yield()
	end
	return function()
		harness.answers.SetSettings = nil
	end
end

describe("SettingsControls when an answer never comes", function()
	it("sends the change again after eight seconds, and hears the server again", function()
		arrive(true, true, "Auto")
		local recover = lose()
		settings.setSound(false)
		advance(7.9)
		expect(#sent()).toBe(1)
		advance(0.1)
		-- What the server still has is older than what the player chose.
		arrive(true, true, "Auto")
		expect(settings.get().sound).toBe(false)
		recover()

		advance(2)

		expect(sent()).toEqual({ { sound = false }, { sound = false } })
		-- Nothing of its own is left: from here on, what the server says goes.
		arrive(true, false, "Low")
		expect(settings.get()).toEqual(whole(true, false, "Low"))
	end)

	it("sends the value of now, once, when several were lost", function()
		arrive(true, true, "Auto")
		local recover = lose()
		settings.setEffects("Low")
		advance(1)
		settings.setEffects("High")
		advance(1)
		settings.setMusic(false)
		expect(#sent()).toBe(3)
		recover()

		for _ = 1, 20 do
			advance(1)
		end

		local last = sent()[4] :: { [string]: unknown }
		expect(last.effects).toBe("High")
		arrive(true, true, "Low")
		expect(settings.get()).toEqual(whole(true, true, "Low"))
	end)
end)

describe("SettingsControls when three answers in a row are lost", function()
	it("still sends what is left once the server answers", function()
		arrive(true, true, "Auto")
		local waiting: { thread } = {}
		harness.answers.SetSettings = function(): unknown
			table.insert(waiting, coroutine.running())
			return coroutine.yield()
		end
		-- At 0, 1 and 3 s, each in a request of its own.
		settings.setSound(false)
		advance(1)
		settings.setMusic(false)
		advance(2)
		settings.setEffects("Low")
		expect(#sent()).toBe(3)
		-- The first two are lost at 8 and 9 s and go together at 10 s; the third is lost at 11 s.
		advance(5)
		advance(1)
		advance(1)
		advance(1)
		expect(sent()[4]).toEqual({ sound = false, music = false })
		advance(0.5)

		task.spawn(waiting[4], { ok = true, value = true })
		advance(2)

		expect(sent()[5]).toEqual({ effects = "Low" })
	end)
end)

describe("SettingsControls after the limit of an answer", function()
	it("takes no notice of an answer that comes after the limit", function()
		arrive(true, true, "Auto")
		local waiting: { thread } = {}
		harness.answers.SetSettings = function(): unknown
			table.insert(waiting, coroutine.running())
			return coroutine.yield()
		end
		settings.setSound(false)
		advance(8)
		task.spawn(waiting[1], { ok = false, code = "not_ready" })
		advance(2)
		expect(#sent()).toBe(2)

		-- The second one is still on its way: the late answer to the first did not end its wait.
		arrive(true, true, "Auto")
		expect(settings.get().sound).toBe(false)
		task.spawn(waiting[2], { ok = true, value = true })
		advance(4)

		expect(#sent()).toBe(2)
	end)

	it("stops after three lost answers", function()
		arrive(true, true, "Auto")
		lose()
		settings.setSound(false)
		for _ = 1, 60 do
			advance(1)
		end

		expect(#sent()).toBe(3)
	end)
end)
