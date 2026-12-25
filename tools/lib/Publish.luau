--!strict
-- Where tools/publish sends a place, what it sends and how it reads the answers. No network and
-- no files here. The procedure is Roblox's "Usage guide for place publishing": a multipart PATCH
-- to the Assets API, which answers with an operation to poll.
local serde = require("@lune/serde")

export type Target = { universeId: string, placeId: string }

export type Outcome = {
	done: boolean,
	version: string?,
	published: boolean?,
	problem: string?,
}

-- Reason: bodies are external JSON; every field is checked before use.
type Json = { [string]: unknown }

local Publish = {}

Publish.KEY_VARIABLE = "ROBLOX_OPEN_CLOUD_API_KEY"

local ENVIRONMENT_DOC = "docs/entorno.md"
local API = "https://apis.roblox.com/assets/v1"
local CRLF = "\r\n"
local BUSY = "Server is busy"
local BUSY_HINT = "Close the place in Studio if it is open there: an open editing session blocks "
	.. "the save. Wait a minute and retry."

-- Row labels of the table of docs/entorno.md, per environment.
local ROWS: { [string]: { universe: string, place: string } } = {
	staging = { universe = "Universo de pruebas", place = "Lugar de pruebas" },
	production = { universe = "Universo de producción", place = "Lugar de producción" },
	-- Where the automated test runs upload their build; never the place players join.
	ci = { universe = "Universo de pruebas", place = "Lugar de integración continua" },
}
table.freeze(ROWS)

-- What a refusal usually means, where the status alone says it.
local HINTS: { [number]: string } = {
	[401] = `the key in {Publish.KEY_VARIABLE} was rejected. If the key is right, the IP changed: pause the VPN and retry`,
	[403] = `the key in {Publish.KEY_VARIABLE} needs universe:publish on this experience, and it must be a user key`,
	[404] = `the place of {ENVIRONMENT_DOC} does not exist`,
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

-- Decodes a JSON object, or returns nil for anything else.
local function decode(body: string): Json?
	local ok, decoded = pcall(function(): unknown
		return serde.decode("json", body)
	end)
	if not ok or type(decoded) ~= "table" then
		return nil
	end
	-- Reason: external JSON, narrowed to a table above; fields are checked by the callers.
	return decoded :: Json
end

local function fieldOf(value: unknown, key: string): unknown
	-- Reason: external JSON, narrowed to a table by the check on this line.
	return if type(value) == "table" then (value :: Json)[key] else nil
end

-- Adds what the team learned about a refusal whose text does not say its cause (trial D39).
local function withHint(reason: string): string
	if string.find(reason, BUSY, 1, true) then
		return `{reason} {BUSY_HINT}`
	end
	return reason
end

-- Returns the number that the document gives both to the real game and to the test one, if any: pasted in
-- the wrong row, everything meant for one would be done to the other.
local function sharedId(doc: string): string?
	local real, tests, runs = ROWS.production, ROWS.staging, ROWS.ci
	local universeId, placeId = idOf(doc, real.universe), idOf(doc, real.place)
	if universeId and universeId == idOf(doc, tests.universe) then
		return universeId
	elseif placeId and (placeId == idOf(doc, tests.place) or placeId == idOf(doc, runs.place)) then
		return placeId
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
	local shared = sharedId(doc)
	if shared then
		return nil,
			`{ENVIRONMENT_DOC} gives {shared} both to the test game and to the production one`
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

-- Returns the address that updates the target's place: a place id is also its asset id.
function Publish.urlOf(target: Target): string
	return `{API}/assets/{target.placeId}`
end

-- Returns the `request` form field: publish this file as a new version of the place.
function Publish.requestOf(target: Target): string
	return `\{"assetId": {target.placeId}, "assetType": "Place", "published": true}`
end

-- Builds the multipart/form-data body with the request field and the place file.
function Publish.multipart(boundary: string, request: string, placeFile: string): string
	return table.concat({
		`--{boundary}`,
		'Content-Disposition: form-data; name="request"',
		"",
		request,
		`--{boundary}`,
		'Content-Disposition: form-data; name="fileContent"; filename="place.rbxl"',
		"Content-Type: application/octet-stream",
		"",
		placeFile,
		`--{boundary}--`,
		"",
	}, CRLF)
end

-- Returns the address to poll for the operation named in an accepted upload, or nil.
function Publish.operationUrlOf(body: string): string?
	local path = fieldOf(decode(body), "path")
	if type(path) == "string" and string.match(path, "^operations/[%w%-_]+$") then
		return `{API}/{path}`
	end
	return nil
end

-- Reads the state of a publish operation: running, finished with a version, or failed.
function Publish.outcomeOf(body: string): Outcome
	local operation = decode(body)
	if not operation then
		return { done = true, problem = `the operation answer is not JSON: {body}` }
	end
	if operation.done ~= true then
		return { done = false }
	end
	local failure = operation.error
	if failure ~= nil then
		local reason = fieldOf(failure, "message")
		return { done = true, problem = withHint(if type(reason) == "string" then reason else body) }
	end
	local version = fieldOf(operation.response, "revisionId")
	if type(version) ~= "string" then
		return { done = true, problem = `the operation finished without a version: {body}` }
	end
	local published = fieldOf(operation.response, "isPublished") == true
	return { done = true, version = version, published = published }
end

-- Explains a refused request: the status, what it means when the status says it, and the
-- server's own words.
function Publish.explain(statusCode: number, body: string): string
	local hint = HINTS[statusCode]
	local meaning = if hint then `: {hint}` else ""
	return `publish failed with HTTP {statusCode}{meaning}. Server said: {body}`
end

return Publish
