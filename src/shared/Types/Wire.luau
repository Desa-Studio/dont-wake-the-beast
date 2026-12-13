--!strict
-- Wire: what crosses between the server and a client: the arguments and answer of an action, the
-- state message, both ends of the transport and the frame signal. Context re-exports every type
-- here under the same name.
local Packages = require(script.Parent.Packages)
local Result = require(script.Parent.Result)

-- Reason: the arguments of an action cross the wire; its schema in Infra/Net/Actions says what
-- is inside, and NetRouter has checked them against it before a handler sees them.
export type ActionArgs = { [string]: any }

-- The answer to an action. Its value crosses the wire, so whoever reads it checks what it is.
export type ActionResult = Result.Result<unknown>

-- What the server tells one client about that player's own state: PlayerStateSync builds it and
-- ClientState reads it. Whoever reads a value checks what it is.
export type StateMessage = {
	-- The new value of each key that changed and still has one.
	read values: { [string]: unknown },
	-- The keys that lost their value, which a table cannot carry as nil.
	read cleared: { string },
}

-- The server's end of the wire. Infra/Net builds the real one over the remotes; tests pass a double.
export type ServerTransport = {
	-- Sets the function that answers every client action. What a client sends is unchecked.
	read onAction: (
		answer: (player: Player, name: unknown, args: unknown, opId: unknown) -> ActionResult
	) -> (),
	read sendState: (player: Player, payload: unknown) -> (),
	read sendNotice: (player: Player, payload: unknown) -> (),
}

-- The client's end of the wire. `onState` and `onNotice` return the function that stops listening.
export type ClientTransport = {
	-- Asks the server and yields until it answers. Throws when the call does not get through.
	read invokeAction: (name: string, args: ActionArgs, opId: string) -> unknown,
	read onState: (listener: (payload: unknown) -> ()) -> () -> (),
	read onNotice: (listener: (payload: unknown) -> ()) -> () -> (),
}

-- A signal that fires with the seconds since the frame before.
export type FrameSignal = RBXScriptSignal<number> | Packages.Signal<number>

return {}
