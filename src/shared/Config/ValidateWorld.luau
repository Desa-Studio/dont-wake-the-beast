--!strict
-- ValidateWorld: checks the biomes, the carts, the Legendary and the hazards before the server
-- starts (conflict C1 of plan-s5.md); each returns its problems, as ValidateProgress does.
local BiomePrices = require(script.Parent.BiomePrices)
local Biomes = require(script.Parent.Biomes)
local CartLooks = require(script.Parent.CartLooks)
local Carts = require(script.Parent.Carts)
local Beasts = require(script.Parent.Beasts)
local Legendary = require(script.Parent.Legendary)
local Night = require(script.Parent.Night)
local Rebirth = require(script.Parent.Rebirth)
local Trip = require(script.Parent.Trip)
local ValidateProgress = require(script.Parent.ValidateProgress)
local World = require(script.Parent.World)
local Beast = require(script.Parent.Parent.Types.Beast)
local Biome = require(script.Parent.Parent.Types.Biome)

-- The numbers of a biome that only have to be finite and above 0.
local BIOME_FIELDS = table.freeze({ "Length", "EdgeMargin", "RespawnShift" })
-- The sizes of each hazard of a biome, every one finite and above 0.
local HAZARD_SIZES: { [string]: { string } } = {
	Mud = { "Width", "Depth" },
	Rocks = { "MinSize", "MaxSize", "Height" },
	Wild = { "Length", "Seconds" },
}
table.freeze(HAZARD_SIZES)

local ValidateWorld = {}

local function isPositive(value: unknown): boolean
	return type(value) == "number" and value > 0 and value < math.huge
end

local function isWhole(value: unknown, min: number): boolean
	return isPositive(value) and (value :: number) % 1 == 0 and (value :: number) >= min
end

local function append(into: { string }, from: { string })
	table.move(from, 1, #from, #into + 1, into)
end

-- Whether `from` and `to` are numbers with 0 <= from < to <= 1.
local function isShare(from: unknown, to: unknown): boolean
	return type(from) == "number" and type(to) == "number" and from >= 0 and from < to and to <= 1
end

-- The problems of `order`: names of Types/Biome.Names, none twice, starting with Meadow.
local function orderProblems(order: { string }): { string }
	local problems = {}
	if order[1] ~= Biome.Names[1] then
		table.insert(problems, `biomes: BiomeOrder must start with {Biome.Names[1]}`)
	end
	local seen: { [string]: boolean } = {}
	for _, name in order do
		if not table.find(Biome.Names :: { string }, name) then
			table.insert(problems, `biomes: BiomeOrder names "{name}", which is not a biome`)
		elseif seen[name] then
			table.insert(problems, `biomes: BiomeOrder names {name} more than once`)
		end
		seen[name] = true
	end
	return problems
end

-- The problems of the way from one biome to the next: each biome of `order` that `biomes` has comes
-- after the one before it in Types/Biome.Names. A player buys them in that order and the profile is
-- refused without it (Rules/BiomeRules and ProfileRules), so only the last ones can be cut.
local function chainProblems(
	order: { string },
	biomes: { [string]: Biomes.BiomeConfig }
): { string }
	local problems = {}
	local names = Biome.Names :: { string }
	local seen: { [string]: boolean } = {}
	for _, name in order do
		local index = table.find(names, name)
		if index and biomes[name] ~= nil then
			if index > 1 and not seen[names[index - 1]] then
				table.insert(problems, `biomes: {name} needs {names[index - 1]} before it`)
			end
			seen[name] = true
		end
	end
	return problems
end

-- Whether the game has a species `id`, of Config/Beasts or Config/Legendary, that lives in
-- `biome`, or anywhere when `biome` is nil.
local function isSpeciesOf(id: unknown, biome: string?): boolean
	for _, species in ValidateWorld.allSpecies() do
		if species.id == id and (biome == nil or species.biome == biome) then
			return true
		end
	end
	return false
end

-- The problems of one hazard of a biome, `kind` being Mud, Rocks or Wild.
-- Reason: the entry arrives unchecked, as a broken Config would hand it.
local function hazardProblems(label: string, kind: string, hazard: any): { string }
	local problems = {}
	if type(hazard) ~= "table" then
		return { `{label}: {kind} is not a table` }
	end
	if not isWhole(hazard.Count, 1) then
		table.insert(problems, `{label}: {kind}.Count is not a whole number of 1 or more`)
	end
	if not isShare(hazard.From, hazard.To) then
		table.insert(problems, `{label}: {kind} needs 0 <= From < To <= 1`)
	end
	for _, field in HAZARD_SIZES[kind] do
		if not isPositive(hazard[field]) then
			table.insert(problems, `{label}: {kind}.{field} is missing or not a positive number`)
		end
	end
	if kind == "Rocks" and isPositive(hazard.MinSize) and hazard.MinSize > hazard.MaxSize then
		table.insert(problems, `{label}: Rocks.MinSize must not be above Rocks.MaxSize`)
	end
	if kind == "Wild" and not isSpeciesOf(hazard.Species, nil) then
		table.insert(problems, `{label}: Wild.Species "{tostring(hazard.Species)}" is unknown`)
	end
	return problems
end

-- The problems of the biome `name` on its own.
-- Reason: the entry arrives unchecked, as a broken Config would hand it.
local function biomeProblems(name: string, biome: any): { string }
	local label = `biome {name}`
	local problems = {}
	for _, field in BIOME_FIELDS do
		if not isPositive(biome[field]) then
			table.insert(problems, `{label}: {field} is missing or not a positive number`)
		end
	end
	if typeof(biome.Color) ~= "Color3" then
		table.insert(problems, `{label}: Color is missing or not a Color3`)
	end
	for index, band in if type(biome.Species) == "table" then biome.Species else {} do
		if not (type(band) == "table" and isShare(band.from, band.to)) then
			table.insert(problems, `{label}: band {index} needs 0 <= from < to <= 1`)
		elseif not isSpeciesOf(band.species, name) then
			table.insert(problems, `{label}: band {index} is not of a species of {name}`)
		end
	end
	for kind in HAZARD_SIZES do
		if biome[kind] ~= nil then
			append(problems, hazardProblems(label, kind, biome[kind]))
		end
	end
	return problems
end

-- The problems of the prices: a whole price above 0 for each biome of `biomes` but the first,
-- and every price above the one of the biome before it in `order`.
local function priceProblems(
	order: { string },
	biomes: { [string]: Biomes.BiomeConfig },
	prices: { [string]: number }
): { string }
	local problems = {}
	local before, beforeName = 0, order[1]
	for index, name in order do
		local price = prices[name]
		if index > 1 and biomes[name] ~= nil and not isWhole(price, 1) then
			table.insert(problems, `biome {name}: its price is not a whole number above 0`)
		elseif index > 1 and price ~= nil then
			if price <= before then
				table.insert(problems, `biome {name}: its price must be above that of {beforeName}`)
			end
			before, beforeName = price, name
		end
	end
	return problems
end

-- Returns the problems of the biomes: `order` (Config/World.BiomeOrder), each entry of `biomes`
-- named in it, Meadow among them and none without the one before it, and the prices of the biomes
-- after the first.
function ValidateWorld.biomes(
	order: { string },
	biomes: { [string]: Biomes.BiomeConfig },
	prices: { [string]: number }
): { string }
	local problems = orderProblems(order)
	if biomes[Biome.Names[1]] == nil then
		table.insert(problems, `biomes: {Biome.Names[1]} is missing`)
	end
	for name, biome in biomes do
		if not table.find(order, name) then
			table.insert(problems, `biome {name}: is not in BiomeOrder`)
		end
		append(problems, biomeProblems(name, biome))
	end
	append(problems, chainProblems(order, biomes))
	append(problems, priceProblems(order, biomes, prices))
	return problems
end

-- The problems of the rebirth of each cart row: each one a rebirth of `rebirth` that gives a cart.
-- As they grow too, there are never more rows than such rebirths.
-- Reason: the rows arrive unchecked, as a broken Config would hand them.
local function rebirthProblems(rows: { any }, rebirth: Rebirth.RebirthConfig): { string }
	local problems = {}
	for index, row in rows do
		local step = if type(row) == "table" then rebirth.Steps[row.Rebirth] else nil
		if not (step and step.Cart) then
			table.insert(problems, `cart {index}: Rebirth is not a rebirth that gives a cart`)
		end
	end
	return problems
end

-- Returns the problems of the carts: at least one row; rebirths that give a cart, growing; whole
-- Slots of 2 or more, Cage and RepairPrice above 0, all growing; a look per row; WeightFactor in
-- (0, 1], AwakeDrainFactor of 1 or more and the other numbers above 0.
function ValidateWorld.carts(
	config: Carts.CartsConfig,
	looks: CartLooks.CartLooksConfig,
	rebirth: Rebirth.RebirthConfig
): { string }
	-- Reason: a broken Config breaks the type too; this is where that gets checked.
	local raw, rawLooks = config :: any, looks :: any
	local rows = if type(raw.Carts) == "table" then raw.Carts else {}
	local problems = if #rows == 0 then { "carts: Carts has no row" } else {}
	local function label(index: number): string
		return `cart {index}`
	end
	for _, field in { "Rebirth", "Slots", "Cage", "RepairPrice" } do
		append(problems, ValidateProgress.growing(rows, field, true, label))
	end
	if type(rows[1]) == "table" and not isWhole(rows[1].Slots, 2) then
		table.insert(problems, "cart 1: Slots must be 2 or more")
	end
	append(problems, rebirthProblems(rows, rebirth))
	local lookCount = if type(rawLooks.Looks) == "table" then #rawLooks.Looks else 0
	if lookCount < #rows then
		table.insert(problems, `carts: CartLooks.Looks has {lookCount} looks for {#rows} carts`)
	end
	if not (isPositive(raw.WeightFactor) and raw.WeightFactor <= 1) then
		table.insert(problems, "carts: WeightFactor must be above 0 and at most 1")
	end
	if not (isPositive(raw.AwakeDrainFactor) and raw.AwakeDrainFactor >= 1) then
		table.insert(problems, "carts: AwakeDrainFactor must be a finite number of 1 or more")
	end
	for _, field in { "RespawnSeconds", "CheckSeconds", "HitchLength", "BodyMass" } do
		if not isPositive(raw[field]) then
			table.insert(problems, `carts: {field} is missing or not a positive number`)
		end
	end
	return problems
end

-- Returns the problems of the Legendary: a band of
-- 0 <= From < To <= 1, AnnounceSeconds above 0, and each species of rarity Legendary, of a biome
-- of Types/Biome.Names, at most one per biome.
function ValidateWorld.legendary(config: Legendary.LegendaryConfig): { string }
	-- Reason: a broken Config breaks the type too; this is where that gets checked.
	local raw = config :: any
	local problems = {}
	if not isShare(raw.From, raw.To) then
		table.insert(problems, "legendary: needs 0 <= From < To <= 1")
	end
	for _, field in { "AnnounceSeconds", "StorySeconds", "LooseSeconds" } do
		if not isPositive(raw[field]) then
			table.insert(problems, `legendary: {field} is missing or not a positive number`)
		end
	end
	local taken: { [string]: string } = {}
	for _, species in if type(raw.Species) == "table" then raw.Species else {} do
		local id, biome = tostring(species.id), species.biome
		if species.rarity ~= "Legendary" then
			table.insert(problems, `legendary {id}: rarity must be Legendary`)
		end
		if not table.find(Biome.Names :: { string }, biome) then
			table.insert(problems, `legendary {id}: biome "{tostring(biome)}" is not a biome`)
		elseif taken[biome] then
			table.insert(problems, `legendary {id}: {biome} already has {taken[biome]}`)
		end
		taken[tostring(biome)] = id
	end
	return problems
end

-- Returns the problems of the night: a Long Nap with its warning and its dawn fits between two, the edge
-- of the dark gets to the end of the map, the chances are shares that leave room for a normal night and
-- LegendaryEvery is two whole numbers of nights.
function ValidateWorld.night(config: Night.NightConfig): { string }
	-- Reason: a broken Config breaks the type too; this is where that gets checked.
	local raw = config :: any
	local problems = {}
	if raw.WarnSeconds + raw.LongSeconds + raw.DawnSeconds >= raw.EverySeconds then
		table.insert(problems, "night: EverySeconds must hold a whole Long Nap")
	end
	if raw.FallSeconds >= raw.LastsSeconds then
		table.insert(problems, "night: FallSeconds must be below LastsSeconds")
	end
	if raw.TurnSeconds >= math.min(raw.FallSeconds, raw.DawnSeconds) then
		table.insert(problems, "night: TurnSeconds must be below FallSeconds and DawnSeconds")
	end
	-- Two nights of every five bring a Legendary and are never long: the others hold every Long Nap.
	if raw.GoldenEvery % 1 ~= 0 or raw.LongChance * 5 / 3 >= 1 - 1 / raw.GoldenEvery then
		table.insert(problems, "night: GoldenEvery and LongChance leave no normal night")
	end
	local missing = #raw.MoonTurns
	for _ in Biomes do
		missing -= 1
	end
	local isRight = missing == 0
	for _, count in raw.MoonTurns do
		isRight = isRight and isWhole(count, 1)
	end
	if not isRight then
		table.insert(problems, "night: MoonTurns must be a whole number of beasts for each biome")
	end
	local every = raw.LegendaryEvery
	if
		#every ~= 2
		or every[1] % 1 ~= 0
		or every[2] % 1 ~= 0
		or math.min(every[1], every[2]) < 1
	then
		table.insert(problems, "night: LegendaryEvery must be two whole numbers of nights")
	end
	return problems
end

-- Returns the problems of the hazards of Config/Trip: MudSlow in (0, 1), RockMargin of 0 or more
-- and the other numbers above 0.
function ValidateWorld.hazards(trip: Trip.TripConfig): { string }
	-- Reason: a broken Config breaks the type too; this is where that gets checked.
	local raw = trip :: any
	local problems = {}
	if not (isPositive(raw.MudSlow) and raw.MudSlow < 1) then
		table.insert(problems, "trip: MudSlow must be above 0 and below 1")
	end
	if not (raw.RockMargin == 0 or isPositive(raw.RockMargin)) then
		table.insert(problems, "trip: RockMargin must be a finite number of 0 or more")
	end
	for _, field in { "RockRepeatSeconds", "RamReach", "RamCooldownSeconds", "HunterSeconds" } do
		if not isPositive(raw[field]) then
			table.insert(problems, `trip: {field} is missing or not a positive number`)
		end
	end
	return problems
end

-- Returns every species of the game: those of Config/Beasts, then those of Config/Legendary.
function ValidateWorld.allSpecies(): { Beast.Species }
	local all = table.clone(Beasts)
	table.move(Legendary.Species, 1, #Legendary.Species, #all + 1, all)
	return all
end

-- Returns every problem of the game's own biomes, carts, Legendary and hazards, or an empty list.
function ValidateWorld.all(): { string }
	local problems = ValidateWorld.biomes(World.BiomeOrder, Biomes, BiomePrices)
	append(problems, ValidateWorld.carts(Carts, CartLooks, Rebirth))
	append(problems, ValidateWorld.legendary(Legendary))
	append(problems, ValidateWorld.night(Night))
	append(problems, ValidateWorld.hazards(Trip))
	return problems
end

return ValidateWorld
