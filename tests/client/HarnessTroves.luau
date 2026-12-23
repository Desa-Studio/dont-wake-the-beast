--!strict
-- HarnessTroves: lets go, when a test ends, of all that the client modules of that test connected. Each test
-- loads the modules again, and one still connected to a signal of the engine, such as a tag of
-- CollectionService, stays in memory with its whole context: the suite ran out of it (R003).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type Trove = Packages.Trove

local HarnessTroves = {}

-- Keeps every trove made from now on by the modules this test loads, and returns the function that cleans
-- them, the last one first.
function HarnessTroves.watch(): () -> ()
	-- Reason: the package of this test, whose table is not frozen; `new` is replaced to list what it makes.
	local Trove = require(ReplicatedStorage.Packages.Trove) :: any
	local make: () -> Trove = Trove.new
	local made: { Trove } = {}
	Trove.new = function(): Trove
		local trove = make()
		table.insert(made, trove)
		return trove
	end
	return function()
		Trove.new = make
		for index = #made, 1, -1 do
			-- One that a test left half taken down must not stop the rest.
			pcall(made[index].Clean, made[index])
		end
		table.clear(made)
	end
end

return HarnessTroves
