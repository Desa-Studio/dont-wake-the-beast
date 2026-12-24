--!strict
-- CameraShot: takes the camera of the player as far as something needs to be seen whole, and gives it back.
-- A shot turns and draws back once, when it starts; from then on the player looks and comes near as they
-- like. The distance goes through the limits of the zoom, which are the player's again once the camera got
-- there. The last shot to start is the one seen; when it stops, the one under it goes on.

-- The two limits of the zoom of a player.
export type Zoom = { CameraMinZoomDistance: number, CameraMaxZoomDistance: number }

export type Look = {
	-- How far the camera goes, in studs, how many degrees up it looks and how long it takes to get there.
	read Studs: number,
	read Pitch: number,
	read Seconds: number,
	-- Whether it also turns to look where -Z goes.
	read Turns: boolean,
	-- Whether who went farther on their own meanwhile stays there when the shot stops.
	read Yields: boolean,
}

type Shot = {
	read key: string,
	read look: Look,
	-- How far the camera was and where it looked when this shot was last put on.
	studs: number,
	from: Vector3,
	elapsed: number,
}

-- What the player had before the first shot: their limits and how far the camera was.
type Own = {
	read camera: Camera,
	read zoom: Zoom,
	read least: number,
	read most: number,
	read studs: number,
	-- The farthest that a shot took the camera since then.
	farthest: number,
}

-- As near as this the player looks through their own eyes, and no nearer than that they get back, in studs.
local FIRST_PERSON, NEAREST = 1.5, 10
-- How much farther than a shot the camera is when the player took it there, in studs.
local MOVED = 1

local CameraShot = {}

-- The shots that are on, the one seen last.
local shots: { Shot } = {}
local own: Own? = nil
-- Whose limits to give back, and which shot had them. It does it in the next step of that one, a frame
-- later: the camera script hears of the limit after this frame, and has to find it there.
local giveBack: Own? = nil
local giver: string? = nil

local function distanceOf(camera: Camera): number
	return (camera.CFrame.Position - camera.Focus.Position).Magnitude
end

local function settle()
	local before = giveBack
	if before then
		giveBack, giver = nil, nil
		before.zoom.CameraMaxZoomDistance = before.most
	end
end

local function indexOf(key: string): number?
	for k, shot in shots do
		if shot.key == key then
			return k
		end
	end
	return nil
end

-- Has `shot` begin again from where `camera` is.
local function put(shot: Shot, camera: Camera, studs: number)
	shot.studs = studs
	shot.from = camera.CFrame.LookVector
	shot.elapsed = 0
end

-- Whether the player looks through their own eyes with `camera`.
function CameraShot.isFirstPerson(camera: Camera): boolean
	return distanceOf(camera) <= FIRST_PERSON
end

-- Starts the shot `key` through `camera`, for the player whose limits are `zoom`. One that is on goes on.
function CameraShot.start(key: string, camera: Camera, zoom: Zoom, look: Look)
	if indexOf(key) then
		return
	end
	-- Who stopped one in this very frame is still as far as it had them.
	local before = giveBack
	settle()
	local studs = if before then before.studs else distanceOf(camera)
	if own == nil then
		own = {
			camera = camera,
			zoom = zoom,
			least = zoom.CameraMinZoomDistance,
			most = zoom.CameraMaxZoomDistance,
			studs = studs,
			farthest = studs,
		}
	end
	local shot: Shot = { key = key, look = look, studs = 0, from = Vector3.zero, elapsed = 0 }
	put(shot, camera, studs)
	table.insert(shots, shot)
	local mine = own
	if mine then
		mine.farthest = math.max(mine.farthest, look.Studs)
	end
end

-- Stops the shot `key`. The one under it is seen again or, without any, the camera is as near as it was.
function CameraShot.stop(key: string)
	local index, before = indexOf(key), own
	if index == nil or before == nil then
		return
	end
	local wasSeen = index == #shots
	local shot = table.remove(shots, index) :: Shot -- Reason: indexOf found it there.
	local under = shots[#shots]
	if under then
		if wasSeen then
			before.zoom.CameraMinZoomDistance = before.least
			put(under, before.camera, distanceOf(before.camera))
		end
		return
	end
	own = nil
	before.zoom.CameraMinZoomDistance = before.least
	if shot.look.Yields and distanceOf(before.camera) > before.farthest + MOVED then
		-- The player went farther on their own: they stay there.
		return
	end
	-- A wall behind the player had the camera nearer than they want it; in first person, they do.
	local wanted = if before.studs > FIRST_PERSON
		then math.max(before.studs, NEAREST)
		else before.studs
	local back = math.clamp(wanted, before.least, before.most)
	-- The camera script comes this near; the limit goes back in the next frame.
	before.zoom.CameraMaxZoomDistance = math.max(back, before.least)
	giveBack, giver = before, key
end

-- Moves the camera on by `seconds` while the shot `key` is the one seen and has not got there.
function CameraShot.step(key: string, seconds: number)
	if giver == key then
		settle()
	end
	local shot, before = shots[#shots], own
	if shot == nil or before == nil or shot.key ~= key then
		return
	end
	local look = shot.look
	if shot.elapsed >= look.Seconds then
		-- It got there: from now on they come nearer if they like.
		before.zoom.CameraMinZoomDistance = before.least
		return
	end
	shot.elapsed = math.min(shot.elapsed + seconds, look.Seconds)
	local share = shot.elapsed / look.Seconds
	local eased = share * share * (3 - 2 * share)
	local near = math.min(look.Studs, before.most)
	if shot.studs < near then
		before.zoom.CameraMinZoomDistance =
			math.max(shot.studs + (near - shot.studs) * eased, before.least)
	end
	local camera = before.camera
	local yaw = math.atan2(-shot.from.X, -shot.from.Z)
	local pitch = math.asin(math.clamp(shot.from.Y, -1, 1))
	local turn = CFrame.fromOrientation(
		pitch + (math.rad(look.Pitch) - pitch) * eased,
		if look.Turns then yaw * (1 - eased) else yaw,
		0
	)
	camera.CFrame = CFrame.new(camera.CFrame.Position) * turn
end

return CameraShot
