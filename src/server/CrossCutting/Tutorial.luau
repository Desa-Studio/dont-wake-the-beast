--!strict
-- Tutorial: follows the six steps of a new player by what the server sees them do, and tells their
-- client what comes next and where (decision D90). It listens to the domain, which does not know
-- it. The only module that writes `profile.tutorialStep`. A skeleton until R001-T079: nobody
-- advances and no client hears of it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type Session = Context.Session

local stepDone: Packages.Signal<Session, number> = Signal.new()

local Tutorial = {}

Tutorial.name = "Tutorial"

-- Fires with 0 once the player of a new profile sees the game, then with each step done.
Tutorial.StepDone = stepDone

-- Stores dependencies. Must not yield.
function Tutorial.init(_context: Context.ServerContext) end

function Tutorial.start() end

-- The steps the player of `session` did, 0 to 6; 0 without a profile.
function Tutorial.stepOf(session: Session): number
	local profile = session.profile
	return if profile then profile.tutorialStep else 0
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.TutorialService = Tutorial

return service
