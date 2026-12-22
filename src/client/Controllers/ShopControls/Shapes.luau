--!strict
-- Shapes: reads the shop and the escape window that crossed the wire into the types of Types/Shop,
-- or returns nil when a value does not have that shape.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)

-- How many steps the Speed ladder has: its first multiplier is that of who bought none.
local TOP_STEP = #Treadmill.Ladder - 1

local Shapes = {}

-- Whether `value` is a finite number of 0 or more.
local function isAmount(value: unknown): boolean
	return type(value) == "number" and value == value and value >= 0 and value ~= math.huge
end

-- Whether `value` is a whole number of 0 or more.
local function isCount(value: unknown): boolean
	-- Reason: read as a number only once isAmount said it is one.
	return isAmount(value) and (value :: number) % 1 == 0
end

-- Whether `value` is a list of strings.
local function isKeys(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	-- Reason: the value crossed the wire; each item is checked here.
	for _, key in value :: { [unknown]: unknown } do
		if type(key) ~= "string" then
			return false
		end
	end
	return true
end

-- Reads a shop that crossed the wire, or returns nil when it is not one.
function Shapes.shopOf(value: unknown): Shop.ShopView?
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	local fields = value :: { [string]: unknown }
	local step, chances = fields.step, fields.secondChances
	local counts = isCount(step) and (step :: number) <= TOP_STEP and isCount(chances)
	if not (counts and isKeys(fields.passes) and isKeys(fields.forSale)) then
		return nil
	end
	local pending, unread = fields.pending, fields.unread
	if (pending ~= nil and not isKeys(pending)) or (unread ~= nil and not isKeys(unread)) then
		return nil
	end
	-- Reason: every field was checked above.
	return table.freeze({
		step = step :: any,
		passes = fields.passes :: any,
		forSale = fields.forSale :: any,
		secondChances = chances :: any,
		pending = pending :: any,
		unread = unread :: any,
	})
end

-- Reads an escape window that crossed the wire, or returns nil when it is not one.
function Shapes.escapeOf(value: unknown): Shop.EscapeView?
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	local fields = value :: { [string]: unknown }
	local endsAt, openedAt, requested = fields.endsAt, fields.openedAt, fields.requested
	if not (isAmount(endsAt) and isAmount(openedAt) and type(requested) == "boolean") then
		return nil
	end
	-- Reason: both instants are finite numbers, checked above.
	return table.freeze({
		endsAt = endsAt :: any,
		openedAt = openedAt :: any,
		requested = requested,
	})
end

return Shapes
