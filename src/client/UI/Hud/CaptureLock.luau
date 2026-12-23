--!strict
-- CaptureLock: how the Capture button shows, before the press, that the beast in reach comes from a
-- biome the player has not opened (decision D78): gray, with a padlock and the word Locked. It also
-- names the biome for the refusal of a press. The server decides; this only reads and paints.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Button = require(script.Parent.Parent.Primitives.Button)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = ClientContext.ClientContext

local TEXT = "Locked"
local BUTTON_THEME = "gray"
local ICON = "Lock"
local BADGE = Theme.Sizes.CaptureButton.Badge

-- The button as it is for a beast the player may capture.
export type Face = { read text: string, read theme: string }

local CaptureLock = {}

-- The species of the beast `id`, asleep or loose, or nil when this client does not see it.
local function speciesOf(ctx: ClientContext, id: string): string?
	for _, near in ctx.BeastView.sleepingNear(math.huge) do
		if near.id == id then
			return near.species
		end
	end
	for model in ctx.BeastView.catchable() do
		if model:GetAttribute("BeastId") == id then
			local species = model:GetAttribute("Species")
			return if type(species) == "string" then species else nil
		end
	end
	return nil
end

-- The closed biome the beast in reach comes from, or nil when it is open, when nothing is in reach
-- or when the species is not known.
function CaptureLock.biomeInReach(ctx: ClientContext): string?
	local id = ctx.BeastView.nearestCapturable()
	local species = if id then speciesOf(ctx, id) else nil
	if species == nil or not BeastRegistry.has(species) then
		return nil
	end
	local biome = BeastRegistry.get(species).biome
	return if ctx.BiomeControls.isOpen(biome) then nil else biome
end

-- What the player reads when the server refuses a beast of a closed biome.
function CaptureLock.refusal(ctx: ClientContext): string
	-- "Its": the beast may have left reach by the time the answer comes.
	return `Unlock {CaptureLock.biomeInReach(ctx) or "its biome"} first!`
end

-- Puts the padlock on `button`, owned by `trove`, and returns the function that shows on it whether
-- the beast in reach is locked; `face` is what it goes back to.
function CaptureLock.new(
	button: Button.Handle,
	face: Face,
	ctx: ClientContext,
	trove: Packages.Trove
): () -> ()
	local badge = Icon.new(button.instance, { name = ICON, size = BADGE })
	Layers.own(trove, badge)
	badge.instance.Name = "LockBadge"
	badge.instance.AnchorPoint = Vector2.new(0.5, 0.5)
	-- The other corner is the one of the key.
	badge.instance.Position = UDim2.new(1, -BADGE / 4, 0, BADGE / 4)
	badge.instance.Rotation = Theme.Sizes.ButtonIcon.Tilt
	badge.instance.ZIndex = Layers.Z.Sticker
	return function()
		local locked = CaptureLock.biomeInReach(ctx) ~= nil
		button.setText(if locked then TEXT else face.text)
		button.setTheme(if locked then BUTTON_THEME else face.theme)
		badge.instance.Visible = locked
	end
end

return CaptureLock
