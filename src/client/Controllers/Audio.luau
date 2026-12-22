--!strict
-- Audio: the sounds of the trip on this client, with Roblox's audio API: one AudioPlayer per
-- sound, wired to the device output. It plays Bump with each bump notice, Tantrum with each beast
-- that gets away awake from the local player, or near the camera, and Unlock with each biome the
-- player buys. A sound without an asset
-- id stays silent, with one warning.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

type ClientContext = ClientContext.ClientContext

local SCOPE = "Audio"
local FOLDER_NAME = "Audio"

local Audio = {}

Audio.name = "Audio"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local players: { [string]: AudioPlayer } = {}
-- What the settings asked for. Nothing reads it until R001-T091.
local _sound, _music = true, true

-- Builds the player of the sound `name` and wires it to `output`.
local function buildPlayer(name: string, asset: string, output: AudioDeviceOutput, parent: Folder)
	local player = Instance.new("AudioPlayer")
	player.Name = name
	player.Asset = asset
	player.Parent = parent
	local wire = Instance.new("Wire")
	wire.Name = `{name}Wire`
	wire.SourceInstance = player
	wire.TargetInstance = output
	wire.Parent = parent
	players[name] = player
end

-- Builds a player for every sound of `sounds` that has an asset id, and warns once for the rest.
local function buildPlayers(sounds: { [string]: string }, parent: Folder)
	local output = Instance.new("AudioDeviceOutput")
	output.Name = "Output"
	output.Parent = parent
	for name, asset in sounds do
		if asset == "" then
			Log.warn(SCOPE, `the sound {name} has no asset id yet: it stays silent`)
		else
			buildPlayer(name, asset, output, parent)
		end
	end
end

-- Plays the sound `name` from its start, if it has a player.
local function play(name: string)
	local player = players[name]
	if player then
		player.TimePosition = 0
		player:Play()
	end
end

local function onNotice(notice: TripTypes.Notice)
	if notice.kind == "bump" then
		play("Bump")
	end
end

-- Whether the local player hears the tantrum of `model`: they lost it, or it got away near the
-- camera. The sound is not positional, so a far escape of another player would sound right here.
local function hears(model: Model): boolean
	local me = ctx.deps.userId
	if me ~= nil and model:GetAttribute("LostBy") == me then
		return true
	end
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	local body = model.PrimaryPart
	local near = camera
		and body
		and (body.Position - camera).Magnitude <= BeastLook.TantrumHearDistance
	return near == true
end

-- Stores dependencies and creates state. Must not yield.
function Audio.init(context: ClientContext)
	ctx = context
end

-- Builds the players and follows bumps, escapes and biomes bought.
function Audio.start()
	local worldRoot, sounds = ctx.deps.worldRoot, ctx.deps.sounds
	if worldRoot and sounds then
		local folder: Folder = connections:Add(Instance.new("Folder"))
		folder.Name = FOLDER_NAME
		buildPlayers(sounds, folder)
		folder.Parent = worldRoot
	end
	connections:Connect(ctx.NetClient.Noticed, onNotice)
	connections:Connect(ctx.BeastView.Escaped, function(model: Model)
		if hears(model) then
			play("Tantrum")
		end
	end)
	connections:Connect(ctx.BiomeControls.Bought, function()
		play("Unlock")
	end)
end

-- Whether the sound effects and the music are heard from now on (decision D98): kept, and nothing else
-- until R001-T091.
function Audio.setGroups(sound: boolean, music: boolean)
	_sound, _music = sound, music
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.AudioController = Audio

return controller
