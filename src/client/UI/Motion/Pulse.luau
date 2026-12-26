--!strict
-- Pulse: the one way a screen starts and stops a pulse of Motion on a scale or an outline it holds.
-- The holder keeps the function that stops it, so asking twice never stacks two pulses.
local Motion = require(script.Parent)

-- Whatever remembers the pulse running on one target: a screen's view, a mark.
export type Holder = { stopPulse: (() -> ())? }

local Pulse = {}

-- The turns of what calls the player to press it: of those on the screen only the first pulses, and the rest wait still
-- (spec 012, BH). What pulses for another reason takes no turn.
Pulse.Turns = table.freeze({ Window = 1, Goal = 2, Treadmill = 3, Invite = 4, Shop = 5, Mark = 6 })

-- Makes `target` pulse while `on`, in its `turn` if it has one, or stops it and gives its value back. Does nothing
-- when it already is as asked.
function Pulse.toggle(holder: Holder, target: UIScale | UIStroke, on: boolean, turn: number?)
	if on and holder.stopPulse == nil then
		holder.stopPulse = Motion.pulse(target, turn)
	elseif not on and holder.stopPulse then
		local stop = holder.stopPulse
		holder.stopPulse = nil
		stop()
	end
end

return Pulse
