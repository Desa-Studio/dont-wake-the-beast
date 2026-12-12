--!strict
-- OpLog: the answers given to the last requests of one player, by opId, so that a request that
-- arrives twice gets the same answer without running twice.
local Context = require(script.Parent.Parent.Types.Context)

type ActionResult = Context.ActionResult

local OpLog = {}
OpLog.__index = OpLog

type Fields = {
	_limit: number,
	_results: { [string]: ActionResult },
	-- A ring of the opIds held, written at `_next`: what it overwrites is the oldest.
	_order: { string },
	_next: number,
}

export type OpLog = typeof(setmetatable({} :: Fields, OpLog))

-- Creates a log that keeps the last `limit` opIds.
function OpLog.new(limit: number): OpLog
	return setmetatable({ _limit = limit, _results = {}, _order = {}, _next = 1 }, OpLog)
end

-- Returns the answer remembered for `opId`, or nil when it is unknown or already forgotten.
function OpLog.find(self: OpLog, opId: string): ActionResult?
	return self._results[opId]
end

-- Remembers `result` as the answer to `opId`. A new opId past the limit pushes out the oldest;
-- one already held only changes its answer.
function OpLog.remember(self: OpLog, opId: string, result: ActionResult): ()
	if self._results[opId] == nil then
		local oldest = self._order[self._next]
		if oldest then
			self._results[oldest] = nil
		end
		self._order[self._next] = opId
		self._next = self._next % self._limit + 1
	end
	self._results[opId] = result
end

return OpLog
