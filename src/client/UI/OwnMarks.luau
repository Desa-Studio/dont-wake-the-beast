--!strict
-- OwnMarks: what HaulRules says of each sleeping beast for the local player, who looks at the same ones a few times
-- a second: its mark and whether the game may send them for it. How each would get home alone is the dear part:
-- it is worked out once and kept while the Speed, the Calms, the cart, the upgrades and the plot stay. How it does
-- with what is on board is always worked out again, since those bars never stop falling.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)

type Haul = HaulRules.Haul
type Indicator = MovementRules.Indicator

-- What it needs to know of a beast that sleeps: a NearBeast is one.
export type Sleeper = {
	read id: string,
	read species: string,
	read size: string?,
	read position: Vector3,
}
-- The two answers, both about a beast of a known species for the player of a haul.
export type Marks = {
	read mark: (haul: Haul, beast: Sleeper) -> Indicator,
	read isWorthSending: (haul: Haul, beast: Sleeper) -> boolean,
}

-- A beast as it was when it was looked at, and what was worked out of it so far. Not the NearBeast itself, whose
-- body would stay with it.
type Kept = {
	read species: string,
	read size: string?,
	read position: Vector3,
	alone: Indicator?,
	isSent: boolean?,
}

-- How many it keeps at most, several times those of a map: beasts come and go, and each has an id of its own.
local MOST_KEPT = 400

local OwnMarks = {}

-- Whether every beast gets home alone just the same for `a` and `b`: all of a haul but who is on board.
local function isSame(a: Haul, b: Haul): boolean
	return a == b
		or (
			a.speed == b.speed
			and a.calms == b.calms
			and a.inCart == b.inCart
			and a.cage == b.cage
			and a.softGrip == b.softGrip
			and a.suspension == b.suspension
			and a.home.x == b.home.x
			and a.home.z == b.home.z
		)
end

-- Whether `kept` was worked out for `beast` as it is now.
local function isOf(kept: Kept, beast: Sleeper): boolean
	return kept.species == beast.species
		and kept.size == beast.size
		and kept.position == beast.position
end

-- What HaulRules knows `beast` by: a large one weighs more than its species.
local function findOf(beast: Sleeper): HaulRules.Find
	local at = { x = beast.position.X, z = beast.position.Z }
	return { species = beast.species, size = SizeRules.read(beast.size), at = at }
end

-- Returns what answers, with nothing worked out yet.
function OwnMarks.new(): Marks
	local all: { [string]: Kept } = {}
	local count = 0
	local keptFor: Haul? = nil

	-- What is kept of `beast` for `haul`.
	local function keptOf(haul: Haul, beast: Sleeper): Kept
		if keptFor == nil or count >= MOST_KEPT or not isSame(keptFor, haul) then
			all, count = {}, 0
		end
		keptFor = haul
		local known = all[beast.id]
		if known and isOf(known, beast) then
			return known
		end
		count += if known then 0 else 1
		local new: Kept = { species = beast.species, size = beast.size, position = beast.position }
		all[beast.id] = new
		return new
	end

	return table.freeze({
		mark = function(haul: Haul, beast: Sleeper): Indicator
			local kept, find = keptOf(haul, beast), findOf(beast)
			local alone = kept.alone or HaulRules.alone(haul, find)
			kept.alone = alone
			return HaulRules.mark(haul, find, alone)
		end,
		isWorthSending = function(haul: Haul, beast: Sleeper): boolean
			if #haul.riders > 0 then
				return HaulRules.isWorthSending(haul, findOf(beast))
			end
			local kept = keptOf(haul, beast)
			local isSent = kept.isSent
			if isSent == nil then
				isSent = HaulRules.isWorthSending(haul, findOf(beast))
				kept.isSent = isSent
			end
			return isSent == true
		end,
	})
end

return OwnMarks
