return {
	"chrisgrieser/nvim-spider",
	keys = {
		{ "w",  function()
			local pos = vim.api.nvim_win_get_cursor(0)
			require("spider").motion("w")
			-- spider returns early at EOF without moving; fall back to native w
			if vim.deep_equal(pos, vim.api.nvim_win_get_cursor(0)) then
				local op = vim.api.nvim_get_mode().mode:find("^no")
				vim.cmd.normal { op and "vg_" or "w", bang = true }
			end
		end, mode = { "n", "x", "o" }, desc = "Spider-w" },
		{ "cw", "ce", remap = true, desc = "Change to end of subword" },
		{ "e",  function() require("spider").motion("e") end,  mode = { "n", "x", "o" }, desc = "Spider-e" },
		{ "b",  function() require("spider").motion("b") end,  mode = { "n", "x", "o" }, desc = "Spider-b" },
		{ "ge", function() require("spider").motion("ge") end, mode = { "n", "x", "o" }, desc = "Spider-ge" },
	},
	opts = {
		skipInsignificantPunctuation = false,
	},
}
