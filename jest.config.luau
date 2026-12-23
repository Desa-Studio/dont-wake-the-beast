return {
	backend = "studio-cli",
	-- test.project.json without the two Main: the suite does not start the game it tests, whose server
	-- would put beasts of a random seed in the world of the specs.
	rojoProject = "jest.project.json",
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
