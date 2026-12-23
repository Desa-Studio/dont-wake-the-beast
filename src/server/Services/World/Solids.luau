--!strict
-- Solids: what a character walks round of the fixed pieces of the map (Config/Landmarks): one unseen
-- box per solid of each piece. Each client draws the pieces (LandmarkView); the carts go through the
-- boxes, as through all furniture, so none gets caught on one (decision D21 of spec 003).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local Config = require(ReplicatedStorage.Shared.Config.World)
local LandmarkRules = require(ReplicatedStorage.Shared.Rules.LandmarkRules)

local NAME = "Landmark"
local FOLDER_NAME = "Landmarks"

local Solids = {}

local function build(box: LandmarkRules.Box, parent: Instance)
	local part = Instance.new("Part")
	part.Name = NAME
	part.Anchored = true
	part.Size = box.size
	part.Position = box.center
	part.Transparency = 1
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CollisionGroup = Config.FurnitureGroup
	part.Parent = parent
end

-- Adds to `steps` every solid box of the map, under a folder of `map`.
function Solids.plan(map: Instance, steps: { () -> () })
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = map
	for _, box in LandmarkRules.boxes(Landmarks, MapPieces) do
		table.insert(steps, function()
			build(box, folder)
		end)
	end
end

return Solids
