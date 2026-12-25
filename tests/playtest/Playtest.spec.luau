--!strict
-- Tests with the five kids of tests/playtest, who play against the whole server: nothing fails, whoever is
-- stopped halfway can go on playing, nothing is left of who leaves, and an active player gets to each thing
-- when the spec 001 says. A failure tells the last things each kid did.
local LogService = game:GetService("LogService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Failures = require(ReplicatedStorage.Tests.security.Failures)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local Guards = require(ReplicatedStorage.Shared.Config.Guards)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local Day = require(script.Parent.Day)
local Kid = require(script.Parent.Kid)
local Kids = require(script.Parent.Kids)
local Leftovers = require(script.Parent.Leftovers)
local Proof = require(script.Parent.Proof)

local afterEach = JestGlobals.afterEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local SEED = 1
-- What each plays alone, and what one long enough for the second rebirth plays, in seconds of the game.
local ALONE_SECONDS = 1200
local PACE_SECONDS = 2700
-- With several, how many times they are stopped halfway, and how long they play before each.
local STOPS = 3
local BETWEEN_STOPS = 307
local PROOF_SECONDS = 900
-- Milliseconds: a day takes about two seconds, and more on a busy machine.
local TIMEOUT = 60000

-- The five: whether each one looks where it goes, and what the server has to have taken from it at least
-- once. Without this, a kid who only collects refusals would pass too.
type Cast = {
	read name: string,
	read act: Day.Act,
	read isCareful: boolean,
	read does: { string },
	-- What it starts with when it plays alone; new without it.
	read saved: PenSteps.Saved?,
}
local KIDS: { Cast } = {
	{
		name = "runner",
		act = Kids.runner,
		isCareful = true,
		does = { "CaptureFinish", "TreadmillMount", "ClaimGoal", "BuyUpgrade", "Rebirth" },
	},
	{
		name = "shopper",
		act = Kids.shopper,
		isCareful = true,
		does = {
			"BuyProduct",
			"PromptClosed",
			"BuyPass",
			"BuyUpgrade",
			"SetCompanion",
			"SellBeast",
		},
	},
	{
		name = "masher",
		act = Kids.masher,
		isCareful = false,
		-- Not BuyProduct: nobody closes the window of a pass here, and by chance it stays busy all day.
		does = { "CaptureFinish", "CaptureCancel", "BuyPass", "RedeemCode", "TreadmillMount" },
	},
	{
		name = "idler",
		act = Kids.idler,
		isCareful = false,
		does = { "CaptureStart", "CaptureFinish", "CalmStart", "TreadmillMount" },
	},
	{
		name = "waker",
		act = Kids.waker,
		isCareful = false,
		-- Until the tutorial is over nobody is offered a Second Chance.
		saved = { tutorialStep = 6 },
		does = { "CaptureFinish", "SecondChanceRequest", "PromptClosed" },
	},
}
-- The kids walk as fast as the server lets them: it has no reason to put them back.
local WATCHED: { [string]: true } = { impossible_move = true, trip_cancelled = true }

-- Who has almost everything: the biomes, a cart of five and a full pen.
local VETERAN: PenSteps.Saved = {
	tutorialStep = 6,
	coins = 1e9,
	speed = 200000,
	rebirths = 8,
	biomes = { "Swamp", "Canyon", "Frost", "Volcano" },
	beasts = PenSteps.beasts(10, "canyon_rare"),
	secondChances = 2,
}

local open: Day.Day?
local hearing: RBXScriptConnection?

-- A day with `parts` in a server of its own.
local function start(parts: { Day.Part }): Day.Day
	jest.resetModules()
	-- Reason: the copy the services of this boot write on.
	local failures = Failures.listen(require(ReplicatedStorage.Shared.Infra.Log), WATCHED)
	-- What throws inside a listener of a signal stops nobody and is not counted: it is only told here.
	hearing = LogService.MessageOut:Connect(function(message: string, kind: Enum.MessageType)
		if kind == Enum.MessageType.MessageError then
			table.insert(failures, message)
		end
	end)
	local day = Day.new(
		ServerHarness.boot({ seed = SEED, world = true, guards = Guards.Chance }),
		failures,
		parts,
		SEED
	)
	open = day
	return day
end

-- The five in one server, with `saved` or new.
local function all(saved: PenSteps.Saved?): { Day.Part }
	local parts: { Day.Part } = {}
	for _, kid in KIDS do
		local part: Day.Part =
			{ name = kid.name, act = kid.act, isCareful = kid.isCareful, saved = saved }
		table.insert(parts, part)
	end
	return parts
end

-- Fails unless every kid of `day` can still play, whatever it was doing.
local function expectToGoOn(day: Day.Day)
	local cannot: { string } = {}
	local isDone = Day.run(day, PROOF_SECONDS, function(kid)
		Proof.of(kid, cannot)
	end)
	expect(table.concat(cannot, "\n")).toBe("")
	expect(isDone).toBe(true)
end

afterEach(function()
	if open then
		ServerHarness.destroy(open.h)
		open = nil
	end
	if hearing then
		hearing:Disconnect()
		hearing = nil
	end
end)

describe("A player alone in the server", function()
	for _, kid in KIDS do
		it(`breaks nothing and can go on: the {kid.name}`, function()
			local day = start({
				{
					name = kid.name,
					act = kid.act,
					isCareful = kid.isCareful,
					saved = kid.saved,
				},
			})

			Day.run(day, ALONE_SECONDS)

			local never = {}
			for _, name in kid.does do
				if day.kids[1].taken[name] == nil then
					table.insert(never, name)
				end
			end
			expect(table.concat(never, ", ")).toBe("")
			expectToGoOn(day)
		end, TIMEOUT)
	end

	-- The goals of spec 001, which tests/balance looks at without a server.
	it("gets to each thing in time, if they play all the while", function()
		local day = start({ { name = "runner", act = Kids.runner, isCareful = true } })

		Day.run(day, PACE_SECONDS)

		local marks = day.marks.runner
		local function isWithin(name: string, from: number, to: number): string
			local at = marks[name] or math.huge
			return if at >= from and at <= to then "in time" else `{name} at {at}`
		end
		expect({
			isWithin("beast", 0, 120),
			isWithin("upgrade", 0, 180),
			isWithin("rebirth 1", 720, 1080),
			isWithin("Swamp", marks["rebirth 1"], marks["rebirth 2"] or 0),
			isWithin("rebirth 2", 2100, 2700),
		}).toEqual({ "in time", "in time", "in time", "in time", "in time" })
	end, TIMEOUT)
end)

describe("A player who does what nobody has to do", function()
	it("is paid for the bubbles, the errands and the big goals, and can go on", function()
		-- Past the list of goals, where the errands begin, and with no coins: who has those of the next
		-- rebirth only trains.
		local saved = table.clone(VETERAN)
		saved.coins = 0
		saved.goalsDone = #Goals.List
		local day = start({
			{
				name = "runner",
				act = Kids.runner,
				isCareful = true,
				extras = { bubbles = true, goals = true, helps = true },
				saved = saved,
			},
		})

		Day.run(day, ALONE_SECONDS)

		local kid = day.kids[1]
		local session = assert(Kid.sessionOf(kid), "expected a session")
		local profile = assert(session.profile, "expected a profile")
		expect(kid.taken.PopBubble or 0).toBeGreaterThan(0)
		expect(kid.helpsAt or 0).toBeGreaterThan(0)
		expect(profile.goalTally.errands).toBeGreaterThan(0)
		expect(profile.goalTally.big.rebirth3).toBe(true)
		expectToGoOn(day)
	end, TIMEOUT)
end)

describe("The five in one server", function()
	for name, saved in { new = false, veterans = VETERAN } :: { [string]: any } do
		it(`break nothing, go on after every stop and leave nothing behind: {name}`, function()
			local day = start(all(saved or nil))
			local sessions = Leftovers.watch(day)

			for _ = 1, STOPS do
				Day.run(day, BETWEEN_STOPS)
				expectToGoOn(day)
			end
			Day.run(day, BETWEEN_STOPS)

			expect(Leftovers.of(day, sessions)).toEqual({})
		end, TIMEOUT)
	end
end)
