--!strict
-- HarnessInvites: the invitations of Roblox for ClientHarness: whether it lets the player invite, which a
-- spec changes, and how many times its window opened.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Invite = require(ReplicatedStorage.Shared.Types.Invite)

export type Invites = { canInvite: () -> boolean, opened: number }

local HarnessInvites = {}

-- Invitations that Roblox allows.
function HarnessInvites.new(): Invites
	return {
		canInvite = function(): boolean
			return true
		end,
		opened = 0,
	}
end

-- What `deps.invitePrompt` holds for `invites`.
function HarnessInvites.promptOf(invites: Invites): Invite.Prompt
	return {
		canInvite = function(): boolean
			return invites.canInvite()
		end,
		open = function()
			invites.opened += 1
		end,
	}
end

return HarnessInvites
