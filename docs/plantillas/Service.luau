--!strict
-- Example: <one line saying which data this service owns and which facts it publishes>.
-- Template for src/server/Services/<Name>.luau. Add it to the boot list and to the expected
-- context of src/server/Main.server.luau, declare its interface (`ExampleService`) and its field
-- of `ServerContext` in src/shared/Types/Context.luau, and test it in
-- tests/server/Services/<Name>.spec.luau with the doubles of tests/fakes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Result = require(ReplicatedStorage.Shared.Types.Result)
-- Decide: which Rules module holds the logic. A service orchestrates; it does not decide rules.
local ExampleRules = require(ReplicatedStorage.Shared.Rules.ExampleRules)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Result<T> = Result.Result<T>
type Signal<T...> = Packages.Signal<T...>

-- Decide: one signal per fact, named in the past tense, typed with what listeners receive.
-- The type comes from Types/Packages: Wally's link files do not export `Signal.Signal`.
local thingDoubled: Signal<Session, number> = Signal.new()

local Example = {}

Example.name = "Example"

Example.ThingDoubled = thingDoubled

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- Decide: the state this service owns. No other module writes it. What is per player is keyed
-- by the session, never by userId, and hangs from the session's trove.
local totals: { [Session]: number } = {}

-- Starts the total of `session`; the session's trove drops it when the player leaves.
local function track(session: Session)
	totals[session] = 0
	session.trove:Add(function()
		totals[session] = nil
	end)
end

-- Stores dependencies and creates state. Must not yield.
function Example.init(context: ServerContext)
	ctx = context
end

-- Connects events and starts loops. Peers come from ctx, never from require.
function Example.start()
	-- `observe` also reports the sessions that opened before this `start` ran, which a
	-- connection to SessionAdded misses.
	connections:Add(ctx.PlayerSession.observe(track))
	-- Decide: a session becomes ready only through `ctx.PlayerSession.markReady(session, profile)`,
	-- called by the service that loads the profile; `false` means the player left meanwhile.
	-- Every other service reads `session.state` and never writes it.
end

-- Decide: an expected failure returns Result.fail(code); error() is for invalid use only.
-- Doubles `value` for the session's player and remembers the total.
function Example.double(session: Session, value: number): Result<number>
	if session.state ~= "ready" then
		return Result.fail("not_ready")
	end
	local doubled = ExampleRules.double(value)
	totals[session] = (totals[session] or 0) + doubled
	Example.ThingDoubled:Fire(session, doubled)
	return Result.ok(doubled)
end

-- Decide: `ExampleService` in Types/Context.luau lists everything peers and tests may call.
-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.ExampleService = Example

return service
