--!strict
-- Net: the only place that creates remotes. The server builds them under this module and the
-- client waits for them there. Each side gets a transport, which tests replace with a double;
-- the actions themselves are declared in Net/Actions and validated by NetRouter.
local Context = require(script.Parent.Parent.Types.Context)
local Log = require(script.Parent.Log)

type ActionArgs = Context.ActionArgs
type ActionResult = Context.ActionResult

local SCOPE = "Net"
local ACTION = "Action"
local STATE = "State"
local NOTICE = "Notice"
-- How long a client waits for the remotes to replicate before its boot fails.
local WAIT_SECONDS = 10

local Net = {}

-- The server's end of the wire once it was asked for: there is one set of remotes per server.
local serverEnd: Context.ServerTransport? = nil

-- Returns the child the server created under this module, or throws when it does not arrive.
local function waitFor(name: string): Instance
	local remote = script:WaitForChild(name, WAIT_SECONDS)
	if not remote then
		error(`Net: the remote "{name}" did not arrive in {WAIT_SECONDS} s`, 0)
	end
	return remote
end

local function waitForEvent(name: string): RemoteEvent
	local remote = waitFor(name)
	assert(remote:IsA("RemoteEvent"), `Net: "{name}" is not a RemoteEvent`)
	return remote
end

-- Returns a function that connects a listener to `event` and gives back how to disconnect it.
local function listenerOf(event: RemoteEvent): (listener: (payload: unknown) -> ()) -> () -> ()
	return function(listener: (payload: unknown) -> ())
		local connection = event.OnClientEvent:Connect(listener)
		return function()
			connection:Disconnect()
		end
	end
end

-- The server's end of the wire over the remotes `make` creates, of a class and with a name: the ones of
-- the engine, or their doubles in a test.
-- Reason: in a test a remote is a table, since no client fires a real one.
function Net.over(make: (className: string, name: string) -> any): Context.ServerTransport
	local action = make("RemoteFunction", ACTION)
	local state = make("RemoteEvent", STATE)
	local notice = make("RemoteEvent", NOTICE)
	-- They go one way, but a changed client can fire them at the server. Roblox queues, up to a number of
	-- them and whatever their size, the events that nobody hears: these are heard and let go.
	for _, event in { state, notice } do
		event.OnServerEvent:Connect(function()
			Log.count(SCOPE, "wrong_way")
		end)
	end
	return table.freeze({
		onAction = function(answer: (
			player: Player,
			name: unknown,
			args: unknown,
			opId: unknown
		) -> ActionResult)
			action.OnServerInvoke = answer
		end,
		sendState = function(player: Player, payload: unknown)
			state:FireClient(player, payload)
		end,
		sendNotice = function(player: Player, payload: unknown)
			notice:FireClient(player, payload)
		end,
	})
end

-- Creates the remotes and returns the server's end of the wire. Asked again, it returns the same one:
-- a second set would leave some clients calling remotes that nobody answers.
function Net.server(): Context.ServerTransport
	if serverEnd then
		return serverEnd
	end
	local transport = Net.over(function(className: string, name: string): Instance
		local remote = Instance.new(className)
		remote.Name = name
		remote.Parent = script
		return remote
	end)
	serverEnd = transport
	return transport
end

-- Waits for the remotes and returns the client's end of the wire. Yields: Main calls it once,
-- before the lifecycle.
function Net.client(): Context.ClientTransport
	local action = waitFor(ACTION)
	assert(action:IsA("RemoteFunction"), `Net: "{ACTION}" is not a RemoteFunction`)
	local state = waitForEvent(STATE)
	local notice = waitForEvent(NOTICE)

	return table.freeze({
		invokeAction = function(name: string, args: ActionArgs, opId: string): unknown
			return action:InvokeServer(name, args, opId)
		end,
		onState = listenerOf(state),
		onNotice = listenerOf(notice),
	})
end

return Net
