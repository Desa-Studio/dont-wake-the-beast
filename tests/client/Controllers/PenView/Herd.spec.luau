--!strict
-- Tests for the herds of PenView: the drawings of the beasts of a pen, which stroll and sleep in it
-- as PenWalkRules says and stay the same when the pen changes (decision D99).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local PenWalk = require(ReplicatedStorage.Shared.Config.PenWalk)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PenHarness = require(ReplicatedStorage.Tests.client.PenHarness)
local FakeCreature = require(ReplicatedStorage.Tests.fakes.FakeCreature)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local Controllers = StarterPlayer.StarterPlayerScripts.Client.Controllers
local OWN, OTHER = PenHarness.Own, PenHarness.Other
local mixed, alike = PenHarness.mixed, PenHarness.alike
local gone, without = PenHarness.gone, PenHarness.without
local FRAME = PenHarness.Frame

type Beast = PenHarness.Beast

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.creatures = { meadow_common = FakeCreature }
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function pen(owner: number, beasts: { Beast }, studs: number?): Model
	return PenHarness.open(harness, owner, beasts, studs)
end

local function places(): PenHarness.Places
	return PenHarness.places(harness)
end

local function moving(): number
	return PenHarness.moving(harness)
end

local function clipOf(drawing: Model): string?
	-- Reason: the submodule of BeastView the harness booted, which knows the clips.
	return (require(Controllers.BeastView.CreatureDrawings) :: any).clipOf(drawing)
end

-- The controller the harness boots, which may be told before it starts.
local function setDetail(detail: string)
	(require(Controllers.PenView) :: any).setDetail(detail)
end

-- How many beasts move at some moment of a whole stroll and rest.
local function movesInACycle(): number
	local most = 0
	for _ = 1, PenHarness.Cycle do
		ClientHarness.advance(harness, 1)
		most = math.max(most, moving())
	end
	return most
end

describe("Herd strolling", function()
	it("plays Walk while it moves, and rests or sleeps while it does not", function()
		pen(OWN, alike("meadow_common", 30))
		local seen: { [string]: number } = { Walk = 0, Idle = 0, Sleep = 0, Awake = 0 }
		for _ = 1, 2 * PenHarness.Cycle do
			ClientHarness.advance(harness, 0.5)
			local first = places()
			ClientHarness.advance(harness, FRAME)
			local second = places()
			-- Between the two frames: in the one it arrives in, a beast moves and is already Idle.
			local clips: { [Model]: string? } = {}
			for drawing in second do
				clips[drawing] = clipOf(drawing)
			end
			ClientHarness.advance(harness, FRAME)
			for drawing, at in second do
				local came, goes = at ~= first[drawing], drawing:GetPivot() ~= at
				-- One that starts or stops between the two frames is neither.
				if came == goes then
					local clip = clips[drawing] or ""
					expect(clip == "Walk").toBe(goes)
					seen[clip] += 1
				end
			end
		end
		expect(seen.Walk).toBeGreaterThan(20)
		expect(seen.Idle).toBeGreaterThan(20)
		expect(seen.Sleep).toBeGreaterThan(20)
	end)

	it("stands on the ground of its stand-in, whatever its height", function()
		local model = pen(OWN, { { species = "meadow_common" } })
		expect(PenHarness.drawingsOf(harness, 1)[1]:GetPivot().Y).toBeCloseTo(1, 5)
		local raised = PenHarness.stands(model):Clone()
		for _, part in raised:GetChildren() do
			(part :: BasePart).Position += Vector3.new(0, 0.25, 0)
		end
		PenHarness.stands(model):Destroy()
		raised.Parent = model
		ClientHarness.check(harness)
		expect(PenHarness.drawingsOf(harness, 1)[1]:GetPivot().Y).toBeCloseTo(1.25, 5)
	end)
end)

describe("Herd steps", function()
	it("hops a beast of blocks as it walks and lands it when it stops", function()
		pen(OWN, alike("meadow_rare", 5))
		local highest, floating = 0, 0
		local last = places()
		for _ = 1, PenHarness.Cycle / FRAME do
			local before = places()
			ClientHarness.advance(harness, FRAME)
			for drawing, at in before do
				local up = drawing:GetPivot().Y - 1
				highest = math.max(highest, up)
				-- The top of a hop may look the same in two frames, never in three.
				if up > 1e-4 and drawing:GetPivot() == at and at == last[drawing] then
					floating += 1
				end
			end
			last = before
		end
		expect(highest).toBeGreaterThan(PenWalk.HopStuds * 0.9)
		expect(highest).toBeLessThanOrEqual(PenWalk.HopStuds + 1e-4)
		expect(floating).toBe(0)
	end)
end)

describe("Herd pace", function()
	-- In how many of 60 frames the beast that moved the most did, seen from `studs` away.
	local function framesMoved(studs: number): number
		pen(OTHER, mixed(30), studs)
		PenHarness.toStroll(harness)
		local changes: { [Model]: number } = {}
		for _ = 1, 60 do
			local before = places()
			ClientHarness.advance(harness, FRAME)
			for drawing, at in before do
				local moved = if drawing:GetPivot() == at then 0 else 1
				changes[drawing] = (changes[drawing] or 0) + moved
			end
		end
		local most = 0
		for _, count in changes do
			most = math.max(most, count)
		end
		return most
	end

	it("moves a far pen a few times per second", function()
		local moved = framesMoved(100)
		expect(moved).toBeGreaterThanOrEqual(2)
		expect(moved).toBeLessThanOrEqual(4)
	end)

	it("moves a close pen every frame", function()
		expect(framesMoved(20)).toBe(60)
	end)

	it("moves a pen some way off every third frame", function()
		local moved = framesMoved(45)
		expect(moved).toBeGreaterThanOrEqual(19)
		expect(moved).toBeLessThanOrEqual(21)
	end)
end)

describe("Herd drawings", function()
	it("draws a large and a normal one apart", function()
		local beasts: { Beast } =
			{ { species = "meadow_common", size = "Large" }, { species = "meadow_common" } }
		local model = pen(OWN, beasts)
		local normal: Model? = nil
		for _, drawing in PenHarness.drawingsOf(harness, 1) do
			normal = if drawing:GetScale() == 1 then drawing else normal
		end
		expect(normal).never.toBeNil()

		PenHarness.show(model, 1, without(beasts, 1))
		ClientHarness.check(harness)

		local left = PenHarness.drawingsOf(harness, 1)
		expect(#left).toBe(1)
		expect(left[1]).toBe(normal)
	end)

	it("keeps what it no longer draws out of the way of what moves", function()
		local beasts = mixed(3)
		local model = pen(OWN, beasts)
		local before = PenHarness.drawingsOf(harness, 1)
		PenHarness.show(model, 1, {})
		ClientHarness.check(harness)
		for _, drawing in before do
			local far = (drawing:GetPivot().Position - harness.here).Magnitude
			expect(drawing.Parent).toBeNil()
			expect(far).toBeGreaterThan(CreatureView.SwitchStuds + CreatureView.SwitchMargin)
		end
	end)
end)

describe("Herd in Low", function()
	it("stands still in other pens, right where it was", function()
		pen(OTHER, mixed(30))
		PenHarness.toStroll(harness)
		expect(moving()).toBeGreaterThan(0)
		local before = places()

		setDetail("Low")
		ClientHarness.advance(harness, FRAME)

		for drawing, at in before do
			expect(gone(drawing, at)).toBe(0)
			-- On the ground: no hop is left half way.
			expect(drawing:GetPivot().Y).toBeLessThanOrEqual(1)
			expect(clipOf(drawing)).never.toBe("Walk")
		end
		expect(movesInACycle()).toBe(0)
	end)

	it("still walks in the own pen", function()
		pen(OWN, mixed(30))
		setDetail("Low")
		expect(movesInACycle()).toBeGreaterThan(0)
	end)

	it("walks on without a jump back in High", function()
		pen(OTHER, mixed(30))
		setDetail("Low")
		ClientHarness.advance(harness, 40)
		local before = places()
		setDetail("High")
		ClientHarness.advance(harness, FRAME)
		for drawing, at in before do
			-- It walks to where it would be by now: a step, though a brisk one.
			expect(gone(drawing, at)).toBeLessThan(0.2)
		end
		expect(movesInACycle()).toBeGreaterThan(0)
	end)
end)

describe("Herd drawn in Low", function()
	it("keeps still the pens it draws after being told before it starts", function()
		-- SettingsControls starts before PenView, and may already know the player chose Low.
		setDetail("Low")
		pen(OTHER, mixed(10))
		expect(#PenHarness.drawingsOf(harness, 1)).toBe(10)
		expect(movesInACycle()).toBe(0)
	end)

	it("keeps still the pen of a player who joins later", function()
		ClientHarness.boot(harness)
		setDetail("Low")
		PenHarness.cameraNear(harness, 1, 20)
		-- The plot is there, free, before its player is.
		local model = PenHarness.plotWith(harness, 1, {}, {})
		ClientHarness.check(harness)
		for name, value in PenHarness.coins(OTHER, 0) do
			model:SetAttribute(name, value)
		end
		PenHarness.show(model, 1, mixed(10))
		ClientHarness.check(harness)

		expect(#PenHarness.drawingsOf(harness, 1)).toBe(10)
		expect(movesInACycle()).toBe(0)
	end)
end)

-- How near the two beasts nearest to each other are.
local function closest(): number
	local least, drawings = math.huge, PenHarness.drawingsOf(harness, 1)
	for at, drawing in drawings do
		for other = 1, at - 1 do
			least = math.min(least, gone(drawing, drawings[other]:GetPivot()))
		end
	end
	return least
end

describe("Herd that stands still", function()
	it("spreads the beasts it draws in Low over the whole pen", function()
		setDetail("Low")
		pen(OTHER, mixed(10))
		expect(closest()).toBeGreaterThan(3)
	end)

	it("puts one that comes after a sale in Low where nobody stands", function()
		setDetail("Low")
		local beasts = mixed(10)
		local model = pen(OTHER, beasts)
		PenHarness.show(model, 1, without(beasts, 3))
		ClientHarness.check(harness)
		PenHarness.show(model, 1, mixed(10))
		ClientHarness.check(harness)
		expect(closest()).toBeGreaterThan(3)
	end)
end)

describe("Herd that makes room", function()
	it(
		"walks to the new places when a beast comes, without a jump, all as big as they fit",
		function()
			local model = pen(OWN, alike("meadow_common", 12))
			PenHarness.show(model, 1, alike("meadow_common", 30))
			ClientHarness.check(harness)
			expect(#PenHarness.drawingsOf(harness, 1)).toBe(30)
			local scale, most = PenHarness.drawingsOf(harness, 1)[1]:GetScale(), 0
			expect(scale).toBeLessThanOrEqual(1)
			for _ = 1, 4 / FRAME do
				local before = places()
				ClientHarness.advance(harness, FRAME)
				for drawing, at in before do
					most = math.max(most, gone(drawing, at))
					expect(drawing:GetScale()).toBeCloseTo(scale, 5)
				end
			end
			expect(most).toBeLessThan(0.3)
		end
	)
end)

describe("Herd spares", function()
	it("keeps a few drawings of each kind for later and throws the rest away", function()
		local model = pen(OWN, alike("meadow_common", 30))
		local before = PenHarness.drawingsOf(harness, 1)
		expect(#before).toBe(30)

		PenHarness.show(model, 1, {})
		ClientHarness.check(harness)
		local kept = 0
		for _, drawing in before do
			kept += if #drawing:GetChildren() > 0 then 1 else 0
		end
		expect(kept).toBe(PenWalk.SparesPerKind)
	end)
end)
