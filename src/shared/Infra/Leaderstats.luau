--!strict
-- Leaderstats: the numbers Roblox's own list of players shows beside each name. It reads them from a
-- folder `leaderstats` of each Player, ranks by the primary one and shortens the long ones by itself
-- (create.roblox.com/docs/players/leaderboards).

local Leaderstats = {}

-- The name Roblox looks for.
local FOLDER = "leaderstats"
-- What the list calls each number, in English as every text of the player.
local SPEED = "Speed"
local REBIRTHS = "Rebirths"

local function stat(name: string, parent: Folder): IntValue
	local value = Instance.new("IntValue")
	value.Name = name
	value.Parent = parent
	return value
end

-- A new folder with both numbers at 0, not yet parented.
local function build(): Folder
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	local isPrimary = Instance.new("BoolValue")
	isPrimary.Name = "IsPrimary"
	isPrimary.Value = true
	isPrimary.Parent = stat(SPEED, folder)
	stat(REBIRTHS, folder)
	return folder
end

local function write(folder: Instance, name: string, value: number)
	local found = folder:FindFirstChild(name)
	if found and found:IsA("IntValue") then
		found.Value = value
	end
end

-- Shows `speed` and `rebirths` beside the name of `player`, from now on. The folder is the player's:
-- it goes with them.
function Leaderstats.show(player: Instance, speed: number, rebirths: number)
	local folder = player:FindFirstChild(FOLDER) or build()
	write(folder, SPEED, speed)
	write(folder, REBIRTHS, rebirths)
	-- Last, so that the list never sees it without its numbers.
	if folder.Parent == nil then
		folder.Parent = player
	end
end

-- The Speed shown beside the name of `player`, or nil before it shows.
function Leaderstats.speedOf(player: Instance): number?
	local folder = player:FindFirstChild(FOLDER)
	local found = if folder then folder:FindFirstChild(SPEED) else nil
	return if found and found:IsA("IntValue") then found.Value else nil
end

return Leaderstats
