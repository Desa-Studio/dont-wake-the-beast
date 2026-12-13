--!strict
-- Rig: the server's body of a cart, hitched to its owner by a rod as in trial D40 (decision D77).
-- Only Carts uses it. A skeleton until R001-T061: `build` makes a model tagged `Cart` with a bare
-- body, and the rest does nothing.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CartTypes = require(ReplicatedStorage.Shared.Types.Cart)

-- A cart in the world: its model, its one body with mass and the character it is hitched to.
export type Rig = { read model: Model, read body: BasePart, hitchedTo: Model? }

local TAG = "Cart"
local MODEL_NAME = "Cart"

local Rig = {}

-- Builds cart `index` of the player `ownerUserId` under `parent`. For now an empty model tagged
-- `Cart` with a bare anchored body; R001-T061 gives it its size, attributes and attachments.
function Rig.build(_index: number, _ownerUserId: number, parent: Instance): Rig
	local model = Instance.new("Model")
	model.Name = MODEL_NAME
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.Transparency = 1
	body.Parent = model
	model.PrimaryPart = body
	CollectionService:AddTag(model, TAG)
	model.Parent = parent
	return { model = model, body = body, hitchedTo = nil }
end

-- Hitches the cart behind the root of `character`, unanchored, with a rod of HitchLength.
function Rig.hitch(_rig: Rig, _character: Model) end

-- Takes the rod off and anchors the cart at `at`.
function Rig.park(_rig: Rig, _at: CFrame) end

-- Puts the cart behind `character` again, after a teleport or a new character.
function Rig.placeBehind(_rig: Rig, _character: Model) end

-- Shows on the model the mode of the cart and whether anything in it is restless or awake.
function Rig.setFlags(_rig: Rig, _mode: CartTypes.CartMode, _restless: boolean, _awake: boolean) end

-- Takes the cart out of the world, and the hitch off its character.
function Rig.destroy(rig: Rig)
	rig.model:Destroy()
end

return Rig
