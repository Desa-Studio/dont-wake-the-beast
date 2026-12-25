--!strict
-- Tests for Effects: the tantrum of a beast that gets away, the camera shake of a bump and the
-- beacon over a loose beast the player can catch, all from a reserve that is reused.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Tantrums = require(ReplicatedStorage.Shared.Config.Tantrums)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Another player of the server, who carries the beasts that escape.
local OTHER = 8000000002

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	ClientHarness.character(harness, OTHER, harness.here + Vector3.new(0, 0, 30))
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function effects(): Instance
	return assert(harness.viewRoot:FindFirstChild("Effects"), "expected the folder of Effects")
end

-- Every instance of `className` among the effects.
local function effectsOf(className: string): { Instance }
	local found = {}
	for _, instance in effects():GetDescendants() do
		if instance:IsA(className) then
			table.insert(found, instance)
		end
	end
	return found
end

-- A beast that `carrier`, OTHER without one, carries and that gets away awake `offset` studs from
-- the local character.
local function escape(offset: Vector3, carrier: number?): BasePart
	local model = ClientHarness.beast(harness, "Carried", offset)
	model:SetAttribute("Carrier", carrier or OTHER)
	ClientHarness.check(harness)
	model:SetAttribute("Carrier", nil)
	model:SetAttribute("LostBy", carrier or OTHER)
	model:SetAttribute("State", "Loose")
	model:SetAttribute("Awake", true)
	task.wait()
	return assert(model.PrimaryPart, "expected the beast's body")
end

-- The steam of a tantrum and the dust of its blows.
local EMITTERS = 2

describe("Effects tantrum", function()
	it("plays the tantrum where a carried beast escapes awake", function()
		local body = escape(Vector3.new(20, 0, 0))

		local emitters = effectsOf("ParticleEmitter") :: { ParticleEmitter }
		expect(#emitters).toBe(EMITTERS)
		expect(emitters[1].Enabled).toBe(true)
		local spot = emitters[1].Parent :: BasePart
		expect((spot.Position - body.Position).Magnitude < 0.01).toBe(true)
	end)

	it(
		"plays the tantrum when the beast wakes in a later change than the one that let it go",
		function()
			local model = ClientHarness.beast(harness, "Carried", Vector3.new(20, 0, 0))
			ClientHarness.check(harness)
			model:SetAttribute("State", "Loose")
			task.wait()
			expect(#effectsOf("ParticleEmitter")).toBe(0)

			model:SetAttribute("Awake", true)
			task.wait()
			expect(#effectsOf("ParticleEmitter")).toBe(EMITTERS)
		end
	)

	it("recycles its effects: a second tantrum makes no new emitter", function()
		escape(Vector3.new(20, 0, 0))
		harness.frame:Fire(Tantrums.LegendarySeconds + Tantrums.CatchUpSeconds)

		escape(Vector3.new(-20, 0, 0))

		local emitters = effectsOf("ParticleEmitter") :: { ParticleEmitter }
		expect(#emitters).toBe(EMITTERS)
		expect(emitters[1].Enabled).toBe(true)
	end)

	it("throws no more of them than beasts may show their tantrum at once", function()
		for index = 1, Tantrums.MaxShown + 2 do
			escape(Vector3.new(20, 0, index * 8))
		end

		expect(#effectsOf("ParticleEmitter")).toBe(EMITTERS * Tantrums.MaxShown)
	end)
end)

-- The local player's character: a model with a Humanoid and its root part.
local function localHumanoid(): Humanoid
	local character = Instance.new("Model")
	local humanoid = Instance.new("Humanoid")
	humanoid.Parent = character
	character.Parent = harness.serverRoot
	local root = ClientHarness.character(harness, ctx.deps.userId :: number, harness.here)
	root.Parent = character
	return humanoid
end

describe("Effects camera shake", function()
	it(
		"shakes the camera through the local Humanoid's CameraOffset on a bump notice and settles back to zero",
		function()
			local humanoid = localHumanoid()

			ClientHarness.notice(harness, { kind = "bump", hazard = "pothole" })
			harness.frame:Fire(BeastLook.ShakeSeconds / 4)
			local shaken = humanoid.CameraOffset.Magnitude
			expect(shaken > 0 and shaken <= BeastLook.ShakeStuds).toBe(true)

			harness.frame:Fire(BeastLook.ShakeSeconds)
			expect(humanoid.CameraOffset).toEqual(Vector3.zero)
		end
	)

	it("puts the camera back when the character changes in the middle of a shake", function()
		local before = localHumanoid()
		ClientHarness.notice(harness, { kind = "bump", hazard = "pothole" })
		harness.frame:Fire(BeastLook.ShakeSeconds / 4)
		expect(before.CameraOffset.Magnitude > 0).toBe(true)

		local after = localHumanoid()
		harness.frame:Fire(BeastLook.ShakeSeconds / 4)
		expect(before.CameraOffset).toEqual(Vector3.zero)
		expect(after.CameraOffset).toEqual(Vector3.zero)
	end)

	it("puts the old camera back when the new character bumps at once", function()
		local before = localHumanoid()
		ClientHarness.notice(harness, { kind = "bump", hazard = "pothole" })
		harness.frame:Fire(BeastLook.ShakeSeconds / 4)

		local after = localHumanoid()
		ClientHarness.notice(harness, { kind = "bump", hazard = "pothole" })
		harness.frame:Fire(BeastLook.ShakeSeconds / 4)
		expect(before.CameraOffset).toEqual(Vector3.zero)
		expect(after.CameraOffset.Magnitude > 0).toBe(true)
	end)
end)

describe("Effects of a blow and of a loss", function()
	it("shakes more when a wild beast rams the player, and stars fly", function()
		local humanoid = localHumanoid()
		local function strongest(hazard: string): number
			ClientHarness.notice(harness, { kind = "bump", hazard = hazard })
			local most = 0
			for _ = 1, 60 do
				harness.frame:Fire(1 / 60)
				most = math.max(most, humanoid.CameraOffset.Magnitude)
			end
			return most
		end
		local pothole = strongest("pothole")
		expect(#effectsOf("ParticleEmitter")).toBe(0)

		expect(strongest("ram") > pothole * 1.5).toBe(true)
		expect(strongest("guard") > pothole * 1.5).toBe(true)
		expect(#effectsOf("ParticleEmitter") > 0).toBe(true)
	end)

	it("shakes the camera of whoever lost the beast, and of nobody else", function()
		local humanoid = localHumanoid()
		escape(Vector3.new(20, 0, 0))
		harness.frame:Fire(1 / 60)
		expect(humanoid.CameraOffset).toEqual(Vector3.zero)

		escape(Vector3.new(20, 0, 0), ctx.deps.userId)
		harness.frame:Fire(1 / 60)
		expect(humanoid.CameraOffset.Magnitude > 0).toBe(true)
	end)
end)

-- A loose beast in the world, lost by `lostBy`.
local function looseBeast(offset: Vector3, lostBy: number): Model
	local model = ClientHarness.beast(harness, "Loose", offset)
	model:SetAttribute("LostBy", lostBy)
	return model
end

-- What the highlights that show adorn.
local function highlighted(): { Instance? }
	local adornees = {}
	for _, effect in effectsOf("Highlight") do
		local highlight = effect :: Highlight
		if highlight.Enabled then
			table.insert(adornees, highlight.Adornee)
		end
	end
	return adornees
end

-- What the billboards that show adorn.
local function marked(): { Instance? }
	local adornees = {}
	for _, effect in effectsOf("BillboardGui") do
		local billboard = effect :: BillboardGui
		if billboard.Enabled then
			table.insert(adornees, billboard.Adornee)
		end
	end
	return adornees
end

describe("Effects beacons", function()
	it(
		"marks a loose beast the player can catch with a beacon, and none for the one they lost",
		function()
			local catchable = looseBeast(Vector3.new(100, 0, 0), OTHER)
			looseBeast(Vector3.new(-100, 0, 0), ctx.deps.userId :: number)
			ClientHarness.check(harness)

			local drawing = harness.viewRoot:FindFirstChild(catchable.Name, true)
			expect(highlighted()).toEqual({ drawing })
			-- The mark goes with the drawing, which glides, not with the body, which jumps.
			expect(marked()).toEqual({ (drawing :: Model).PrimaryPart })
		end
	)

	it("never shows a highlight without its beast", function()
		local loose = looseBeast(Vector3.new(100, 0, 0), OTHER)
		ClientHarness.check(harness)
		-- Without an adornee it lights its parent: every effect at once.
		for _, highlight in effectsOf("Highlight") do
			expect((highlight :: Highlight).Adornee).never.toBeNil()
		end
		expect(#highlighted()).toBe(1)

		-- Somebody takes it: its drawing goes at once, long before the next look.
		loose:SetAttribute("State", "Carried")
		task.wait()
		harness.frame:Fire(1 / 60)
		expect(highlighted()).toEqual({})
		expect(marked()).toEqual({})
	end)

	it("marks a catchable beast with an outline only", function()
		looseBeast(Vector3.new(100, 0, 0), OTHER)
		ClientHarness.check(harness)

		local highlight = effectsOf("Highlight")[1] :: Highlight
		expect(highlight.Enabled).toBe(true)
		expect(highlight.FillTransparency).toBe(1)
		expect(highlight.OutlineTransparency).toBe(0)
		-- Gold is for the Legendary and the Golden: the outline has no hue at all.
		local _, saturation = highlight.OutlineColor:ToHSV()
		expect(saturation).toBe(0)
	end)
end)
