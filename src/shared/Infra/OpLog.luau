--!strict
-- OpLog: the answers given to the last requests of one player, by opId, so that a request that
-- arrives twice gets the same answer without running twice.
local Context = require(script.Parent.Parent.Types.Context)
local Result = require(script.Parent.Parent.Types.Result)

type ActionResult = Context.ActionResult

-- What a repeat gets while the first run of its opId has not answered yet.
local IN_PROGRESS: ActionResult = table.freeze(Result.fail("in_progress"))

local OpLog = {}
OpLog.__index = OpLog

type Fields = {
	_limit: number,
	_results: { [string]: ActionResult },
	-- The opIds held, oldest first.
	_order: { string },
	-- The opIds that began and have no answer yet: the log never lets them go.
	_running: { [string]: true },
}

export type OpLog = typeof(setmetatable({} :: Fields, OpLog))

-- Creates a log that keeps the last `limit` opIds.
function OpLog.new(limit: number): OpLog
	return setmetatable({ _limit = limit, _results = {}, _order = {}, _running = {} }, OpLog)
end

-- Lets go of the oldest answered opIds until at most `limit` are held. An operation in progress
-- stays, even past the limit, until it has its answer.
local function trim(self: OpLog)
	local index = 1
	while #self._order > self._limit and index <= #self._order do
		local opId = self._order[index]
		if self._running[opId] then
			index += 1
		else
			table.remove(self._order, index)
			self._results[opId] = nil
		end
	end
end

-- Holds `opId` with `result`: a new opId past the limit pushes out the oldest answered one; one
-- already held only changes its answer.
local function hold(self: OpLog, opId: string, result: ActionResult)
	if self._results[opId] == nil then
		table.insert(self._order, opId)
	end
	self._results[opId] = result
	trim(self)
end

-- Returns the answer remembered for `opId`, `in_progress` while it runs, or nil when it is
-- unknown or already forgotten.
function OpLog.find(self: OpLog, opId: string): ActionResult?
	return self._results[opId]
end

-- Marks `opId` as running: until `remember` gives it its answer, `find` returns `in_progress`
-- and no newer opId pushes it out.
function OpLog.begin(self: OpLog, opId: string): ()
	self._running[opId] = true
	hold(self, opId, IN_PROGRESS)
end

-- Remembers `result` as the answer to `opId`, which ends it if it was running.
function OpLog.remember(self: OpLog, opId: string, result: ActionResult): ()
	self._running[opId] = nil
	hold(self, opId, result)
end

return OpLog
