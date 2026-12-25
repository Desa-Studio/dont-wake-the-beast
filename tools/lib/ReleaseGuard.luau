--!strict
-- What tools/publish refuses to upload, read from the text of the project it builds and of
-- Config/Shop. No network, no keys and no files here.
local GameProject = require("./GameProject")
local Lexer = require("./Lexer")

export type Environment = "staging" | "production"

local ReleaseGuard = {}

local SHOP_PATH = "src/shared/Config/Shop.luau"

-- Returns what stands after each `<field> =` of the shop: a number, or nil for anything else. A
-- comparison (`LiveId ==`) is not an id.
local function idsOf(shop: string, field: string): { { line: number, value: number? } }
	local found = {}
	local tokens = Lexer.tokenize(shop)
	for index, token in tokens do
		local equals, value = tokens[index + 1], tokens[index + 2]
		local isAssigned = equals ~= nil and equals.text == "=" and value ~= nil
		if token.kind == "word" and token.text == field and isAssigned and value.text ~= "=" then
			local number = if value.kind == "number" then tonumber(value.text) else nil
			table.insert(found, { line = token.line, value = number })
		end
	end
	return found
end

-- A production place sells what it shows: every product and pass carries its id in the real game.
local function shopProblems(shop: string): { string }
	local ids = idsOf(shop, "LiveId")
	if #ids == 0 then
		return { `{SHOP_PATH} (Config/Shop) names no LiveId: production cannot sell anything` }
	end
	local ofTests: { [number]: boolean } = {}
	local testIds = idsOf(shop, "TestId")
	for _, id in testIds do
		if id.value then
			ofTests[id.value] = true
		end
	end
	local found = {}
	if #testIds > #ids then
		table.insert(found, `{SHOP_PATH}: {#testIds - #ids} rows have no LiveId`)
	end
	for _, id in ids do
		if id.value == 0 then
			table.insert(
				found,
				`{SHOP_PATH} line {id.line}: LiveId = 0, create the product and write its id`
			)
		elseif id.value == nil then
			table.insert(found, `{SHOP_PATH} line {id.line}: write the LiveId as a number`)
		elseif ofTests[id.value] then
			table.insert(
				found,
				`{SHOP_PATH} line {id.line}: {id.value} is of the test game, and nobody could buy it`
			)
		end
	end
	return found
end

-- Returns why this build must not be published to `environment`, one text per reason. `project`
-- is the text of the Rojo project that is built and `shop` that of Config/Shop, "" without one.
function ReleaseGuard.problems(environment: Environment, project: string, shop: string): { string }
	local found: { string } = {}
	for _, violation in GameProject.check("project", project) do
		table.insert(found, `project line {violation.line}: {violation.message}`)
	end
	if environment == "production" then
		for _, problem in shopProblems(shop) do
			table.insert(found, problem)
		end
	end
	return found
end

return ReleaseGuard
