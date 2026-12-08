-----------------
-- vim options --
-----------------

vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- basic settings
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.cursorline = true
vim.opt.breakindent = true -- when wrapping text, continue at the same indent level
vim.opt.wrap = true
vim.opt.linebreak = true
vim.opt.scrolloff = 10 -- Minimal number of screen lines to keep above and below the cursor.
vim.opt.sidescrolloff = 8 -- Keep 8 columns left/right of cursor
vim.g.have_nerd_font = true

-- Indentation
vim.opt.expandtab = true
vim.opt.shiftwidth = 2
vim.opt.softtabstop = -1
vim.opt.tabstop = 4

-- Search settings

vim.opt.ignorecase = true -- Case-insensitive searching UNLESS \C or one or more capital letters in the search term
vim.opt.smartcase = true

-- Visual sesttings
vim.opt.termguicolors = true
vim.opt.signcolumn = "yes"
vim.opt.colorcolumn = "100"
vim.opt.showmatch = true
vim.opt.matchtime = 2 -- How long to show matching bracket

vim.opt.completeopt = "menuone,noinsert,noselect" -- Completion options
vim.opt.winborder = "rounded"
vim.opt.showmode = false -- Don't show mode in command line
vim.opt.pumheight = 10 -- Popup menu height
vim.opt.pumblend = 10 -- Popup menu transparency
vim.opt.synmaxcol = 300 -- Syntax highlighting limit
vim.opt.list = true -- Displays whitespace where the cursor is.
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

vim.opt.spelllang = "en_gb" -- spell is enabled per filetype in after/ftplugin

-- File handling
vim.opt.undofile = true -- Persistent undo
vim.opt.undodir = vim.fn.expand("~/.vim/undodir") -- Undo directory
vim.opt.updatetime = 300 -- Faster completion
vim.opt.timeoutlen = 500 -- Key timeout duration
vim.opt.ttimeoutlen = 0 -- Key code timeout

-- Behavior settings
vim.opt.mouse = "a" -- Enable mouse support

-- Split behaviour
vim.opt.splitright = true -- vertical splits
vim.opt.splitbelow = true -- horizontal splits
vim.opt.splitkeep = "screen" -- keep text in place when splits open

-- preview substitions (:%s/foo/bar)
vim.opt.inccommand = "split"

-- if performing an operation that would fail due to unsaved changes in the buffer (like `:q`),
-- instead raise a dialog asking if you wish to save the current file(s)
-- See `:help 'confirm'`
vim.opt.confirm = true

-- Fold options are managed by nvim-ufo (foldlevel/foldcolumn/foldmethod)

-- Filetype detection
vim.filetype.add({
	extension = {
		cls = function(path)
			-- Only treat .cls as Apex if inside a Salesforce project.
			-- Use vim.fs.find (not findfile + ";") so project paths containing
			-- spaces resolve correctly — findfile parses spaces as 'path' separators.
			if vim.fs.find("sfdx-project.json", { path = vim.fn.fnamemodify(path, ":h"), upward = true })[1] then
				return "apex"
			end
			-- Fall through to default (LaTeX \documentclass)
		end,
		trigger = "apex",
		apex = "apex",
	},
	pattern = {
		[".*/aura/[^/]+/[^/]+%.cmp"] = "html",
		[".*/aura/[^/]+/[^/]+%.app"] = "html",
		[".*/aura/[^/]+/[^/]+%.evt"] = "html",
		[".*/aura/[^/]+/[^/]+%.intf"] = "html",
	},
})
