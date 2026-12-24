--!strict
-- IndexNews: when the button of the index has its mark: while the reward of a biome or of a species waits
-- to be collected, and from a species or a mutation the player never had until they open the index. What the
-- collection brings when it loads is no news.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local CollectionOffers = require(script.Parent.Parent.Panels.CollectionOffers)
local PanelMarks = require(script.Parent.PanelMarks)

type ClientContext = ClientContext.ClientContext

local PANEL: ClientContext.PanelName = "Index"
-- What CollectionOffers answers when no reward waits.
local NO_TAB = ""

local IndexNews = {}

-- How many species and mutations the player has.
local function countOf(ctx: ClientContext): number
	local count = 0
	for _, mutations in ctx.CollectionControls.view().obtained do
		for _ in mutations do
			count += 1
		end
	end
	return count
end

-- Keeps the mark of the index until `trove` is cleaned.
function IndexNews.follow(ctx: ClientContext, trove: Packages.Trove)
	local controls = ctx.CollectionControls
	-- What the player had at the last look, or nil before the collection loads.
	local known: number? = nil
	local isNew = false
	local function look()
		if not controls.isLoaded() then
			return
		end
		local count = countOf(ctx)
		isNew = isNew or (known ~= nil and count > known)
		known = count
		if ctx.PanelControls.current() == PANEL then
			isNew = false
		end
		PanelMarks.set(PANEL, isNew or CollectionOffers.firstTab(ctx, NO_TAB) ~= NO_TAB)
	end
	trove:Connect(controls.Changed, look)
	trove:Connect(ctx.PanelControls.Changed, look)
	look()
end

return IndexNews
