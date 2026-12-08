return {
	{ "mason-org/mason.nvim", cmd = "Mason", opts = {} },
	{
		"neovim/nvim-lspconfig",
		event = { "BufReadPre", "BufNewFile" },
		dependencies = { "saghen/blink.cmp" }, -- registers its LSP capabilities on load
	},
	{
		"WhoIsSethDaniel/mason-tool-installer.nvim",
		event = { "BufReadPre", "BufNewFile" },
		dependencies = { "mason-org/mason.nvim" },
		config = function()
			local mason_names = vim.tbl_values(require("config.servers"))
			vim.list_extend(mason_names, {
				"jdtls",
				"java-debug-adapter",
				"java-test",
				"google-java-format",
				"checkstyle",
				"ruff",
				"prettier",
				"stylua",
				"shellcheck",
			})
			require("mason-tool-installer").setup({
				ensure_installed = mason_names,
				auto_update = false,
				run_on_start = false, -- waits for VimEnter, already past when opening from the dashboard
			})
			require("mason-tool-installer").check_install()
		end,
	},
}
