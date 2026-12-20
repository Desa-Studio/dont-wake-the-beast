-- Trial P6 of spec 002: the Snorehorn asleep as one body that breathes by changing size, and the
-- swap for its rigid pieces when it wakes. Throwaway: it imitates what CreatureDrawings would do
-- (one loop a frame, tables used again, one Workspace:BulkMoveTo) to answer three questions in
-- the engine. See P6-respirar-y-despertar.md.
--
-- How it was run, in the lab place «DWTB Creature Lab», through the Studio MCP:
--   1. The DATA table below, which export.py writes, went into a ModuleScript
--      ReplicatedStorage.P6Data, and everything under it into ReplicatedStorage.P6Harness, which
--      began with `local DATA = require(script.Parent.P6Data)`. Tracks that export.py writes
--      twice went in once: the two front legs of a gesture, and the legs of B, which are those of
--      A. A sum of every key was checked against export.py's.
--   2. In Play, with Players.CharacterAutoLoads off, execute_luau on the client called it:
--        local H = require(game.ReplicatedStorage.P6Harness)
--        H.build(1)  H.camera(12, 35, 17)  H.breathing()        -- a video of the breath
--        H.wake({ "A", "B", "C" }, 3, 1.2)                      -- a video of the three wake-ups
--        H.build(40)  H.overview()  H.cost("breathe", 30)       -- the cost, variant by variant
--        H.build(40, true)                                      -- the same with the body in two
--      and, in Edit, H.state{...} before each screen capture.
--   3. Both modules were taken out of the place afterwards.

local DATA = {
	Height = 4.5,
	Fps = 15,
	Breath = { Seconds = 4, Inhale = 1.6, Taller = 0.025, Wider = 0.015 },
	-- The meshes of the sleeping body: the middle of the box of each, and its size.
	Asleep = {
		SleepBody = { Centre = Vector3.new(0.264, 1.6706, -0.3907), Size = Vector3.new(3.09, 3.3412, 5.5041) },
		SleepGlow = { Centre = Vector3.new(0.128, 1.9618, -2.6206), Size = Vector3.new(0.972, 1.5388, 0.9805) },
		SleepTrunk = { Centre = Vector3.new(0.1375, 1.6711, 0.0514), Size = Vector3.new(2.8371, 3.3402, 4.4932) },
		SleepStill = { Centre = Vector3.new(0.271, 1.0344, -0.3907), Size = Vector3.new(3.0758, 2.0688, 5.5041) },
	},
	-- The point the body swells about: the middle of the box of the whole body, on the ground.
	About = Vector3.new(0.264, 0, -0.3907),
	-- The pieces, parents first: the pivot of the bone and, from it, the middle of the mesh.
	Pieces = {
		{ Name = "Body", Parent = nil, Pivot = Vector3.new(0, 2.3, 0.3), Offset = Vector3.new(0.0035, 0.3717, -0.338), Size = Vector3.new(2.6053, 3.4667, 4.6851), Glow = false },
		{ Name = "Head", Parent = "Body", Pivot = Vector3.new(0, 2.4, -2.35), Offset = Vector3.new(0.0058, -0.3037, -0.2287), Size = Vector3.new(1.7366, 1.9425, 1.7953), Glow = false },
		{ Name = "LegFL", Parent = "Body", Pivot = Vector3.new(-0.86, 1.68, -0.98), Offset = Vector3.new(-0.0024, -0.648, 0.0525), Size = Vector3.new(0.7788, 2.0795, 1.0103), Glow = false },
		{ Name = "LegFR", Parent = "Body", Pivot = Vector3.new(0.86, 1.68, -0.98), Offset = Vector3.new(0.0085, -0.6444, 0.0676), Size = Vector3.new(0.8033, 2.0837, 0.9902), Glow = false },
		{ Name = "LegBL", Parent = "Body", Pivot = Vector3.new(-0.76, 1.65, 1.42), Offset = Vector3.new(0.0142, -0.6429, -0.0633), Size = Vector3.new(0.8069, 2.0375, 1.0586), Glow = false },
		{ Name = "LegBR", Parent = "Body", Pivot = Vector3.new(0.76, 1.65, 1.42), Offset = Vector3.new(-0.0008, -0.6335, -0.0943), Size = Vector3.new(0.7752, 2.0244, 1.0271), Glow = false },
		{ Name = "Tail", Parent = "Body", Pivot = Vector3.new(0, 2.55, 2.1), Offset = Vector3.new(0.0039, -0.5063, 0.108), Size = Vector3.new(0.3375, 1.3138, 0.535), Glow = false },
		{ Name = "Horn", Parent = "Head", Pivot = Vector3.new(0, 2.92, -2.5), Offset = Vector3.new(-0.0016, 0.3326, -0.5267), Size = Vector3.new(0.83, 1.5251, 1.8405), Glow = true },
		{ Name = "Eyes", Parent = "Head", Pivot = Vector3.new(0, 2.54, -2.7), Offset = Vector3.new(0.002, 0.0019, 0.1254), Size = Vector3.new(1.1524, 0.1911, 0.1582), Glow = true },
	},
	-- The posture the pieces rise from: rx, ry, rz in degrees, then tx, ty, tz in studs.
	Rising = {
		Body = { -6, 0, 4, 0, -1.03, 0 },
		Head = { 21, -8, 0, 0, 0, 0 },
		LegFL = { 75, 0, 0, 0, 0, 0 },
		LegFR = { 75, 0, 0, 0, 0, 0 },
		LegBL = { 70, 0, 40, 0, 0, 0 },
		LegBR = { 65, 0, -12, 0, 0, 0 },
	},
	-- Awake with each opening gesture: 16 keys of six numbers per bone that moves.
	Awake = {
		A = {
			Body = { -6, 0, 4, 0, -1.03, 0, -5.924, 0, 3.949, 0, -1.017, 0, -5.708, 0, 3.806, 0, -0.98, 0, -5.376, 0, 3.584, 0, -0.923, 0, -4.948, 0, 3.298, 0, -0.849, 0, -4.444, 0, 2.963, 0, -0.763, 0, -3.888, 0, 2.592, 0, -0.667, 0, -3.3, 0, 2.2, 0, -0.566, 0, -2.7, 0, 1.8, 0, -0.464, 0, -2.112, 0, 1.408, 0, -0.363, 0, -1.556, 0, 1.037, 0, -0.267, 0, -1.052, 0, 0.702, 0, -0.181, 0, -0.624, 0, 0.416, 0, -0.107, 0, -0.292, 0, 0.194, 0, -0.05, 0, -0.076, 0, 0.051, 0, -0.013, 0, 0, 0, 0, 0, 0, 0 },
			Head = { 21, -8, 0, 0, 0, 0, 20.732, 1.812, 0, 0, 0, 0, 19.98, 4.456, 0, 0, 0, 0, 18.816, -0.585, 0, 0, 0, 0, 17.316, -8.731, 0, 0, 0, 0, 15.556, -14.009, 0, 0, 0, 0, 13.608, -13.173, 0, 0, 0, 0, 11.548, -7.436, 0, 0, 0, 0, 9.452, -0.943, 0, 0, 0, 0, 7.392, 2.51, 0, 0, 0, 0, 5.444, 1.967, 0, 0, 0, 0, 3.684, -0.627, 0, 0, 0, 0, 2.184, -2.478, 0, 0, 0, 0, 1.02, -2.245, 0, 0, 0, 0, 0.268, -0.796, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
			LegFL = { 75, 0, 0, 0, 0, 0, 74.044, 0, 0, 0, 0, 0, 71.356, 0, 0, 0, 0, 0, 67.2, 0, 0, 0, 0, 0, 61.844, 0, 0, 0, 0, 0, 55.556, 0, 0, 0, 0, 0, 48.6, 0, 0, 0, 0, 0, 41.244, 0, 0, 0, 0, 0, 33.756, 0, 0, 0, 0, 0, 26.4, 0, 0, 0, 0, 0, 19.444, 0, 0, 0, 0, 0, 13.156, 0, 0, 0, 0, 0, 7.8, 0, 0, 0, 0, 0, 3.644, 0, 0, 0, 0, 0, 0.956, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
			LegFR = { 75, 0, 0, 0, 0, 0, 74.044, 0, 0, 0, 0, 0, 71.356, 0, 0, 0, 0, 0, 67.2, 0, 0, 0, 0, 0, 61.844, 0, 0, 0, 0, 0, 55.556, 0, 0, 0, 0, 0, 48.6, 0, 0, 0, 0, 0, 41.244, 0, 0, 0, 0, 0, 33.756, 0, 0, 0, 0, 0, 26.4, 0, 0, 0, 0, 0, 19.444, 0, 0, 0, 0, 0, 13.156, 0, 0, 0, 0, 0, 7.8, 0, 0, 0, 0, 0, 3.644, 0, 0, 0, 0, 0, 0.956, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
			LegBL = { 70, 0, 40, 0, 0, 0, 69.108, 0, 39.49, 0, 0, 0, 66.599, 0, 38.056, 0, 0, 0, 62.72, 0, 35.84, 0, 0, 0, 57.721, 0, 32.984, 0, 0, 0, 51.852, 0, 29.63, 0, 0, 0, 45.36, 0, 25.92, 0, 0, 0, 38.495, 0, 21.997, 0, 0, 0, 31.505, 0, 18.003, 0, 0, 0, 24.64, 0, 14.08, 0, 0, 0, 18.148, 0, 10.37, 0, 0, 0, 12.279, 0, 7.016, 0, 0, 0, 7.28, 0, 4.16, 0, 0, 0, 3.401, 0, 1.944, 0, 0, 0, 0.892, 0, 0.51, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
			LegBR = { 65, 0, -12, 0, 0, 0, 64.172, 0, -11.847, 0, 0, 0, 61.841, 0, -11.417, 0, 0, 0, 58.24, 0, -10.752, 0, 0, 0, 53.599, 0, -9.895, 0, 0, 0, 48.148, 0, -8.889, 0, 0, 0, 42.12, 0, -7.776, 0, 0, 0, 35.745, 0, -6.599, 0, 0, 0, 29.255, 0, -5.401, 0, 0, 0, 22.88, 0, -4.224, 0, 0, 0, 16.852, 0, -3.111, 0, 0, 0, 11.401, 0, -2.105, 0, 0, 0, 6.76, 0, -1.248, 0, 0, 0, 3.159, 0, -0.583, 0, 0, 0, 0.828, 0, -0.153, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
		},
		B = {
			Body = { -6, 0, 4, 0, -1.03, 0, -5.924, 0, 3.949, 0, -0.867, 0, -5.708, 0, 3.806, 0, -0.74, 0, -5.376, 0, 3.584, 0, -0.653, 0, -4.948, 0, 3.298, 0, -0.585, 0, -4.444, 0, 2.963, 0, -0.513, 0, -3.888, 0, 2.592, 0, -0.44, 0, -3.3, 0, 2.2, 0, -0.366, 0, -2.7, 0, 1.8, 0, -0.295, 0, -2.112, 0, 1.408, 0, -0.228, 0, -1.556, 0, 1.037, 0, -0.165, 0, -1.052, 0, 0.702, 0, -0.111, 0, -0.624, 0, 0.416, 0, -0.065, 0, -0.292, 0, 0.194, 0, -0.03, 0, -0.076, 0, 0.051, 0, -0.008, 0, 0, 0, 0, 0, 0, 0 },
			Head = { 21, -8, 0, 0, 0, 0, 24.066, 1.812, 0, 0, 0, 0, 25.313, 4.456, 0, 0, 0, 0, 24.816, -0.585, 0, 0, 0, 0, 23.198, -8.731, 0, 0, 0, 0, 21.111, -14.009, 0, 0, 0, 0, 18.67, -13.173, 0, 0, 0, 0, 15.993, -7.436, 0, 0, 0, 0, 13.195, -0.943, 0, 0, 0, 0, 10.392, 2.51, 0, 0, 0, 0, 7.701, 1.967, 0, 0, 0, 0, 5.239, -0.627, 0, 0, 0, 0, 3.121, -2.478, 0, 0, 0, 0, 1.465, -2.245, 0, 0, 0, 0, 0.386, -0.796, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
			LegFL = { 75, 0, 0, 0, 0, 0, 74.044, 0, 0, 0, 0, 0, 71.356, 0, 0, 0, 0, 0, 67.2, 0, 0, 0, 0, 0, 61.844, 0, 0, 0, 0, 0, 55.556, 0, 0, 0, 0, 0, 48.6, 0, 0, 0, 0, 0, 41.244, 0, 0, 0, 0, 0, 33.756, 0, 0, 0, 0, 0, 26.4, 0, 0, 0, 0, 0, 19.444, 0, 0, 0, 0, 0, 13.156, 0, 0, 0, 0, 0, 7.8, 0, 0, 0, 0, 0, 3.644, 0, 0, 0, 0, 0, 0.956, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
			LegFR = { 75, 0, 0, 0, 0, 0, 74.044, 0, 0, 0, 0, 0, 71.356, 0, 0, 0, 0, 0, 67.2, 0, 0, 0, 0, 0, 61.844, 0, 0, 0, 0, 0, 55.556, 0, 0, 0, 0, 0, 48.6, 0, 0, 0, 0, 0, 41.244, 0, 0, 0, 0, 0, 33.756, 0, 0, 0, 0, 0, 26.4, 0, 0, 0, 0, 0, 19.444, 0, 0, 0, 0, 0, 13.156, 0, 0, 0, 0, 0, 7.8, 0, 0, 0, 0, 0, 3.644, 0, 0, 0, 0, 0, 0.956, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
			LegBL = { 70, 0, 40, 0, 0, 0, 69.108, 0, 39.49, 0, 0, 0, 66.599, 0, 38.056, 0, 0, 0, 62.72, 0, 35.84, 0, 0, 0, 57.721, 0, 32.984, 0, 0, 0, 51.852, 0, 29.63, 0, 0, 0, 45.36, 0, 25.92, 0, 0, 0, 38.495, 0, 21.997, 0, 0, 0, 31.505, 0, 18.003, 0, 0, 0, 24.64, 0, 14.08, 0, 0, 0, 18.148, 0, 10.37, 0, 0, 0, 12.279, 0, 7.016, 0, 0, 0, 7.28, 0, 4.16, 0, 0, 0, 3.401, 0, 1.944, 0, 0, 0, 0.892, 0, 0.51, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
			LegBR = { 65, 0, -12, 0, 0, 0, 64.172, 0, -11.847, 0, 0, 0, 61.841, 0, -11.417, 0, 0, 0, 58.24, 0, -10.752, 0, 0, 0, 53.599, 0, -9.895, 0, 0, 0, 48.148, 0, -8.889, 0, 0, 0, 42.12, 0, -7.776, 0, 0, 0, 35.745, 0, -6.599, 0, 0, 0, 29.255, 0, -5.401, 0, 0, 0, 22.88, 0, -4.224, 0, 0, 0, 16.852, 0, -3.111, 0, 0, 0, 11.401, 0, -2.105, 0, 0, 0, 6.76, 0, -1.248, 0, 0, 0, 3.159, 0, -0.583, 0, 0, 0, 0.828, 0, -0.153, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
		},
		C = {
			Body = { -6, 0, 4, 0, -1.03, 0, -6, 0, 4, 0, -1.03, 0, -5.913, 0, 3.942, 0, -1.015, 0, -5.668, 0, 3.778, 0, -0.973, 0, -5.292, 0, 3.528, 0, -0.908, 0, -4.81, 0, 3.207, 0, -0.826, 0, -4.251, 0, 2.834, 0, -0.73, 0, -3.638, 0, 2.426, 0, -0.625, 0, -3, 0, 2, 0, -0.515, 0, -2.362, 0, 1.574, 0, -0.405, 0, -1.749, 0, 1.166, 0, -0.3, 0, -1.19, 0, 0.793, 0, -0.204, 0, -0.708, 0, 0.472, 0, -0.122, 0, -0.332, 0, 0.222, 0, -0.057, 0, -0.087, 0, 0.058, 0, -0.015, 0, 0, 0, 0, 0, 0, 0 },
			Head = { 41, -8, 0, 0, 0, 0, 41, -8, 0, 0, 0, 0, 40.402, 2.28, 0, 0, 0, 0, 38.729, 4.142, 0, 0, 0, 0, 36.159, -2.283, 0, 0, 0, 0, 32.872, -10.753, 0, 0, 0, 0, 29.047, -14.442, 0, 0, 0, 0, 24.863, -11.106, 0, 0, 0, 0, 20.5, -4, 0, 0, 0, 0, 16.137, 1.542, 0, 0, 0, 0, 11.953, 2.542, 0, 0, 0, 0, 8.128, 0.15, 0, 0, 0, 0, 4.841, -2.246, 0, 0, 0, 0, 2.271, -2.393, 0, 0, 0, 0, 0.598, -0.898, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
			LegFL = { 75, 0, 0, 0, 0, 0, 75, 0, 0, 0, 0, 0, 73.907, 0, 0, 0, 0, 0, 70.845, 0, 0, 0, 0, 0, 66.144, 0, 0, 0, 0, 0, 60.131, 0, 0, 0, 0, 0, 53.134, 0, 0, 0, 0, 0, 45.481, 0, 0, 0, 0, 0, 37.5, 0, 0, 0, 0, 0, 29.519, 0, 0, 0, 0, 0, 21.866, 0, 0, 0, 0, 0, 14.869, 0, 0, 0, 0, 0, 8.856, 0, 0, 0, 0, 0, 4.155, 0, 0, 0, 0, 0, 1.093, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
			LegFR = { 75, 0, 0, 0, 0, 0, 75, 0, 0, 0, 0, 0, 73.907, 0, 0, 0, 0, 0, 70.845, 0, 0, 0, 0, 0, 66.144, 0, 0, 0, 0, 0, 60.131, 0, 0, 0, 0, 0, 53.134, 0, 0, 0, 0, 0, 45.481, 0, 0, 0, 0, 0, 37.5, 0, 0, 0, 0, 0, 29.519, 0, 0, 0, 0, 0, 21.866, 0, 0, 0, 0, 0, 14.869, 0, 0, 0, 0, 0, 8.856, 0, 0, 0, 0, 0, 4.155, 0, 0, 0, 0, 0, 1.093, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
			LegBL = { 70, 0, 40, 0, 0, 0, 70, 0, 40, 0, 0, 0, 68.98, 0, 39.417, 0, 0, 0, 66.122, 0, 37.784, 0, 0, 0, 61.735, 0, 35.277, 0, 0, 0, 56.122, 0, 32.07, 0, 0, 0, 49.592, 0, 28.338, 0, 0, 0, 42.449, 0, 24.257, 0, 0, 0, 35, 0, 20, 0, 0, 0, 27.551, 0, 15.743, 0, 0, 0, 20.408, 0, 11.662, 0, 0, 0, 13.878, 0, 7.93, 0, 0, 0, 8.265, 0, 4.723, 0, 0, 0, 3.878, 0, 2.216, 0, 0, 0, 1.02, 0, 0.583, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
			LegBR = { 65, 0, -12, 0, 0, 0, 65, 0, -12, 0, 0, 0, 64.052, 0, -11.825, 0, 0, 0, 61.399, 0, -11.335, 0, 0, 0, 57.325, 0, -10.583, 0, 0, 0, 52.114, 0, -9.621, 0, 0, 0, 46.05, 0, -8.501, 0, 0, 0, 39.417, 0, -7.277, 0, 0, 0, 32.5, 0, -6, 0, 0, 0, 25.583, 0, -4.723, 0, 0, 0, 18.95, 0, -3.499, 0, 0, 0, 12.886, 0, -2.379, 0, 0, 0, 7.675, 0, -1.417, 0, 0, 0, 3.601, 0, -0.665, 0, 0, 0, 0.948, 0, -0.175, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
		},
	},
}

local AssetService = game:GetService("AssetService")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")

-- The meshes the one upload of the trial made (model 71573454467589), by the name of each.
local MESHES = {
	SleepBody = 79222179089194,
	SleepGlow = 75544179892748,
	SleepTrunk = 121846494023756,
	SleepStill = 104490841315800,
	Body = 124296145164270,
	Head = 93474906908151,
	LegFL = 91256180419302,
	LegFR = 111959213765596,
	LegBL = 106985049683275,
	LegBR = 99899880014822,
	Tail = 115510145079804,
	Horn = 128751471670534,
	Eyes = 83319722341731,
}
local GLOWING = { SleepGlow = true, Horn = true, Eyes = true }
local STAGE = "P6_Stage"
-- The top of the ground of the trial, far from everything else in the place.
local GROUND = Vector3.new(2000, 100, 2000)
-- Studs between two beasts of the 40, and how many stand in a row.
local SPACING, ROW = 8, 8
-- Numbers per key of a track, as CreaturePose has them.
local KEY = 6
local BREATH = DATA.Breath
local WHITE = Color3.new(1, 1, 1)

-- One mesh of the sleeping body that changes size: where its middle is at rest, its size at
-- rest and the point on the ground it swells about, all in the creature's space.
type Breathing = { part: BasePart, centre: Vector3, size: Vector3, about: Vector3 }
type Drawing = {
	origin: CFrame,
	asleep: { BasePart },
	breathing: { Breathing },
	pieces: { [string]: BasePart },
	rest: { [string]: CFrame },
	-- Seconds into its breath, or into its clip.
	seconds: number,
}
type Pose = { [string]: CFrame }

local Harness = {}

local templates: { [string]: BasePart } = {}
local drawings: { Drawing } = {}
local connection: RBXScriptConnection? = nil
local held: RBXScriptConnection? = nil
-- The tables of the one loop, used again every frame.
local parts: { BasePart }, places: { CFrame } = {}, {}

-- The template of a mesh, made as the game makes them (Main.client.luau) and dressed as
-- CreatureTemplates dresses them: seen and nothing else, white, neon when it glows.
local function template(name: string): BasePart
	local made = templates[name]
	if made == nil then
		made = AssetService:CreateMeshPartAsync(
			`rbxassetid://{MESHES[name]}`,
			{ CollisionFidelity = Enum.CollisionFidelity.Box }
		)
		made.Name = name
		made.Anchored = true
		made.CanCollide = false
		made.CanTouch = false
		made.CanQuery = false
		made.Color = WHITE
		made.Material = if GLOWING[name] then Enum.Material.Neon else Enum.Material.SmoothPlastic
		templates[name] = made
	end
	return made
end

local function stageOf(): Instance
	local stage = Workspace:FindFirstChild(STAGE)
	if stage == nil then
		stage = Instance.new("Folder")
		stage.Name = STAGE
		local ground = Instance.new("Part")
		ground.Name = "Ground"
		ground.Anchored = true
		ground.Size = Vector3.new(600, 2, 600)
		ground.CFrame = CFrame.new(GROUND - Vector3.new(0, 1, 0))
		-- Grass has a grain: something that slides over it shows.
		ground.Material = Enum.Material.Grass
		ground.Color = Color3.fromRGB(96, 140, 72)
		ground.Parent = stage
		stage.Parent = Workspace
	end
	return stage
end

-- How far into a breath the body is, from 0 to 1 and back: in over Inhale seconds and out over
-- the rest, eased at both ends (decision D122; `_breath` of trial P5).
local function swell(seconds: number): number
	local at = seconds % BREATH.Seconds
	if at < BREATH.Inhale then
		return (1 - math.cos(math.pi * at / BREATH.Inhale)) / 2
	end
	return (1 + math.cos(math.pi * (at - BREATH.Inhale) / (BREATH.Seconds - BREATH.Inhale))) / 2
end

-- Gives every breathing mesh of `drawing` the size of `amount` of a breath, and adds where it
-- then goes to `parts` and `places`: it grows about a point on the ground, so its middle moves.
local function breathe(drawing: Drawing, amount: number)
	local grown = Vector3.new(1 + BREATH.Wider * amount, 1 + BREATH.Taller * amount, 1 + BREATH.Wider * amount)
	for _, mesh in drawing.breathing do
		mesh.part.Size = mesh.size * grown
		table.insert(parts, mesh.part)
		table.insert(places, drawing.origin * CFrame.new(mesh.about + (mesh.centre - mesh.about) * grown))
	end
end

-- The pose `seconds` into `tracks`, as CreaturePose.sample gives it: a clip that plays once
-- holds its end and one that loops wraps.
local function sample(tracks: { [string]: { number } }, seconds: number, loop: boolean): Pose
	local last = 0
	for _, track in tracks do
		last = #track // KEY - 1
		break
	end
	local at = seconds * DATA.Fps
	if loop and last > 0 then
		at %= last
	else
		at = math.clamp(at, 0, last)
	end
	local first = math.min(math.floor(at), math.max(last - 1, 0))
	local share = at - first
	local pose: Pose = {}
	for _, piece in DATA.Pieces do
		local track = tracks[piece.Name]
		local moved = CFrame.identity
		if track then
			local a = first * KEY
			local b = math.min(a + KEY, #track - KEY)
			local function value(index: number): number
				return track[a + index] + (track[b + index] - track[a + index]) * share
			end
			moved = CFrame.new(piece.Pivot + Vector3.new(value(4), value(5), value(6)))
				* CFrame.Angles(math.rad(value(1)), math.rad(value(2)), math.rad(value(3)))
				* CFrame.new(-piece.Pivot)
		end
		local parent = if piece.Parent then pose[piece.Parent] else nil
		pose[piece.Name] = if parent then parent * moved else moved
	end
	return pose
end

-- Adds where the pieces of `drawing` go in `pose` to `parts` and `places`.
local function pose(drawing: Drawing, at: Pose)
	for name, part in drawing.pieces do
		table.insert(parts, part)
		table.insert(places, drawing.origin * at[name] * drawing.rest[name])
	end
end

local function move()
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
	table.clear(parts)
	table.clear(places)
end

-- Shows the sleeping body of `drawing` or its pieces: transparency 0 or 1, nothing between.
local function show(drawing: Drawing, body: boolean, rigid: boolean)
	for _, part in drawing.asleep do
		part.Transparency = if body then 0 else 1
	end
	for _, part in drawing.pieces do
		part.Transparency = if rigid then 0 else 1
	end
end

local function stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
end

-- `count` beasts asleep on the ground of the trial, in rows. With `split` the sleeping body is
-- the trunk, which breathes about the middle of its own box, and the rest, which keeps still.
function Harness.build(count: number, split: boolean?): string
	stop()
	local old = Workspace:FindFirstChild(STAGE)
	if old then
		old:Destroy()
	end
	table.clear(drawings)
	local stage = stageOf()
	local body = if split then { "SleepTrunk", "SleepStill", "SleepGlow" } else { "SleepBody", "SleepGlow" }
	local breathes = if split then { SleepTrunk = true } else { SleepBody = true, SleepGlow = true }
	for index = 0, count - 1 do
		local origin = CFrame.new(GROUND + Vector3.new(index % ROW * SPACING, 0, index // ROW * SPACING))
		local drawing: Drawing = {
			origin = origin,
			asleep = {},
			breathing = {},
			pieces = {},
			rest = {},
			-- Each beast is somewhere else in its breath, as beasts that fell asleep one by one.
			seconds = index * 0.37,
		}
		for _, name in body do
			local mesh = DATA.Asleep[name]
			local part = template(name):Clone()
			part.CFrame = origin * CFrame.new(mesh.Centre)
			part.Parent = stage
			table.insert(drawing.asleep, part)
			if breathes[name] then
				local about = if split then Vector3.new(mesh.Centre.X, 0, mesh.Centre.Z) else DATA.About
				table.insert(drawing.breathing, { part = part, centre = mesh.Centre, size = mesh.Size, about = about })
			end
		end
		local rising = sample(DATA.Awake.A, 0, false)
		for _, piece in DATA.Pieces do
			local part = template(piece.Name):Clone()
			drawing.rest[piece.Name] = CFrame.new(piece.Pivot + piece.Offset)
			part.CFrame = origin * rising[piece.Name] * drawing.rest[piece.Name]
			part.Transparency = 1
			part.Parent = stage
			drawing.pieces[piece.Name] = part
		end
		table.insert(drawings, drawing)
		if index % 8 == 7 then
			task.wait()
		end
	end
	local sizes = {}
	for name, made in templates do
		local wanted = (DATA.Asleep[name] and DATA.Asleep[name].Size) or nil
		for _, piece in DATA.Pieces do
			if piece.Name == name then
				wanted = piece.Size
			end
		end
		table.insert(sizes, `{name} {string.format("%.4f", (made.Size - wanted).Magnitude)}`)
	end
	return `{count} drawings; template size minus mesh size: {table.concat(sizes, ", ")}`
end

-- Puts every drawing in one still state, with no loop running:
--   { breath = 0..1 }               asleep, that far into a breath
--   { gesture = "A", at = seconds } awake, that many seconds into Awake with that gesture
--   { both = true }                 the body at rest and the pieces in the rising posture at once
function Harness.state(to: { breath: number?, gesture: string?, at: number?, both: boolean? }): string
	stop()
	for _, drawing in drawings do
		if to.gesture then
			show(drawing, false, true)
			pose(drawing, sample(DATA.Awake[to.gesture], to.at or 0, false))
		else
			show(drawing, true, to.both == true)
			breathe(drawing, to.breath or 0)
			if to.both then
				pose(drawing, sample(DATA.Awake.A, 0, false))
			end
		end
	end
	move()
	return "ok"
end

-- Puts the camera at `at` and keeps it there: the capture tools of Studio move the camera when
-- they start, so it is put back before every frame is drawn.
local function hold(at: CFrame)
	if held then
		held:Disconnect()
	end
	local function put()
		local camera = Workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 70
		camera.CFrame = at
	end
	put()
	held = RunService.PreRender:Connect(put)
end

-- Where the camera of a shot is: `distance` studs from the middle of the first beast, `yaw`
-- degrees round it (0 looks at its face, 90 at its right side) and `pitch` degrees over it.
function Harness.camera(distance: number, yaw: number, pitch: number): string
	local target = GROUND + DATA.About + Vector3.new(0, 1.4, 0)
	local a, b = math.rad(yaw), math.rad(pitch)
	local away = Vector3.new(math.sin(a) * math.cos(b), math.sin(b), -math.cos(a) * math.cos(b))
	hold(CFrame.lookAt(target + away * distance, target))
	return `camera at {target + away * distance}, looking at {target}`
end

-- The camera that sees the 40 of the cost runs.
function Harness.overview(): string
	local middle = GROUND + Vector3.new((ROW - 1) * SPACING / 2, 0, 2 * SPACING)
	hold(CFrame.lookAt(middle + Vector3.new(0, 26, -44), middle))
	return `camera at {middle + Vector3.new(0, 26, -44)}`
end

-- Runs one variant of the cost question for `seconds` and says what a frame cost:
--   still    the beasts asleep and nothing moved
--   breathe  every beast changes the size of its sleeping body every frame
--   pieces   every beast moves its rigid pieces with a clip every frame, as the game does today
-- The time of the loop is taken with os.clock() round it, as trial P2 did; what the engine then
-- spends on the sizes that changed is not in it, so the frame times are read beside it.
function Harness.cost(variant: string, seconds: number): string
	stop()
	for _, drawing in drawings do
		show(drawing, variant ~= "pieces", variant == "pieces")
		if variant ~= "pieces" then
			breathe(drawing, 0)
		end
	end
	move()
	task.wait(2)
	local frames, spent, longest = 0, 0, 0
	local between, frameTime, heartbeat, renderCpu, renderGpu, physics = 0, 0, 0, 0, 0, 0
	local slow = 0
	-- The two times of every frame, kept to give their medians: a mean takes in whatever else
	-- the PC was doing meanwhile.
	local loops, deltas = table.create(8192), table.create(8192)
	connection = RunService.PreRender:Connect(function(delta: number)
		local started = os.clock()
		if variant == "breathe" then
			for _, drawing in drawings do
				drawing.seconds += delta
				breathe(drawing, swell(drawing.seconds))
			end
			move()
		elseif variant == "pieces" then
			for _, drawing in drawings do
				drawing.seconds += delta
				pose(drawing, sample(DATA.Awake.A, drawing.seconds, true))
			end
			move()
		end
		local took = os.clock() - started
		spent += took
		longest = math.max(longest, took)
		frames += 1
		between += delta
		loops[frames] = took
		deltas[frames] = delta
		if delta > 1 / 30 then
			slow += 1
		end
		frameTime += Stats.FrameTime
		heartbeat += Stats.HeartbeatTime
		renderCpu += Stats.RenderCPUFrameTime
		renderGpu += Stats.RenderGPUFrameTime
		physics += Stats.PhysicsStepTime
	end)
	task.wait(seconds)
	stop()
	table.sort(loops)
	table.sort(deltas)
	local function middle(sorted: { number }, share: number): string
		return string.format("%.4f", 1000 * sorted[math.max(1, math.ceil(#sorted * share))])
	end
	local function ms(total: number): string
		return string.format("%.4f", 1000 * total / frames)
	end
	return `{variant}: {frames} frames in {string.format("%.2f", between)} s | loop {ms(spent)} ms a frame, `
		.. `longest {string.format("%.4f", 1000 * longest)} | between frames {ms(between)} ms, {slow} over 33 ms | `
		.. `Stats: FrameTime {ms(frameTime)}, HeartbeatTime {ms(heartbeat)}, RenderCPUFrameTime {ms(renderCpu)}, `
		.. `RenderGPUFrameTime {ms(renderGpu)}, PhysicsStepTime {ms(physics)} ms | `
		.. `triangles {Stats.SceneTriangleCount}, draw calls {Stats.SceneDrawcallCount} | `
		.. `medians: loop {middle(loops, 0.5)} ms, between frames {middle(deltas, 0.5)} ms; `
		.. `between frames, first and ninth deciles {middle(deltas, 0.1)} and {middle(deltas, 0.9)} ms`
end

-- Leaves the beasts breathing until told otherwise: for a video.
function Harness.breathing(): string
	stop()
	for _, drawing in drawings do
		show(drawing, true, false)
	end
	connection = RunService.PreRender:Connect(function(delta: number)
		for _, drawing in drawings do
			drawing.seconds += delta
			breathe(drawing, swell(drawing.seconds))
		end
		move()
	end)
	return "breathing"
end

-- Plays the waking of the first beast once for each gesture of `gestures`, for a video: it
-- breathes for `asleep` seconds, and in one frame its body goes to transparency 1 and its pieces
-- to 0 in the rising posture, already into Awake; the clip plays, it stands for `awake` seconds
-- more, and goes back to sleep with a dry swap. A small lamp beside the ground is lit while the
-- pieces are shown, to find the frame of the swap in the video. Returns when it is over.
function Harness.wake(gestures: { string }, asleep: number, awake: number): string
	stop()
	local drawing = drawings[1]
	local lamp = Instance.new("Part")
	lamp.Name = "Lamp"
	lamp.Anchored = true
	lamp.CanCollide = false
	lamp.Size = Vector3.new(0.4, 0.4, 0.4)
	lamp.Material = Enum.Material.Neon
	lamp.Color = Color3.new(0, 0, 0)
	lamp.CFrame = Workspace.CurrentCamera.CFrame * CFrame.new(-2.05, 1.72, -3)
	lamp.Parent = stageOf()
	local turn, clock, rigid = 1, 0, false
	local log = {}
	local over = false
	show(drawing, true, false)
	connection = RunService.PreRender:Connect(function(delta: number)
		clock += delta
		local gesture = gestures[turn]
		if gesture == nil then
			over = true
			return
		end
		if clock < asleep then
			if rigid then
				rigid = false
				show(drawing, true, false)
				lamp.Color = Color3.new(0, 0, 0)
			end
			-- Every turn starts a breath, so every gesture swaps at the same point of one.
			breathe(drawing, swell(clock))
		else
			if not rigid then
				-- The frame of the swap: the clip starts here, at its first key.
				rigid = true
				clock = asleep
				show(drawing, false, true)
				lamp.Color = Color3.new(1, 0, 1)
				table.insert(log, `{gesture} swapped at {string.format("%.3f", swell(asleep))} of a breath`)
			end
			pose(drawing, sample(DATA.Awake[gesture], clock - asleep, false))
			if clock - asleep > 1 + awake then
				turn += 1
				clock = 0
			end
		end
		move()
	end)
	while not over do
		task.wait(0.1)
	end
	stop()
	show(drawing, true, false)
	breathe(drawing, 0)
	move()
	lamp:Destroy()
	return table.concat(log, "; ")
end

-- Takes away everything the trial put in the place.
function Harness.clear(): string
	stop()
	if held then
		held:Disconnect()
		held = nil
	end
	local stage = Workspace:FindFirstChild(STAGE)
	if stage then
		stage:Destroy()
	end
	table.clear(drawings)
	for _, made in templates do
		made:Destroy()
	end
	table.clear(templates)
	return "cleared"
end

return Harness
