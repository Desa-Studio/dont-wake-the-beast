--!strict
-- CaptureRules: decides whether a capture attempt is valid and how long it must be held.
local Trip = require(script.Parent.Parent.Config.Trip)
local Beast = require(script.Parent.Parent.Types.Beast)

export type CaptureInput = {
	read distance: number,
	-- From how far the beast may be captured; CaptureDistance unless it is said.
	read reach: number?,
	read freeSlots: number,
	read state: Beast.State,
	read noticedUntil: number?,
	read now: number,
	read lostByMe: boolean,
}

local CaptureRules = {}

-- From how far of a beast a capture may be asked for by who walks at `speed` studs per second: within
-- CaptureDistance on their own screen, which is ahead of the server.
function CaptureRules.askReach(speed: number): number
	return Trip.CaptureDistance + speed * Trip.LagSeconds
end

-- Returns true, or false with the first failing code: too_far, no_room, vanished,
-- not_available, noticed or lost_it. A beast that vanished is Gone, and nobody has it. Time arrives
-- as `now`, never read here.
function CaptureRules.canCapture(input: CaptureInput): (boolean, string?)
	-- Written as "not within reach" so that a NaN distance, which compares false to everything,
	-- is refused instead of let through.
	if not (input.distance <= (input.reach or Trip.CaptureDistance)) then
		return false, "too_far"
	end
	if input.freeSlots < 1 then
		return false, "no_room"
	end
	if input.state == "Gone" then
		return false, "vanished"
	end
	if input.state ~= "Sleeping" and input.state ~= "Loose" then
		return false, "not_available"
	end
	local noticedUntil = input.noticedUntil
	if noticedUntil ~= nil and input.now < noticedUntil then
		return false, "noticed"
	end
	if input.state == "Loose" and input.lostByMe then
		return false, "lost_it"
	end
	return true, nil
end

-- Returns how many seconds the player must hold to capture a beast in `state`: math.huge for a
-- state that cannot be captured, so that no hold is ever long enough.
function CaptureRules.holdSeconds(state: Beast.State): number
	if state == "Loose" then
		return Trip.LooseHoldSeconds
	end
	if state == "Sleeping" then
		return Trip.CaptureHoldSeconds
	end
	return math.huge
end

-- Whether the refusal `code` is of a press that was right but too short: it only had to be held longer.
function CaptureRules.isShort(code: string): boolean
	return code == "too_soon" or code == "no_capture"
end

return CaptureRules
