--!strict
-- The only place that puts the key of the launch in a call.
local net = require("@lune/net")

local LaunchHttp = require("./LaunchHttp")

local LaunchNet = {}

-- Returns what sends a call with that key. It goes to Roblox or nowhere.
function LaunchNet.sender(key: string): (LaunchHttp.Request) -> LaunchHttp.Response
	return function(request)
		assert(LaunchHttp.isRoblox(request.url), "the key only travels to Roblox")
		local headers: { [string]: string | { string } } = { ["x-api-key"] = key }
		if request.contentType then
			headers["Content-Type"] = request.contentType
		end
		local response = net.request({
			url = request.url,
			method = request.method,
			headers = headers,
			body = request.body,
		})
		return { ok = response.ok, statusCode = response.statusCode, body = response.body }
	end
end

return LaunchNet
