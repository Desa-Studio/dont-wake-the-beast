--!strict
-- Hand-made sink of the analytics: it keeps every event it is sent, in order.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Analytics = require(ReplicatedStorage.Shared.Types.Analytics)

export type Sent = { userId: number, event: Analytics.Event }

type Fields = { sent: { Sent }, _broken: boolean }

local FakeAnalytics = {}
FakeAnalytics.__index = FakeAnalytics

export type FakeAnalytics = typeof(setmetatable({} :: Fields, FakeAnalytics))

-- Creates a sink that was sent nothing yet.
function FakeAnalytics.new(): FakeAnalytics
	return setmetatable({ sent = {}, _broken = false }, FakeAnalytics)
end

-- From now on every `send` throws, as a bug in the sink would.
function FakeAnalytics.breakSend(self: FakeAnalytics)
	self._broken = true
end

-- Returns this fake typed as what `ctx.deps.analytics` holds.
function FakeAnalytics.asSink(self: FakeAnalytics): Analytics.Sink
	return {
		send = function(player: Player, event: Analytics.Event)
			if self._broken then
				error("FakeAnalytics: send was told to fail")
			end
			table.insert(self.sent, { userId = player.UserId, event = event })
		end,
	}
end

return FakeAnalytics
