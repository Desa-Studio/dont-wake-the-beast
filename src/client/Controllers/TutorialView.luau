--!strict
-- TutorialView: the step of the tutorial in course, and the arrow in the world over where it takes
-- the player (decision D90). A skeleton until R001-T108: no step ever arrives.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)

local changed: Packages.Signal<Tutorial.TutorialView?> = Signal.new()

local TutorialView = {}

TutorialView.name = "TutorialView"

-- Fires with the step in course, or nil once the tutorial is done.
TutorialView.Changed = changed

-- Stores dependencies and creates state. Must not yield.
function TutorialView.init(_context: ClientContext.ClientContext) end

function TutorialView.start() end

-- The step in course, or nil while there is no tutorial.
function TutorialView.view(): Tutorial.TutorialView?
	return nil
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.TutorialViewController = TutorialView

return controller
