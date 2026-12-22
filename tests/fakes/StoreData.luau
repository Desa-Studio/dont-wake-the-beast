--!strict
-- StoreData: how FakeProfileStore handles saved data, as vendor/ProfileStore.luau does: copies that
-- share no table and the store's own Reconcile.

-- Reason: saved data is whatever the test or the code under test put in the profile.
export type Data = { [string]: any }

local StoreData = {}

-- Returns a copy of `data` that shares no table with it.
function StoreData.deepCopy(data: Data): Data
	local copy = {}
	for key, value in data do
		copy[key] = if type(value) == "table" then StoreData.deepCopy(value) else value
	end
	return copy
end

-- Fills the string keys that `target` lacks from `template`, like the store's own Reconcile.
function StoreData.reconcile(target: Data, template: Data)
	for key, value in template do
		if type(key) ~= "string" then
			continue
		end
		if target[key] == nil then
			target[key] = if type(value) == "table" then StoreData.deepCopy(value) else value
		elseif type(target[key]) == "table" and type(value) == "table" then
			StoreData.reconcile(target[key], value)
		end
	end
end

return StoreData
