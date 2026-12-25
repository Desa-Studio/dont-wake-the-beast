--!strict
-- The settings of the data stores in the Roblox of the cases: a draft that is published. The draft wraps
-- each value, and only the hash of the last one publishes it.
local serde = require("@lune/serde")

local LaunchHttp = require("../lib/LaunchHttp")

-- Reason: JSON of a double.
type Json = { [string]: any }

export type State = {
	config: Json?,
	draft: Json?,
	revisions: { Json },
	-- What somebody else does right after a draft is written.
	onDraft: (() -> ())?,
}

local FakeConfigs = {}

local drafts = 0

local function ok(body: Json): LaunchHttp.Response
	return { ok = true, statusCode = 200, body = serde.encode("json", body) }
end

local function publish(state: State, hash: string): LaunchHttp.Response
	local draft = state.draft
	if draft == nil or hash ~= draft.draftHash then
		return { ok = false, statusCode = 400, body = "another draft" }
	end
	local config: Json = {}
	for name, entry in draft.entries do
		config[name] = entry.value
	end
	state.config, state.draft = config, nil
	return ok({ configVersion = 1 })
end

local function write(state: State, changes: Json): LaunchHttp.Response
	local entries: Json = if state.draft then state.draft.entries else {}
	for name, value in changes do
		entries[name] = { value = value }
	end
	drafts += 1
	local hash = `hash{drafts}`
	state.draft = { draftHash = hash, entries = entries }
	if state.onDraft then
		state.onDraft()
	end
	return ok({ draftHash = hash })
end

-- Answers a call to the settings of the data stores.
function FakeConfigs.answer(state: State, request: LaunchHttp.Request): LaunchHttp.Response
	local missing = { ok = false, statusCode = 404, body = "{}" }
	-- Reason: the body the case has just sent.
	local sent = serde.decode("json", request.body or "{}") :: any
	if string.find(request.url, "/revisions", 1, true) then
		return ok({ revisions = state.revisions })
	elseif string.find(request.url, "/publish", 1, true) then
		return publish(state, sent.draftHash)
	elseif string.find(request.url, "/draft", 1, true) then
		if request.method == "PATCH" then
			return write(state, sent.entries)
		end
		return if state.draft then ok(state.draft) else missing
	end
	return if state.config then ok({ entries = state.config }) else missing
end

return FakeConfigs
