--!strict
-- Audio: the sounds of the game on this client, with Roblox's audio API: one AudioPlayer per sound,
-- wired to the fader of its group (decision D102), and the two faders, through one limiter, to the
-- device output. This file is the mixer: how loud each sound of Config/Sounds plays, how soon again,
-- which loops go on and which group is heard. Audio/Cues says when each one plays. A sound without an
-- asset id stays silent, with one warning.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Cues = require(script.Cues)

type ClientContext = ClientContext.ClientContext

local SCOPE = "Audio"
local FOLDER_NAME = "Audio"
local GROUPS: { Sounds.Group } = { "Music", "Effects" }
table.freeze(GROUPS)
-- The loudest the sounds of this module may be together, in decibels: 0 is where a device starts to
-- distort. Roblox's own sounds of the character do not pass through here. No sound of the game
-- reaches it alone, so the limiter only holds back several at once (docs/sonidos.md).
local MAX_LEVEL = 0

local Audio = {}

Audio.name = "Audio"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local players: { [string]: AudioPlayer } = {}
local faders: { [Sounds.Group]: AudioFader } = {}
-- Which groups are heard. The settings may say it before the faders exist: SettingsControls starts
-- before Audio does.
local heard: { [Sounds.Group]: boolean } = { Music = true, Effects = true }
-- When each cue was last asked for.
local askedAt: { [string]: number } = {}
-- How loud each loop is wanted, from 0 to 1 of its volume; it stops at 0.
local levels: { [string]: number } = {}

local function wire(source: Instance, target: Instance)
	local made = Instance.new("Wire")
	made.Name = `{source.Name}Wire`
	made.SourceInstance = source
	made.TargetInstance = target
	made.Parent = source
end

-- Builds under `parent` the fader of each group, the limiter they share and the output of the device.
local function buildFaders(parent: Folder)
	local output = Instance.new("AudioDeviceOutput")
	output.Name = "Output"
	output.Parent = parent
	local limiter = Instance.new("AudioLimiter")
	limiter.Name = "Limiter"
	limiter.MaxLevel = MAX_LEVEL
	limiter.Parent = parent
	wire(limiter, output)
	for _, group in GROUPS do
		local fader = Instance.new("AudioFader")
		fader.Name = group
		fader.Volume = if heard[group] then 1 else 0
		fader.Parent = parent
		wire(fader, limiter)
		faders[group] = fader
	end
end

-- Builds a player for every sound of `assets` that has an asset id, and warns once for the rest.
local function buildPlayers(assets: { [string]: string }, parent: Folder)
	for name, asset in assets do
		local sound = Sounds[name]
		if asset == "" or sound == nil then
			Log.warn(SCOPE, `the sound {name} has no asset id yet: it stays silent`)
			continue
		end
		local player = Instance.new("AudioPlayer")
		player.Name = name
		player.Asset = asset
		player.Looping = sound.Loop == true
		player.Volume = sound.Volume * sound.Gain
		player.Parent = parent
		wire(player, faders[sound.Group])
		players[name] = player
	end
end

-- Makes the loop `name` play or stop, as its level and its group say.
local function refreshLoop(name: string)
	local player, sound, level = players[name], Sounds[name], levels[name] or 0
	if player == nil then
		return
	end
	if level > 0 and heard[sound.Group] then
		player.Volume = sound.Volume * sound.Gain * level
		if not player.IsPlaying then
			player:Play()
		end
	elseif player.IsPlaying then
		player:Stop()
	end
end

-- Plays the loop `name` at `level` of its volume, from 0 to 1; 0 stops it.
local function loop(name: string, level: number)
	levels[name] = level
	refreshLoop(name)
end

-- Plays the cue `name` from its start, at `level` of its volume (all of it by default), unless it was already asked for within its gap: something
-- that goes on, such as standing on the plate, sounds once.
local function play(name: string, level: number?)
	local now = (ctx.deps.clock or os.clock)()
	local player, sound, last = players[name], Sounds[name], askedAt[name]
	askedAt[name] = now
	if player == nil or not heard[sound.Group] then
		return
	end
	if last == nil or now - last >= sound.GapSeconds then
		player.Volume = sound.Volume * sound.Gain * (level or 1)
		player.TimePosition = 0
		player:Play()
	end
end

-- Stores dependencies and creates state. Must not yield.
function Audio.init(context: ClientContext)
	ctx = context
end

-- Builds the faders and the players, starts the music and follows what makes each sound play.
function Audio.start()
	local worldRoot, assets = ctx.deps.worldRoot, ctx.deps.sounds
	if worldRoot and assets then
		local folder: Folder = connections:Add(Instance.new("Folder"))
		folder.Name = FOLDER_NAME
		buildFaders(folder)
		buildPlayers(assets, folder)
		folder.Parent = worldRoot
	end
	loop("Music", 1)
	Cues.start(ctx, connections, { play = play, loop = loop })
end

-- Whether the sound effects and the music are heard from now on (decision D98). A group that is not
-- heard stops its loops too; they come back with it.
function Audio.setGroups(sound: boolean, music: boolean)
	heard.Effects, heard.Music = sound, music
	for group, fader in faders do
		fader.Volume = if heard[group] then 1 else 0
	end
	for name in levels do
		refreshLoop(name)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.AudioController = Audio

return controller
