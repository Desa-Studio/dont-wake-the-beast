--!strict
-- PenShow: what every client sees of the pen on each plot. On the plot's model, the owner and the
-- coins on the pen as a function of time (`OwnerUserId`, `CoinsValue`, `CoinsAt`, `CoinsRate`) and
-- the owner's `Rebirths`, and who sleeps in the Dream Bed, as Controllers/BedView/Naps reads it;
-- in its folder `PenBeasts`, an invisible part per beast on the spot of WorldLayout.penSpots that
-- Rules/PenSpotRules gives it, with its `Species`, `Mutation` and `Size`; and on the sign, the
-- owner's name, the coins per second and the owner's rebirths.
-- World tells it what to show, only when something changes (guide, "Red y autoridad", 9).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local DreamRules = require(ReplicatedStorage.Shared.Rules.DreamRules)
local PenSpotRules = require(ReplicatedStorage.Shared.Rules.PenSpotRules)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Map = require(script.Parent.Map)

-- What a plot with an owner shows. `coins`, `rate` and `rebirths` are nil when nobody knows them,
-- such as in a test that boots World without Pen or Rebirth.
export type View = {
	read userId: number,
	read name: string,
	read entries: { Economy.PenEntry },
	read coins: Economy.Uncollected?,
	read rate: number?,
	read rebirths: number?,
	-- The beast in the Dream Bed (spec 010, P): the bed shows it, and the pen does not.
	read bed: Economy.Bed?,
}

-- One plot of the map: its model, the folder of its beasts, who is on which of its spots and the part of
-- each one, its sign.
type Shown = {
	model: Model,
	beasts: Folder,
	spots: { WorldLayout.Point },
	held: { PenSpotRules.Held },
	parts: { [PenSpotRules.Held]: Part },
	labels: Map.SignLabels?,
	view: View?,
}

local FREE_SIGN = "Free plot"
local BEASTS_FOLDER = "PenBeasts"
-- The size of a normal beast's stand-in and the height of its middle: those of the grey body of
-- Services/Beasts/Models, so a drawing pivoted on it stands on the ground as in the wild.
local BEAST_SIZE = Vector3.new(3, 2, 4)
local BEAST_LIFT = 1
local SIZE = CreatureView.SizeAttribute

local PenShow = {}

local shown: { [number]: Shown } = {}

-- An invisible part for the beast `entry` on `spot`, which nothing bumps into, hits or touches.
local function standIn(at: number, spot: WorldLayout.Point, entry: Economy.PenEntry): Part
	local part, scale = Instance.new("Part"), SizeRules.scale(entry.size)
	part.Name = `PenBeast{at}`
	part.Size = BEAST_SIZE * scale
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	-- Facing the plaza, towards the smaller z, as the plot does.
	part.CFrame = CFrame.new(spot.x, BEAST_LIFT * scale, spot.z)
	part:SetAttribute("Species", entry.species)
	part:SetAttribute("Mutation", entry.mutation)
	part:SetAttribute(SIZE, entry.size)
	return part
end

-- Makes the parts of the plot match `entries`: a beast that stays keeps its part on its spot, one that
-- left takes it along and a new one brings its own, so a client only has to follow which parts come
-- and go. A pen loaded above the spots there are (decision D64) shows the first ones.
local function showBeasts(plot: Shown, entries: { Economy.PenEntry })
	local before, parts = plot.parts, {}
	plot.held = PenSpotRules.settle(plot.held, entries, #plot.spots)
	for _, beast in plot.held do
		parts[beast], before[beast] = before[beast], nil
	end
	for _, part in before do
		part:Destroy()
	end
	for _, beast in plot.held do
		if parts[beast] == nil then
			local made = standIn(beast.spot, plot.spots[beast.spot], beast.entry)
			made.Parent = plot.beasts
			parts[beast] = made
		end
	end
	plot.parts = parts
end

-- Writes the owner and the coins of `view` on the model of the plot, or takes them away.
local function showCoins(model: Model, view: View?)
	local coins = if view then view.coins else nil
	model:SetAttribute("OwnerUserId", if view then view.userId else nil)
	model:SetAttribute("CoinsValue", if coins then coins.value else nil)
	model:SetAttribute("CoinsAt", if coins then coins.at else nil)
	model:SetAttribute("CoinsRate", if coins then coins.rate else nil)
end

-- Writes the owner's rebirths on the model of the plot, which give the pen its look on every client
-- (Config/PlotLooks), or takes them away.
local function showRebirths(model: Model, view: View?)
	model:SetAttribute("Rebirths", if view then view.rebirths else nil)
end

-- Writes on the model of the plot who sleeps in the bed of `view`, how it wakes up and when, or takes it away.
local function showBed(model: Model, view: View?)
	local bed = if view then view.bed else nil
	local entry = if bed then bed.entry else nil
	model:SetAttribute("NapSpecies", if entry then entry.species else nil)
	model:SetAttribute("NapMutation", if entry then entry.mutation else nil)
	model:SetAttribute("NapSize", if entry then entry.size else nil)
	model:SetAttribute("NapGrown", if entry then DreamRules.grown(entry).size else nil)
	model:SetAttribute("NapUntil", if bed then bed.wakesAt else nil)
end

-- The beasts of `view` that are in the pen: all but the one in the bed.
local function inPen(view: View): { Economy.PenEntry }
	if view.bed == nil then
		return view.entries
	end
	local entries = table.clone(view.entries)
	table.remove(entries, view.bed.index)
	return entries
end

local function showSign(plot: Shown)
	local labels, view = plot.labels, plot.view
	if labels == nil then
		return
	end
	local rate = if view then view.rate else nil
	local rebirths = if view then view.rebirths else nil
	labels.name.Text = if view then view.name else FREE_SIGN
	labels.rate.Text = if rate then `{Format.thousands(rate, 1)}/s` else ""
	labels.rebirths.Text = if rebirths then `Rebirths: {rebirths}` else ""
end

-- Takes the model of plot `index` as the map builds it, with a folder for its beasts.
function PenShow.plot(index: number, model: Model)
	local beasts = Instance.new("Folder")
	beasts.Name = BEASTS_FOLDER
	beasts.Parent = model
	shown[index] = {
		model = model,
		beasts = beasts,
		spots = WorldLayout.penSpots(index),
		held = {},
		parts = {},
		labels = nil,
		view = nil,
	}
end

-- Takes the labels of the sign of plot `index` once the sign exists, and writes them.
function PenShow.sign(index: number, labels: Map.SignLabels)
	local plot = shown[index]
	if plot then
		plot.labels = labels
		showSign(plot)
	end
end

-- Whether the map built plot `index`, so there is something to show it on.
function PenShow.has(index: number): boolean
	return shown[index] ~= nil
end

-- Shows `view` on plot `index`, or a free plot with nil: no owner, no coins, no beasts. Does
-- nothing for a plot the map has not built.
function PenShow.write(index: number, view: View?)
	local plot = shown[index]
	if plot == nil then
		return
	end
	plot.view = view
	showBeasts(plot, if view then inPen(view) else {})
	showBed(plot.model, view)
	showCoins(plot.model, view)
	showRebirths(plot.model, view)
	showSign(plot)
end

return PenShow
