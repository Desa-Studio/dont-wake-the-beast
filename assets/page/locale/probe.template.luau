--!strict
-- Written by assets/page/locale/probe.py: a real LocalizationTable with the rows of game.csv, asked for the
-- texts the game shows. It must translate each one as the table says, for a Spanish and a Brazilian player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local it, expect = JestGlobals.it, JestGlobals.expect

local ENTRIES: { { string } } = {
	-- ENTRIES
}
local TRIES: { { string } } = {
	-- TRIES
}

it("finds every text of the game in the table", function()
	local localization = Instance.new("LocalizationTable")
	localization.SourceLocaleId = "en-us"
	local entries = {}
	for _, row in ENTRIES do
		table.insert(
			entries,
			{ Key = row[1], Source = row[2], Context = "", Example = "", Values = { es = row[3], pt = row[4] } }
		)
	end
	localization:SetEntries(entries)
	localization.Parent = game:GetService("LocalizationService")
	local wrong = {}
	for column, locale in { [2] = "es-mx", [3] = "pt-br" } do
		local translator = localization:GetTranslator(locale)
		for _, try in TRIES do
			local got = translator:Translate(game, try[1])
			if got ~= try[column] then
				table.insert(wrong, `{locale} "{try[1]}" -> "{got}", not "{try[column]}"`)
			end
		end
	end
	localization:Destroy()
	expect(`{#TRIES} texts; wrong: {table.concat(wrong, " ;; ")}`).toEqual(`{#TRIES} texts; wrong: `)
end)
