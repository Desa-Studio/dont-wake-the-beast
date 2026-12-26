--!strict
-- RobloxTypes: the Roblox type definitions the analyzer reads. They are in the repository, one file per version of
-- luau-lsp, so the gate asks nobody for them.
local RobloxTypes = {}

local SOURCE =
	"https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/%s/scripts/globalTypes.d.luau"

-- Returns the path of the definitions of the luau-lsp that `manifest` (rokit.toml) pins, or nil and what is wrong:
-- those of another version do not do, the analyzer and its definitions go up together.
function RobloxTypes.find(manifest: string, isFile: (string) -> boolean): (string?, string?)
	local version = string.match(manifest, "luau%-lsp@([%w%.%-]+)")
	if version == nil then
		return nil, "rokit.toml does not pin luau-lsp"
	end
	local path = `types/globalTypes-{version}.d.luau`
	if isFile(path) then
		return path, nil
	end
	return nil,
		`rokit.toml pins luau-lsp {version} and {path} is not in the repository. Bring it, commit it and `
			.. `delete the one of the old version:\n  curl -fL {string.format(SOURCE, version)} -o {path}`
end

return RobloxTypes
