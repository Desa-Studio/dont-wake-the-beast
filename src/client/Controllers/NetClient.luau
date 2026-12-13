--!strict
-- NetClient: sends the player's intents to the server and returns its answers.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Log = require(ReplicatedStorage.Shared.Infra.Log)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Result = require(ReplicatedStorage.Shared.Types.Result)

type ActionArgs = Context.ActionArgs
type ActionResult = Context.ActionResult
type ClientContext = ClientContext.ClientContext

local SCOPE = "NetClient"

local NetClient = {}

NetClient.name = "NetClient"

local transport: Context.ClientTransport

-- Reads what came back over the wire as a result, or returns nil when it is not one.
local function resultOf(answer: unknown): ActionResult?
	if type(answer) ~= "table" then
		return nil
	end
	-- Reason: the answer crossed the wire; each field is checked before it is used.
	local fields = answer :: { [string]: unknown }
	if fields.ok == true then
		return Result.ok(fields.value)
	end
	local code = fields.code
	if fields.ok == false and type(code) == "string" then
		return Result.fail(code)
	end
	return nil
end

-- Stores the client's end of the wire. Must not yield.
function NetClient.init(ctx: ClientContext)
	transport = ctx.deps.net
end

-- Nothing to connect: the controller only answers to `request`.
function NetClient.start() end

-- Asks the server to run the action `name` and yields until it answers. Every request carries a
-- new opId, which is what lets the server tell a repeat from a second request. A call that does
-- not get through, or an answer that is not a result, comes back as `server_error`.
function NetClient.request(name: string, args: ActionArgs?): ActionResult
	local opId = HttpService:GenerateGUID(false)
	local answer: unknown = nil
	-- InvokeServer throws when the call cannot reach the server or the server drops it.
	local sent, problem = pcall(function()
		answer = transport.invokeAction(name, args or {}, opId)
	end)
	local result = if sent then resultOf(answer) else nil
	if not result then
		local detail = if sent then "the answer is not a result" else tostring(problem)
		Log.warn(SCOPE, `{name} got no answer: {detail}`)
		return Result.fail("server_error")
	end
	return result
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.NetClientController = NetClient

return controller
