--!strict
-- InvitePrompt: Roblox's own window to invite friends to the game. Whether a player may invite depends
-- on their account, their parents and their device, and only Roblox knows it: the game asks each time.
local SocialService = game:GetService("SocialService")

local Invite = require(script.Parent.Parent.Types.Invite)

local InvitePrompt = {}

-- Returns the invitations of `player`, who is the local one.
function InvitePrompt.of(player: Player): Invite.Prompt
	return table.freeze({
		canInvite = function(): boolean
			return SocialService:CanSendGameInviteAsync(player)
		end,
		open = function()
			SocialService:PromptGameInvite(player)
		end,
	})
end

return InvitePrompt
