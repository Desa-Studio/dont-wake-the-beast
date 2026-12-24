--!strict
-- Templates: the parts of the treadmill of each level (Config/TreadmillModels), made once from their
-- meshes and cloned from then on. A level is made when it is first asked for: a server rarely shows the
-- eleven. Until every mesh and picture of it came, and for good if one never does, it has no template: a
-- beast without its picture is grey.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MeshParts = require(ReplicatedStorage.Shared.Infra.MeshParts)
local ModelMesh = require(ReplicatedStorage.Shared.Types.ModelMesh)
local TreadmillModel = require(ReplicatedStorage.Shared.Types.TreadmillModel)

type TreadmillModel = TreadmillModel.TreadmillModel

-- What comes from outside. Without models or without a way to make their parts, no level has any.
export type Deps = {
	read models: { [number]: TreadmillModel }?,
	-- Makes the part of a mesh; it yields. AssetService:CreateMeshPartAsync in the game.
	read createMeshPart: ((meshId: string) -> BasePart)?,
	-- Brings those pictures and says whether they all came; it yields. Without it they come when they come.
	read preload: ((ids: { string }) -> boolean)?,
	read warn: (message: string) -> (),
}

-- The parts that stay still and, in the order of `model.Moving`, those that move.
export type Template = {
	read model: TreadmillModel,
	read still: { BasePart },
	read moving: { BasePart },
}

-- A mesh to make and where its part goes.
type Job =
	{ into: { BasePart }, at: number, name: string, mesh: ModelMesh.ModelMesh, glow: boolean }

local BODY, GLOW = "Body", "Glow"

local Templates = {}

local deps: Deps? = nil
local templates: { [number]: Template } = {}
local asked: { [number]: boolean } = {}

local function jobsOf(template: Template): { Job }
	local jobs: { Job } = {}
	local model, still = template.model, template.still
	for at, mesh in model.Body do
		table.insert(jobs, { into = still, at = at, name = BODY, mesh = mesh, glow = false })
	end
	for at, mesh in model.Glow do
		local after = #model.Body + at
		table.insert(jobs, { into = still, at = after, name = GLOW, mesh = mesh, glow = true })
	end
	for at, moving in model.Moving do
		table.insert(jobs, {
			into = template.moving,
			at = at,
			name = moving.Name,
			mesh = moving.Mesh,
			glow = moving.Glow,
		})
	end
	return jobs
end

-- The pictures of `model`, each once.
local function picturesOf(jobs: { Job }, model: TreadmillModel): { string }
	local ids: { string } = { model.Belt.TextureId }
	for _, job in jobs do
		local id = job.mesh.TextureId
		if id ~= "" and table.find(ids, id) == nil then
			table.insert(ids, id)
		end
	end
	return ids
end

-- Makes every part of `level`, each in its own thread because making one yields.
local function load(given: Deps, level: number, model: TreadmillModel)
	local make = given.createMeshPart
	if make == nil then
		return
	end
	local template: Template = { model = model, still = {}, moving = {} }
	local jobs = jobsOf(template)
	-- Its pictures are one thing more to wait for.
	local left, warned = #jobs + 1, false
	local function onFailure(failure: string)
		if not warned then
			warned = true
			given.warn(`the treadmill of level {level} keeps its blocks for now: {failure}`)
		end
	end
	local function onCame()
		left -= 1
		if left == 0 then
			templates[level] = template
		end
	end
	task.spawn(function()
		local preload = given.preload
		local came = MeshParts.obtain(function(): boolean
			if preload and not preload(picturesOf(jobs, model)) then
				error("a picture of it is not there")
			end
			return true
		end, onFailure)
		if came then
			onCame()
		end
	end)
	for _, job in jobs do
		task.spawn(function()
			local part = MeshParts.obtain(function()
				return MeshParts.make(make, job.name, job.mesh, job.glow)
			end, onFailure)
			if part then
				job.into[job.at] = part
				onCame()
			end
		end)
	end
end

-- Stores what comes from outside. Must not yield.
function Templates.configure(given: Deps)
	deps = given
end

-- Returns the template of `level`, or nil while it has none. The first time, it starts making it.
function Templates.of(level: number): Template?
	local given = deps
	local model = if given and given.models then given.models[level] else nil
	if given and model and not asked[level] then
		asked[level] = true
		load(given, level, model)
	end
	return templates[level]
end

return Templates
