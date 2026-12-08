-- Vim's special cases for operators on `w`, which spider lacks: `cw` keeps the
-- space after the word, and the last word on a line stops at the line's end.
local function operator_w()
	local next_pos = require("spider.motion-logic").getNextPosition
	local str = require("spider.extras.utf8-support").stringFuncs
	local opts = require("spider.config").globalOpts
	local pos = vim.api.nvim_win_get_cursor(0)
	local row, line = pos[1], vim.api.nvim_get_current_line()
	local offset = str.initPos(line, pos[2])

	if vim.v.operator == "c" and line:find("^%S", pos[2] + 1) then
		local count = vim.v.count1
		-- spider only knows ASCII words; use Vim's `e` for anything else
		if line:match(count == 1 and "^%S+" or "^.+", pos[2] + 1):find("[\128-\255]") then
			local word_end = vim.fn.matchend(line, [[\k\+\|\%(\k\@!\S\)\+]], pos[2])
			if word_end == pos[2] + 1 + vim.str_utf_end(line, pos[2] + 1) then count = count - 1 end
			vim.cmd.normal { "v" .. (count > 0 and count .. "e" or ""), bang = true }
			return
		end

		offset = offset - 1 -- so a word's last character counts as its end
		for _ = 1, count do
			local found = next_pos(line, offset, "e", opts)
			while not found and row < vim.api.nvim_buf_line_count(0) do
				row = row + 1
				line = vim.fn.getline(row)
				found = next_pos(line, 0, "e", opts)
			end
			if not found then break end
			offset = found
		end
		vim.cmd.normal { "v", bang = true }
		vim.api.nvim_win_set_cursor(0, { row, str.offset(line, offset) - 1 })
		return
	end

	if vim.v.count1 > 1 or next_pos(line, offset, "w", opts) then
		require("spider").motion("w")
		if not vim.deep_equal(pos, vim.api.nvim_win_get_cursor(0)) then return end
	end
	if line ~= "" then
		vim.cmd.normal { "v$h", bang = true }
	elseif vim.v.operator ~= "c" then
		vim.cmd.normal { "v", bang = true }
	end
end

return {
	"chrisgrieser/nvim-spider",
	keys = {
		{ "w",  function()
			local pos = vim.api.nvim_win_get_cursor(0)
			require("spider").motion("w")
			-- spider returns early at EOF without moving; fall back to native w
			if vim.deep_equal(pos, vim.api.nvim_win_get_cursor(0)) then
				vim.cmd.normal { "w", bang = true }
			end
		end, mode = { "n", "x" }, desc = "Spider-w" },
		{ "w",  operator_w, mode = "o", desc = "Spider-w" },
		{ "e",  function() require("spider").motion("e") end,  mode = { "n", "x", "o" }, desc = "Spider-e" },
		{ "b",  function() require("spider").motion("b") end,  mode = { "n", "x", "o" }, desc = "Spider-b" },
		{ "ge", function() require("spider").motion("ge") end, mode = { "n", "x", "o" }, desc = "Spider-ge" },
	},
	opts = {
		skipInsignificantPunctuation = false,
	},
}
