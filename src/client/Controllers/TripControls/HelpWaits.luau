--!strict
-- HelpWaits: whom the local player has to wait to help again, and until when, as the server tells it in the state
-- key `helpPauses` (spec 009, B-D10). Only TripControls uses it.
local HelpWaits = {}

-- Until when, in server time, by the UserId of each one. Written only by `read`.
local untilAt: { [number]: number } = {}

-- Keeps what `value`, the state the server sent, says; an entry without its two numbers says nothing.
function HelpWaits.read(value: unknown)
	table.clear(untilAt)
	if type(value) ~= "table" then
		return
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	for _, entry in value :: { any } do
		if
			type(entry) == "table"
			and type(entry.userId) == "number"
			and type(entry.at) == "number"
		then
			untilAt[entry.userId] = entry.at
		end
	end
end

-- Seconds from `now` until the local player may help the player `userId` again, 0 when they may.
function HelpWaits.left(userId: number, now: number): number
	return math.max(0, (untilAt[userId] or now) - now)
end

return HelpWaits
