--!strict
local Clock = {}

function Clock.now(): number
	return os.clock()
end

return Clock
