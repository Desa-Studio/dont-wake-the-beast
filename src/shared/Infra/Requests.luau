--!strict
-- Requests: what the player asked the server for and has no answer yet. A request with the key of one
-- that waits is not sent, so a double tap asks once. A request waits AnswerSeconds at most: then the
-- player may press again, and an answer that comes later says nothing. A press about the same thing as a
-- request without a known end goes out under its opId: the server, which does each opId once, answers
-- it again instead of doing it twice.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ActionArgs = Context.ActionArgs
type ActionResult = Context.ActionResult
type ClientContext = ClientContext.ClientContext
type Signal<T...> = Packages.Signal<T...>

-- The refusals that say nothing of the first run of a repeated request: it may be done, or go on.
local UNDECIDED: { [string]: boolean } =
	{ in_progress = true, rate_limited = true, not_ready = true }
table.freeze(UNDECIDED)
-- What comes back when the server failed on the way or the call was lost.
local FAILED = "server_error"

export type Request = {
	read action: string,
	read args: ActionArgs?,
	-- What the request is about, as the player sees it: a repeat is one about the same. Without it every
	-- request is a new one.
	read about: string?,
	-- Takes every answer in place of the signal of refusals, a late one too: what the server did is done.
	read onAnswer: ((result: ActionResult, isLate: boolean) -> ())?,
}

-- The requests of one key: until when the last one waits, how many there were, and the opId of the one
-- whose end is not known.
type Slot = { limit: number?, count: number, opId: string?, about: string? }

type Fields = {
	_ctx: ClientContext,
	_changed: Signal<>,
	_refused: Signal<string>,
	_slots: { [string]: Slot },
	_following: Packages.Trove,
}

local Requests = {}
Requests.__index = Requests

-- How long whatever asks the server waits for its answer: more than a slow phone needs. The cart, the
-- Calm and the capture, which do not ask through here, wait as long.
Requests.AnswerSeconds = 8

export type Requests = typeof(setmetatable({} :: Fields, Requests))

-- Creates the requests of a controller. `changed` fires when one starts to wait and when it stops, and
-- `refused` with the code of a refusal that came in time.
function Requests.new(ctx: ClientContext, changed: Signal<>, refused: Signal<string>): Requests
	return setmetatable({
		_ctx = ctx,
		_changed = changed,
		_refused = refused,
		_slots = {},
		_following = Trove.new(),
	}, Requests)
end

local function nowOf(self: Requests): number
	return (self._ctx.deps.clock or os.clock)()
end

-- Stops waiting for the requests that waited too long.
local function expire(self: Requests)
	local now, isWaiting, hasExpired = nowOf(self), false, false
	for _, slot in self._slots do
		if slot.limit and now >= slot.limit then
			slot.limit = nil
			hasExpired = true
		end
		isWaiting = isWaiting or slot.limit ~= nil
	end
	if not isWaiting then
		self._following:Clean()
	end
	if hasExpired then
		self._changed:Fire()
	end
end

-- Follows the frames while a request waits.
local function follow(self: Requests)
	local frame = self._ctx.deps.frame
	self._following:Clean()
	if frame then
		self._following:Connect(frame, function()
			debug.profilebegin("Requests")
			expire(self)
			debug.profileend()
		end)
	end
end

-- The opId for a request about `about`: the one of the last request, if it may be done and was about
-- the same.
local function opIdFor(slot: Slot, about: string?): string
	local kept = slot.opId
	if kept and about ~= nil and slot.about == about then
		return kept
	end
	return HttpService:GenerateGUID(false)
end

-- Sends `request` under `opId`, which `slot` keeps until its end is known, and yields until the answer.
local function send(self: Requests, slot: Slot, request: Request, opId: string): ActionResult
	slot.opId = opId
	local result, hasAnswered = self._ctx.NetClient.send(request.action, request.args, opId)
	local isUndecided = result.ok == false and UNDECIDED[result.code] == true
	if hasAnswered and not isUndecided and slot.opId == opId then
		slot.opId = nil
	end
	return result
end

-- Whether `result` says that nothing was done: a server that failed may have left it half done.
local function isRefused(result: ActionResult): boolean
	return result.ok == false and result.code ~= FAILED and not UNDECIDED[result.code]
end

-- Sends `request` in a thread of its own, unless another one with the same `key` waits. A repeat may
-- get the refusal of its first run, from before the player had what it takes: it goes out once more, as a
-- new request.
function Requests.ask(self: Requests, key: string, request: Request)
	local slot: Slot = self._slots[key] or { count = 0 }
	self._slots[key] = slot
	if slot.limit then
		return
	end
	local opId = opIdFor(slot, request.about)
	local isRepeat = opId == slot.opId
	slot.about = request.about
	slot.count += 1
	local count, limit = slot.count, nowOf(self) + Requests.AnswerSeconds
	slot.limit = limit
	follow(self)
	self._changed:Fire()
	task.spawn(function()
		-- The answer may come before the frame that ends a request out of time.
		local function isInTime(): boolean
			return slot.count == count and slot.limit ~= nil and nowOf(self) < limit
		end

		local result = send(self, slot, request, opId)
		-- Out of time the player presses again if they still want it: nothing goes out on its own.
		if isRepeat and isRefused(result) and isInTime() then
			result = send(self, slot, request, HttpService:GenerateGUID(false))
		end
		local isLate = not isInTime()
		local hasWaited = slot.count == count and slot.limit ~= nil
		if hasWaited then
			slot.limit = nil
		end
		-- Before the others hear that the wait ended, so that they see what came of it.
		if request.onAnswer then
			request.onAnswer(result, isLate)
		end
		if hasWaited then
			self._changed:Fire()
		end
		if not (result.ok or isLate or request.onAnswer) then
			self._refused:Fire(result.code)
		end
	end)
end

-- Whether a request with `key` waits for its answer.
function Requests.isWaiting(self: Requests, key: string): boolean
	local slot = self._slots[key]
	return slot ~= nil and slot.limit ~= nil
end

return Requests
