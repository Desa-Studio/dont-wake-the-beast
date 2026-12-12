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

test("the publish address names the universe, the place and the Published version type", function()
	local url = Publish.urlOf({ universeId = "111", placeId = "222" })
	expectEqual(
		url,
		"https://apis.roblox.com/universes/v1/111/places/222/versions?versionType=Published",
		"url"
	)
end)

test("a 401 points at the key and at a changed IP, without printing the key", function()
	local message = Publish.explain(401, '{"message":"Invalid API Key"}')
	expectContains(message, "401", "status")
	expectContains(message, "ROBLOX_OPEN_CLOUD_API_KEY", "variable")
	expectContains(message, "VPN", "vpn hint")
end)

test("a 200 body yields its version number, and a body without one yields nil", function()
	expectEqual(Publish.versionOf('{"versionNumber":7}'), 7, "version")
	expectEqual(Publish.versionOf("not json"), nil, "garbage")
end)

return {}
