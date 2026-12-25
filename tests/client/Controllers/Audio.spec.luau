--!strict
-- Tests for Audio: what plays, when and how loud. Each cue has one AudioPlayer, so a sound never
-- plays over itself; the loops, the two groups and what joining does have their own tests here, and
-- the snore of the nearest beast in Audio/Snore.spec.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local SoundSteps = require(ReplicatedStorage.Tests.client.SoundSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local BUMP = { kind = "bump", hazard = "pothole" }
local TRAINING = { speed = 100, at = 1000, rate = 5, boostedUntil = 0 }

local s: SoundSteps.Steps

beforeEach(function()
	jest.resetModules()
	s = SoundSteps.new()
end)

afterEach(function()
	SoundSteps.destroy(s)
end)

describe("Audio", function()
	it("has a row in Config/Sounds for every asset, and the other way round", function()
		local Assets = require(StarterPlayer.StarterPlayerScripts.Client.UI.Assets)
		local assets, rows = {}, {}
		for name in Assets.Sounds do
			assets[name] = true
		end
		for name in Sounds do
			rows[name] = true
		end

		expect(assets).toEqual(rows)
	end)

	it("plays each cue once", function()
		SoundSteps.boot(s)
		SoundSteps.join(s)
		local heard = { "Music" }
		for _, cue in SoundSteps.Cues do
			SoundSteps.quiet(s)
			cue.run(s)
			expect({ cue = cue.name, playing = SoundSteps.playing(s) }).toEqual({
				cue = cue.name,
				playing = { cue.name },
			})
			table.insert(heard, cue.name)
		end

		-- Every sound of the table was heard here but the two loops that need a test of their own.
		local missing = {}
		for name in Sounds do
			if not table.find(heard, name) then
				table.insert(missing, name)
			end
		end
		table.sort(missing)
		expect(missing).toEqual({ "Snore", "Treadmill" })
	end)
end)

describe("Audio of the free Second Chance", function()
	it("plays the free Second Chance as any other that saves a beast", function()
		SoundSteps.boot(s)
		SoundSteps.join(s)
		SoundSteps.quiet(s)
		ClientHarness.notice(
			s.harness,
			{ kind = "purchase", key = "SecondChance", outcome = "first" }
		)
		expect(SoundSteps.playing(s)).toEqual({ "Rescue" })
	end)
end)

describe("Audio of one sound", function()
	it("stays silent and warns once without an id", function()
		s.harness.sounds = { Bump = "", Tantrum = "rbxassetid://9118823102" }
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		SoundSteps.boot(s)

		ClientHarness.notice(s.harness, BUMP)
		ClientHarness.notice(s.harness, BUMP)

		expect(SoundSteps.player(s, "Bump")).toBeNil()
		expect(warn).toHaveBeenCalledTimes(1)
	end)

	it("plays the steps of a mother louder the closer she is", function()
		SoundSteps.boot(s)
		local full = Sounds.GuardStep.Volume * Sounds.GuardStep.Gain
		for _, close in { 0.25, 1, 0.5 } do
			s.harness.clock:advance(1)
			s.ctx.GuardView.Stepped:Fire(close)
			local player = assert(SoundSteps.player(s, "GuardStep"), "expected the sound")
			expect(player.Volume).toBeCloseTo(full * close, 3)
		end
	end)

	it("does not stack the same sound", function()
		SoundSteps.boot(s)
		SoundSteps.quiet(s)
		ClientHarness.notice(s.harness, BUMP)
		SoundSteps.quiet(s)

		ClientHarness.notice(s.harness, BUMP)
		expect(SoundSteps.playing(s)).toEqual({})
		s.harness.clock:advance(Sounds.Bump.GapSeconds)
		ClientHarness.notice(s.harness, BUMP)

		expect(SoundSteps.playing(s)).toEqual({ "Bump" })
		expect(#s.harness.viewRoot:QueryDescendants("#Bump")).toBe(1)
	end)
end)

describe("Audio when the player joins", function()
	it("plays nothing when the player joins", function()
		SoundSteps.boot(s)

		SoundSteps.send(s, {
			trip = { SoundSteps.carried("a", 20) },
			cart = SoundSteps.cart("out", 10),
			legendary = { species = "swamp_legendary", biome = "Swamp" },
		})
		SoundSteps.join(s, { cart = SoundSteps.cart("out", 10) })
		ClientHarness.check(s.harness)

		expect(SoundSteps.playing(s)).toEqual({ "Music" })
	end)
end)

describe("Audio of the tutorial", function()
	local function reach(step: number?)
		s.harness.clock:advance(1)
		SoundSteps.quiet(s)
		if step then
			SoundSteps.send(s, { tutorial = { step = step, goal = "train" } })
		else
			SoundSteps.send(s, {}, { "tutorial" })
		end
	end

	it("tells that the player is fast enough, which nothing else does", function()
		SoundSteps.boot(s)
		SoundSteps.join(s, { tutorial = { step = 4, goal = "train" } })
		reach(4)
		expect(SoundSteps.playing(s)).toEqual({})
		reach(5)
		expect(SoundSteps.playing(s)).toEqual({ "Upgrade" })
	end)

	it("leaves the other steps to the sound of what the player did", function()
		SoundSteps.boot(s)
		SoundSteps.join(s, { tutorial = { step = 1, goal = "capture" } })
		for step = 2, 4 do
			reach(step)
			expect(SoundSteps.playing(s)).toEqual({})
		end
		reach(6)
		SoundSteps.quiet(s)
		reach(nil)
		expect(SoundSteps.playing(s)).toEqual({})
	end)
end)

describe("Audio of the cart", function()
	it("warns once per trip that the cage is low", function()
		SoundSteps.boot(s)
		SoundSteps.join(s)
		local function low(cage: number): boolean
			s.harness.clock:advance(1)
			SoundSteps.quiet(s)
			SoundSteps.send(s, { cart = SoundSteps.cart("out", cage) })
			ClientHarness.check(s.harness)
			return SoundSteps.isPlaying(s, "CageLow")
		end

		expect(low(31)).toBe(false)
		expect(low(29)).toBe(true)
		expect(low(60)).toBe(false)
		expect(low(10)).toBe(false)
		SoundSteps.send(s, { cart = SoundSteps.cart("parked", 10) })
		expect(low(100)).toBe(false)
		expect(low(10)).toBe(true)
	end)

	it("says nothing about a cart that stays as it was", function()
		SoundSteps.boot(s)
		SoundSteps.join(s, { cart = SoundSteps.cart("out", 100) })
		SoundSteps.quiet(s)

		SoundSteps.send(s, { cart = SoundSteps.cart("out", 90) })
		SoundSteps.send(s, {}, { "cart" })
		SoundSteps.send(s, { cart = SoundSteps.cart("parked", 90) })

		expect(SoundSteps.playing(s)).toEqual({})
	end)
end)

describe("Audio of the coins", function()
	-- The plate empties with the player on it, and again every half second, as the server does it.
	local function collect(times: number): number
		local heard = 0
		for _ = 1, times do
			SoundSteps.quiet(s)
			SoundSteps.collect(s)
			heard += if SoundSteps.isPlaying(s, "Coins") then 1 else 0
			s.harness.clock:advance(0.5)
		end
		return heard
	end

	it("sounds once while the player stays on the plate, and again when they come back", function()
		SoundSteps.boot(s)
		SoundSteps.join(s)

		expect(collect(20)).toBe(1)
		s.harness.clock:advance(Sounds.Coins.GapSeconds)
		expect(collect(2)).toBe(1)
	end)

	it("does not play the coins Auto Collect brings", function()
		SoundSteps.boot(s)
		SoundSteps.join(s)
		s.harness.ownPosition = s.harness.here

		expect(collect(3)).toBe(0)
	end)
end)

describe("Audio of a refusal", function()
	it("says no in every place that refuses something", function()
		local ctx = SoundSteps.boot(s)
		SoundSteps.join(s)
		local refusals: { [string]: { Fire: (self: any, code: string) -> () } } = {
			Giant = ctx.GiantControls.Refused,
			Gifts = ctx.GiftControls.Refused,
			Goals = ctx.GoalControls.Refused,
			Companion = ctx.CompanionControls.Refused,
		}
		for name, refused in refusals do
			s.harness.clock:advance(1)
			SoundSteps.quiet(s)
			refused:Fire("too_far")
			expect({ name, SoundSteps.playing(s) }).toEqual({ name, { "Refused" } })
		end
	end)
end)

describe("Audio of the treadmill", function()
	it("runs the treadmill sound only while training", function()
		SoundSteps.boot(s)
		SoundSteps.join(s)
		expect(SoundSteps.isPlaying(s, "Treadmill")).toBe(false)

		SoundSteps.send(s, { training = TRAINING })
		local player = assert(SoundSteps.player(s, "Treadmill"), "expected the treadmill")
		expect(player.IsPlaying).toBe(true)
		expect(player.Looping).toBe(true)

		SoundSteps.send(s, {}, { "training" })
		expect(player.IsPlaying).toBe(false)
	end)
end)

describe("Audio of a bubble", function()
	it("pops with the player's touch", function()
		local ctx = SoundSteps.boot(s)
		SoundSteps.join(s)
		SoundSteps.quiet(s)
		ctx.ProgressControls.popBubble(1)
		expect(SoundSteps.playing(s)).toEqual({ "Capture" })
	end)

	it("sounds like a reward with a golden one", function()
		local ctx = SoundSteps.boot(s)
		SoundSteps.join(s)
		SoundSteps.quiet(s)
		ctx.ProgressControls.popBubble(Treadmill.Bubbles.GoldenEvery)
		expect(SoundSteps.playing(s)).toEqual({ "Reward" })
	end)
end)

-- Where the only one of `wires` goes, by class and name.
local function target(wires: { Instance }): string
	local wire = wires[1]
	assert(#wires == 1 and wire:IsA("Wire"), "expected one wire")
	local to = assert(wire.TargetInstance, "expected the wire to go somewhere")
	return `{to.ClassName} {to.Name}`
end

local function faderOf(group: string): AudioFader
	-- By class too: the music has a player of the same name.
	for _, instance in s.harness.viewRoot:GetDescendants() do
		if instance:IsA("AudioFader") and instance.Name == group then
			return instance
		end
	end
	error(`expected the fader of {group}`)
end

describe("Audio of the two groups", function()
	it("sends each sound through its fader and one limiter to one output", function()
		SoundSteps.boot(s)

		for name, row in Sounds do
			local player = assert(SoundSteps.player(s, name), `expected {name}`)
			local to = target(player:GetConnectedWires("Output"))
			expect({ name, to }).toEqual({ name, `AudioFader {row.Group}` })
		end
		for _, group in { "Music", "Effects" } do
			local to = target(faderOf(group):GetConnectedWires("Output"))
			expect(to).toBe("AudioLimiter Limiter")
		end
		local limiters = s.harness.viewRoot:QueryDescendants("AudioLimiter")
		expect(#limiters).toBe(1)
		local limiter = limiters[1] :: AudioLimiter
		expect(target(limiter:GetConnectedWires("Output"))).toBe("AudioDeviceOutput Output")
		expect(#s.harness.viewRoot:QueryDescendants("AudioDeviceOutput")).toBe(1)
	end)

	it("only holds back what goes over the top: no sound of its own reaches it", function()
		SoundSteps.boot(s)

		local limiter = s.harness.viewRoot:QueryDescendants("AudioLimiter")[1] :: AudioLimiter
		expect(limiter.Bypass).toBe(false)
		expect(limiter.MaxLevel).toBe(0)
	end)
end)

describe("Audio with the settings", function()
	it("mutes the music and leaves the effects", function()
		local ctx = SoundSteps.boot(s)

		ctx.Audio.setGroups(true, false)
		ClientHarness.notice(s.harness, BUMP)

		expect(faderOf("Music").Volume).toBe(0)
		expect(faderOf("Effects").Volume).toBe(1)
		expect(SoundSteps.playing(s)).toEqual({ "Bump" })
		ctx.Audio.setGroups(true, true)
		expect(SoundSteps.isPlaying(s, "Music")).toBe(true)
	end)

	it("mutes the effects and leaves the music", function()
		local ctx = SoundSteps.boot(s)
		SoundSteps.send(s, { training = TRAINING })

		ctx.Audio.setGroups(false, true)
		ClientHarness.notice(s.harness, BUMP)

		expect(faderOf("Effects").Volume).toBe(0)
		expect(faderOf("Music").Volume).toBe(1)
		-- The loop stops instead of going on unheard, and comes back with the sound.
		expect(SoundSteps.playing(s)).toEqual({ "Music" })
		ctx.Audio.setGroups(true, true)
		expect(SoundSteps.isPlaying(s, "Treadmill")).toBe(true)
	end)

	it("keeps what the settings asked for before it started", function()
		local Controllers = StarterPlayer.StarterPlayerScripts.Client.Controllers
		-- SettingsControls starts before Audio does.
		jest.spyOn(require(Controllers.SettingsControls), "start").mockImplementation(function()
			require(Controllers.Audio).setGroups(false, false)
		end)

		SoundSteps.boot(s)

		expect(faderOf("Music").Volume).toBe(0)
		expect(faderOf("Effects").Volume).toBe(0)
		expect(SoundSteps.playing(s)).toEqual({})
	end)
end)
