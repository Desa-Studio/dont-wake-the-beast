--!strict
-- full-server: makes a Studio playtest of one player look like a full server, to measure it
-- (docs/rendimiento.md). It is a script and not a module: paste it whole in `execute_luau`, on the
-- Server of a running playtest, once the map is built. It fills the eight plots with what the client
-- reads of them: an owner, 10,000 coins and 30 mixed beasts each.
--
-- It fakes no players: the seven neighbours have no character, no trip and no network, so what a
-- real player costs is not in what is measured. The own pen is only dressed: the server knows
-- nothing of its beasts, and the first change of the real pen shows on top of them.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Beasts = require(ReplicatedStorage.Shared.Config.Beasts)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local World = require(ReplicatedStorage.Shared.Config.World)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

-- What to fill: change these before pasting. `TRAINING` puts the eight treadmills to run and tells the
-- player of a delivery every 3 s, scene 4, by the state a real one sends: nothing changes in the server.
-- `LEVEL` is the level of the eight treadmills; nil leaves each as it is.
-- `EFFECTS` is the detail of the effects the player's client is told; nil leaves it alone. Always give
-- one to measure: `Auto` goes down to `Low` on its own.
local BEASTS, COINS, RATE = 30, 10000, 50
local TRAINING = false
local LEVEL: number? = nil
local EFFECTS: ("High" | "Low")? = "High"
local DELIVERIES = 60

-- One of every so many beasts is a mutant or not of the normal size: many more than in the game.
local MUTATIONS: { string } = { "Golden", "Crystal", "Shadow" }
local SIZES: { "Small" | "Large" } = { "Small", "Large" }
local EVERY_MUTANT, EVERY_SIZED = 6, 5
local BODY = Vector3.new(3, 2, 4)
local FIRST_FAKE = 8000000001

-- The stand-in of the beast number `at` of plot `index`, as World/PenShow makes it.
local function standIn(index: number, at: number, spot: WorldLayout.Point): Part
	local size = if at % EVERY_SIZED == 0 then SIZES[at / EVERY_SIZED % #SIZES + 1] else nil
	local scale = SizeRules.scale(size)
	local part = Instance.new("Part")
	part.Name = `PenBeast{at}`
	part.Size = BODY * scale
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CFrame = CFrame.new(spot.x, part.Size.Y / 2, spot.z)
	part:SetAttribute("Species", Beasts[(at + index) % #Beasts + 1].id)
	if at % EVERY_MUTANT == 0 then
		part:SetAttribute("Mutation", MUTATIONS[at / EVERY_MUTANT % #MUTATIONS + 1])
	end
	part:SetAttribute(CreatureView.SizeAttribute, size)
	return part
end

local function fill(model: Instance, index: number, owner: number)
	local beasts = assert(model:FindFirstChild("PenBeasts"), "the plot has no PenBeasts yet")
	beasts:ClearAllChildren()
	for at, spot in WorldLayout.penSpots(index) do
		if at <= BEASTS then
			standIn(index, at, spot).Parent = beasts
		end
	end
	model:SetAttribute("OwnerUserId", owner)
	model:SetAttribute("CoinsValue", COINS)
	model:SetAttribute("CoinsAt", Workspace:GetServerTimeNow())
	model:SetAttribute("CoinsRate", RATE)
	local treadmill = model:FindFirstChild("Treadmill")
	if treadmill then
		treadmill:SetAttribute("TrainingUserId", if TRAINING then owner else nil)
		if LEVEL then
			treadmill:SetAttribute("Level", LEVEL)
		end
	end
end

local function tell(player: Player, values: { [string]: unknown })
	local state = ReplicatedStorage.Shared.Infra.Net:FindFirstChild("State")
	assert(state and state:IsA("RemoteEvent"), "the server is not up yet")
	state:FireClient(player, { values = values, cleared = {} })
end

-- Tells `player` of DELIVERIES deliveries: a beast on their arms, and a second later in their pen.
local function deliver(player: Player)
	local pen = {}
	for index = 1, DELIVERIES do
		local bar = { id = `d{index}`, species = Beasts[3].id, value = 100, rate = 1 }
		bar.at = Workspace:GetServerTimeNow()
		tell(player, { trip = { bar } })
		task.wait(1)
		table.insert(pen, { species = bar.species })
		tell(player, { trip = {}, pen = pen })
		task.wait(2)
	end
end

local filled, player = 0, Players:GetPlayers()[1]
for _, model in CollectionService:GetTagged("Plot") do
	local index = model:GetAttribute("PlotIndex")
	if type(index) == "number" then
		local isOwn = player ~= nil and model:GetAttribute("OwnerUserId") == player.UserId
		fill(model, index, if isOwn and player then player.UserId else FIRST_FAKE + index)
		filled += 1
		task.wait()
	end
end

if player and EFFECTS then
	tell(player, { settings = { sound = true, music = true, effects = EFFECTS, pajamas = true } })
end
if player and TRAINING then
	task.spawn(deliver, player)
end

return `{filled} of {World.PlotCount} plots with {BEASTS} beasts and {COINS} coins`
