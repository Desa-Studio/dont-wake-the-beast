--!strict
-- Plots: the bed of one tagged plot in the world, still with nobody in it (BedView).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bed = require(ReplicatedStorage.Shared.Config.Bed)
local BedRules = require(ReplicatedStorage.Shared.Rules.BedRules)
local PlotLookRules = require(ReplicatedStorage.Shared.Rules.PlotLookRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Bedding = require(script.Parent.Bedding)
local Sign = require(script.Parent.Sign)
local Sleeper = require(script.Parent.Sleeper)

-- One tagged plot, its bed and who is in it.
export type Plot = {
	read model: Model,
	read index: number,
	read place: CFrame,
	read color: Color3,
	read trove: Packages.Trove,
	read home: Folder,
	-- The wood, and the open blanket on it while nobody lies there.
	read frame: Model,
	read blanket: Model,
	read lamp: PointLight,
	-- What a tap on the bed hits.
	read tap: ClickDetector,
	read sign: Sign.Sign,
	owner: number?,
	nap: BedRules.Nap?,
	sleeper: Sleeper.Sleeper?,
	-- Whether its bed had somebody since the player came, and how long, in seconds, the one that woke up while
	-- they were away has waited to be seen.
	hadNap: boolean,
	waited: number?,
}

-- What shows as far as a bed does: the pen it belongs to.
local PEN = "Pen"

local Plots = {}

-- Puts the bed of plot `index`, tagged on `model`, under `root`, until `connections` is cleaned.
function Plots.new(
	model: Model,
	index: number,
	root: Folder,
	connections: Packages.Trove,
	ctx: ClientContext.ClientContext
): Plot
	local place, color = BedRules.place(index), PlotLookRules.colorOf(index)
	local trove = connections:Extend()
	local home: Folder = trove:Add(Instance.new("Folder"))
	home.Name = `Plot{index}`
	local frame = Bedding.build("Bed", Bed.Frame, color, place)
	local blanket = Bedding.build("Blanket", Bed.Blanket, color, place)
	blanket.Parent = frame
	frame.Parent = home
	local sign = Sign.new(place, home, trove)
	home.Parent = root
	-- Last: from where nobody sees the pen, this takes the bed out of the world.
	ctx.MapPieceView.keep(frame, home, PEN)
	return {
		model = model,
		index = index,
		place = place,
		color = color,
		trove = trove,
		home = home,
		frame = frame,
		blanket = blanket,
		lamp = Bedding.lamp(frame, place),
		tap = Bedding.tap(home, place, function()
			ctx.PanelControls.open("Pen")
		end),
		sign = sign,
		owner = nil,
		nap = nil,
		sleeper = nil,
		hadNap = false,
		waited = nil,
	}
end

return Plots
