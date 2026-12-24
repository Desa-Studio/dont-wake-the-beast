--!strict
-- Stands: the four panels that open from a stand of the player's own plot (decision D05 of spec 005):
-- where each circle and its sign are, in studs from the middle of the front edge of the plot, and how
-- long a player stands in a circle before its window opens.
local InputTypes = require(script.Parent.Parent.Types.Input)

type PanelName = InputTypes.PanelName

-- `At` is the middle of the circle, x to the right of the plot and z towards its back; `Sign`, the
-- middle of the sign, which looks at the plaza turned `Turn` degrees towards the smaller x.
export type Stand = {
	read Panel: PanelName,
	read At: Vector2,
	read Sign: Vector2,
	read Turn: number,
}

export type StandsConfig = {
	-- How wide a circle is, and how much farther a player goes before they are out of it.
	read Size: number,
	read LeaveMargin: number,
	-- How long a player stands still in a circle before its window opens; still is within `StillStuds`:
	-- who walks across it is only on their way.
	read OpenSeconds: number,
	read StillStuds: number,
	read Stands: { Stand },
}

local function stand(panel: PanelName, at: Vector2, sign: Vector2, turn: number): Stand
	return table.freeze({ Panel = panel, At = at, Sign = sign, Turn = turn })
end

-- Between the fence, at 19 studs, and the treadmill, the parked cart with its handle, the delivery and the plate. The
-- signs look at who comes in through the mouth.
local Stands: StandsConfig = table.freeze({
	Size = 5,
	LeaveMargin = 1,
	OpenSeconds = 0.35,
	StillStuds = 2,
	Stands = table.freeze({
		stand("Upgrades", Vector2.new(13.5, 15), Vector2.new(16.6, 17.6), 35),
		stand("Rebirth", Vector2.new(13.5, 5.5), Vector2.new(16.6, 8.1), 35),
		stand("Pen", Vector2.new(-16, 25.2), Vector2.new(-16.4, 28.6), -25),
		stand("Biomes", Vector2.new(-16.1, 4.55), Vector2.new(-18, 8.6), -65),
	}),
})

return Stands
