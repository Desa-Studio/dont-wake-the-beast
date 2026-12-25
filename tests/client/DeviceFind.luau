--!strict
-- DeviceFind: where a piece the player sees on a device is, by its name or by the name of what it is in.
local Device = require(script.Parent.Device)

-- The rectangle of `path` on `device`, in real px, or nil while the player sees none: its name or, inside
-- another piece, "WonderNotice/Line".
return function(device: Device.Device, path: string): Rect?
	local names, area = string.split(path, "/"), device.area
	local function search(parent: Instance, at: number): Rect?
		for _, object in parent:GetChildren() do
			if object:IsA("GuiObject") and not object.Visible then
				continue
			end
			local isNamed = object.Name == names[at]
			if isNamed and at == #names and object:IsA("GuiObject") then
				local from = object.AbsolutePosition - area.AbsolutePosition
				return Rect.new(from, from + object.AbsoluteSize)
			end
			local found = search(object, if isNamed then at + 1 else at)
			if found then
				return found
			end
		end
		return nil
	end
	return search(area, 1)
end
