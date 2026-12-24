--!strict
-- Tests for Leaderstats: the folder Roblox's list of players reads from each Player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Leaderstats = require(ReplicatedStorage.Shared.Infra.Leaderstats)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Stands for the Player, which a test cannot create.
local player: Folder

-- The folder the list reads.
local function folderOf(): Instance
	-- One value: `assert` returns its message too, and `expect` takes one argument.
	local folder = assert(player:FindFirstChild("leaderstats"), "expected the folder")
	return folder
end

-- The value of the stat `name`, which has to be a whole number of the engine.
local function valueOf(name: string): number
	local stat = folderOf():FindFirstChild(name)
	assert(stat and stat:IsA("IntValue"), `expected an IntValue {name}`)
	return stat.Value
end

beforeEach(function()
	player = Instance.new("Folder")
end)

afterEach(function()
	player:Destroy()
end)

describe("Leaderstats.show", function()
	it("puts Speed first and Rebirths after it", function()
		Leaderstats.show(player, 1500, 2)

		local names = {}
		for _, stat in folderOf():GetChildren() do
			table.insert(names, stat.Name)
		end
		expect(names).toEqual({ "Speed", "Rebirths" })
		-- Children do not always reach a client in order: this is what says which one ranks.
		local first = folderOf():FindFirstChild("Speed")
		local isPrimary = first and first:FindFirstChild("IsPrimary")
		expect(isPrimary and isPrimary:IsA("BoolValue") and isPrimary.Value).toBe(true)
	end)

	it("changes the numbers of the same folder", function()
		Leaderstats.show(player, 1500, 2)
		local folder = folderOf()
		Leaderstats.show(player, 0, 3)

		expect(#player:GetChildren()).toBe(1)
		expect(folderOf()).toBe(folder)
		expect({ valueOf("Speed"), valueOf("Rebirths") }).toEqual({ 0, 3 })
	end)

	it("holds the highest score whole", function()
		Leaderstats.show(player, 2 ^ 53, 10)

		expect(valueOf("Speed")).toBe(2 ^ 53)
	end)
end)

describe("Leaderstats.speedOf", function()
	it("reads the Speed everybody sees, and nil before it shows", function()
		expect(Leaderstats.speedOf(player)).toBeNil()

		Leaderstats.show(player, 1234, 0)

		expect(Leaderstats.speedOf(player)).toBe(1234)
	end)
end)
