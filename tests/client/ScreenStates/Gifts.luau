--!strict
-- Gifts: the states of the panel of the gifts (codes and friends) that Layouts checks (spec 007, I1). The
-- codes here are made up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(script.Parent.Steps)

type Harness = ClientHarness.Harness

-- A seed of a player at home for whom `friends` counted.
local function home(friends: number): (harness: Harness) -> ()
	return function(harness: Harness)
		harness.ownPosition = Steps.home
		Steps.push(harness, { plot = 1, coins = 0, friends = friends })
	end
end

local GIFTS: { Steps.State } = {
	{
		name = "Codes.Fresh",
		seed = home(0),
		panel = "Codes",
		shows = { "TextBox", "RedeemButton", "InviteButton", '"0/10"' },
		hides = { "Toast" },
	},
	{
		name = "Codes.AllFriends",
		seed = home(10),
		panel = "Codes",
		shows = { '"10/10"', '"Wow! All your friends came."' },
	},
}
table.freeze(GIFTS)

return GIFTS
