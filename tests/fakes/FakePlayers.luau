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
	-- The WalkSpeed a new character comes with, like StarterPlayer.CharacterWalkSpeed of a place.
	characterWalkSpeed: number,
	_players: { Player },
	_kicks: { [Player]: string },
}

export type FakePlayers = typeof(setmetatable({} :: Fields, FakePlayers))

-- Creates an empty server: nobody has joined yet.
function FakePlayers.new(): FakePlayers
	local playerAdded: Signal<Player> = Signal.new()
	local playerRemoving: Signal<Player> = Signal.new()
	return setmetatable({
		PlayerAdded = playerAdded,
		PlayerRemoving = playerRemoving,
		characterWalkSpeed = 16,
		_players = {},
		_kicks = {},
	}, FakePlayers)
end

-- Returns the players in the server, like `Players:GetPlayers()`.
function FakePlayers.GetPlayers(self: FakePlayers): { Player }
	return table.clone(self._players)
end

-- Adds a player with `userId`, fires PlayerAdded and returns the player.
function FakePlayers.join(self: FakePlayers, userId: number): Player
	local characterAdded: Signal<Model> = Signal.new()
	local fields = {
		UserId = userId,
		Name = `Player{userId}`,
		DisplayName = `Kid{userId % 100}`,
		Character = nil :: Model?,
		CharacterAdded = characterAdded,
	}
	-- Reason: a test cannot create a real Player; services read only the fields set here.
	local player = (fields :: any) :: Player
	-- The attributes of the player, as those of an Instance; they stay once the player left.
	local attributes: { [string]: unknown } = {}
	function fields.SetAttribute(_: unknown, name: string, value: unknown)
		attributes[name] = value
	end
	function fields.GetAttribute(_: unknown, name: string): unknown
		return attributes[name]
	end
	-- `player:Kick(message)`: the fake remembers the message and the player leaves at once. The
	-- engine removes the player a moment later; leaving inside the call is the harsher order.
	function fields.Kick(_: unknown, message: string?)
		if table.find(self._players, player) then
			self._kicks[player] = message or ""
			self:leave(player)
		end
	end
	table.insert(self._players, player)
	self.PlayerAdded:Fire(player)
	return player
end

-- Gives `player` a new character, with a Humanoid and a root part at `position`, and fires the
-- player's CharacterAdded. The character it replaces is destroyed, as on a respawn. With
-- `withHumanoid` false the character arrives without its Humanoid, which a test adds later.
function FakePlayers.spawn(
	self: FakePlayers,
	player: Player,
	position: Vector3?,
	withHumanoid: boolean?
): Model
	-- Reason: the fake player is a table; these are the fields `join` gave it.
	local fields = player :: any
	if fields.Character then
		fields.Character:Destroy()
	end
	local character = Instance.new("Model")
	character.Name = player.Name
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Anchored = true
	root.Position = position or Vector3.zero
	root.Parent = character
	character.PrimaryPart = root
	if withHumanoid ~= false then
		local humanoid = Instance.new("Humanoid")
		humanoid.WalkSpeed = self.characterWalkSpeed
		humanoid.Parent = character
	end
	fields.Character = character
	fields.CharacterAdded:Fire(character)
	return character
end

-- Fires PlayerRemoving for `player` and then takes the player out of the server.
function FakePlayers.leave(self: FakePlayers, player: Player): ()
	self.PlayerRemoving:Fire(player)
	local index = table.find(self._players, player)
	if index then
		table.remove(self._players, index)
	end
end

-- Returns the message `player` was kicked with, or nil when nobody kicked that player.
function FakePlayers.kickMessage(self: FakePlayers, player: Player): string?
	return self._kicks[player]
end

-- Returns this fake typed as the engine's Players service, to hand it over as `ctx.deps.players`.
function FakePlayers.asService(self: FakePlayers): Players
	-- Reason: the fake stands in for an engine service that a test cannot construct.
	return (self :: any) :: Players
end

return FakePlayers
