--!strict
-- How tools/launch writes a call to Open Cloud: a read, a JSON body or a form. No network here.
local serde = require("@lune/serde")

export type Request = {
	method: "GET" | "POST" | "PATCH",
	url: string,
	contentType: string?,
	body: string?,
	-- The permission of the key this call needs.
	needs: string,
}
export type Response = { ok: boolean, statusCode: number, body: string }
-- A part of a form; with `file` it is a picture with that name.
export type Field = { name: string, value: string, file: string? }

-- Reason: serde takes any table; the callers write the fields of each call.
export type Json = { [any]: any }

local LaunchHttp = {}

LaunchHttp.API = "https://apis.roblox.com"

local BOUNDARY = "dwtb-launch-5d1e7c3b9a2f4860"

-- Whether an address belongs to Roblox: the key goes nowhere else.
function LaunchHttp.isRoblox(url: string): boolean
	local host = string.match(url, "^https://([%w%.%-]+)/")
	return host ~= nil and string.match(host, "%.roblox%.com$") ~= nil
end

-- Builds the body of a form.
function LaunchHttp.formBody(fields: { Field }): string
	local pieces = {}
	for _, field in fields do
		table.insert(pieces, `--{BOUNDARY}`)
		if field.file then
			local isPng = string.match(field.file, "%.png$") ~= nil
			table.insert(
				pieces,
				`Content-Disposition: form-data; name="{field.name}"; filename="{field.file}"`
			)
			table.insert(pieces, `Content-Type: {if isPng then "image/png" else "image/jpeg"}`)
		else
			table.insert(pieces, `Content-Disposition: form-data; name="{field.name}"`)
		end
		table.insert(pieces, "")
		table.insert(pieces, field.value)
	end
	table.insert(pieces, `--{BOUNDARY}--`)
	table.insert(pieces, "")
	return table.concat(pieces, "\r\n")
end

-- `needs` is the permission of the key that the call uses.
function LaunchHttp.get(url: string, needs: string): Request
	return { method = "GET", url = url, needs = needs }
end

function LaunchHttp.json(method: "POST" | "PATCH", url: string, body: Json, needs: string): Request
	return {
		method = method,
		url = url,
		contentType = "application/json",
		body = serde.encode("json", body),
		needs = needs,
	}
end

function LaunchHttp.form(
	method: "POST" | "PATCH",
	url: string,
	fields: { Field },
	needs: string
): Request
	return {
		method = method,
		url = url,
		contentType = `multipart/form-data; boundary={BOUNDARY}`,
		body = LaunchHttp.formBody(fields),
		needs = needs,
	}
end

-- Changes only the fields of `changes`.
function LaunchHttp.patch(url: string, changes: Json, needs: string): Request
	local names = {}
	for name in changes do
		table.insert(names, name)
	end
	table.sort(names)
	return LaunchHttp.json("PATCH", `{url}?updateMask={table.concat(names, ",")}`, changes, needs)
end

return LaunchHttp
