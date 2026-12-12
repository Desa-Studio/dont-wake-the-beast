--!strict
-- Example: <one line saying which data this service owns and which facts it publishes>.
-- Template for src/server/Services/<Name>.luau. Register it in src/server/Main.server.luau and in
-- Types/Context.luau, and test it in tests/server/Services/<Name>.spec.luau with fakes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Result = require(ReplicatedStorage.Shared.Types.Result)
-- Decide: which Rules module holds the logic. A service orchestrates; it does not decide rules.
local ExampleRules = require(ReplicatedStorage.Shared.Rules.ExampleRules)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Result<T> = Result.Result<T>

local Example = {}

Example.name = "Example"

-- Decide: one signal per fact, named in the past tense, typed with what listeners receive.
Example.ThingDoubled = Signal.new() :: Signal.Signal<Session, number>

local ctx: ServerContext
-- Decide: the state this service owns. No other module writes it.
local totals: { [number]: number } = {}

-- Stores dependencies and creates state. Must not yield.
function Example.init(context: ServerContext)
	ctx = context
end

-- Connects events and starts loops. Peers come from ctx, never from require.
function Example.start()
	ctx.PlayerSession.SessionClosing:Connect(function(session: Session)
		totals[session.userId] = nil
	end)
end

-- Decide: an expected failure returns Result.fail(code); error() is for invalid use only.
-- Doubles `value` for the session's player and remembers the total.
function Example.double(session: Session, value: number): Result<number>
	if session.state ~= "ready" then
		return Result.fail("not_ready")
	end
	local doubled = ExampleRules.double(value)
	totals[session.userId] = (totals[session.userId] or 0) + doubled
	Example.ThingDoubled:Fire(session, doubled)
	return Result.ok(doubled)
end

return Example
