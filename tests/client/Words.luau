--!strict
-- Words: what the interface says to a player of another language, for the specs of the layouts. The engine
-- draws the text of the table in place of the English one, in the box the code gave to that one, so here
-- it goes in once everything is in its place. The table is the one that goes up to Roblox (docs/pagina.md).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

export type Language = "es" | "pt" | "longest"

local LOCALES: { [string]: string } = { es = "es-mx", pt = "pt-br" }
table.freeze(LOCALES)
local HEAVY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)

local Words = {}

local translators: { [string]: Translator } = {}
-- What each text says, by language.
local known: { [string]: { [string]: string } } = { es = {}, pt = {}, longest = {} }

local function ask(language: string, text: string): string
	local translator = translators[language]
	if translator == nil then
		local words = ReplicatedStorage:FindFirstChild("Words")
		assert(words and words:IsA("LocalizationTable"), "expected the table of translations")
		translator = words:GetTranslator(LOCALES[language])
		translators[language] = translator
	end
	-- One that is not in the table stays in English, as in the game.
	local ok, said = pcall(translator.Translate, translator, game, text)
	return if ok and said ~= "" then said else text
end

-- How wide `text` is in the heavy letters of the interface.
local function widthOf(text: string): number
	local params = Instance.new("GetTextBoundsParams")
	params.Text = text
	params.Font = HEAVY
	params.Size = 100
	params.Width = math.huge
	return TextService:GetTextBoundsAsync(params).X
end

-- What `text` says in `language`: with "longest", the wider one of the two.
function Words.of(language: Language, text: string): string
	local said = known[language][text]
	if said == nil then
		if language == "longest" then
			local es, pt = Words.of("es", text), Words.of("pt", text)
			said = if es ~= pt and widthOf(pt) > widthOf(es) then pt else es
		else
			said = ask(language, text)
		end
		known[language][text] = said
	end
	return said
end

-- Writes in `language` every text under `root` and returns what puts the English back.
function Words.put(root: Instance, language: Language): () -> ()
	local before: { [TextLabel]: string } = {}
	for _, label in root:GetDescendants() do
		if label:IsA("TextLabel") and string.find(label.Text, "%a") then
			before[label] = label.Text
			label.Text = Words.of(language, label.Text)
		end
	end
	return function()
		for label, text in before do
			label.Text = text
		end
	end
end

return Words
