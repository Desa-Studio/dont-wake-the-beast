--!strict
-- Hand-made source of the live config, of the gift codes and of the switches, with what Infra/LiveConfig
-- promises: what was published last, and a signal when that changes. It answers at once unless a test breaks it or leaves it without answer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Gift = require(ReplicatedStorage.Shared.Types.Gift)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type Fields = {
	-- Reason: whatever somebody wrote in the live config.
	published: any,
	mode: "works" | "throws" | "hangs",
	-- How many times it was read.
	reads: number,
	Changed: Packages.Signal<>,
}

local FakeCodeSource = {}
FakeCodeSource.__index = FakeCodeSource

export type FakeCodeSource = typeof(setmetatable({} :: Fields, FakeCodeSource))

-- Creates a source that works, with nothing published.
function FakeCodeSource.new(): FakeCodeSource
	local changed: Packages.Signal<> = Signal.new()
	local fields: Fields = { published = nil, mode = "works", reads = 0, Changed = changed }
	return setmetatable(fields, FakeCodeSource)
end

-- Publishes `raw` in place of what there was, and tells of it.
function FakeCodeSource.publish(self: FakeCodeSource, raw: any)
	self.published = raw
	self.Changed:Fire()
end

-- Returns this fake typed as what `ctx.deps.giftCodes` holds.
function FakeCodeSource.asSource(self: FakeCodeSource): Gift.CodeSource
	return {
		read = function(): unknown
			self.reads += 1
			if self.mode == "throws" then
				error("FakeCodeSource: told to fail")
			elseif self.mode == "hangs" then
				coroutine.yield()
			end
			return self.published
		end,
		Changed = self.Changed,
	}
end

return FakeCodeSource
