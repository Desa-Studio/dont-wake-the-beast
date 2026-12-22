--!strict
-- PenHarness: the pens of the server and what PenView draws of them, for the specs of PenView and of
-- its herds, over a ClientHarness.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

export type Attributes = { [string]: unknown }
export type Beast = { species: string, mutation: string?, size: string? }

type Harness = ClientHarness.Harness

local FOLDER = "PenBeasts"

local PenHarness = {}

-- The local player of ClientHarness, and another player of the server.
PenHarness.Own = 8000000001
PenHarness.Other = 8000000002
-- When the harness's shared clock starts.
PenHarness.Now = 1000

-- The stand-in of `beast` on spot `at` of plot `index`, as World/PenShow makes it.
local function standIn(index: number, at: number, beast: Beast): Part
	local spot = WorldLayout.penSpots(index)[at]
	local part = Instance.new("Part")
	part.Name = `PenBeast{at}`
	part.Anchored = true
	part.Transparency = 1
	part.CFrame = CFrame.new(spot.x, 1, spot.z)
	part:SetAttribute("Species", beast.species)
	part:SetAttribute("Mutation", beast.mutation)
	part:SetAttribute("Size", beast.size)
	return part
end

-- The folder of the stand-ins of `model`, a plot of `plotWith`.
function PenHarness.stands(model: Model): Folder
	return assert(model:FindFirstChild(FOLDER), "no stands") :: Folder
end

-- Makes the stand-ins of `model`, plot `index`, those of `beasts`, as World/PenShow does: a spot
-- whose beast changed gets a new part.
function PenHarness.show(model: Model, index: number, beasts: { Beast })
	local folder = PenHarness.stands(model)
	for at = 1, #WorldLayout.penSpots(index) do
		local part, beast = folder:FindFirstChild(`PenBeast{at}`), beasts[at]
		local same = part
			and beast
			and part:GetAttribute("Species") == beast.species
			and part:GetAttribute("Mutation") == beast.mutation
			and part:GetAttribute("Size") == beast.size
		if part and not same then
			part:Destroy()
		end
		if beast and not same then
			standIn(index, at, beast).Parent = folder
		end
	end
end

-- A plot as the server shows it: a model tagged `Plot` with `attributes` and a part per beast
-- of `beasts` on the spots of its pen. Seen by PenView at the next check.
function PenHarness.plotWith(
	h: Harness,
	index: number,
	attributes: Attributes,
	beasts: { Beast }
): Model
	local model = Instance.new("Model")
	model.Name = `Plot{index}`
	model:SetAttribute("PlotIndex", index)
	for name, value in attributes do
		model:SetAttribute(name, value)
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	folder.Parent = model
	PenHarness.show(model, index, beasts)
	CollectionService:AddTag(model, "Plot")
	model.Parent = h.serverRoot
	return model
end

-- The coins with `value` on a plot owned by `userId`, settled now and making `rate` a second.
function PenHarness.coins(userId: number, value: number, rate: number?): Attributes
	return {
		OwnerUserId = userId,
		CoinsValue = value,
		CoinsAt = PenHarness.Now,
		CoinsRate = rate or 0,
	}
end

-- What PenView drew for plot `index`, or nil when it draws nothing there.
function PenHarness.viewOf(h: Harness, index: number): Instance?
	local views = h.viewRoot:FindFirstChild("PenViews")
	return if views then views:FindFirstChild(`Plot{index}`) else nil
end

-- The beast drawings of plot `index`.
function PenHarness.drawingsOf(h: Harness, index: number): { Model }
	local view = PenHarness.viewOf(h, index)
	local beasts = if view then view:FindFirstChild("Beasts") else nil
	local found: { Model } = {}
	for _, item in if beasts then beasts:GetChildren() else {} do
		if item:IsA("Model") then
			table.insert(found, item)
		end
	end
	return found
end

-- Puts the camera `studs` from the middle of the pen of plot `index`, above it.
function PenHarness.cameraNear(h: Harness, index: number, studs: number)
	local pen = WorldLayout.plot(index).pen
	h.here = Vector3.new(pen.x, studs, pen.z)
end

-- `count` beasts of three kinds, one after the other: a creature, blocks, and a big creature.
function PenHarness.mixed(count: number): { Beast }
	local kinds: { Beast } = {
		{ species = "meadow_common" },
		{ species = "meadow_rare" },
		{ species = "meadow_common", size = "Large" },
	}
	local beasts = {}
	for at = 1, count do
		beasts[at] = kinds[(at - 1) % #kinds + 1]
	end
	return beasts
end

-- `count` beasts of `species`.
function PenHarness.alike(species: string, count: number): { Beast }
	local beasts: { Beast } = {}
	for at = 1, count do
		beasts[at] = { species = species }
	end
	return beasts
end

return PenHarness
