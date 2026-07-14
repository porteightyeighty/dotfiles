return {
	"lewis6991/gitsigns.nvim",
	event = { "BufReadPre", "BufNewFile" },
	opts = {
		on_attach = function(bufnr)
			local gs = require("gitsigns")
			local function map(mode, lhs, rhs, desc)
				vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
			end

			-- Register the +Git clue group buffer-locally so mini.clue only shows
			-- it where these maps actually exist (i.e. git-tracked buffers).
			-- mini.clue concatenates buffer-local clues with the global ones.
			vim.b[bufnr].miniclue_config = {
				clues = {
					{ mode = "n", keys = "<Leader>g", desc = "+Git" },
					{ mode = "x", keys = "<Leader>g", desc = "+Git" },
				},
			}

			-- Hunk navigation (]c/[c are taken by mini.bracketed comments)
			map("n", "]h", function()
				gs.nav_hunk("next")
			end, "Next [H]unk")
			map("n", "[h", function()
				gs.nav_hunk("prev")
			end, "Prev [H]unk")

			-- Stage / reset
			map("n", "<leader>gs", gs.stage_hunk, "[G]it [S]tage hunk")
			map("n", "<leader>gr", gs.reset_hunk, "[G]it [R]eset hunk")
			map("x", "<leader>gs", function()
				gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
			end, "[G]it [S]tage selection")
			map("x", "<leader>gr", function()
				gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
			end, "[G]it [R]eset selection")
			map("n", "<leader>gS", gs.stage_buffer, "[G]it [S]tage buffer")
			map("n", "<leader>gR", gs.reset_buffer, "[G]it [R]eset buffer")

			-- Inspect
			map("n", "<leader>gp", gs.preview_hunk, "[G]it [P]review hunk")
			map("n", "<leader>gb", function()
				gs.blame_line({ full = true })
			end, "[G]it [B]lame line")
			map("n", "<leader>gB", gs.toggle_current_line_blame, "[G]it toggle line [B]lame")

			-- (Full-file / history diffs live in diffview: <leader>gd/gh/gH.)

			-- Hunk text object (e.g. dih / vih)
			map({ "o", "x" }, "ih", gs.select_hunk, "Inner [H]unk")
		end,
	},
}
