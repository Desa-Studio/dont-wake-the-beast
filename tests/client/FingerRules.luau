--!strict
-- FingerRules: what the drawn hand of UI/Primitives/Finger is over on a device. Who sees a hand tap touches the hand:
-- under it goes no button but the one it shows (spec 012, BJ).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Device = require(ReplicatedStorage.Tests.client.Device)

local FINGERS = { "TapFinger", "HoldFinger" }
table.freeze(FINGERS)

local FingerRules = {}

-- Everything `device` draws that is a button, and its hands.
local function drawn(device: Device.Device): ({ GuiButton }, { GuiObject })
	local buttons: { GuiButton }, fingers: { GuiObject } = {}, {}
	local function walk(parent: Instance)
		for _, object in parent:GetChildren() do
			if object:IsA("GuiObject") and not object.Visible then
				continue
			elseif object:IsA("GuiButton") then
				table.insert(buttons, object)
			elseif object:IsA("GuiObject") and table.find(FINGERS, object.Name) then
				table.insert(fingers, object)
			end
			walk(object)
		end
	end
	walk(device.area)
	return buttons, fingers
end

local function rectOf(object: GuiObject, origin: Vector2): Rect
	local from = object.AbsolutePosition - origin
	return Rect.new(from, from + object.AbsoluteSize)
end

-- Where `finger` is at the top of its move, when it is the largest: it grows from its tip.
local function largest(finger: GuiObject, origin: Vector2): Rect
	local look = require(StarterPlayer.StarterPlayerScripts.Client.UI.Theme).Guide.Finger
	local lift = finger:FindFirstChildOfClass("UIScale")
	local size = finger.AbsoluteSize / (if lift then lift.Scale else 1) * (1 + look.Lift)
	local tip = finger.AbsolutePosition - origin + finger.AbsoluteSize * finger.AnchorPoint
	local from = tip - size * finger.AnchorPoint
	return Rect.new(from, from + size)
end

-- What each hand of `device` covers: "TapFinger over SellButton"; nothing when all is well.
function FingerRules.covered(device: Device.Device): { string }
	local lines, origin = {}, device.area.AbsolutePosition
	local buttons, fingers = drawn(device)
	for _, finger in fingers do
		local rect = largest(finger, origin)
		local shown = assert(finger:FindFirstAncestorWhichIsA("GuiButton"), "expected its button")
		local own = rectOf(shown, origin)
		for _, button in buttons do
			local other = rectOf(button, origin)
			local isOwn = button:IsDescendantOf(shown) or shown:IsDescendantOf(button)
			-- What closes a window from outside it is behind everything.
			local isBehind = Device.isInside(own, other)
			if button ~= shown and not isOwn and not isBehind and Device.shared(rect, other) then
				table.insert(lines, `{finger.Name} over {button.Name}`)
			end
		end
		for _, control in device.screen.touch do
			if Device.shared(rect, control) then
				table.insert(lines, `{finger.Name} over a control of Roblox`)
			end
		end
	end
	return lines
end

return FingerRules
