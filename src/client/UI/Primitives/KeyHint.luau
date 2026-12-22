--!strict
-- KeyHint: a badge with the key or the gamepad button of an action, for the device the player uses
-- now: the picture Roblox has of the button or, without one, its name. On touch it does not show.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Input = require(ReplicatedStorage.Shared.Config.Input)
local Theme = require(script.Parent.Parent.Theme)
local Layers = require(script.Parent.Layers)

local NAME = "KeyHint"
local BADGE = Theme.Guide.Key

-- What the badge shows: a picture, or a text where `image` is empty.
export type View = { read image: string, read text: string }

export type Handle = {
	-- Born with the size of Theme.Guide.Key, for the caller to place. It takes no input.
	read instance: Frame,
	read destroy: () -> (),
}

local KeyHint = {}

-- What to show of `binding` to a player whose preferred input is `preferred`, or nil on touch.
function KeyHint.viewOf(preferred: Enum.PreferredInput, binding: Input.Binding): View?
	if preferred == Enum.PreferredInput.Touch then
		return nil
	end
	local isGamepad = preferred == Enum.PreferredInput.Gamepad
	local key = if isGamepad then binding.Gamepad else binding.Keyboard
	local name = UserInputService:GetStringForKeyCode(key)
	return {
		-- A key of the keyboard reads best as its letter.
		image = if isGamepad then UserInputService:GetImageForKeyCode(key) else "",
		text = if name == "" then key.Name else name,
	}
end

-- Builds the badge of `binding` under `parent` and returns its handle.
function KeyHint.new(parent: Instance, binding: Input.Binding): Handle
	local trove = Trove.new()
	local badge: Frame = trove:Add(Layers.frame(NAME, nil))
	badge.BackgroundTransparency = 0
	badge.BackgroundColor3 = BADGE.Face
	badge.Size = UDim2.fromOffset(BADGE.Size, BADGE.Size)
	badge.ZIndex = Layers.Z.Sticker
	Layers.corner(badge, BADGE.Corner)
	Layers.stroke(badge, Theme.Colors.White, BADGE.Stroke)
	local text = Layers.text(badge, {
		name = "Key",
		text = "",
		font = Theme.Fonts.Heavy,
		size = BADGE.Text,
		stroke = BADGE.TextStroke,
		tint = BADGE.Face,
		extruded = false,
	})
	local picture = Instance.new("ImageLabel")
	picture.Name = "Picture"
	picture.BackgroundTransparency = 1
	picture.Size = UDim2.fromScale(1, 1)
	picture.Parent = badge

	local function look()
		local view = KeyHint.viewOf(UserInputService.PreferredInput, binding)
		badge.Visible = view ~= nil
		if view then
			picture.Image = view.image
			picture.Visible = view.image ~= ""
			text.box.Visible = view.image == ""
			Layers.write(text, view.text)
		end
	end
	trove:Connect(UserInputService:GetPropertyChangedSignal("PreferredInput"), look)
	look()
	badge.Parent = parent
	return table.freeze({
		instance = badge,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return KeyHint
