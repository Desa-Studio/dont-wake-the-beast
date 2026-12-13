--!strict
-- Tests for PlayerInput: the server puts the game's input actions under every player, once, and
-- takes them away with the player (decision D61).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local InputConfig = require(ReplicatedStorage.Shared.Config.Input)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local players: FakePlayers.FakePlayers
-- Stands for each Player instance, which a test cannot create: the folder the actions go under.
local owners: { [Player]: Folder }
local root: Folder

-- The folder that stands for `player`, made the first time it is asked for.
local function ownerOf(player: Player): Folder
	local owner = owners[player]
	if owner == nil then
		local made = Instance.new("Folder")
		made.Name = player.Name
		made.Parent = root
		owners[player] = made
		owner = made
	end
	return owner
end

-- Boots PlayerSession and PlayerInput against the fake server, in the order of Main.
local function boot()
	local Services = ServerScriptService.Server.Services
	Lifecycle.run({
		require(Services.PlayerSession),
		require(Services.PlayerInput),
	}, { players = players:asService(), inputOwnerOf = ownerOf })
end

-- Every InputContext under the owner of `player`.
local function contextsOf(player: Player): { InputContext }
	local found = {}
	for _, child in ownerOf(player):GetChildren() do
		if child:IsA("InputContext") then
			table.insert(found, child)
		end
	end
	return found
end

-- Checks that `player` has exactly one context of the game, with every action of Config/Input.
local function expectActions(player: Player)
	local contexts = contextsOf(player)
	expect(#contexts).toBe(1)
	local context = contexts[1]
	expect(context.Name).toBe(InputConfig.ContextName)
	for _, entry in InputConfig.Actions do
		local action = context:FindFirstChild(entry.Name)
		assert(action and action:IsA("InputAction"), `expected the InputAction {entry.Name}`)
		expect(action.Type).toBe(Enum.InputActionType.Bool)
		local codes = {}
		for _, binding in action:GetChildren() do
			if binding:IsA("InputBinding") then
				table.insert(codes, binding.KeyCode)
			end
		end
		expect(table.find(codes, entry.Binding.Keyboard)).never.toBeNil()
		expect(table.find(codes, entry.Binding.Gamepad)).never.toBeNil()
	end
end

beforeEach(function()
	jest.resetModules()
	players = FakePlayers.new()
	owners = {}
	root = Instance.new("Folder")
	root.Parent = ReplicatedStorage
end)

afterEach(function()
	root:Destroy()
end)

describe("PlayerInput", function()
	it("gives a player who joins the game's actions, once", function()
		boot()

		local player = players:join(201)
		task.wait()

		expectActions(player)
	end)

	it("gives a player already in the server the game's actions, once", function()
		local player = players:join(202)

		boot()
		task.wait()

		expectActions(player)
	end)

	it("takes the actions away when the player leaves", function()
		boot()
		local player = players:join(203)
		task.wait()
		local context = contextsOf(player)[1]

		players:leave(player)
		task.wait()

		expect(#contextsOf(player)).toBe(0)
		expect(context.Parent).toBeNil()
	end)
end)
