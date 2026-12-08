return {
	'nvim-treesitter/nvim-treesitter',
	event = { 'BufReadPost', 'BufNewFile' },
	build = ':TSUpdate',
	config = function()
		require("nvim-treesitter").install({
			"apex",
			"bash",
			"c",
			"cpp",
			"css",
			"diff",
			"html",
			"java",
			"javascript",
			"json",
			"lua",
			"markdown",
			"markdown_inline",
			"mermaid",
			"nix",
			"python",
			"rust",
			"scss",
			"sflog",
			"soql",
			"sosl",
			"sql",
			"toml",
			"tsx",
			"typescript",
			"vim",
			"vimdoc",
			"vue",
			"xml",
			"yaml",
			"zig",
			"zsh",
		})

		-- nvim-treesitter main branch requires manual start per filetype
		vim.api.nvim_create_autocmd("FileType", {
			callback = function(args)
				pcall(vim.treesitter.start, args.buf)
			end,
		})
	end,
}
