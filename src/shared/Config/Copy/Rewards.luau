--!strict
-- Rewards: what the player reads of the gift codes and of the friends they bring (spec 007, I1). Nothing
-- here sends anybody out of Roblox to look for a code.

return table.freeze({
	Title = "Gifts",
	-- The box where a code goes, the button that asks for it and what it says meanwhile.
	CodeTitle = "Got a code?",
	CodePlaceholder = "Type it here",
	CodeNote = "Each code works once.",
	Redeem = "Redeem",
	Checking = "Checking…",
	-- What a code gave: coins, Second Chances or both.
	Coins = "+%s coins!",
	Chance = "+1 Second Chance!",
	Chances = "+%d Second Chances!",
	CoinsAndChance = "+%s coins and a Second Chance!",
	CoinsAndChances = "+%s coins and %d Second Chances!",
	-- Bringing a friend: the button, what both get, and how many counted out of how many.
	FriendTitle = "Bring a friend!",
	FriendNote = "You both get a Second Chance",
	Invite = "Invite",
	Friends = "%d/%d",
	FriendsFull = "Wow! All your friends came.",
	-- When a friend brought their first beast home, for who invited them and for the friend.
	Host = "Your friend did it! +1 Second Chance",
	Guest = "Welcome! You got a Second Chance",
})
