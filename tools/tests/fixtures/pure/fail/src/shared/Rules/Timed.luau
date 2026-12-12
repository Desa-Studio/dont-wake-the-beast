--!strict
local Timed = {}

function Timed.now(): number
	return os.clock()
end

return Timed
