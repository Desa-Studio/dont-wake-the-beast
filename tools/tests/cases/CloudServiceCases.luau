--!strict
-- Cases for a group that dies because apis.roblox.com does not answer: it runs again, later each time, and only
-- when no test said anything. What the runner prints is what it printed: on GitHub, in the run 51978214229, and
-- against a server that failed on purpose.
local CloudSuite = require("../../lib/CloudSuite")
local Harness = require("../Harness")
local SuiteFixture = require("../SuiteFixture")

local test, expectEqual, expectContains = Harness.test, Harness.expectEqual, Harness.expectContains
local suiteOf = SuiteFixture.suiteOf

type End = SuiteFixture.End

local BAR = string.rep("⎯", 20)

-- The box in which the runner says why it could not finish, colors included.
local function boxOf(title: string, body: string): string
	return `jest-roblox: the full output of this run is at .jest-roblox/last-run.log\n\n`
		.. `\27[31m{BAR}\27[39m\27[41m\27[37m\27[1m {title} \27[22m\27[39m\27[49m\27[31m{BAR}\27[39m\n\n`
		.. `{body}\n\n\27[31m{BAR}{BAR}\27[39m\n\n`
end

-- The same for an error whose first cause is `cause`.
local function backendError(message: string, cause: string): string
	return boxOf(
		"Backend Error",
		`\27[31m{message}\27[39m\n\n  \27[2mCaused by:\27[22m\n    \27[2m[0]\27[22m {cause}`
	)
end

local GITHUB = backendError(
	"HTTP 503",
	"ApiError: HTTP 503\27[2m (status=503)\27[22m\n        \27[2mGET https://apis.roblox.com/cloud/v2/universes/"
		.. "10785900567/places/96120227645577/versions/2021/luau-execution-sessions/ccce38bb-6755-48f2-b9c9-"
		.. "b3bbc7dfe7c0/tasks/ccce38bb-6755-48f2-b9c9-b3bbc7dfe7c0?view=BASIC\27[22m"
)
local LOST = backendError(
	"Network request failed",
	"NetworkError: Network request failed\n    \27[2m[1]\27[22m TypeError: fetch failed\n"
		.. "    \27[2m[2]\27[22m SocketError: other side closed\27[2m (code=UND_ERR_SOCKET)\27[22m"
)
local RATE = backendError(
	"Rate limited",
	"RateLimitError: Rate limited\27[2m (status=429 code=RESOURCE_EXHAUSTED)\27[22m"
)
local QUOTA = boxOf(
	"Roblox Infrastructure Error",
	"\27[31mRESOURCE_EXHAUSTED: Quota exceeded\27[39m\n\n  \27[2mEvidence:\27[22m\n    kind: create-quota\n"
		.. "    retryAfterSeconds: 0"
)
local TIME_UP = "Error: Roblox task failed (DEADLINE_EXCEEDED): Script execution timed out."

local function falls(output: string, code: number?, seconds: number?): End
	return { code = code or 2, output = output, seconds = seconds or 5 }
end

print("tools/lib/CloudSuite, when apis.roblox.com fails")

test("a group that an HTTP 503 stops runs again, and the suite goes on", function()
	local code, calls, said = suiteOf({ falls(GITHUB) })
	expectEqual(code, 0, "exit code")
	expectEqual(#calls, 4, "tasks")
	expectEqual(calls[2].arguments, calls[1].arguments, "the same files")
	expectContains(
		said,
		"group 1/3: HTTP 503 from apis.roblox.com after 5 s, without a result of any test. Again in 30 s.",
		"when it falls"
	)
	expectContains(said, "tests, 90 s, SECOND TRY: HTTP 503 ended the first after 5 s", "summary")
	expectContains(said, "cloud suite: 1 try lost to apis.roblox.com", "at the end")
end)

test("so does one stopped by a 429, by a full quota or by a lost connection", function()
	local known: { [string]: End } = {
		["HTTP 429"] = falls(RATE),
		-- The runner has a code of its own for that one.
		["a full quota (HTTP 429)"] = falls(QUOTA, 3),
		["a lost connection"] = falls(LOST),
		["HTTP 500"] = falls((string.gsub(GITHUB, "503", "500"))),
	}
	for why, one in known do
		local code, calls, said = suiteOf({ one })
		expectEqual(code, 0, `exit code of {why}`)
		expectEqual(#calls, 4, `tasks of {why}`)
		expectContains(said, `group 1/3: {why} from apis.roblox.com after 5 s`, "why")
	end
end)

test("each wait is longer than the one before, and after three it is a red", function()
	local code, calls, said =
		suiteOf({ falls(GITHUB), falls(LOST), falls(GITHUB), falls(GITHUB), falls(GITHUB) })
	expectEqual(code, 2, "exit code")
	expectEqual(#calls, 4, "tasks")
	local waits = {}
	for index = 2, #calls do
		table.insert(waits, calls[index].startedAt - calls[index - 1].startedAt - 5)
	end
	expectEqual(table.concat(waits, " "), "30 60 120", "waits")
	expectContains(said, "No tries left.", "the last one")
	expectContains(
		said,
		"exit 2, SECOND TRY: HTTP 503 ended the first after 5 s, THIRD TRY: a lost connection ended the second",
		"summary"
	)
end)

test("the tries are of the whole suite, not of each group", function()
	local PASSES: End = { code = 0, seconds = 90 }
	local code, calls = suiteOf({
		falls(GITHUB),
		PASSES,
		falls(GITHUB),
		falls(GITHUB),
		PASSES,
		falls(GITHUB),
	})
	expectEqual(code, 2, "exit code")
	expectEqual(#calls, 6, "tasks")
end)

test("a group that fell with results never runs again", function()
	local red = SuiteFixture.reportOf({ "tests/Spec001.spec.luau" })
	for _, report in { red, '{ "testResults": [' } do
		local code, calls =
			suiteOf({ { code = 2, output = GITHUB, seconds = 60, report = report } })
		expectEqual(code, 2, "exit code")
		expectEqual(#calls, 1, "tasks")
	end
end)

test("a broken test never runs again, though it prints the same", function()
	local code, calls = suiteOf({ falls(GITHUB, 1) })
	expectEqual(code, 1, "exit code")
	expectEqual(#calls, 3, "tasks")
end)

test("a broken test in the second try fails the suite", function()
	local code, _, said = suiteOf({ falls(GITHUB), { code = 1, seconds = 96 } })
	expectEqual(code, 1, "exit code")
	expectContains(said, "96 s, exit 1, SECOND TRY: HTTP 503", "summary")
end)

test("what another try would not mend never runs again", function()
	local others = {
		backendError("HTTP 401", "PermissionError: HTTP 401\27[2m (status=401)\27[22m"),
		backendError("HTTP 404", "ApiError: HTTP 404\27[2m (status=404)\27[22m"),
		-- What a test or the game prints, outside of the box of the runner or in another one.
		"    [0] ApiError: HTTP 503 (status=503)\n",
		boxOf("Luau Error", "  Game output:\n    [0] ApiError: HTTP 503 (status=503)"),
		-- A task it lost sight of may still be running.
		boxOf("Roblox Infrastructure Error", "  Evidence:\n    kind: task-stall"),
	}
	for index, output in others do
		local code, calls = suiteOf({ falls(output) })
		expectEqual(code, 2, `exit code of {index}`)
		expectEqual(#calls, 1, `tasks of {index}`)
	end
end)

test("a group may fall for the service and then for its time", function()
	local code, calls, said = suiteOf({ falls(GITHUB), falls(TIME_UP, 2, 304) })
	expectEqual(code, 0, "exit code")
	expectEqual(#calls, 5, "tasks")
	expectContains(
		said,
		"SECOND TRY: HTTP 503 ended the first after 5 s, THIRD TRY: Roblox ended the second after 304 s",
		"summary"
	)
end)

test("the tries never take more time than the job of GitHub leaves them", function()
	-- Each of them falls at the end of a slow group.
	local code, calls = suiteOf({
		falls(TIME_UP, 2, 304),
		falls(GITHUB, 2, 290),
		falls(GITHUB, 2, 290),
	})
	expectEqual(code, 2, "exit code")
	expectEqual(#calls, 3, "tasks")
	expectEqual(
		calls[3].startedAt <= CloudSuite.MOST_LOST_SECONDS,
		true,
		"all before the last is lost"
	)
end)

return {}
