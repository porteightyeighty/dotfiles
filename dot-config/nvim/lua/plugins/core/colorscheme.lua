return {
	"rose-pine/neovim",
	name = "rose-pine",
	priority = 1000,
	lazy = false,
	config = function()
		local theme = vim.uv.fs_readlink(vim.fn.expand("~/.config/theme/current")) or ""
		local dark_variant = vim.fs.basename(theme) == "rose-pine-moon" and "moon" or "main"
		require("rose-pine").setup({ dark_variant = dark_variant })

		-- Edit these to change the toggle pair
		local dark = "rose-pine-" .. dark_variant
		local light = "rose-pine-dawn"

		vim.cmd.colorscheme("rose-pine") -- follows the terminal's light/dark background

		vim.keymap.set("n", "<leader>tt", function()
			vim.cmd.colorscheme(vim.o.background == "light" and dark or light)
		end, { desc = "[T]oggle [t]heme light/dark" })
	end,
}
