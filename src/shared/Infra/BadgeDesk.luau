--!strict
-- BadgeDesk: Roblox's badges by the names of the game. Only this module knows their ids
-- (Config/Badges); the services say a name, and one without an id does not exist yet.
local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Badges)
local Badge = require(ReplicatedStorage.Shared.Types.Badge)

-- What the desk asks of Roblox, by id. Both yield and may throw.
export type Service = {
	read owned: (userId: number, ids: { number }) -> { number },
	read award: (userId: number, id: number) -> boolean,
}

local BadgeDesk = {}

-- Returns the desk of the badges of `ids`, by name, over `service`.
function BadgeDesk.through(ids: { [string]: number }, service: Service): Badge.Desk
	local made: { number } = {}
	local nameOf: { [number]: Badge.BadgeName } = {}
	for _, name in Badge.Names do
		local id = ids[name] or 0
		if id > 0 then
			table.insert(made, id)
			nameOf[id] = name
		end
	end
	return table.freeze({
		exists = function(name: Badge.BadgeName): boolean
			return (ids[name] or 0) > 0
		end,
		ownedOf = function(userId: number): { Badge.BadgeName }
			local names: { Badge.BadgeName } = {}
			for _, id in service.owned(userId, table.clone(made)) do
				local name = nameOf[id]
				if name then
					table.insert(names, name)
				end
			end
			return names
		end,
		award = function(userId: number, name: Badge.BadgeName): boolean
			local id = ids[name] or 0
			return id > 0 and service.award(userId, id)
		end,
	})
end

-- Returns the desk of the game.
function BadgeDesk.live(): Badge.Desk
	return BadgeDesk.through(Config.Ids, {
		owned = function(userId: number, ids: { number }): { number }
			local found: { number } = {}
			for _, badge in BadgeService:GetUserBadgesAsync(userId, ids) do
				table.insert(found, badge.BadgeId)
			end
			return found
		end,
		award = function(userId: number, id: number): boolean
			return BadgeService:AwardBadgeAsync(userId, id)
		end,
	})
end

return BadgeDesk
