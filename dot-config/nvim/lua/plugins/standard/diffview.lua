return {
	"sindrets/diffview.nvim",
	cmd = {
		"DiffviewOpen",
		"DiffviewFileHistory",
		"DiffviewClose",
		"DiffviewToggleFiles",
		"DiffviewFocusFiles",
		"DiffviewRefresh",
	},
	keys = {
		{ "<leader>gd", "<cmd>DiffviewOpen<cr>", desc = "[G]it [D]iffview (working tree)" },
		{ "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", desc = "[G]it file [H]istory (current file)" },
		{ "<leader>gH", "<cmd>DiffviewFileHistory<cr>", desc = "[G]it file [H]istory (repo)" },
		{ "<leader>gc", "<cmd>DiffviewClose<cr>", desc = "[G]it diffview [C]lose" },
	},
	opts = {
		-- Show a winbar on each pane labelling its revision (e.g. "abcdef1" vs
		-- "Working tree") so it's clear which side is which.
		view = {
			default = { winbar_info = true },
			file_history = { winbar_info = true },
		},
		keymaps = {
			-- The working-tree pane is your REAL file buffer; diffview sets these
			-- buffer-local. <leader>b/<leader>e shadow the global +Buffer group and
			-- were left stuck on the buffer when a previous version's teardown missed
			-- them on close. Disabling them here removes the leak at the source —
			-- use <tab>/<s-tab> and :DiffviewToggleFiles/:DiffviewFocusFiles instead.
			view = {
				{ "n", "<leader>b", false },
				{ "n", "<leader>e", false },
			},
			file_panel = {
				{ "n", "<leader>b", false },
				{ "n", "<leader>e", false },
			},
			file_history_panel = {
				{ "n", "<leader>b", false },
				{ "n", "<leader>e", false },
			},
		},
	},
}
