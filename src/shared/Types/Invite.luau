--!strict
-- Invite: what bringing a friend gives, what the server tells of it and what the client's controller of
-- the gifts (codes and friends) offers its peers (spec 007, I1).
local Gift = require(script.Parent.Gift)
local Packages = require(script.Parent.Packages)

type Signal<T...> = Packages.Signal<T...>

-- Whose gift it is: of who came with an invitation, or of who sent it.
export type Role = "guest" | "host"

-- What the server tells one client when a friend brought home their first beast.
export type InviteNotice = {
	read kind: "invite",
	read role: Role,
	read chances: number,
}

-- The invitations of Roblox: Infra/InvitePrompt in the game.
export type Prompt = {
	-- Whether the local player may invite anybody now. Yields and may throw.
	read canInvite: () -> boolean,
	-- Opens the window of Roblox with their friends.
	read open: () -> (),
}

-- What is known when the game may offer to invite a friend.
export type Moment = {
	-- Seconds since the good thing that happened, or nil when nothing did.
	read since: number?,
	read isCarrying: boolean,
	-- In the tutorial, on the treadmill, with a panel open, or with anything else that asks for the player.
	read isBusy: boolean,
	read wasOffered: boolean,
	read canInvite: boolean,
	-- How many friends already gave them something.
	read friends: number,
}

-- What a client's gifts controller reads and asks for; ClientContext wraps it.
export type GiftControlsApi = {
	-- Asks for what the code gives, as the player typed it. One waits at a time.
	read redeem: (typed: string) -> (),
	read isRedeeming: () -> boolean,
	-- Whether Roblox lets the player invite, and how many of their friends already counted.
	read canInvite: () -> boolean,
	read friends: () -> number,
	-- Opens the window of Roblox to invite a friend.
	read invite: () -> (),
	-- Whether the offer to invite shows now; `dismiss` takes it away for the rest of the game.
	read isOffering: () -> boolean,
	read dismiss: () -> (),
	-- Fires when anything of the above may have changed.
	read Changed: Signal<>,
	-- Fires with what a code gave, and with the code of a refusal.
	read Redeemed: Signal<Gift.Gift>,
	read Refused: Signal<string>,
	-- Fires when a friend counted, for either of the two.
	read FriendCounted: Signal<InviteNotice>,
}

return {}
