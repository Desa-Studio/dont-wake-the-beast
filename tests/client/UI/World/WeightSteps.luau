--!strict
-- WeightSteps: what the specs of WeightIndicator read of the marks it shows.
local WeightSteps = {}

-- The marks there are in `stage`, shown or not.
function WeightSteps.billboards(stage: ScreenGui): { BillboardGui }
	local folder = stage:FindFirstChild("WeightMarks")
	local found = {}
	for _, child in if folder then folder:GetChildren() else {} do
		if child:IsA("BillboardGui") then
			table.insert(found, child)
		end
	end
	return found
end

-- The name of the one icon a mark shows, or nil.
local function iconOf(mark: BillboardGui): string?
	local icons = mark:FindFirstChild("Icons", true)
	for _, icon in if icons then icons:GetChildren() else {} do
		if icon:IsA("GuiObject") and icon.Visible then
			return icon.Name
		end
	end
	return nil
end

-- What each shown mark says and which icon it shows, by the species of the beast it is over.
function WeightSteps.marks(stage: ScreenGui): { [string]: string }
	local found = {}
	for _, mark in WeightSteps.billboards(stage) do
		local model = mark.Adornee and mark.Adornee.Parent
		local text = mark:FindFirstChild("Text", true)
		if mark.Enabled and model and text and text:IsA("TextLabel") then
			found[tostring(model:GetAttribute("Species"))] = `{text.Text}/{iconOf(mark)}`
		end
	end
	return found
end

return WeightSteps
