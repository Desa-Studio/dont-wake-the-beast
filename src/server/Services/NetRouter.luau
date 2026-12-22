--!strict
-- NetRouter: validates every client action and routes it to its handler. It owns the checks
-- common to all actions (shape, rate, repetition, session loaded) and each player's opId log;
-- ownership, distance and cooldown belong to the handler, which knows the domain.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Failure = require(ReplicatedStorage.Shared.Infra.Failure)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Actions = require(ReplicatedStorage.Shared.Infra.Net.Actions)
local Schema = require(ReplicatedStorage.Shared.Infra.Net.Schema)
local OpLog = require(ReplicatedStorage.Shared.Infra.OpLog)
local RateLimiter = require(ReplicatedStorage.Shared.Infra.RateLimiter)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Result = require(ReplicatedStorage.Shared.Types.Result)

type ActionArgs = Context.ActionArgs
type ActionHandler = Context.ActionHandler
type ActionResult = Context.ActionResult
type ServerContext = Context.ServerContext
type Session = Context.Session

local SCOPE = "NetRouter"
-- How many opIds are remembered per player (guide, «Red y autoridad», rule 5).
local OP_LOG_LIMIT = 64
-- What OpLog answers to a repeat while the first run of its opId has not answered yet.
local IN_PROGRESS = "in_progress"

local NetRouter = {}

NetRouter.name = "NetRouter"

local ctx: ServerContext
local connections = Trove.new()
local handlers: { [string]: ActionHandler } = {}
local limiters: { [string]: RateLimiter.RateLimiter } = {}
local opLogs: { [Session]: OpLog.OpLog } = {}

-- Counts a rejection by its code and builds the answer.
local function reject(code: string): ActionResult
	Log.count(SCOPE, code)
	return Result.fail(code)
end

-- Returns what the client sent as opId when it is a well-formed one, or nil.
local function opIdOf(value: unknown): string?
	return if type(value) == "string" and Schema.opId(value) then value else nil
end

-- Returns the log of `session`, creating it on its first mutating action.
local function opLogOf(session: Session): OpLog.OpLog
	local log = opLogs[session]
	if not log then
		log = OpLog.new(OP_LOG_LIMIT)
		opLogs[session] = log
	end
	return log
end

-- Runs the handler of `name`. A handler that throws, or that nobody registered, is a bug of the
-- server: the client gets server_error and the log gets the detail.
local function run(name: string, session: Session, args: ActionArgs): ActionResult
	local handler = handlers[name]
	if not handler then
		Log.warn(SCOPE, `no handler for the action "{name}"`)
		return reject("server_error")
	end
	local result: ActionResult? = nil
	local failure = Failure.of(function()
		result = handler(session, args)
	end)
	if failure then
		Log.warn(SCOPE, `{name} failed: {failure}`)
	end
	local answer = result
	if not answer then
		return reject("server_error")
	end
	-- A refusal of the handler (ownership, distance, cooldown) is counted like the router's own.
	if answer.ok == false then
		Log.count(SCOPE, answer.code)
	end
	return answer
end

-- Runs `name` for a request that passed every check. Under an opId the answer is remembered,
-- whatever it is: a run that failed halfway must not run again either.
local function execute(
	name: string,
	session: Session,
	args: ActionArgs,
	opId: string?
): ActionResult
	if not opId then
		return run(name, session, args)
	end
	-- Taken before the handler runs: if the player leaves meanwhile, the answer lands in a log
	-- that nobody holds, instead of in a new one for a session that is gone.
	local log = opLogOf(session)
	log:begin(opId)
	local result = run(name, session, args)
	log:remember(opId, result)
	return result
end

-- Counts and warns once for every declared action that no module handles. It runs a moment after
-- `start`, once every module has registered its handlers, so a missing one shows at boot and not
-- at the first client who asks for it.
local function checkHandlers()
	for name in Actions do
		if not handlers[name] then
			Log.count(SCOPE, "missing_handler")
			Log.warn(SCOPE, `no handler for the declared action "{name}"`)
		end
	end
end

-- Drops everything kept for a player who is leaving.
local function forget(session: Session)
	opLogs[session] = nil
	for _, limiter in limiters do
		limiter:forget(session)
	end
end

-- Stores dependencies and creates one rate limiter per declared action. Must not yield.
function NetRouter.init(context: ServerContext)
	ctx = context
	for name, action in Actions do
		limiters[name] = RateLimiter.new(action.rate[1], action.rate[2], ctx.deps.clock)
	end
	NetRouter.handle("Ping", function()
		return Result.ok(true)
	end)
end

-- Starts answering the clients' actions and follows the sessions that close.
function NetRouter.start()
	connections:Connect(ctx.PlayerSession.SessionClosing, forget)
	ctx.deps.net.onAction(function(player: Player, name: unknown, args: unknown, opId: unknown)
		return NetRouter.dispatch(ctx.PlayerSession.get(player), name, args, opId)
	end)
	task.defer(checkHandlers)
end

-- Registers the function that runs the action `name`. It receives arguments that already passed
-- the action's schema, from a session that is ready; ownership, distance and cooldown are its job.
function NetRouter.handle(name: string, handler: ActionHandler)
	if not Actions[name] then
		error(`NetRouter: the action "{name}" is not declared in Infra/Net/Actions`, 2)
	end
	if handlers[name] then
		error(`NetRouter: the action "{name}" already has a handler`, 2)
	end
	handlers[name] = handler
end

-- Validates one client request and runs it. The order is the guide's: shape and range, rate
-- limit, repetition by opId, session loaded; then the handler. Every rejection is counted.
-- Reason: `name`, `args` and `opId` are whatever the client sent.
function NetRouter.dispatch(
	session: Session?,
	name: unknown,
	args: unknown,
	opId: unknown
): ActionResult
	if type(name) ~= "string" then
		return reject("bad_request")
	end
	local action = Actions[name]
	if not action or not Schema.check(action.args, args, action.needsOne) then
		return reject("bad_request")
	end
	-- Only a mutating action reads its opId, and then it must be well formed.
	local op = if action.mutating then opIdOf(opId) else nil
	if action.mutating and not op then
		return reject("bad_request")
	end
	-- Without an open session there is nobody to count against, and nothing may be kept.
	if not session or session.state == "closing" then
		return reject("not_ready")
	end
	if not limiters[name]:allow(session) then
		return reject("rate_limited")
	end
	local log = opLogs[session]
	local known = if op and log then log:find(op) else nil
	if known then
		-- A repeat gets the answer of its first run, counted when it was given; only the refusal
		-- of a repeat that arrives while that run goes on is new.
		if known.ok == false and known.code == IN_PROGRESS then
			Log.count(SCOPE, IN_PROGRESS)
		end
		return known
	end
	if session.state ~= "ready" then
		return reject("not_ready")
	end
	-- Reason: Schema.check proved that `args` is a table with the fields the action declares.
	return execute(name, session, args :: ActionArgs, op)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.NetRouterService = NetRouter

return service
