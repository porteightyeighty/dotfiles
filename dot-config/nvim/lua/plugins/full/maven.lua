return {
	"oclay1st/maven.nvim",
	cmd = { "Maven", "MavenInit", "MavenExec", "MavenFavorites" },
	dependencies = {
		"nvim-lua/plenary.nvim",
		"MunifTanjim/nui.nvim",
	},
	opts = function()
		return { mvn_executable = vim.fn.executable("./mvnw") == 1 and "./mvnw" or "mvn" }
	end,
}
