--!strict
-- A comment that mentions os.clock() must not count.
local Seeded = {}

function Seeded.roll(seed: number): number
	return Random.new(seed):NextNumber()
end

function Seeded.label(): string
	return "os.clock() inside a string must not count"
end

return Seeded
