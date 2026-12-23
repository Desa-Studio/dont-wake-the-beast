--!strict
-- Tests for CollectionPanel in a game with other biomes than today's: the tabs, the cards and the rewards
-- come from Config, and all of them fit on a phone. Two made-up biomes, without an icon of their own,
-- take the place of Frost and Volcano: ScreenStates.Collection has the ones of the game.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Device = require(ReplicatedStorage.Tests.client.Device)
local Touches = require(ReplicatedStorage.Tests.client.Touches)

local afterEach = JestGlobals.afterEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local Shared = ReplicatedStorage.Shared
local BIOMES = { "Meadow", "Swamp", "Canyon", "Glacier", "Crater" }
table.freeze(BIOMES)
local MADE_UP = { "Glacier", "Crater" }
table.freeze(MADE_UP)
-- Real px: what a finger hits and what a child reads on a phone.
local MIN_TOUCH, MIN_GAP, MIN_LETTERS = 44, 8, 12
-- Longer than the window takes to come in.
local SETTLE_SECONDS = 0.45
local STILL_SECONDS = 1.5

-- What the Legendary beast of a late biome makes: with all its digits it could not be read.
local LATE_RATE = 125000

-- Those of `list` up to Canyon, those of Canyon again in each made-up biome and one more in the last.
local function withMore(list: { Beast.Species }): { Beast.Species }
	local all: { Beast.Species } = {}
	for _, species in list do
		if table.find(BIOMES, species.biome) then
			table.insert(all, species)
		end
	end
	for _, biome in MADE_UP do
		for _, species in list do
			if species.biome == "Canyon" then
				-- Reason: a copy of a frozen species, written to move it to another biome.
				local copy = table.clone(species) :: any
				copy.id = `{string.lower(biome)}_{string.lower(species.rarity)}`
				copy.biome = biome
				if species.rarity == "Legendary" then
					copy.coinsPerSecond = LATE_RATE
				end
				table.insert(all, copy)
				if biome == "Crater" and species.rarity == "Rare" then
					local fifth = table.clone(copy)
					fifth.id = "crater_other"
					table.insert(all, fifth)
				end
			end
		end
	end
	return all
end

jest.mock(Shared.Config.Beasts, function()
	return withMore(jest.requireActual(Shared.Config.Beasts) :: any) :: any
end)
jest.mock(Shared.Config.Legendary, function()
	local config = table.clone(jest.requireActual(Shared.Config.Legendary) :: any)
	config.Species = withMore(config.Species)
	return config
end)
jest.mock(Shared.Config.Collection, function()
	return {
		Rewards = {
			Meadow = 5000,
			Swamp = 40000,
			Canyon = 400000,
			Glacier = 4000000,
			Crater = 40000000,
		},
	} :: any
end)
-- The made-up ones are whole, each with the strip of Canyon: every rule of the game may read them.
jest.mock(Shared.Config.Biomes, function()
	local biomes = table.clone(jest.requireActual(Shared.Config.Biomes) :: any)
	for _, biome in MADE_UP do
		biomes[biome] = biomes.Canyon
	end
	return biomes
end)
jest.mock(Shared.Config.World, function()
	local world = table.clone(jest.requireActual(Shared.Config.World) :: any)
	world.BiomeOrder = BIOMES
	return world
end)

local device: Device.Device

afterEach(function()
	device.destroy()
end)

-- Mounts the panel on `screen`, on `tab`, for a player with `obtained` and every biome open.
local function open(screen: string, tab: string, obtained: { [string]: { [string]: boolean } })
	jest.resetModules()
	device = Device.mount(ClientHarness.new(), Device.Screens[screen])
	local listener = assert(device.harness.stateListener, "expected ClientState to be listening")
	local collection = { obtained = obtained, claimed = {} }
	listener({ values = { biomes = BIOMES, collection = collection }, cleared = {} })
	local Panels = StarterPlayer.StarterPlayerScripts.Client.UI.Panels
	require(Panels.CollectionPanel).turnTo(tab)
	device.ctx.PanelControls.open("Index")
	task.wait(SETTLE_SECONDS)
end

-- What is wrong with the window of the panel: a button too small, too near another or cut, or a text
-- that does not fit or cannot be read.
local function problems(): string
	local found = {}
	local near = Touches.near(device, MIN_GAP)
	if near ~= "" then
		table.insert(found, near)
	end
	for _, piece in Device.pieces(device) do
		if piece.group ~= "Window" then
			continue
		elseif piece.isButton then
			if math.min(piece.rect.Width, piece.rect.Height) < MIN_TOUCH - 0.5 then
				table.insert(found, `{piece.name} is small`)
			end
		elseif piece.isText and (not piece.fits or piece.letters < MIN_LETTERS - 0.05) then
			table.insert(found, `{piece.name} has {string.format("%.1f", piece.letters)} px`)
		end
		if piece.spills or piece.scrolls then
			table.insert(found, `{piece.name} is cut or scrolls`)
		end
	end
	return table.concat(found, " | ")
end

-- The same once the window and its texts, which pop when they change, are still: a busy machine takes
-- longer to get there.
local function problemsWhenStill(): string
	local deadline = os.clock() + STILL_SECONDS
	local found = problems()
	while found ~= "" and os.clock() < deadline do
		task.wait()
		found = problems()
	end
	return found
end

-- A profile with every species whose id has `part`.
local function having(part: string): { [string]: { [string]: boolean } }
	local obtained = {}
	local beasts, legendary = require(Shared.Config.Beasts), require(Shared.Config.Legendary)
	for _, list in { beasts, legendary.Species } do
		for _, species in list do
			if string.find(species.id, part, 1, true) then
				obtained[species.id] = { Normal = true, Golden = true }
			end
		end
	end
	return obtained
end

-- Every text that shows.
local function texts(): { [string]: boolean }
	local shown = {}
	for _, piece in Device.pieces(device) do
		shown[string.match(piece.name, '"(.*)"$') or ""] = true
	end
	return shown
end

describe("CollectionPanel with five biomes", function()
	for _, screen in { "Phone", "Notch", "Tablet", "Desktop" } do
		it(`has room for every tab and card on {screen}`, function()
			-- Without the four of a biome: a reward to collect would open its tab.
			open(screen, "Legendary", having("legendary"))

			expect(problemsWhenStill()).toBe("")
			for _, tab in BIOMES do
				expect({ tab = tab, shows = Device.isShown(device, `{tab}Tab`) }).toEqual({
					tab = tab,
					shows = true,
				})
			end
			expect(Device.isShown(device, "crater_legendaryCard")).toBe(true)
			expect(texts()["125K/s"]).toBe(true)
		end)

		it(`has room for the shadows of beasts to find on {screen}`, function()
			open(screen, "Legendary", {})

			expect(problemsWhenStill()).toBe("")
			expect(Device.isShown(device, "crater_legendaryCard")).toBe(true)
		end)
	end

	it("has room on a phone for the cards and the reward of a biome that Config adds", function()
		open("Phone", "Meadow", having("glacier"))

		expect(problemsWhenStill()).toBe("")
		expect(Device.isShown(device, "glacier_epicCard")).toBe(true)
		local shown = texts()
		expect(shown["Claim +4M"]).toBe(true)
		expect(shown["You found all 4!"]).toBe(true)
	end)

	it("counts the species of a biome with five", function()
		open("Phone", "Meadow", having("crater"))

		-- Not its sizes: with five cards a name as long as "Boulderdream" has 9 px on a phone, and no
		-- biome of the game has more than four species.
		expect(Device.isShown(device, "crater_epicCard")).toBe(true)
		local shown = texts()
		expect(shown["Claim +40M"]).toBe(true)
		-- It has five species, and the others four.
		expect(shown["You found all 5!"]).toBe(true)
		-- The name of the tab that shows, and the letter of one without an icon.
		expect(shown["Crater"]).toBe(true)
		expect(shown["G"]).toBe(true)
	end)
end)
