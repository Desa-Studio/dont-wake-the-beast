--!strict
-- DevTools: the development shortcuts of a trial server. It owns a small stage on the plaza:
-- prompts that add a beast to the tester's pen, coins to it, Speed, a rebirth, every biome and a
-- Legendary, and a board with what each loaded profile holds. It exists only where Main hands it
-- `deps.devTools` (Rules/DevToolsRules).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BiomesConfig = require(ReplicatedStorage.Shared.Config.Biomes)
local Config = require(ReplicatedStorage.Shared.Config.DevTools)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local DevToolsRules = require(ReplicatedStorage.Shared.Rules.DevToolsRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Result = require(ReplicatedStorage.Shared.Types.Result)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Result<T> = Result.Result<T>
-- One prompt of the stage: what it says, the key and the gamepad button it answers to, and what
-- it does for whoever holds it.
type Prompt = {
	read text: string,
	read keyboard: Enum.KeyCode,
	read gamepad: Enum.KeyCode,
	read use: (player: Player) -> Result<unknown>,
}

local SCOPE = "DevTools"
local STAGE_NAME = "DevTrial"
local PEDESTAL_SIZE = Vector3.new(3, 4, 3)
local PEDESTAL_POSITION = Vector3.new(0, 2.5, -10)
local BOARD_SIZE = UDim2.fromScale(14, 5)
local BOARD_OFFSET = Vector3.new(0, 6, 0)
local BOARD_COLOR = Color3.fromRGB(24, 26, 32)
local BOARD_TRANSPARENCY = 0.25
local BOARD_TEXT_COLOR = Color3.fromRGB(255, 255, 255)
local PEDESTAL_COLOR = Color3.fromRGB(255, 196, 61)
-- Long enough that walking past the pedestal adds nothing, short enough for a thumb.
local PROMPT_HOLD_SECONDS = 0.5
local PROMPT_DISTANCE = 14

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
	label.BackgroundColor3 = BOARD_COLOR
	label.BackgroundTransparency = BOARD_TRANSPARENCY
	label.TextColor3 = BOARD_TEXT_COLOR
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = pedestal
	return label
end

-- A prompt on `pedestal` that says `spec.text`, answers to its keys and calls `spec.use` with
-- whoever holds it.
local function buildPrompt(pedestal: Part, spec: Prompt)
	local text = spec.text
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = text
	prompt.ObjectText = Config.PromptObjectText
	prompt.KeyboardKeyCode = spec.keyboard
	prompt.GamepadKeyCode = spec.gamepad
	prompt.HoldDuration = PROMPT_HOLD_SECONDS
	prompt.MaxActivationDistance = PROMPT_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.Parent = pedestal
	connections:Add(prompt.Triggered:Connect(function(player: Player)
		local result = spec.use(player)
		Log.info(SCOPE, `{player.Name} used "{text}": {if result.ok then "done" else result.code}`)
	end))
end

-- Every prompt of the stage, in the order they were added sprint after sprint.
local function prompts(): { Prompt }
	local c = Config
	return {
		{
			text = c.PromptText,
			keyboard = c.PromptKey,
			gamepad = c.PromptGamepadKey,
			use = DevTools.addBeast,
		},
		{
			text = c.CoinsPromptText,
			keyboard = c.CoinsPromptKey,
			gamepad = c.CoinsPromptGamepadKey,
			use = DevTools.addCoins,
		},
		{
			text = c.SpeedPromptText,
			keyboard = c.SpeedPromptKey,
			gamepad = c.SpeedPromptGamepadKey,
			use = DevTools.addSpeed,
		},
		{
			text = c.RebirthPromptText,
			keyboard = c.RebirthPromptKey,
			gamepad = c.RebirthPromptGamepadKey,
			use = DevTools.addRebirth,
		},
		{
			text = c.BiomesPromptText,
			keyboard = c.BiomesPromptKey,
			gamepad = c.BiomesPromptGamepadKey,
			use = DevTools.openBiomes,
		},
		{
			text = c.LegendaryPromptText,
			keyboard = c.LegendaryPromptKey,
			gamepad = c.LegendaryPromptGamepadKey,
			use = DevTools.spawnLegendary,
		},
	}
end

-- The pedestal with every prompt of the stage.
local function buildPedestal(parent: Instance): Part
	local pedestal = Instance.new("Part")
	pedestal.Name = "Pedestal"
	pedestal.Anchored = true
	pedestal.Size = PEDESTAL_SIZE
	pedestal.Position = PEDESTAL_POSITION
	pedestal.Material = Enum.Material.Neon
	pedestal.Color = PEDESTAL_COLOR
	for _, spec in prompts() do
		buildPrompt(pedestal, spec)
	end
	pedestal.Parent = parent
	return pedestal
end

-- Builds the stage under `parent`. It stands on the plaza that World builds.
local function buildStage(parent: Instance)
	local stage = Instance.new("Model")
	stage.Name = STAGE_NAME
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
	-- A closing session is no longer ready, so its line leaves the board at once.
	connections:Add(ctx.PlayerSession.SessionClosing:Connect(refresh))
	-- A delivery puts a beast in a profile, which is what the board counts.
	connections:Add(ctx.Trip.BeastDelivered:Connect(refresh))
	refresh()
	Log.info(SCOPE, "development shortcuts are on in this server")
end

-- The session of `player` when the server has the shortcuts and the player's profile is loaded.
local function readySession(player: Player): Result<Session>
	if ctx.deps.devTools == nil then
		return Result.fail("disabled")
	end
	local session = ctx.PlayerSession.get(player)
	if session == nil or session.state ~= "ready" or session.profile == nil then
		return Result.fail("not_ready")
	end
	return Result.ok(session)
end

-- Adds a beast of the trial species to the pen of `player`, by the same Pen.admit a delivery goes
-- through, and returns how many beasts the pen holds now; pen_full when it has no room. The
-- profile is not saved here: it is saved when its session ends, which is what a trial of the save
-- wants to see.
function DevTools.addBeast(player: Player): Result<number>
	local found = readySession(player)
	if not found.ok then
		return found
	end
	local session = found.value
	if not ctx.Pen.admit(session, { species = Config.TrialSpecies }) then
		return Result.fail("pen_full")
	end
	refresh()
	return Result.ok(#ctx.Pen.entriesOf(session))
end

-- Adds TrialCoins to the coins on the pen of `player` (conflict C14), never to the balance: they
-- reach it on the plate like any others. Returns the coins on the pen now.
function DevTools.addCoins(player: Player): Result<number>
	local found = readySession(player)
	if not found.ok then
		return found
	end
	local session = found.value
	ctx.Pen.credit(session, Config.TrialCoins)
	return Result.ok(ctx.Pen.uncollectedOf(session).value)
end

-- Adds TrialSpeed to the Speed of `player` through Treadmill, the owner of the Speed, and returns
-- the Speed the profile holds now.
function DevTools.addSpeed(player: Player): Result<number>
	local found = readySession(player)
	if not found.ok then
		return found
	end
	local session = found.value
	ctx.Treadmill.addSpeed(session, Config.TrialSpeed)
	return Result.ok(ctx.Treadmill.speedOf(session))
end

-- Grants `player` one more rebirth through Rebirth.grant, without paying or resetting anything, and
-- returns the rebirths the profile holds now: a trial that needs a cart gets one this way.
function DevTools.addRebirth(player: Player): Result<number>
	local found = readySession(player)
	if not found.ok then
		return found
	end
	local session = found.value
	ctx.Rebirth.grant(session)
	return Result.ok(ctx.Rebirth.rebirthsOf(session))
end

-- Opens to `player`, without charging, every biome of Config/Biomes through Biomes.open, and
-- returns how many it opened.
function DevTools.openBiomes(player: Player): Result<number>
	local found = readySession(player)
	if not found.ok then
		return found
	end
	local opened = 0
	for _, biome in WorldConfig.BiomeOrder do
		if BiomesConfig[biome] and ctx.Biomes.open(found.value, biome) then
			opened += 1
		end
	end
	return Result.ok(opened)
end

-- Spawns a Legendary now through Legendary.spawnNow and returns its id; fails with "none" when
-- none can spawn.
function DevTools.spawnLegendary(player: Player): Result<string>
	local found = readySession(player)
	if not found.ok then
		return found
	end
	local id = ctx.Legendary.spawnNow()
	return if id then Result.ok(id) else Result.fail("none")
end

-- Changes what the next trial purchase does. There are none until R001-T109.
function DevTools.nextPurchase(_player: Player): Result<string>
	return Result.fail("disabled")
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.DevToolsService = DevTools

return service
