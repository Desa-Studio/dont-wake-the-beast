return {
	backend = "studio-cli",
	rojoProject = "test.project.json",
	jestPath = "ReplicatedStorage/DevPackages/Jest",
	test = {
		-- Milliseconds for the whole suite, the start of Studio included: the default, one minute, runs
		-- out on a busy PC before the first test, and the screens of Layouts take most of another one. A
		-- test that hangs still fails, later.
		projectTimeout = 300000,
		projects = {
			{
				test = {
					displayName = "tests",
					include = { "tests/**/*.spec.luau" },
				},
			},
		},
	},
}
