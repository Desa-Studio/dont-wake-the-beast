--!strict
-- PlotLook: what is drawn on a plot for one look of its pen (spec 007, P1). Everything goes
-- from the middle of the front edge of the plot: x to its right, y up from the ground and z towards its
-- back, as in the world.
local Block = require(script.Parent.Block)

export type Block = Block.Block

-- A piece of Config/MapPieces.
export type Piece = {
	read Piece: string,
	read At: Vector3,
	-- In degrees, seen from above against the clock.
	read Turn: number,
	read Scale: number,
	-- Whether it takes the colour of the plot; if not, it comes with its own.
	read Owned: boolean?,
}

export type Set = {
	read Blocks: { Block.Block },
	read Pieces: { Piece },
}

export type Look = {
	-- The rebirths from which a pen looks like this.
	read From: number,
	-- What stands on the plot.
	read Pen: Set,
	-- What stands for it, unlit, on the pen of who does not have it yet. Around its own middle, on y = 0.
	read Token: Set,
}

return {}
