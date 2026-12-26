--!strict
-- RunnerErrors: reads in what jest-roblox prints why a run ended without its results, when it was not the fault of
-- the tests. It only knows the wordings of the pinned version; anything else is nil, which is never run again.
local RunnerErrors = {}

export type Loss = {
	-- "time": Roblox ended the task because its time was over. "service": apis.roblox.com did not answer.
	kind: "time" | "service",
	-- Who ended the run, to say it.
	who: string,
}

-- At the start of a line. It says other things of a task it lost sight of, which may still be running.
local TIME_UP = "\nError: Roblox task failed (DEADLINE_EXCEEDED)"
-- The titles of the boxes in which it says that a call to Open Cloud failed, and that there was no room for one
-- more task: each in its bar of dashes, which neither a test nor the game prints.
local FAILED_CALL = "⎯ Backend Error ⎯"
local FAILED_TASK = "⎯ Roblox Infrastructure Error ⎯"
local TOO_MANY = 429

-- What comes after the last `title` in `text`, or nil without one.
local function after(text: string, title: string): string?
	local from: number? = nil
	local _, stop = string.find(text, title, 1, true)
	while stop do
		from = stop + 1
		_, stop = string.find(text, title, stop + 1, true)
	end
	return if from then string.sub(text, from) else nil
end

-- Who ended a call that another try may get through, or nil: a key without permission or a place that is not there
-- will be the same in a while.
local function serviceOf(text: string): string?
	local call = after(text, FAILED_CALL)
	if call then
		if string.find(call, "\n    [0] NetworkError: ", 1, true) then
			return "a lost connection"
		end
		local status = tonumber(string.match(call, "\n    %[0%] %w+: [^\n]*%(status=(%d+)"))
		return if status and (status >= 500 or status == TOO_MANY) then `HTTP {status}` else nil
	end
	local task = after(text, FAILED_TASK)
	if task and string.find(task, "\n    kind: create-quota\n", 1, true) then
		return `a full quota (HTTP {TOO_MANY})`
	end
	return nil
end

-- Returns why the run that printed `output` was lost, or nil when it does not say it.
function RunnerErrors.lossOf(output: string?): Loss?
	-- With its colors out, and every line with a break in front.
	local plain = string.gsub(output or "", "\27%[[%d;]*m", "")
	local text = `\n{string.gsub(plain, "\r\n", "\n")}`
	if string.find(text, TIME_UP, 1, true) then
		return { kind = "time", who = "Roblox" }
	end
	local who = serviceOf(text)
	return if who then { kind = "service", who = who } else nil
end

return RunnerErrors
