--!strict
-- InviteRules: who counts as a friend somebody brought, how many count and when the game may offer to
-- invite one (spec 007, I1).
local Config = require(script.Parent.Parent.Config.Invites)
local Invite = require(script.Parent.Parent.Types.Invite)
local Profile = require(script.Parent.Parent.Types.Profile)

type Profile = Profile.Profile

local InviteRules = {}

-- Who invited the player with `userId`, from what Roblox says of how they came: nil for nobody, for
-- themselves and for anything that is not a UserId.
function InviteRules.hostOf(referrer: unknown, userId: number): number?
	if type(referrer) ~= "number" or referrer % 1 ~= 0 or referrer <= 0 or referrer > 2 ^ 53 then
		return nil
	end
	return if referrer ~= userId then referrer else nil
end

-- Whether the player of `profile` is new enough to be somebody's friend: they never brought a beast home
-- nor counted for anybody. Who played before does not count when they come with an invitation.
function InviteRules.isNewcomer(profile: Profile): boolean
	return not profile.wasReferred and profile.rebirths == 0 and next(profile.collection) == nil
end

-- Whether one more friend counts for a player for whom `referrals` did.
function InviteRules.hasRoom(referrals: number): boolean
	return referrals < Config.MaxFriends
end

-- Whether the offer to invite a friend may show now: a while after something good, once in a game, and
-- never over a beast in the arms or anything else that asks for the player.
function InviteRules.mayOffer(moment: Invite.Moment): boolean
	local since = moment.since
	if since == nil or since < Config.WaitSeconds or since > Config.GiveUpSeconds then
		return false
	elseif moment.isCarrying or moment.isBusy or moment.wasOffered then
		return false
	end
	return moment.canInvite and InviteRules.hasRoom(moment.friends)
end

return InviteRules
