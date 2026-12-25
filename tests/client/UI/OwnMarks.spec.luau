--!strict
-- Tests for OwnMarks (spec 012, AY): it says what HaulRules does of every beast as soon as anything the way home
-- hangs on changes, and works each one out only once while nothing does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local OwnMarks = require(StarterPlayer.StarterPlayerScripts.Client.UI.OwnMarks)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Haul = HaulRules.Haul

-- A player with 2,227 of Speed and every Calm, who carries nothing.
local EMPTY: Haul = table.freeze({
	home = WorldLayout.plot(4).delivery.center,
	speed = 2227,
	inCart = false,
	riders = {},
	calms = 5,
	cage = 0,
	softGrip = 0,
	suspension = 0,
})

-- `from` with the fields of `changes` instead of its own.
local function with(from: Haul, changes: { [string]: any }): Haul
	-- Reason: a copy with some fields changed is built loosely.
	local copy: any = table.clone(from)
	for name, value in changes do
		copy[name] = value
	end
	return copy
end

-- Every beast that sleeps in the first three biomes of a map.
local function sleepers(): { OwnMarks.Sleeper }
	local found: { OwnMarks.Sleeper } = {}
	for _, biome in { "Meadow", "Swamp", "Canyon" } do
		for index, spawn in SpawnRules.points(3, biome) do
			local position = Vector3.new(spawn.point.x, 3, spawn.point.z)
			table.insert(found, {
				id = `{biome}{index}`,
				species = spawn.species,
				size = nil,
				position = position,
			})
		end
	end
	return found
end

-- What HaulRules says of `beast` for `haul`: its mark and whether the game may send the player for it.
local function ruleOf(haul: Haul, beast: OwnMarks.Sleeper): string
	local find = {
		species = beast.species,
		size = SizeRules.read(beast.size),
		at = { x = beast.position.X, z = beast.position.Z },
	}
	return `{HaulRules.mark(haul, find)} {HaulRules.isWorthSending(haul, find)}`
end

-- The same as `own` says it.
local function saidBy(own: OwnMarks.Marks, haul: Haul, beast: OwnMarks.Sleeper): string
	return `{own.mark(haul, beast)} {own.isWorthSending(haul, beast)}`
end

-- The ids of those of `beasts` that `own` gets wrong for `haul`, and how many are not as they were for `before`.
local function check(
	own: OwnMarks.Marks,
	haul: Haul,
	before: Haul,
	beasts: { OwnMarks.Sleeper }
): ({ string }, number)
	local wrong, moved = {}, 0
	for _, beast in beasts do
		local says = ruleOf(haul, beast)
		if saidBy(own, haul, beast) ~= says then
			table.insert(wrong, beast.id)
		end
		moved += if ruleOf(before, beast) ~= says then 1 else 0
	end
	return wrong, moved
end

describe("OwnMarks", function()
	it("changes with the Speed, the Calms and the load, at once", function()
		local own, beasts, before = OwnMarks.new(), sleepers(), EMPTY
		local rider = { species = "meadow_rare", sleep = 40 }
		for _, changes in
			{
				{},
				{ speed = 9000 },
				{ speed = 2227 },
				{ calms = 0 },
				{ calms = 5 },
				{ riders = { rider } },
				{ riders = {} },
			} :: { { [string]: any } }
		do
			local haul = with(before, changes)
			local wrong, moved = check(own, haul, before, beasts)
			expect({ changes, wrong } :: { any }).toEqual({ changes, {} } :: { any })
			-- Each change is one that some mark shows.
			expect(moved > 0).toBe(next(changes) ~= nil)
			before = haul
		end
	end)

	it("changes with the cart, its cage, the upgrades and the plot too", function()
		local slow = with(EMPTY, { speed = 300, calms = 1 })
		local cart = with(slow, { inCart = true, cage = 40 })
		local bumpy = with(EMPTY, { speed = 2227, calms = 3 })
		for name, change in
			{
				inCart = { from = slow, to = true },
				cage = { from = cart, to = 500 },
				softGrip = { from = bumpy, to = 0.25 },
				suspension = { from = bumpy, to = 1 },
				home = { from = slow, to = { x = 400, z = 25 } },
			} :: { [string]: { from: Haul, to: any } }
		do
			local own, beasts = OwnMarks.new(), sleepers()
			local haul = with(change.from, { [name] = change.to })
			check(own, change.from, change.from, beasts)
			local wrong, moved = check(own, haul, change.from, beasts)
			-- Each one alone changes what is said of some beast.
			expect({ name, wrong, moved > 0 } :: { any }).toEqual({ name, {}, true } :: { any })
		end
	end)
end)

describe("OwnMarks of a load and of a beast that change", function()
	it("changes with the bars of the load, which fall all the way", function()
		local own, beasts = OwnMarks.new(), sleepers()
		local cart = with(EMPTY, { inCart = true, cage = 100, speed = 9000, calms = 1 })
		local before, changed = cart, 0
		for sleep = 100, 0, -10 do
			local haul = with(cart, { riders = { { species = "swamp_common", sleep = sleep } } })
			local wrong, moved = check(own, haul, before, beasts)
			expect(wrong).toEqual({})
			before, changed = haul, changed + moved
		end
		expect(changed > 0).toBe(true)
	end)

	it("knows a beast that moved or is of another size from what it was", function()
		local own = OwnMarks.new()
		local near: OwnMarks.Sleeper =
			{ id = "one", species = "meadow_epic", position = Vector3.new(0, 3, -150) }
		local none = with(EMPTY, { speed = 700, calms = 0 })
		local far, large = table.clone(near) :: any, table.clone(near) :: any
		far.position, large.size = Vector3.new(0, 3, -500), "Large"
		for _, beast in { near, far, near, large, near } do
			expect(saidBy(own, none, beast)).toBe(ruleOf(none, beast))
		end
		expect(ruleOf(none, near)).never.toBe(ruleOf(none, far))
	end)
end)

describe("OwnMarks while nothing changes", function()
	-- How many times `name` of HaulRules was asked by the end of each of `runs`.
	local function countsOf(name: string, runs: { () -> () }): { number }
		local spy, counts = jest.spyOn(HaulRules :: any, name), {}
		for _, run in runs do
			run()
			table.insert(counts, #spy.mock.calls)
		end
		spy.mockRestore()
		return counts
	end

	it("works out each mark once, also while the bars of the load fall", function()
		local own, beasts = OwnMarks.new(), sleepers()
		local function look()
			for sleep = 99, 96, -1 do
				local riders = { { species = "meadow_common", sleep = sleep } }
				for _, beast in beasts do
					own.mark(with(EMPTY, { riders = riders }), beast)
				end
			end
		end
		local function lookAfterACalm()
			own.mark(with(EMPTY, { calms = 4 }), beasts[1])
		end
		expect(countsOf("alone", { look, lookAfterACalm })).toEqual({ #beasts, #beasts + 1 })
	end)

	it("works out once whether to send for each, with empty hands", function()
		local own, beasts = OwnMarks.new(), sleepers()
		local function look()
			for _ = 1, 4 do
				for _, beast in beasts do
					own.isWorthSending(with(EMPTY, {}), beast)
				end
			end
		end
		local function lookWithMoreSpeed()
			own.isWorthSending(with(EMPTY, { speed = 5000 }), beasts[1])
		end
		expect(countsOf("isWorthSending", { look, lookWithMoreSpeed })).toEqual({
			#beasts,
			#beasts + 1,
		})
	end)
end)
