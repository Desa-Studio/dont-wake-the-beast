--!strict
-- Cases for tools/publish: where a place goes and what the script says when it cannot go.
local Harness = require("../Harness")
local Publish = require("../../lib/Publish")

local expectContains = Harness.expectContains
local expectEqual = Harness.expectEqual
local test = Harness.test

local DOC = table.concat({
	"| Qué | Valor |",
	"|---|---|",
	"| Grupo | Desa Studio, `592844336` |",
	"| Universo de pruebas | `111` |",
	"| Lugar de pruebas | `222` |",
	"| Universo de producción | Por crear |",
	"| Lugar de producción | Por crear |",
}, "\n")

test("staging reads the test universe and place from the environment document", function()
	local target, problem = Publish.targetOf(DOC, "staging")
	expectEqual(problem, nil, "problem")
	assert(target, "target")
	expectEqual(target.universeId, "111", "universe")
	expectEqual(target.placeId, "222", "place")
end)

test("ci reads the test universe and the place reserved for automated runs", function()
	local doc = DOC .. "\n| Lugar de integración continua | `555` |"
	local target, problem = Publish.targetOf(doc, "ci")
	expectEqual(problem, nil, "problem")
	assert(target, "target")
	expectEqual(target.universeId, "111", "universe")
	expectEqual(target.placeId, "555", "place")
end)

test("ci is refused while the document has no place for automated runs", function()
	local target, problem = Publish.targetOf(DOC, "ci")
	expectEqual(target, nil, "target")
	expectContains(problem or "", "docs/entorno.md", "problem")
end)

test("production is refused while the document has no production identifiers", function()
	local target, problem = Publish.targetOf(DOC, "production")
	expectEqual(target, nil, "target")
	expectContains(problem or "", "docs/entorno.md", "problem")
	expectContains(problem or "", "production", "problem")
end)

test("production is accepted once the document carries its identifiers", function()
	local doc =
		string.gsub(DOC, "Universo de producción | Por crear", "Universo de producción | `333`")
	doc = string.gsub(doc, "Lugar de producción | Por crear", "Lugar de producción | `444`")
	local target = Publish.targetOf(doc, "production")
	assert(target, "target")
	expectEqual(target.universeId, "333", "universe")
	expectEqual(target.placeId, "444", "place")
end)

test("the real game and the test one cannot share the universe or the place", function()
	local function docOf(universe: string, place: string): string
		local doc = string.gsub(
			DOC,
			"Universo de producción | Por crear",
			`Universo de producción | \`{universe}\``
		)
		doc = string.gsub(
			doc,
			"Lugar de producción | Por crear",
			`Lugar de producción | \`{place}\``
		)
		return `{doc}\n| Lugar de integración continua | \`555\` |`
	end
	local shared: { [string]: string } = {
		universe = docOf("111", "444"),
		place = docOf("333", "222"),
		["the place of the automated runs"] = docOf("333", "555"),
		["one half pasted"] = docOf("111", "Por crear"),
	}
	for name, doc in shared do
		for _, environment in { "staging", "production", "ci" } do
			local target, problem = Publish.targetOf(doc, environment)
			expectEqual(target, nil, `{name}, {environment}`)
			expectContains(problem or "", "test", `{name}, {environment}`)
		end
	end
	assert(Publish.targetOf(docOf("333", "444"), "production"), "two different games")
end)

test("an environment that is neither staging nor production is refused", function()
	local target, problem = Publish.targetOf(DOC, "live")
	expectEqual(target, nil, "target")
	expectContains(problem or "", "staging", "problem")
end)

test("a missing or empty key is reported by the name of its variable", function()
	expectContains(Publish.keyProblem(nil) or "", "ROBLOX_OPEN_CLOUD_API_KEY", "missing")
	expectContains(Publish.keyProblem("") or "", "ROBLOX_OPEN_CLOUD_API_KEY", "empty")
	expectEqual(Publish.keyProblem("some-value"), nil, "present")
end)

test("the publish address is the Assets API entry of the place", function()
	local url = Publish.urlOf({ universeId = "111", placeId = "222" })
	expectEqual(url, "https://apis.roblox.com/assets/v1/assets/222", "url")
end)

test("the request field asks to publish a Place by its asset id", function()
	local request = Publish.requestOf({ universeId = "111", placeId = "222" })
	expectEqual(request, '{"assetId": 222, "assetType": "Place", "published": true}', "request")
end)

test("the multipart body carries the request and the place file between boundaries", function()
	local body = Publish.multipart("XYZ", '{"a": 1}', "FILEBYTES")
	local expected = table.concat({
		"--XYZ",
		'Content-Disposition: form-data; name="request"',
		"",
		'{"a": 1}',
		"--XYZ",
		'Content-Disposition: form-data; name="fileContent"; filename="place.rbxl"',
		"Content-Type: application/octet-stream",
		"",
		"FILEBYTES",
		"--XYZ--",
		"",
	}, "\r\n")
	expectEqual(body, expected, "body")
end)

test("an accepted upload yields the address of its operation", function()
	local url = Publish.operationUrlOf('{"path":"operations/abc-123"}')
	expectEqual(url, "https://apis.roblox.com/assets/v1/operations/abc-123", "url")
	expectEqual(Publish.operationUrlOf("not json"), nil, "garbage")
	expectEqual(Publish.operationUrlOf('{"path":"assets/5"}'), nil, "not an operation")
end)

test("an operation that is still running is not done", function()
	local outcome = Publish.outcomeOf('{"path":"operations/abc","done":false}')
	expectEqual(outcome.done, false, "done")
end)

test("a finished operation yields the new version and whether it is published", function()
	local body =
		'{"path":"operations/abc","done":true,"response":{"path":"assets/222","revisionId":"7","isPublished":true}}'
	local outcome = Publish.outcomeOf(body)
	expectEqual(outcome.done, true, "done")
	expectEqual(outcome.version, "7", "version")
	expectEqual(outcome.published, true, "published")
	expectEqual(outcome.problem, nil, "problem")
end)

test("a failed operation yields the reason the server gave", function()
	local body =
		'{"path":"operations/abc","done":true,"error":{"code":"INVALID_ARGUMENT","message":"Bad place file"}}'
	local outcome = Publish.outcomeOf(body)
	expectEqual(outcome.done, true, "done")
	expectEqual(outcome.version, nil, "version")
	expectContains(outcome.problem or "", "Bad place file", "problem")
end)

test("a busy server points at the place being open in Studio", function()
	local body =
		'{"path":"operations/abc","done":true,"error":{"code":"INTERNAL","message":"Save failed. Server is busy and unable to process your upload request. Please try again in a couple minutes."}}'
	local outcome = Publish.outcomeOf(body)
	expectContains(outcome.problem or "", "Server is busy", "server text")
	expectContains(outcome.problem or "", "Studio", "hint")
end)

test("a 401 points at the key and at a changed IP, without printing the key", function()
	local message = Publish.explain(401, '{"message":"Invalid API Key"}')
	expectContains(message, "401", "status")
	expectContains(message, "ROBLOX_OPEN_CLOUD_API_KEY", "variable")
	expectContains(message, "VPN", "vpn hint")
end)

test("a 403 names the publish permission the key needs", function()
	expectContains(Publish.explain(403, "{}"), "universe:publish", "scope")
end)

test("a 400 repeats what the server said instead of guessing the cause", function()
	local message = Publish.explain(400, '{"message":"Server is busy"}')
	expectContains(message, "Server is busy", "server text")
	expectEqual(string.find(message, "not a valid", 1, true), nil, "no guess")
end)

return {}
