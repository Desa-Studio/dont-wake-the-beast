--!strict
-- Download: a file the gate needs from the network, asked for again when the network fails: a moment without it
-- is not a red. `tools/check` gives it the real network and the cases, a fake one.
local Download = {}

export type Response = { ok: boolean, statusCode: number, body: string }
export type Deps = {
	-- Throws when there is no answer at all.
	read get: (url: string) -> Response,
	read wait: (seconds: number) -> (),
	read say: (line: string) -> (),
}

-- How long before each new try: one more try than waits.
local WAITS: { number } = { 5, 20 }
table.freeze(WAITS)
local NOT_FOUND = 404

-- Returns what is at `url`, or nil once every try has failed, each with its line. What is not there will not be
-- there in a while, so that is asked for once.
function Download.text(url: string, deps: Deps): string?
	for try = 1, #WAITS + 1 do
		local answered, response: any = pcall(deps.get, url)
		if answered and response.ok then
			return response.body
		end
		-- What broke, without the trace Lune hangs under it.
		local why = if answered
			then `HTTP {response.statusCode}`
			else string.match(tostring(response), "[^\n]*")
		deps.say(`could not download {url} (try {try}): {why}`)
		if answered and response.statusCode == NOT_FOUND then
			return nil
		end
		if WAITS[try] then
			deps.wait(WAITS[try])
		end
	end
	return nil
end

return Download
