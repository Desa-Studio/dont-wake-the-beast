return {
	backend = "studio-cli",
	rojoProject = "test.project.json",
	jestPath = "ReplicatedStorage/DevPackages/Jest",
	test = {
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
