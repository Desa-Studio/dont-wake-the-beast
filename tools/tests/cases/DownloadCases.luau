--!strict
-- Cases for the downloads of the gate: a network that fails once is not a red.
local Download = require("../../lib/Download")
local Harness = require("../Harness")

local test, expectEqual, expectContains = Harness.test, Harness.expectEqual, Harness.expectContains

local BROKEN = "broken"

-- A network that gives those answers in that order: a status, or BROKEN when there is no answer at all.
local function networkOf(answers: { number | string }): (Download.Deps, { number }, { string })
	local waits: { number }, lines: { string } = {}, {}
	local asked = 0
	local deps: Download.Deps = {
		get = function(url: string): Download.Response
			asked += 1
			local answer = answers[asked]
			if type(answer) ~= "number" then
				error("could not connect\nstack traceback:")
			end
			return { ok = answer == 200, statusCode = answer, body = `{url} {asked}` }
		end,
		wait = function(seconds: number)
			table.insert(waits, seconds)
		end,
		say = function(line: string)
			table.insert(lines, line)
		end,
	}
	return deps, waits, lines
end

print("tools/lib/Download")

test("a download that works is asked for once", function()
	local deps, waits = networkOf({ 200 })
	expectEqual(Download.text("types", deps), "types 1", "body")
	expectEqual(#waits, 0, "waits")
end)

test("a network that breaks and a server that fails are asked again, later each time", function()
	local deps, waits, lines = networkOf({ BROKEN, 503, 200 })
	expectEqual(Download.text("types", deps), "types 3", "body")
	expectEqual(#waits, 2, "waits")
	expectEqual(waits[2] > waits[1], true, "the second wait is longer")
	expectContains(lines[1], "could not connect", "first line")
	expectEqual(string.find(lines[1], "traceback"), nil, "the trace of the first line")
	expectContains(lines[2], "HTTP 503", "second line")
end)

test(
	"a network that never answers ends, without a body and without a wait after the last",
	function()
		local deps, waits, lines = networkOf({ BROKEN, BROKEN, BROKEN, 200 })
		expectEqual(Download.text("types", deps), nil, "body")
		expectEqual(#waits, 2, "waits")
		expectEqual(#lines, 3, "lines")
	end
)

test("what is not there is not asked for again", function()
	local deps, waits, lines = networkOf({ 404, 200 })
	expectEqual(Download.text("types", deps), nil, "body")
	expectEqual(#waits, 0, "waits")
	expectContains(lines[1], "HTTP 404", "line")
end)

return {}
