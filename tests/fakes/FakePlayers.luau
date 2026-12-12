--!strict
-- Hand-made Players service for tests: players join and leave only when a test says so.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type Signal<T...> = Packages.Signal<T...>

local FakePlayers = {}
FakePlayers.__index = FakePlayers

type Fields = {
	PlayerAdded: Signal<Player>,
	PlayerRemoving: Signal<Player>,
	_players: { Player },
}

export type FakePlayers = typeof(setmetatable({} :: Fields, FakePlayers))

-- Creates an empty server: nobody has joined yet.
function FakePlayers.new(): FakePlayers
	local playerAdded: Signal<Player> = Signal.new()
	local playerRemoving: Signal<Player> = Signal.new()
	return setmetatable({
		PlayerAdded = playerAdded,
		PlayerRemoving = playerRemoving,
		_players = {},
	}, FakePlayers)
end

-- Returns the players in the server, like `Players:GetPlayers()`.
function FakePlayers.GetPlayers(self: FakePlayers): { Player }
	return table.clone(self._players)
end

-- Adds a player with `userId`, fires PlayerAdded and returns the player.
function FakePlayers.join(self: FakePlayers, userId: number): Player
	-- Reason: a test cannot create a real Player; services read only the fields set here.
	local player = ({ UserId = userId, Name = `Player{userId}` } :: any) :: Player
	table.insert(self._players, player)
	self.PlayerAdded:Fire(player)
	return player
end

-- Fires PlayerRemoving for `player` and then takes the player out of the server.
function FakePlayers.leave(self: FakePlayers, player: Player): ()
	self.PlayerRemoving:Fire(player)
	local index = table.find(self._players, player)
	if index then
		table.remove(self._players, index)
	end
end

-- Returns this fake typed as the engine's Players service, to hand it over as `ctx.deps.players`.
function FakePlayers.asService(self: FakePlayers): Players
	-- Reason: the fake stands in for an engine service that a test cannot construct.
	return (self :: any) :: Players
end

return FakePlayers
