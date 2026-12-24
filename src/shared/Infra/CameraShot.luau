--!strict
-- CameraShot: takes the camera of the player as far as something needs to be seen whole, and gives it back.
-- A shot turns and draws back once, when it starts; from then on the player looks and comes near as they
-- like. The distance goes through the limits of the zoom, which are the player's again once the camera got
-- there. The last shot to start is the one seen; when it stops, the one under it goes on. The way back is
-- quick and only through the farthest limit: meanwhile the player looks around and comes nearer freely.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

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

-- The camera on its way back to `studs` from `from`, after the shot `key`, whose steps move it.
type Return = {
	read own: Own,
	read key: string,
	read from: number,
	read studs: number,
	elapsed: number,
	-- Where the camera looked at in the last step.
	focus: Vector3,
	-- Stops listening to the zoom of the player.
	read deafen: () -> (),
}

-- As near as this the player looks through their own eyes, and no nearer than that they get back, in studs.
local FIRST_PERSON, NEAREST = 1.5, 10
-- How much farther than a shot the camera is when the player took it there, in studs.
local MOVED = 1
-- How long the way back takes. A focus that goes farther than LEAP studs in one step did not walk.
local BACK_SECONDS, LEAP = 0.3, 20
-- Nearer than this to where it goes back, in studs, there is nothing to see.
local NEAR = 0.1

local CameraShot = {}

-- The shots that are on, the one seen last.
local shots: { Shot } = {}
local own: Own? = nil
local returning: Return? = nil

local function distanceOf(camera: Camera): number
	return (camera.CFrame.Position - camera.Focus.Position).Magnitude
end

-- Whether the player asked Roblox for less motion. A spec gives another.
function CameraShot.isStill(): boolean
	return GuiService.ReducedMotionEnabled
end

-- Gives back the farthest limit, wherever the camera is on its way.
local function release()
	local current = returning
	if current then
		returning = nil
		current.deafen()
		current.own.zoom.CameraMaxZoomDistance = current.own.most
	end
end

-- Leaves the camera where it is on its way back, because the player moved the zoom.
function CameraShot.yield()
	local current = returning
	if current and current.elapsed < BACK_SECONDS then
		release()
	end
end

-- Calls CameraShot.yield when the player turns the wheel, and returns how to stop. Fingers do not count: one on
-- the stick and one that looks around pass for a pinch. They come nearer all the same, and go farther once
-- the camera is back.
local function listen(): () -> ()
	local wheel = UserInputService.PointerAction:Connect(
		function(turn: number, _pan: Vector2, _pinch: number, isTaken: boolean)
			if turn ~= 0 and not isTaken then
				CameraShot.yield()
			end
		end
	)
	return function()
		wheel:Disconnect()
	end
end

-- Whether a film has the camera: where it is then says nothing of the player.
local function isFilming(camera: Camera): boolean
	return camera.CameraType == Enum.CameraType.Scriptable
end

local function isDead(camera: Camera): boolean
	local subject = camera.CameraSubject
	return subject ~= nil and subject:IsA("Humanoid") and subject.Health <= 0
end

-- Starts taking the camera back to `studs`. It gets there at once when there is no way to show.
local function comeBack(key: string, before: Own, studs: number)
	release()
	local camera = before.camera
	local from = distanceOf(camera)
	local isShown = not isFilming(camera) and not CameraShot.isStill()
	local glides = isShown and from > studs + NEAR and not isDead(camera)
	returning = {
		own = before,
		key = key,
		from = from,
		studs = studs,
		elapsed = if glides then 0 else BACK_SECONDS,
		focus = camera.Focus.Position,
		deafen = listen(),
	}
	before.zoom.CameraMaxZoomDistance = if glides then from else studs
end

-- Moves the camera on its way back by `seconds`. The limit goes back a step after it got there: the camera
-- script hears of it after the frame, and has to find it there.
local function glide(current: Return, seconds: number)
	local camera = current.own.camera
	if current.elapsed >= BACK_SECONDS then
		release()
		return
	elseif isFilming(camera) then
		-- A film has the camera: it goes on after it.
		return
	end
	local focus = camera.Focus.Position
	local isElsewhere = (focus - current.focus).Magnitude > LEAP or isDead(camera)
	current.focus = focus
	current.elapsed = if isElsewhere
		then BACK_SECONDS
		else math.min(current.elapsed + seconds, BACK_SECONDS)
	local share = current.elapsed / BACK_SECONDS
	local eased = share * share * (3 - 2 * share)
	current.own.zoom.CameraMaxZoomDistance = current.from + (current.studs - current.from) * eased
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
	-- Who is still on the way back had the camera where they go, not where it is.
	local before = if returning then returning.own else nil
	release()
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
			local studs = distanceOf(before.camera)
			put(under, before.camera, studs)
			local near = math.clamp(under.look.Studs, before.studs, before.most)
			if studs > near then
				comeBack(key, before, near)
			end
		end
		return
	end
	own = nil
	before.zoom.CameraMinZoomDistance = before.least
	local isFarther = distanceOf(before.camera) > before.farthest + MOVED
	if shot.look.Yields and isFarther and not isFilming(before.camera) then
		-- The player went farther on their own: they stay there.
		return
	end
	-- A wall behind the player had the camera nearer than they want it; in first person, they do.
	local wanted = if before.studs > FIRST_PERSON
		then math.max(before.studs, NEAREST)
		else before.studs
	local back = math.clamp(wanted, before.least, before.most)
	comeBack(key, before, back)
end

-- Moves the camera on by `seconds`: to where the shot `key` has it, while it is the one seen and has not
-- got there, or back from it.
function CameraShot.step(key: string, seconds: number)
	local current = returning
	if current and current.key == key then
		glide(current, seconds)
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
