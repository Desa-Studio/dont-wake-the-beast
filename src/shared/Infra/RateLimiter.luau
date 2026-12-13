--!strict
-- RateLimiter: a token bucket per key. A key may burst up to `capacity` calls, and its bucket
-- refills evenly over `windowSeconds`. The clock comes in as a function, so tests move time.

local RateLimiter = {}
RateLimiter.__index = RateLimiter

type Bucket = { tokens: number, at: number }

type Fields = {
	_capacity: number,
	_perSecond: number,
	_now: () -> number,
	-- Reason: a key is whatever identifies the caller (a session, a user id); it only indexes.
	_buckets: { [any]: Bucket },
}

export type RateLimiter = typeof(setmetatable({} :: Fields, RateLimiter))

-- Creates a limiter that lets each key make `capacity` calls per `windowSeconds`, read from `now`.
-- Throws on a capacity below one call or a window that is not longer than 0 seconds: either would
-- refuse every call, or divide by zero, without saying why.
function RateLimiter.new(capacity: number, windowSeconds: number, now: () -> number): RateLimiter
	if not (capacity >= 1) then
		error(`RateLimiter: the capacity must be at least 1, got {capacity}`, 2)
	end
	if not (windowSeconds > 0) then
		error(`RateLimiter: the window must be longer than 0 seconds, got {windowSeconds}`, 2)
	end
	return setmetatable({
		_capacity = capacity,
		_perSecond = capacity / windowSeconds,
		_now = now,
		_buckets = {},
	}, RateLimiter)
end

-- Spends one call of `key` and returns true, or returns false when its bucket is empty.
-- Reason: see `_buckets`.
function RateLimiter.allow(self: RateLimiter, key: any): boolean
	local now = self._now()
	local bucket = self._buckets[key]
	if not bucket then
		bucket = { tokens = self._capacity, at = now }
		self._buckets[key] = bucket
	end
	-- A clock that steps back must not take calls away.
	local elapsed = math.max(0, now - bucket.at)
	bucket.tokens = math.min(self._capacity, bucket.tokens + elapsed * self._perSecond)
	bucket.at = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

-- Drops what is known of `key`, for when its owner leaves.
-- Reason: see `_buckets`.
function RateLimiter.forget(self: RateLimiter, key: any): ()
	self._buckets[key] = nil
end

return RateLimiter
