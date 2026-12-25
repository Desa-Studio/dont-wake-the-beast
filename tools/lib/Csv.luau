--!strict
-- Reads a table written as comma separated values.

local Csv = {}

-- Returns the rows of a CSV text. A quoted cell may carry commas, line breaks and doubled quotes.
function Csv.rows(text: string): { { string } }
	local rows: { { string } }, row: { string } = {}, {}
	local position = 1
	while position <= #text do
		local cell: string
		if string.sub(text, position, position) == '"' then
			local last = position + 1
			while
				string.sub(text, last, last) ~= '"'
				or string.sub(text, last + 1, last + 1) == '"'
			do
				assert(last <= #text, "a quoted cell without its end")
				last += if string.sub(text, last, last) == '"' then 2 else 1
			end
			cell = string.gsub(string.sub(text, position + 1, last - 1), '""', '"')
			position = last + 1
		else
			cell = string.match(text, "^[^,\r\n]*", position) or ""
			position += #cell
		end
		table.insert(row, cell)
		if string.sub(text, position, position) == "," then
			position += 1
			-- A comma at the very end of the text leaves one more empty cell.
			if position > #text then
				table.insert(row, "")
			end
		else
			table.insert(rows, row)
			row = {}
			local _, last = string.find(text, "^\r?\n", position)
			position = (last or #text) + 1
		end
	end
	return rows
end

return Csv
