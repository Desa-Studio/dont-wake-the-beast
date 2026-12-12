--!strict
-- Where tools/publish sends a place and how it explains a refusal. No network and no files here.
local serde = require("@lune/serde")

export type Target = { universeId: string, placeId: string }

local Publish = {}

Publish.KEY_VARIABLE = "ROBLOX_OPEN_CLOUD_API_KEY"

local ENVIRONMENT_DOC = "docs/entorno.md"
local URL = "https://apis.roblox.com/universes/v1/%s/places/%s/versions?versionType=Published"

-- Row labels of the table of docs/entorno.md, per environment.
local ROWS: { [string]: { universe: string, place: string } } = {
	staging = { universe = "Universo de pruebas", place = "Lugar de pruebas" },
	production = { universe = "Universo de producción", place = "Lugar de producción" },
}
table.freeze(ROWS)

-- What each refusal of the publish endpoint usually means.
local HINTS: { [number]: string } = {
	[400] = "the place file is not a valid .rbxl",
	[401] = `the key in {Publish.KEY_VARIABLE} was rejected. If the key is right, the IP changed: pause the VPN and retry`,
	[403] = `the key in {Publish.KEY_VARIABLE} lacks universe-places:write on this experience, or the place does not allow publishing`,
	[404] = `the universe or the place of {ENVIRONMENT_DOC} does not exist`,
	[409] = "the place does not belong to that universe",
}
table.freeze(HINTS)

-- Reads the numeric id in the row `label` of the environment table, if it has one.
local function idOf(doc: string, label: string): string?
	for line in string.gmatch(doc, "[^\r\n]+") do
		local name, value = string.match(line, "^|%s*(.-)%s*|%s*(.-)%s*|%s*$")
		if name == label and value then
			return string.match(value, "^`(%d+)`$")
		end
	end
	return nil
end

-- Returns the universe and place of `environment` from the text of docs/entorno.md, or nil and
-- the reason it cannot publish there.
function Publish.targetOf(doc: string, environment: string): (Target?, string?)
	local rows = ROWS[environment]
	if not rows then
		return nil, `unknown environment "{environment}": use staging or production`
	end
	local universeId, placeId = idOf(doc, rows.universe), idOf(doc, rows.place)
	if not universeId or not placeId then
		return nil, `{ENVIRONMENT_DOC} has no {environment} identifiers yet`
	end
	return { universeId = universeId, placeId = placeId }, nil
end

-- Returns why `key` cannot be used, naming its variable, or nil when there is a key.
function Publish.keyProblem(key: string?): string?
	if key == nil or key == "" then
		return `set the environment variable {Publish.KEY_VARIABLE} to an Open Cloud key`
	end
	return nil
end

-- Returns the address that publishes a new version of the target's place.
function Publish.urlOf(target: Target): string
	return string.format(URL, target.universeId, target.placeId)
end

-- Explains a refused publish: the status, what it usually means and what the server said.
function Publish.explain(statusCode: number, body: string): string
	local hint = HINTS[statusCode] or "unexpected answer from Open Cloud"
	return `publish failed with HTTP {statusCode}: {hint}. Server said: {body}`
end

-- Returns the version number in the body of a successful publish, or nil.
function Publish.versionOf(body: string): number?
	local ok, decoded = pcall(function(): unknown
		return serde.decode("json", body)
	end)
	if not ok or type(decoded) ~= "table" then
		return nil
	end
	-- Reason: the body is external JSON; the field is checked before use.
	local version = (decoded :: { [string]: unknown }).versionNumber
	return if type(version) == "number" then version else nil
end

return Publish
