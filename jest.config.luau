return {
	backend = "studio-cli",
	-- test.project.json without the two Main: the suite does not start the game it tests, whose server
	-- would put beasts of a random seed in the world of the specs.
	rojoProject = "jest.project.json",
	jestPath = "ReplicatedStorage/DevPackages/Jest",
	-- Milliseconds until the run of Studio is cut from outside, apart from projectTimeout below: the
	-- default, five minutes, is about what a whole run takes on a busy PC.
	timeout = 600000,
	test = {
		-- Milliseconds for the whole suite, the start of Studio included: the default, one minute, runs
		-- out on a busy PC before the first test, and 2,600 tests take almost four. With two games open
		-- in Studio they passed five. A test that hangs still fails, later.
		projectTimeout = 600000,
		-- Milliseconds for each test and each hook. The default, five seconds, is less than a slow machine takes
		-- for a few windows, and than the ten that Stage waits before it says what did not come. More than
		-- this and a few tests that hang use up the five minutes of a group, which then dies with no names.
		testTimeout = 15000,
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
