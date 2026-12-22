--!strict
-- DevTools: the development shortcuts of a trial server. It owns a small stage on the plaza
-- (DevTools/Stage): prompts that add a beast to the tester's pen, coins to it, Speed, a rebirth,
-- every biome, a Legendary and the four species of a biome, one that chooses what the next trial
-- purchase does, and a board with what each loaded profile holds. It exists only where Main hands
-- it `deps.devTools` (Rules/DevToolsRules).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BiomesConfig = require(ReplicatedStorage.Shared.Config.Biomes)
local Config = require(ReplicatedStorage.Shared.Config.DevTools)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local MarketplaceSim = require(ReplicatedStorage.Shared.Infra.MarketplaceSim)
local CollectionRules = require(ReplicatedStorage.Shared.Rules.CollectionRules)
local DevToolsRules = require(ReplicatedStorage.Shared.Rules.DevToolsRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local Stage = require(script.Stage)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Result<T> = Result.Result<T>

local SCOPE = "DevTools"

local DevTools = {}

DevTools.name = "DevTools"

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- nil where the server has no development shortcuts.
local stage: Stage.Stage? = nil
-- Changes what the prompt of the trial purchases says; nil where there are none.
local setPurchasesText: ((text: string) -> ())? = nil

-- Writes on the board what each loaded profile holds now.
local function refresh()
	if stage == nil then
		return
	end
	local entries: { DevToolsRules.BoardEntry } = {}
	for _, session in ctx.PlayerSession.all() do
		local profile = session.profile
		if session.state == "ready" and profile then
			table.insert(entries, { name = session.player.Name, beasts = #profile.beasts })
		end
	end
	stage.setBoard(DevToolsRules.boardText(entries))
end

-- Every prompt of the stage but that of the purchases, in the order they were added.
local function prompts(): { Stage.Prompt }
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
		{
			text = c.DeliverPromptText,
			keyboard = c.DeliverPromptKey,
			gamepad = c.DeliverPromptGamepadKey,
			use = DevTools.deliverBiome,
		},
	}
end

-- What the prompt of the trial purchases says while the next one does `mode`.
local function purchasesText(mode: string): string
	return `{Config.PurchasesPromptText}: {mode}`
end

local function purchasesPrompt(): Stage.Prompt
	return {
		-- A simulator starts in its first mode.
		text = purchasesText(MarketplaceSim.MODES[1]),
		keyboard = Config.PurchasesPromptKey,
		gamepad = Config.PurchasesPromptGamepadKey,
		use = DevTools.nextPurchase,
	}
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
	local built = Stage.build(tools.stage, connections)
	stage = built
	for _, prompt in prompts() do
		built.addPrompt(prompt)
	end
	if tools.purchases then
		setPurchasesText = built.addPrompt(purchasesPrompt())
	end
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

-- Why Trip does not take home a beast of `biome` for the player of `session`, for the log.
local function refusalOf(session: Session, biome: string): string
	if ctx.Trip.countOf(session) > 0 then
		return "carrying"
	elseif #ctx.Pen.entriesOf(session) >= ctx.Pen.capacityOf(session) then
		return "pen_full"
	end
	return if ctx.Biomes.isOpen(session, biome) then "refused" else "locked"
end

-- Spawns one beast of each species that the reward of a biome asks for and takes it home through
-- Trip.bringHome, one after the other, as captures are: the biome where `player` stands, or the
-- first one outside every biome. Returns how many; stops at the first one Trip does not take, which
-- leaves the world, and fails with why.
function DevTools.deliverBiome(player: Player): Result<number>
	local found = readySession(player)
	if not found.ok then
		return found
	end
	local session = found.value
	local position = ctx.Movement.positionOf(session)
	if position == nil then
		return Result.fail("no_character")
	end
	local biome = WorldLayout.biomeAt(position.Z) or WorldLayout.biomes()[1]
	local asked = CollectionRules.speciesOf(biome)
	for _, species in asked do
		local beastId = ctx.Beasts.spawn(species.id, position)
		if not ctx.Trip.bringHome(session, beastId) then
			ctx.Beasts.apply(beastId, "Vanished")
			return Result.fail(refusalOf(session, biome))
		end
	end
	return Result.ok(#asked)
end

-- Changes what the next trial purchase does (decision D93), for the whole server, and returns the
-- new mode, which its prompt then says; "disabled" where there are no trial purchases.
function DevTools.nextPurchase(player: Player): Result<string>
	local found = readySession(player)
	if not found.ok then
		return found
	end
	local tools = ctx.deps.devTools
	local purchases, setText = tools and tools.purchases, setPurchasesText
	if purchases == nil or setText == nil then
		return Result.fail("disabled")
	end
	local mode = purchases.nextMode()
	setText(purchasesText(mode))
	return Result.ok(mode)
end
-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.DevToolsService = DevTools

return service
