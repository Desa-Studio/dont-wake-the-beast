--!strict
-- Pulse: the one way a screen starts and stops a pulse of Motion on a scale or an outline it holds.
-- The holder keeps the function that stops it, so asking twice never stacks two pulses.
local Motion = require(script.Parent)

-- Whatever remembers the pulse running on one target: a screen's view, a mark.
export type Holder = { stopPulse: (() -> ())? }

local Pulse = {}

-- Makes `target` pulse while `on`, or stops it and gives its value back. Does nothing when it
-- already is as asked.
function Pulse.toggle(holder: Holder, target: UIScale | UIStroke, on: boolean)
	if on and holder.stopPulse == nil then
		holder.stopPulse = Motion.pulse(target)
	elseif not on and holder.stopPulse then
		local stop = holder.stopPulse
		holder.stopPulse = nil
		stop()
	end
end

return Pulse
