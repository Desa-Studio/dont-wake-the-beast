--!strict
-- Preload: waits for what the engine downloads to be here, before the game shows it. It yields.
local ContentProvider = game:GetService("ContentProvider")

local Preload = {}

-- Waits for all that `wearers` wear, and says whether every bit of it came. It returns at once for what the
-- client already has.
local function bring(wearers: { Instance }): boolean
	local came = true
	ContentProvider:PreloadAsync(wearers, function(_id: string, status: Enum.AssetFetchStatus)
		came = came and status == Enum.AssetFetchStatus.Success
	end)
	return came
end

-- Waits for the mesh of `part`, and says whether it came.
function Preload.mesh(part: BasePart): boolean
	return bring({ part })
end

-- Waits for the pictures `ids`, and says whether they all came. Of the ids alone the engine says that every one
-- fails: it wants something that wears each picture.
function Preload.pictures(ids: { string }): boolean
	local wearers: { Instance } = {}
	for _, id in ids do
		local wearer = Instance.new("Decal")
		wearer.Texture = id
		table.insert(wearers, wearer)
	end
	return bring(wearers)
end

return Preload
