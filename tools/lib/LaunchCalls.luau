--!strict
-- The calls of tools/launch to Open Cloud: the address, the body and the permission of each one, from
-- the official definition of 2026-12-18 (create.roblox.com/docs/cloud). No network and no files here.
local net = require("@lune/net")
local serde = require("@lune/serde")

local LaunchHttp = require("./LaunchHttp")
local LaunchPlan = require("./LaunchPlan")
local Publish = require("./Publish")
local ReleaseGuard = require("./ReleaseGuard")

export type Target = {
	environment: ReleaseGuard.Environment,
	universeId: string,
	placeId: string,
	groupId: string,
}

local LaunchCalls = {}

type Json = LaunchHttp.Json
type Request = LaunchHttp.Request
type Field = LaunchHttp.Field

LaunchCalls.KEY_VARIABLE = "ROBLOX_LAUNCH_API_KEY"

local API = LaunchHttp.API
local KEY_FORM = "https://create.roblox.com/dashboard/credentials"
-- 2 pays with the funds of the group; the cost is always zero.
local GROUP_FUNDS = "2"
local DEVICES = { "desktopEnabled", "mobileEnabled", "tabletEnabled", "consoleEnabled" }

-- What the key of the launch may do: the permission, on what and the operations.
local PERMISSIONS: { { scope: string, on: "game" | "group" | "account" | "profiles", operations: string } } =
	{
		{ scope = "universe", on = "game", operations = "read,write,publish" },
		{ scope = "universe.place", on = "game", operations = "write" },
		{ scope = "game-pass", on = "game", operations = "read,write" },
		{ scope = "developer-product", on = "game", operations = "read,write" },
		{ scope = "badge", on = "game", operations = "read" },
		{ scope = "universe.localization", on = "game", operations = "read" },
		{ scope = "universe.thumbnail", on = "game", operations = "read,write" },
		{ scope = "universe.publish-eligibility", on = "game", operations = "read" },
		-- For tools/rehearse: only the profiles of the test game, and only to read them.
		{ scope = "universe-datastores.objects", on = "profiles", operations = "read" },
		{ scope = "universe-datastores.versions", on = "profiles", operations = "list" },
		{ scope = "asset", on = "group", operations = "read,write" },
		-- Roblox does not let these two be limited to one game.
		{ scope = "legacy-universe.badge", on = "account", operations = "manage-and-spend-robux" },
		{ scope = "legacy-universe", on = "account", operations = "manage" },
	}
table.freeze(PERMISSIONS)

-- Returns where to launch, from docs/entorno.md, or nil and what the document lacks.
function LaunchCalls.targetOf(doc: string, environment: string): (Target?, string?)
	local place, problem = Publish.targetOf(doc, environment)
	if place == nil then
		return nil, problem
	end
	local groupId = string.match(doc, "\n|%s*Grupo%s*|[^\n]-`(%d+)`")
	if groupId == nil then
		return nil, "docs/entorno.md has no group"
	end
	return {
		-- Publish knows no other.
		environment = if environment == "production" then "production" else "staging",
		universeId = place.universeId,
		placeId = place.placeId,
		groupId = groupId,
	},
		nil
end

-- Returns the address that opens the form of a new key with its permissions already chosen: those of
-- tools/launch or, with `onlyProfiles`, those of tools/rehearse.
function LaunchCalls.keyLink(targets: { Target }, onlyProfiles: boolean?): string
	local pieces = {}
	for _, permission in PERMISSIONS do
		if onlyProfiles and permission.on ~= "profiles" then
			continue
		end
		local seen: { [string]: boolean } = {}
		for _, target in targets do
			-- What people have saved in the real game is out of reach of this key.
			if permission.on == "profiles" and target.environment ~= "staging" then
				continue
			end
			local on = if permission.on == "game"
				then target.universeId
				elseif permission.on == "group" then `G{target.groupId}`
				elseif permission.on == "profiles" then `{target.universeId},PlayerProfiles`
				else ""
			if not seen[on] then
				seen[on] = true
				local scope = `{permission.scope}:{on}:{permission.operations}`
				table.insert(pieces, `&scope={net.urlEncode(scope)}`)
			end
		end
	end
	return `{KEY_FORM}?prefill=1{table.concat(pieces)}`
end

local function goodsUrl(kind: "pass" | "product", target: Target): string
	return if kind == "pass"
		then `{API}/game-passes/v1/universes/{target.universeId}/game-passes`
		else `{API}/developer-products/v2/universes/{target.universeId}/developer-products`
end

local function goodsScope(kind: "pass" | "product"): string
	return if kind == "pass" then "game-pass" else "developer-product"
end

-- A page of the passes or the products of the game.
function LaunchCalls.goods(kind: "pass" | "product", target: Target, token: string?): Request
	local page = if token then `&pageToken={net.urlEncode(token)}` else ""
	return LaunchHttp.get(
		`{goodsUrl(kind, target)}/creator?pageSize=50{page}`,
		`{goodsScope(kind)}:read`
	)
end

local function goodFields(good: LaunchPlan.Good): { Field }
	return {
		{ name = "name", value = good.name },
		{ name = "description", value = good.text },
		{ name = "price", value = `{good.robux}` },
		{ name = "isForSale", value = "true" },
		-- What a product with nothing to do pays is reckoned with the price of the list (D142).
		{ name = "isManagedPricingEnabled", value = "false" },
	}
end

function LaunchCalls.createGood(good: LaunchPlan.Good, target: Target, picture: string): Request
	local fields = goodFields(good)
	table.insert(fields, { name = "imageFile", value = picture, file = `{good.key}.png` })
	return LaunchHttp.form(
		"POST",
		goodsUrl(good.kind, target),
		fields,
		`{goodsScope(good.kind)}:write`
	)
end

function LaunchCalls.updateGood(good: LaunchPlan.Good, target: Target, id: number): Request
	local url = `{goodsUrl(good.kind, target)}/{id}`
	return LaunchHttp.form("PATCH", url, goodFields(good), `{goodsScope(good.kind)}:write`)
end

function LaunchCalls.badges(target: Target, cursor: string?): Request
	local page = if cursor then `&cursor={net.urlEncode(cursor)}` else ""
	local url = `https://badges.roblox.com/v1/universes/{target.universeId}/badges?limit=100{page}`
	return LaunchHttp.get(url, "badge:read")
end

-- The key of an attempt is the same all day for the same badge of the same game, and Roblox takes each
-- key once. Another day it is another: a refused attempt does not spoil the badge for good.
local function attemptOf(badge: LaunchPlan.Badge, target: Target, today: string): string
	local hash = serde.hash("sha256", `{target.universeId}:{badge.key}:{today}`)
	return string.format(
		"%s-%s-4%s-8%s-%s",
		string.sub(hash, 1, 8),
		string.sub(hash, 9, 12),
		string.sub(hash, 14, 16),
		string.sub(hash, 18, 20),
		string.sub(hash, 21, 32)
	)
end

function LaunchCalls.createBadge(
	badge: LaunchPlan.Badge,
	target: Target,
	picture: string,
	today: string
): Request
	return LaunchHttp.form("POST", `{API}/legacy-badges/v1/universes/{target.universeId}/badges`, {
		{ name = "name", value = badge.name },
		{ name = "description", value = badge.text },
		{ name = "paymentSourceType", value = GROUP_FUNDS },
		-- With any other cost Roblox refuses it instead of charging.
		{ name = "expectedCost", value = "0" },
		{ name = "isActive", value = "true" },
		{ name = "idempotencyKey", value = attemptOf(badge, target, today) },
		{ name = "files", value = picture, file = `{badge.key}.png` },
	}, "legacy-universe.badge:manage-and-spend-robux")
end

local function universeUrl(target: Target): string
	return `{API}/cloud/v2/universes/{target.universeId}`
end

function LaunchCalls.universe(target: Target): Request
	return LaunchHttp.get(universeUrl(target), "universe:write")
end

function LaunchCalls.place(target: Target): Request
	return LaunchHttp.get(`{universeUrl(target)}/places/{target.placeId}`, "universe.place:write")
end

-- The settings each one should have, by the name of the field in Roblox. The test game keeps its name:
-- two games called the same are one mistake away from publishing in the wrong one.
function LaunchCalls.placeSettings(plan: LaunchPlan.Plan, target: Target): Json
	local settings: Json = { description = plan.description, serverSize = plan.seats }
	if target.environment == "production" then
		settings.displayName = plan.name
	end
	return settings
end

function LaunchCalls.universeSettings(): Json
	local settings: Json = { vrEnabled = false }
	for _, device in DEVICES do
		settings[device] = true
	end
	return settings
end

function LaunchCalls.updateUniverse(target: Target, changes: Json): Request
	return LaunchHttp.patch(universeUrl(target), changes, "universe:write")
end

function LaunchCalls.updatePlace(target: Target, changes: Json): Request
	return LaunchHttp.patch(
		`{universeUrl(target)}/places/{target.placeId}`,
		changes,
		"universe.place:write"
	)
end

local function configUrl(target: Target): string
	local path = "creator-configs-public-api/v1/configs/universes"
	return `{API}/{path}/{target.universeId}/repositories/DataStoresConfig`
end

-- What the data stores do now, and what somebody left without publishing. Both may not exist (404).
function LaunchCalls.dataConfig(target: Target): Request
	return LaunchHttp.get(configUrl(target), "universe:read")
end

function LaunchCalls.dataDraft(target: Target): Request
	return LaunchHttp.get(`{configUrl(target)}/draft`, "universe:read")
end

function LaunchCalls.dataHistory(target: Target): Request
	return LaunchHttp.get(`{configUrl(target)}/revisions`, "universe:read")
end

function LaunchCalls.draftTemplates(target: Target, templates: { Json }): Request
	local body = { entries = { user_data_templates = templates } }
	return LaunchHttp.json("PATCH", `{configUrl(target)}/draft`, body, "universe:write")
end

function LaunchCalls.publishTemplates(target: Target, draftHash: string): Request
	return LaunchHttp.json("POST", `{configUrl(target)}/publish`, {
		draftHash = draftHash,
		message = "Data to delete when a player asks for it",
		deploymentStrategy = "Immediate",
	}, "universe:write")
end

-- How far the game is from the players under 16.
function LaunchCalls.reach(target: Target): Request
	local url = `{API}/core-content/v2/universe/{target.universeId}/audience-reach`
	return LaunchHttp.get(url, "universe.publish-eligibility:read")
end

return LaunchCalls
