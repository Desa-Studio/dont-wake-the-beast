--!strict
-- Blocks: the places the pieces of the HUD take on a device, for the specs of the layouts: each button, bar,
-- picture and sentence as one block of the screen that draws it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Device = require(ReplicatedStorage.Tests.client.Device)
local Ink = require(ReplicatedStorage.Tests.client.Ink)

export type Block = {
	-- The screen of the HUD it belongs to, or "Toast".
	read screen: string,
	read name: string,
	read rect: Rect,
}

-- What only dims or lights what is behind it for a moment: the letters over it are what counts.
local FAINT = { "Shade", "Band", "Rays", "Glow", "Spark" }
table.freeze(FAINT)

-- The layers it looks in: the toasts are in the second one.
local LAYERS = { "Hud", "Panel" }
table.freeze(LAYERS)
-- A tool of ours, and what leaves on its own before anything comes over it: the name of a biome is said at its
-- entrance, far from the barrier at its end.
local SKIPPED = { "Gallery", "ZoneName" }
table.freeze(SKIPPED)

local Blocks = {}

local function isDrawn(object: GuiObject): boolean
	return object:IsA("GuiButton")
		or object:IsA("ImageLabel")
		or (object:IsA("TextLabel") and object.Text ~= "")
		or object.BackgroundTransparency < 1
end

-- Adds to `found` the blocks of `screen` in `parent`, placed from `origin`.
local function collect(screen: string, object: GuiObject, origin: Vector2, found: { Block })
	if not object.Visible or table.find(FAINT, object.Name) then
		return
	elseif not isDrawn(object) then
		for _, child in object:GetChildren() do
			if child:IsA("GuiObject") then
				collect(screen, child, origin, found)
			end
		end
		return
	end
	local from = object.AbsolutePosition - origin
	local rect = Rect.new(from, from + object.AbsoluteSize)
	if object:IsA("TextLabel") then
		rect = Ink.of(object, rect)
	end
	if rect.Width > 0 and rect.Height > 0 then
		table.insert(found, { screen = screen, name = object.Name, rect = rect })
	end
end

-- The blocks of `device`, which has no panel open. It throws when App has no such layers, where it would look
-- at nothing.
function Blocks.of(device: Device.Device): { Block }
	local found: { Block } = {}
	for _, name in LAYERS do
		local layer = assert(device.area:FindFirstChild(name), `expected the layer {name}`)
		local root = assert(layer:FindFirstChild("Root"), `expected the root of {name}`)
		-- A film takes the HUD away.
		local isAway = root:IsA("GuiObject") and not root.Visible
		for _, screen in if isAway then {} else root:GetChildren() do
			if screen:IsA("GuiObject") and not table.find(SKIPPED, screen.Name) then
				collect(screen.Name, screen, device.area.AbsolutePosition, found)
			end
		end
	end
	return found
end

return Blocks
