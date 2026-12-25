--!strict
-- Lists every text the player reads, from the configuration of the game: where it is and what it says.
-- `lune run assets/page/locale/extract` writes assets/page/locale/english.json.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")

local SHARED = "src/shared"
local OUT = "assets/page/locale/english.json"

type Node = { path: string }
local loaded: { [string]: any } = {}

-- What `script` is for a module read from its file: indexing it walks the folders, as Rojo lays them.
local function node(path: string): any
	return setmetatable({ path = path } :: any, {
		__index = function(_, name: string)
			if name == "Parent" then
				return node(string.match(path, "^(.*)/[^/]+$") or "")
			end
			return node(`{path}/{name}`)
		end,
	})
end

-- What stands for the types of the engine, whose values are no text: whatever is asked of it is itself.
local engine: any
engine = setmetatable({}, {
	__index = function()
		return engine
	end,
	__call = function()
		return engine
	end,
})

local function load(path: string): any
	if loaded[path] == nil then
		local file = if fs.isFile(`{path}.luau`) then `{path}.luau` else `{path}/init.luau`
		local run = luau.load(fs.readFile(file), {
			debugName = file,
			injectGlobals = true,
			environment = {
				script = node(path),
				require = function(target: any)
					-- What is asked of the engine, such as a package, has no text of ours.
					return if rawget(target, "path") then load(rawget(target, "path")) else engine
				end,
				game = engine,
				Color3 = engine,
				Vector2 = engine,
				Vector3 = engine,
				CFrame = engine,
				Enum = engine,
			},
		})
		loaded[path] = run()
	end
	return loaded[path]
end

local entries: { { key: string, text: string } } = {}

local function add(key: string, text: string)
	if string.find(text, "%a") then
		table.insert(entries, { key = key, text = text })
	end
end

local function walk(key: string, value: any)
	if type(value) == "string" then
		add(key, value)
	elseif type(value) == "table" then
		local names = {}
		for name in value do
			table.insert(names, tostring(name))
		end
		table.sort(names)
		for _, name in names do
			walk(`{key}.{name}`, if value[name] ~= nil then value[name] else value[tonumber(name) :: any])
		end
	end
end

-- Every file of Copy, also those `init` does not name yet.
for _, name in fs.readDir(`{SHARED}/Config/Copy`) do
	local part = string.match(name, "^(.+)%.luau$")
	if part and part ~= "init" then
		walk(part, load(`{SHARED}/Config/Copy/{part}`))
	end
end

-- What the player reads that lives with its numbers and not in Copy.
local shop = load(`{SHARED}/Config/Shop`)
for _, group in { "Products", "Passes" } do
	for key, item in shop[group] do
		add(`Shop.{key}.Name`, item.DisplayName)
		add(`Shop.{key}.Effect`, item.EffectText)
	end
end
for key, upgrade in load(`{SHARED}/Config/Upgrades`) do
	if type(upgrade) == "table" and upgrade.DisplayName then
		add(`Upgrades.{key}`, upgrade.DisplayName)
	end
end
for name in load(`{SHARED}/Config/Biomes`) do
	add(`Biomes.{name}`, name)
end
for name in load(`{SHARED}/Config/Mutations`) do
	add(`Mutations.{name}`, name)
end
local rarities = {}
for _, list in { load(`{SHARED}/Config/Beasts`), load(`{SHARED}/Config/Legendary`).Species } do
	for _, species in list do
		add(`Beasts.{species.id}`, species.name)
		rarities[species.rarity] = true
	end
end
for rarity in rarities do
	add(`Rarities.{rarity}`, rarity)
end

-- What the code writes by itself: the file, the literal that has to be in it still, and what is read on screen.
local LITERALS: { { string } } = {
	{ "src/client/UI/Hud/TreadmillPrompt.luau", '"Train"', "Train" },
	{ "src/client/UI/Hud/TreadmillPrompt.luau", '"Stop"', "Stop" },
	{ "src/client/UI/Hud/TutorialHint.luau", 'lineOf("bring", "Calm")', "Calm" },
	{ "src/client/Controllers/LandmarkView.luau", "`Rebirth {rebirth}`", "Rebirth %d" },
	{ "src/client/UI/Refusal.luau", '"Something went wrong. Try again."', "Something went wrong. Try again." },
	{ "src/server/Services/World/PenShow.luau", "`Rebirths: {rebirths}`", "Rebirths: %d" },
	{ "src/server/Services/World/PenShow.luau", '"Free plot"', "Free plot" },
	{ "src/shared/Infra/Leaderstats.luau", '"Rebirths"', "Rebirths" },
}
for index, literal in LITERALS do
	local file, code, text = literal[1], literal[2], literal[3]
	if not string.find(fs.readFile(file), code, 1, true) then
		error(`{file} no longer says {code}: correct LITERALS`)
	end
	add(`Code.{index}`, text)
end
-- The obstacles of each biome, as BiomesPanel.obstaclesOf joins them.
for name, biome in load(`{SHARED}/Config/Biomes`) do
	local names = { "Potholes" }
	for _, extra in { { biome.Mud, "mud" }, { biome.Rocks, "rocks" }, { biome.Wild, "charging beasts" } } do
		if extra[1] then
			table.insert(names, extra[2])
		end
	end
	local last = table.remove(names) :: string
	add(`Obstacles.{name}`, if #names > 0 then `{table.concat(names, ", ")} and {last}` else last)
end

table.sort(entries, function(a, b)
	return a.key < b.key
end)
fs.writeFile(OUT, serde.encode("json", entries, true) .. "\n")
print(`{#entries} texts in {OUT}`)
