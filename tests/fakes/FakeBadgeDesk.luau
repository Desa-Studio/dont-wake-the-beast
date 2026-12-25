--!strict
-- Hand-made desk of Roblox's badges, with what Infra/BadgeDesk promises. It answers at once unless a
-- test breaks it or leaves it without answer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Badge = require(ReplicatedStorage.Shared.Types.Badge)

type Mode = "works" | "throws" | "hangs"

type Fields = {
	-- The badges each player has, by UserId.
	owned: { [number]: { Badge.BadgeName } },
	-- Every badge it was asked to give, in order, whatever became of it.
	asked: { Badge.BadgeName },
	-- The badges Roblox does not have yet.
	missing: { [string]: boolean },
	-- How many times it was asked what a player has.
	reads: number,
	-- What each of the two does from now on.
	awards: Mode,
	reading: Mode,
}

local FakeBadgeDesk = {}
FakeBadgeDesk.__index = FakeBadgeDesk

export type FakeBadgeDesk = typeof(setmetatable({} :: Fields, FakeBadgeDesk))

-- Creates a desk that works, with every badge of the game, where nobody has one.
function FakeBadgeDesk.new(): FakeBadgeDesk
	local fields: Fields = {
		owned = {},
		asked = {},
		missing = {},
		reads = 0,
		awards = "works",
		reading = "works",
	}
	return setmetatable(fields, FakeBadgeDesk)
end

local function obey(mode: Mode)
	if mode == "throws" then
		error("FakeBadgeDesk: told to fail")
	elseif mode == "hangs" then
		coroutine.yield()
	end
end

-- Returns this fake typed as what `ctx.deps.badges` holds.
function FakeBadgeDesk.asDesk(self: FakeBadgeDesk): Badge.Desk
	return {
		exists = function(name: Badge.BadgeName): boolean
			return not self.missing[name]
		end,
		ownedOf = function(userId: number): { Badge.BadgeName }
			self.reads += 1
			obey(self.reading)
			return table.clone(self.owned[userId] or {})
		end,
		award = function(userId: number, name: Badge.BadgeName): boolean
			table.insert(self.asked, name)
			obey(self.awards)
			local mine = self.owned[userId] or {}
			self.owned[userId] = mine
			if table.find(mine, name) then
				return false
			end
			table.insert(mine, name)
			return true
		end,
	}
end

return FakeBadgeDesk
