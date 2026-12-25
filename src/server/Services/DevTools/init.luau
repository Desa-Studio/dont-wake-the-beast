--!strict
-- DevTools: the development shortcuts of a trial server. It owns a small stage on the plaza
-- (DevTools/Stage): prompts that add a beast to the tester's pen, coins to it, Speed, a rebirth,
-- every biome, a Legendary, the four species of a biome, a mutated beast, a star and the next night,
-- one that chooses what the next trial purchase does, and a board with what each loaded profile holds.
-- It exists only where Main hands it `deps.devTools` (Rules/DevToolsRules).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BiomesConfig = require(ReplicatedStorage.Shared.Config.Biomes)
local Config = require(ReplicatedStorage.Shared.Config.DevTools)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local MarketplaceSim = require(ReplicatedStorage.Shared.Infra.MarketplaceSim)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local CollectionRules = require(ReplicatedStorage.Shared.Rules.CollectionRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local DevToolsRules = require(ReplicatedStorage.Shared.Rules.DevToolsRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local CollectionTypes = require(ReplicatedStorage.Shared.Types.Collection)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local NightTypes = require(ReplicatedStorage.Shared.Types.Night)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local GiantTrial = require(script.GiantTrial)
local Stage = require(script.Stage)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Result<T> = Result.Result<T>

local SCOPE = "DevTools"
-- Where along its biome the beast of spawnWonder sleeps.
local WONDER_BAND = table.freeze({ from = 0.4, to = 0.6 })
-- The nights nextNight jumps to, in turns.
local NIGHTS: { NightTypes.Trial } =
	{ "Normal", "Golden", "Long", "Legendary", "Peddler", "GoldenHour" }
table.freeze(NIGHTS)

local DevTools = {}

DevTools.name = "DevTools"

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- nil where the server has no development shortcuts.
local stage: Stage.Stage? = nil
-- How many mutated beasts the shortcut made.
local wondersMade = 0
-- Changes what the prompt of the trial purchases says; nil where there are none.
local setPurchasesText: ((text: string) -> ())? = nil
-- Changes what the prompt of the nights says, and which one of NIGHTS comes with its next use.
local setNightText: ((text: string) -> ())? = nil
local nightTurn = 1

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
		{ text = c.WonderPromptText, keyboard = c.WonderPromptKey, use = DevTools.spawnWonder },
		{ text = c.StarPromptText, keyboard = c.StarPromptKey, use = DevTools.callStar },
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
	setNightText = built.addPrompt({
		text = `{Config.NightPromptText}: {NIGHTS[nightTurn]}`,
		keyboard = Config.NightPromptKey,
		use = DevTools.nextNight,
	})
	built.addPrompt(GiantTrial.prompt(ctx, readySession))
	if tools.purchases then
		setPurchasesText = built.addPrompt(purchasesPrompt())
	end
	connections:Add(ctx.PlayerSession.SessionReady:Connect(refresh))
	-- A closing session is no longer ready, so its line leaves the board at once.
	connections:Add(ctx.PlayerSession.SessionClosing:Connect(refresh))
	-- A beast that comes in or is sold changes what the board counts.
	connections:Add(ctx.Pen.PenChanged:Connect(refresh))
	refresh()
	Log.info(SCOPE, "development shortcuts are on in this server")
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
	elseif ctx.Pen.countOf(session) >= ctx.Pen.capacityOf(session) then
		return "pen_full"
	end
	return if ctx.Biomes.isOpen(session, biome) then "refused" else "locked"
end

-- Spawns a beast of `speciesId` and takes it home through Trip.bringHome, so that all that hears of a
-- delivery hears of this one: the collection too. Returns nil, or why Trip did not take it: the beast
-- then leaves the world.
local function bring(session: Session, speciesId: string): string?
	local position = ctx.Movement.positionOf(session)
	if position == nil then
		return "no_character"
	end
	local beastId = ctx.Beasts.spawn(speciesId, position)
	if ctx.Trip.bringHome(session, beastId) then
		return nil
	end
	ctx.Beasts.apply(beastId, "Vanished")
	return refusalOf(session, BeastRegistry.get(speciesId).biome)
end

-- Delivers a beast of the trial species to `player` and returns how many beasts the pen holds now;
-- fails with why Trip did not take it.
function DevTools.addBeast(player: Player): Result<number>
	local found = readySession(player)
	if not found.ok then
		return found
	end
	local refusal = bring(found.value, Config.TrialSpecies)
	if refusal then
		return Result.fail(refusal)
	end
	return Result.ok(ctx.Pen.countOf(found.value))
end

-- The biome whose four deliverBiome takes to a player who stands at `position`: the one they are in or,
-- outside every biome, as on the plaza, the first open one that `obtained` does not complete; the first
-- of all when none is left.
local function nextBiome(
	session: Session,
	obtained: CollectionTypes.Obtained,
	position: Vector3
): string
	local here = WorldLayout.biomeAt(position.Z)
	if here then
		return here
	end
	for _, biome in WorldLayout.biomes() do
		local have, total = CollectionRules.progress(obtained, biome)
		if have < total and ctx.Biomes.isOpen(session, biome) then
			return biome
		end
	end
	return WorldLayout.biomes()[1]
end

-- Delivers to `player` one beast of each species that the reward of nextBiome asks for, one after the
-- other, as captures are, and returns how many. Stops at the first one Trip does not take and fails
-- with why.
function DevTools.deliverBiome(player: Player): Result<number>
	local found = readySession(player)
	if not found.ok then
		return found
	end
	local session = found.value
	local profile, position = session.profile, ctx.Movement.positionOf(session)
	if profile == nil or position == nil then
		return Result.fail("no_character")
	end
	local asked = CollectionRules.speciesOf(nextBiome(session, profile.collection, position))
	for _, species in asked do
		local refusal = bring(session, species.id)
		if refusal then
			return Result.fail(refusal)
		end
	end
	return Result.ok(#asked)
end

-- Puts a sleeping beast to the middle of the biome `player` stands in, or of WonderBiome outside every one,
-- with the next mutation: Golden, Crystal and Shadow in turns. Returns its id.
function DevTools.spawnWonder(player: Player): Result<string>
	local found = readySession(player)
	if not found.ok then
		return found
	end
	local position = ctx.Movement.positionOf(found.value)
	local here = if position then WorldLayout.biomeAt(position.Z) else nil
	local biome: string = if here then here else Config.WonderBiome
	local mutation = Beast.Mutations[wondersMade % #Beast.Mutations + 1]
	wondersMade += 1
	local rng = SpawnRules.rngFor(wondersMade, biome, "spawns")
	local blocked = SpawnRules.blocked(SpawnRules.seedOf(ctx.deps), biome)
	local point = SpawnRules.drawClear(rng, biome, WONDER_BAND, blocked)
	local species = BeastRegistry.inBiome(biome)[1].id
	local beastId = ctx.Beasts.spawn(species, Vector3.new(point.x, 0, point.z), mutation)
	-- Beasts knows how high a beast lies on the ground.
	ctx.Beasts.moveTo(beastId, Vector3.new(point.x, 0, point.z))
	return Result.ok(beastId)
end

-- Calls a star now through Wonders.callStar; fails with "none" when one is on its way or no beast is
-- there for it.
function DevTools.callStar(player: Player): Result<boolean>
	local found = readySession(player)
	if not found.ok then
		return found
	end
	return if ctx.Wonders.callStar() then Result.ok(true) else Result.fail("none")
end

-- Moves the clock of the night, for the whole server, to a little before the next one of the kind the
-- prompt says, which then says the one after it.
function DevTools.nextNight(player: Player): Result<NightTypes.Trial>
	local found = readySession(player)
	if not found.ok then
		return found
	end
	local kind = NIGHTS[nightTurn]
	nightTurn = nightTurn % #NIGHTS + 1
	ctx.Night.jump(kind)
	if setNightText then
		setNightText(`{Config.NightPromptText}: {NIGHTS[nightTurn]}`)
	end
	return Result.ok(kind)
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
