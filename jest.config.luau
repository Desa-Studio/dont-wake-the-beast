return {
	backend = "studio-cli",
	rojoProject = "test.project.json",
	jestPath = "ReplicatedStorage/DevPackages/Jest",
	test = {
		-- Milliseconds for the whole suite, the start of Studio included: the default, one minute, runs
		-- out on a busy PC before the first test, and 2,600 tests take almost four. With two games open
		-- in Studio they passed five. A test that hangs still fails, later.
		projectTimeout = 600000,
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
