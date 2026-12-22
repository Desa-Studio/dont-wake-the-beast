--!strict
-- CollectionRules: what a beast counts as in the collection and what a pen has already shown
-- (decision D95).
local Collection = require(script.Parent.Parent.Types.Collection)
local Economy = require(script.Parent.Parent.Types.Economy)

local CollectionRules = {}

-- The form `entry` counts as: its mutation, or Normal without one. The size does not count.
function CollectionRules.formOf(entry: Economy.PenEntry): Collection.Form
	return entry.mutation or "Normal"
end

-- Every species and form among `beasts`, in a new table on every call.
function CollectionRules.fromBeasts(beasts: { Economy.PenEntry }): Collection.Obtained
	local obtained: Collection.Obtained = {}
	for _, entry in beasts do
		local forms = obtained[entry.species] or {}
		forms[CollectionRules.formOf(entry)] = true
		obtained[entry.species] = forms
	end
	return obtained
end

return CollectionRules
