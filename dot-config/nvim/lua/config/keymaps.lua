-------------------
-- Basic Keymaps --
-------------------

-- Visual line movement
vim.keymap.set("n", "j", "v:count == 0 ? 'gj' : 'j'", { expr = true })
vim.keymap.set("n", "k", "v:count == 0 ? 'gk' : 'k'", { expr = true })

-- Clear highlights on search when pressing <Esc> in normal mode
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>")

-- Exit terminal mode in the builtin terminal with a shortcut that is a bit easier
-- for people to discover. Otherwise, you normally need to press <C-\><C-n>, which
-- is not what someone will guess without a bit more experience.
--
-- NOTE: This won't work in all terminal emulators/tmux/etc. Try your own mapping
-- or just use <C-\><C-n> to exit terminal mode
vim.keymap.set("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })

-- Disable arrow keys in normal mode
for arrow, key in pairs({ left = "h", right = "l", up = "k", down = "j" }) do
	vim.keymap.set("n", "<" .. arrow .. ">", function()
		vim.notify("Use " .. key .. " to move!!")
	end)
end

-- Center screen when jumping
vim.keymap.set("n", "n", "nzzzv", { desc = "Next search result (centered)" })
vim.keymap.set("n", "N", "Nzzzv", { desc = "Previous search result (centered)" })
vim.keymap.set("n", "<C-d>", "<C-d>zz", { desc = "Half page down (centered)" })
vim.keymap.set("n", "<C-u>", "<C-u>zz", { desc = "Half page up (centered)" })

-- Buffer navigation
vim.keymap.set("n", "<leader>bn", ":bnext<CR>", { desc = "Next buffer" })
vim.keymap.set("n", "<leader>bp", ":bprevious<CR>", { desc = "Previous buffer" })

-- Splitting & Resizing
vim.keymap.set("n", "<C-Up>", ":resize +2<CR>", { desc = "Increase window height" })
vim.keymap.set("n", "<C-Down>", ":resize -2<CR>", { desc = "Decrease window height" })
vim.keymap.set("n", "<C-Left>", ":vertical resize -2<CR>", { desc = "Decrease window width" })
vim.keymap.set("n", "<C-Right>", ":vertical resize +2<CR>", { desc = "Increase window width" })

---------------------
-- Command aliases --
---------------------

-- I really struggle not to keep shift held down while executing these commands, so papering over the cracks with this!
vim.cmd("command! -bang Wq wq<bang>")
vim.cmd("command! -bang WQ wq<bang>")
vim.cmd("command! -bang W w<bang>")
vim.cmd("command! -bang Q quit<bang>")

-- Disable the command-line window (q: / q/ / q?) — almost always a typo.
-- Still reachable via <C-f> from within command-line or search mode.
-- Exempt while recording, where q ends the macro.
for _, key in ipairs({ "q:", "q/", "q?" }) do
	vim.keymap.set("n", key, function()
		return vim.fn.reg_recording() ~= "" and key or ""
	end, { expr = true })
end
