--!strict
-- DevTools: the development shortcuts of a trial server. It owns the stage a tester stands on:
-- a spawn, a prompt that adds a beast to the tester's profile and a board with what each loaded
-- profile holds. It exists only where Main hands it `deps.devTools` (Rules/DevToolsRules).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.DevTools)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local DevToolsRules = require(ReplicatedStorage.Shared.Rules.DevToolsRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Result = require(ReplicatedStorage.Shared.Types.Result)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Result<T> = Result.Result<T>

local SCOPE = "DevTools"
local STAGE_NAME = "DevTrial"
local FLOOR_SIZE = Vector3.new(32, 1, 32)
local PEDESTAL_SIZE = Vector3.new(3, 4, 3)
local PEDESTAL_POSITION = Vector3.new(0, 2.5, -10)
local BOARD_SIZE = UDim2.fromScale(14, 5)
local BOARD_OFFSET = Vector3.new(0, 6, 0)

local DevTools = {}

DevTools.name = "DevTools"

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- The label of the board; nil where the server has no development shortcuts.
local board: TextLabel? = nil

-- Writes on the board what each loaded profile holds now.
local function refresh()
	if board == nil then
		return
	end
	local entries: { DevToolsRules.BoardEntry } = {}
	for _, session in ctx.PlayerSession.all() do
		local profile = session.profile
		if session.state == "ready" and profile then
			table.insert(entries, { name = session.player.Name, beasts = #profile.beasts })
		end
	end
	board.Text = DevToolsRules.boardText(entries)
end

-- The board above `pedestal`, readable from anywhere on the stage.
local function buildBoard(pedestal: Part): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "Board"
	gui.Size = BOARD_SIZE
	gui.StudsOffset = BOARD_OFFSET
	gui.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
	label.BackgroundTransparency = 0.25
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = pedestal
	return label
end

-- The pedestal with the prompt that adds a beast to the profile of whoever uses it.
local function buildPedestal(parent: Instance): Part
	local pedestal = Instance.new("Part")
	pedestal.Name = "Pedestal"
	pedestal.Anchored = true
	pedestal.Size = PEDESTAL_SIZE
	pedestal.Position = PEDESTAL_POSITION
	pedestal.Material = Enum.Material.Neon
	pedestal.Color = Color3.fromRGB(255, 196, 61)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = Config.PromptText
	prompt.ObjectText = Config.PromptObjectText
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = pedestal
	connections:Add(prompt.Triggered:Connect(function(player: Player)
		local result = DevTools.addBeast(player)
		Log.info(
			SCOPE,
			`{player.Name} used the prompt: {if result.ok then "added" else result.code}`
		)
	end))
	pedestal.Parent = parent
	return pedestal
end

-- Builds the stage under `parent`: the place has no map of its own yet, so a tester needs
-- somewhere to stand.
local function buildStage(parent: Instance)
	local stage = Instance.new("Model")
	stage.Name = STAGE_NAME
	local floor = Instance.new("SpawnLocation")
	floor.Name = "Floor"
	floor.Anchored = true
	floor.Size = FLOOR_SIZE
	floor.Position = Vector3.zero
	floor.Parent = stage
	board = buildBoard(buildPedestal(stage))
	stage.Parent = parent
	connections:Add(stage)
end

-- Stores dependencies and creates state. Must not yield.
function DevTools.init(context: ServerContext)
	ctx = context
end

-- Builds the stage and follows the sessions, where the server has development shortcuts.
function DevTools.start()
	local tools = ctx.deps.devTools
	if tools == nil then
		return
	end
	buildStage(tools.stage)
	connections:Add(ctx.PlayerSession.SessionReady:Connect(refresh))
	connections:Add(ctx.PlayerSession.SessionClosing:Connect(function(session: Session)
		-- The session is still listed while it closes; its line leaves once it is gone.
		session.trove:Add(refresh)
		refresh()
	end))
	refresh()
	Log.info(SCOPE, "development shortcuts are on in this server")
end

-- Adds a beast of the trial species to the profile of `player` and returns how many it holds
-- now. The profile is not saved here: it is saved when its session ends, which is what a trial
-- of the save wants to see.
function DevTools.addBeast(player: Player): Result<number>
	if ctx.deps.devTools == nil then
		return Result.fail("disabled")
	end
	local session = ctx.PlayerSession.get(player)
	local profile = if session then session.profile else nil
	if session == nil or session.state ~= "ready" or profile == nil then
		return Result.fail("not_ready")
	end
	table.insert(profile.beasts, { species = Config.TrialSpecies })
	refresh()
	return Result.ok(#profile.beasts)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.DevToolsService = DevTools

return service
