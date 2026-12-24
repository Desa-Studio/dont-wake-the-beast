--!strict
-- Starts the laboratory when somebody presses Play: the pads in a row, each effect over and over.
-- src/client is here only to be required: nothing of the game runs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

require(ReplicatedStorage:WaitForChild("Lab")).start()
