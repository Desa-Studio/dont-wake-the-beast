--!strict
local Lucky = {}

function Lucky.roll(): number
	return Random.new():NextNumber()
end

return Lucky
