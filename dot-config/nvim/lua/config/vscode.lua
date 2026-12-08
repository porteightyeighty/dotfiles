vim.opt.ignorecase = true
vim.opt.smartcase = true

vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>")
for _, key in ipairs({ "q:", "q/", "q?" }) do
	vim.keymap.set("n", key, function()
		return vim.fn.reg_recording() ~= "" and key or ""
	end, { expr = true })
end

require("config.lazy")

-- VSCode owns indentation and opening files. Must follow lazy, which resets rtp.
vim.opt.rtp:remove(vim.fn.stdpath("config") .. "/after")
