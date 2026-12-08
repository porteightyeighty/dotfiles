local function normal(keys)
	vim.cmd.normal({ keys, bang = true })
end

-- Vim's operator-pending w, but it also stops at subwords
local function operator_w()
	local start_row, before = vim.fn.line("."), vim.fn.getline("."):sub(1, vim.fn.col(".") - 1)
	local change = vim.v.operator == "c" and vim.fn.getline("."):find("^[^ \t]", #before + 1)
	local spider, opts = require("spider.motion-logic"), require("spider.config").globalOpts
	local count, virtualedit = vim.v.count1, vim.wo.virtualedit
	local row, col, line

	vim.wo.virtualedit = "onemore" -- lets w go past the last character
	for i = 1, count do
		if change then
			vim.fn.search("\\S", "cW")
		end -- unlike dw, cw skips empty lines
		row, col, line = vim.fn.line("."), vim.fn.col("."), vim.fn.getline(".")
		local subword = spider.getNextPosition(line, col, "w", opts)
		normal("w")
		local next_line = vim.fn.line(".") > row
		-- spider only knows ASCII, so it sees false subwords after other characters
		if subword and (next_line or subword < vim.fn.col(".")) and line:byte(subword - 1) < 128 then
			vim.fn.cursor(row, subword)
		elseif next_line and i == count then
			if line == "" then
				vim.fn.cursor(row + 1, 1)
			else
				vim.fn.cursor(row, #line + 1)
			end
		end
	end
	row, col = vim.fn.line("."), vim.fn.col(".")
	vim.wo.virtualedit = virtualedit

	if change then
		col = #(line:sub(1, col - 1):match(".*[^ \t]") or "") + 1
	end
	if col > 1 and col > #vim.fn.getline(row) then
		-- only a visual selection can include the last character
		vim.fn.cursor(start_row, #before + 1)
		local linewise = vim.v.operator == "d" and row > start_row and not before:find("[^ \t]")
		normal(linewise and "V" or "v")
		col = col - 1
	end
	vim.fn.cursor(row, col)
end

return {
	"chrisgrieser/nvim-spider",
	keys = {
		{
			"w",
			function()
				local pos = vim.api.nvim_win_get_cursor(0)
				require("spider").motion("w")
				-- spider returns early at EOF without moving; fall back to native w
				if vim.deep_equal(pos, vim.api.nvim_win_get_cursor(0)) then
					normal("w")
				end
			end,
			mode = { "n", "x" },
			desc = "Spider-w",
		},
		{ "w", operator_w, mode = "o", desc = "Spider-w" },
		{
			"e",
			function()
				require("spider").motion("e")
			end,
			mode = { "n", "x", "o" },
			desc = "Spider-e",
		},
		{
			"b",
			function()
				require("spider").motion("b")
			end,
			mode = { "n", "x", "o" },
			desc = "Spider-b",
		},
		{
			"ge",
			function()
				require("spider").motion("ge")
			end,
			mode = { "n", "x", "o" },
			desc = "Spider-ge",
		},
	},
	opts = {
		skipInsignificantPunctuation = false,
	},
}
