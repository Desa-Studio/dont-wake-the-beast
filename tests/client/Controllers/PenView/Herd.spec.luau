--!strict
-- Tests for the herds of PenView: the drawings of the beasts of a pen, which stroll about it as
-- PenWalkRules says and stay the same when the pen changes (decision D99).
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
local FRAME = 1 / 60

type Beast = PenHarness.Beast
type Places = { [Model]: CFrame }

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.creatures = { meadow_common = FakeCreature }
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Boots the client with `beasts` in the pen of plot 1, of `owner`, and the camera `studs` over it.
local function pen(owner: number, beasts: { Beast }, studs: number?): Model
	ClientHarness.boot(harness)
	local model = PenHarness.plotWith(harness, 1, PenHarness.coins(owner, 0), beasts)
	PenHarness.cameraNear(harness, 1, studs or 20)
	ClientHarness.check(harness)
	return model
end

local function places(): Places
	local found: Places = {}
	for _, drawing in PenHarness.drawingsOf(harness, 1) do
		found[drawing] = drawing:GetPivot()
	end
	return found
end

-- How far over the ground `drawing` went from `before`.
local function gone(drawing: Model, before: CFrame): number
	local move = drawing:GetPivot().Position - before.Position
	return Vector2.new(move.X, move.Z).Magnitude
end

-- How many drawings have moved or turned in the next frame.
local function moving(): number
	local before = places()
	ClientHarness.advance(harness, FRAME)
	local count = 0
	for drawing, at in before do
		count += if drawing:GetPivot() == at then 0 else 1
	end
	return count
end

local function clipOf(drawing: Model): string?
	-- Reason: the submodule of BeastView the harness booted, which knows the clips.
	return (require(Controllers.BeastView.CreatureDrawings) :: any).clipOf(drawing)
end

local function without(beasts: { Beast }, sold: number): { Beast }
	local left = table.clone(beasts)
	table.remove(left, sold)
	return left
end

-- The controller the harness boots, which may be told before it starts.
local function setDetail(detail: string)
	(require(Controllers.PenView) :: any).setDetail(detail)
end

-- How many beasts move at some moment of a whole leg.
local function movesInALeg(): number
	local most = 0
	for _ = 1, PenWalk.LegSeconds do
		ClientHarness.advance(harness, 1)
		most = math.max(most, moving())
	end
	return most
end

describe("Herd strolling", function()
	it("plays Walk while it moves and Idle while it rests", function()
		pen(OWN, alike("meadow_common", 30))
		local seen: { [string]: number } = { Walk = 0, Idle = 0 }
		for _ = 1, 20 do
			ClientHarness.advance(harness, 0.5)
			local first = places()
			ClientHarness.advance(harness, FRAME)
			local second = places()
			ClientHarness.advance(harness, FRAME)
			for drawing, at in second do
				local came, goes = at ~= first[drawing], drawing:GetPivot() ~= at
				-- One that starts or stops between the two frames is neither.
				if came == goes then
					local clip = if goes then "Walk" else "Idle"
					expect(clipOf(drawing)).toBe(clip)
					seen[clip] += 1
				end
			end
		end
		expect(seen.Walk).toBeGreaterThan(20)
		expect(seen.Idle).toBeGreaterThan(20)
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
		pen(OWN, alike("meadow_rare", 10))
		local highest, floating = 0, 0
		local last = places()
		for _ = 1, 15 / FRAME do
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

	it("moves a pen some way off every other frame", function()
		local moved = framesMoved(45)
		expect(moved).toBeGreaterThanOrEqual(29)
		expect(moved).toBeLessThanOrEqual(31)
	end)
end)

describe("Herd after a sale", function()
	it("keeps the drawings of the beasts that stay", function()
		local beasts = mixed(10)
		local model = pen(OWN, beasts)
		local before = places()

		PenHarness.show(model, 1, without(beasts, 3))
		ClientHarness.check(harness)

		local kept = 0
		for _, drawing in PenHarness.drawingsOf(harness, 1) do
			kept += if before[drawing] then 1 else 0
		end
		expect(#PenHarness.drawingsOf(harness, 1)).toBe(9)
		expect(kept).toBe(9)
	end)

	it("moves no beast more than a step", function()
		local beasts = mixed(10)
		local model = pen(OWN, beasts)
		PenHarness.show(model, 1, without(beasts, 3))
		task.wait()

		local most = 0
		-- The pen is looked at again a few times per second: long enough for that and a while.
		for _ = 1, 60 do
			local before = places()
			ClientHarness.advance(harness, FRAME)
			for _, drawing in PenHarness.drawingsOf(harness, 1) do
				most = math.max(most, gone(drawing, assert(before[drawing], "a new drawing")))
			end
		end
		expect(#PenHarness.drawingsOf(harness, 1)).toBe(9)
		expect(most).toBeLessThan(0.05)
	end)

	it("sets off no more beasts than were walking", function()
		local beasts = mixed(30)
		local model = pen(OWN, beasts)
		local before = moving()

		PenHarness.show(model, 1, without(beasts, 1))
		ClientHarness.check(harness)

		expect(math.abs(moving() - before)).toBeLessThanOrEqual(2)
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
		ClientHarness.advance(harness, FRAME)
		expect(moving()).toBeGreaterThan(0)
		local before = places()

		setDetail("Low")
		ClientHarness.advance(harness, FRAME)

		for drawing, at in before do
			expect(gone(drawing, at)).toBe(0)
			expect(drawing:GetPivot().Y).toBeCloseTo(1, 5)
			expect(clipOf(drawing) or "Idle").toBe("Idle")
		end
		expect(movesInALeg()).toBe(0)
	end)

	it("still walks in the own pen", function()
		pen(OWN, mixed(30))
		setDetail("Low")
		expect(movesInALeg()).toBeGreaterThan(0)
	end)

	it("walks on without a jump back in High", function()
		pen(OTHER, mixed(30))
		setDetail("Low")
		ClientHarness.advance(harness, 40)
		local before = places()
		setDetail("High")
		ClientHarness.advance(harness, FRAME)
		for drawing, at in before do
			expect(gone(drawing, at)).toBeLessThan(0.05)
		end
		expect(movesInALeg()).toBeGreaterThan(0)
	end)
end)

describe("Herd drawn in Low", function()
	it("keeps still the pens it draws after being told before it starts", function()
		-- SettingsControls starts before PenView, and may already know the player chose Low.
		setDetail("Low")
		pen(OTHER, mixed(10))
		expect(#PenHarness.drawingsOf(harness, 1)).toBe(10)
		expect(movesInALeg()).toBe(0)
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
		expect(movesInALeg()).toBe(0)
	end)

	it("puts the beasts it draws in Low on their own spots", function()
		setDetail("Low")
		local model = pen(OTHER, mixed(10))
		for _, part in PenHarness.stands(model):GetChildren() do
			local nearest = math.huge
			for _, drawing in PenHarness.drawingsOf(harness, 1) do
				local at = (part :: BasePart).CFrame
				nearest = math.min(nearest, gone(drawing, at))
			end
			expect(nearest).toBeCloseTo(0, 5)
		end
	end)
end)
