--!strict
-- HazardTips: tells a player what they have just got into the first time they do it with a beast: a pothole, a
-- pool of mud or a rock (spec 011, AH); and that running is loud, the first time a beast hears them (spec 014,
-- DM). Once each in a lifetime: what they were told is in their profile. It only listens.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

type ServerContext = Context.ServerContext
type Session = Context.Session

local HazardTips = {}

HazardTips.name = "HazardTips"

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()

-- Tells the player of `session` of `obstacle`, unless they were told already.
local function tell(session: Session, obstacle: TripTypes.Tip)
	local profile = session.profile
	if profile == nil then
		return
	end
	local saved = profile.metHazards
	-- It has no version of its own (Types/Profile): what is not a list starts over.
	local met: { [string]: boolean } = if type(saved) == "table" then saved else {}
	if met[obstacle] == true then
		return
	end
	met[obstacle] = true
	profile.metHazards = met
	local notice: TripTypes.Notice = { kind = "watch", obstacle = obstacle }
	ctx.deps.net.sendNotice(session.player, notice)
end

-- Stores dependencies. Must not yield.
function HazardTips.init(context: ServerContext)
	ctx = context
end

-- Listens to what the players with a beast get into, and to who is heard with empty hands: whoever carries
-- one runs home, and should.
function HazardTips.start()
	connections:Connect(ctx.Hazards.Bumped, function(session: Session, hazard: TripTypes.Hazard)
		if hazard == "pothole" then
			tell(session, "pothole")
		elseif hazard == "rock" then
			tell(session, "rock")
		end
	end)
	connections:Connect(ctx.Hazards.Waded, function(session: Session)
		tell(session, "mud")
	end)
	connections:Connect(ctx.Beasts.Heard, function(session: Session)
		if ctx.Trip.countOf(session) == 0 then
			tell(session, "noise")
		end
	end)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.HazardTipsService = HazardTips

return service
