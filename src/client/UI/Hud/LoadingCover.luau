--!strict
-- LoadingCover: when what covers the screen since before the client goes up (T6 of spec 008, H of spec 009): once the
-- pieces of the map have had a moment to stand and the player is somewhere, and after `Most` seconds at most: a world
-- half drawn is better than no game. It draws nothing: the cover is the one of ReplicatedFirst.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CoverLook = require(ReplicatedFirst.First.CoverLook)
local FirstCover = require(ReplicatedFirst.First.FirstCover)
local Trove = require(ReplicatedStorage.Packages.Trove)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Layers = require(script.Parent.Parent.Primitives.Layers)

type ClientContext = ClientContext.ClientContext

local NAME = "LoadingCover"
local LOOK = CoverLook.Cover

local LoadingCover = {}

-- Whether there is something to see: the pieces of the map came and the player stands somewhere.
local function isDrawn(ctx: ClientContext): boolean
	local ownPosition = ctx.deps.ownPosition
	return ctx.MapPieceView.isReady() and ownPosition ~= nil and ownPosition() ~= nil
end

-- Has `cover` stay until the world is drawn.
local function follow(cover: FirstCover.Handle, ctx: ClientContext, trove: Packages.Trove)
	local clock, frame = ctx.deps.clock, ctx.deps.frame
	if clock == nil or frame == nil then
		cover.leave()
		return
	end
	cover.take(LOOK.Most)
	local drawnAt: number? = nil
	local watch = trove:Extend()
	watch:Connect(frame, function()
		debug.profilebegin(NAME)
		local now = clock()
		if drawnAt == nil and isDrawn(ctx) then
			drawnAt = now
		end
		local isReady = drawnAt ~= nil and now >= drawnAt + LOOK.Settle
		if isReady then
			cover.leave()
		end
		-- Its time may be over before the world is drawn.
		if isReady or FirstCover.current() ~= cover then
			watch:Clean()
		end
		debug.profileend()
	end)
end

-- Follows the cover, if it is still there; what it puts under `parent` shows nothing.
function LoadingCover.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.Visible = false
	local cover = FirstCover.current()
	if cover then
		follow(cover, ctx, trove)
	end
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return LoadingCover
