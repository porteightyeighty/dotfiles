-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	local lazyrepo = "https://github.com/folke/lazy.nvim.git"
	local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
	if vim.v.shell_error ~= 0 then
		vim.api.nvim_echo({
			{ "Failed to clone lazy.nvim:\n", "ErrorMsg" },
			{ out,                            "WarningMsg" },
			{ "\nPress any key to exit..." },
		}, true, {})
		vim.fn.getchar()
		os.exit(1)
	end
end
vim.opt.rtp:prepend(lazypath)

-- Profile (minimal | standard | full) chosen via `nvim --cmd 'lua vim.g.profile=...'`.
-- core always loads; standard adds editing/nav QoL; full adds language tooling.
local profile = vim.g.profile or "full"
local spec = { { import = "plugins.core" } }
local function add_tier(tier, enabled)
	if enabled then
		table.insert(spec, { import = "plugins." .. tier })
		return
	end
	-- cond = false, not omitted: `:Lazy sync` uninstalls plugins missing from the spec
	for file in vim.fs.dir(vim.fn.stdpath("config") .. "/lua/plugins/" .. tier) do
		local mod = require("plugins." .. tier .. "." .. file:gsub("%.lua$", ""))
		for _, plugin in ipairs(type(mod[1]) == "string" and { mod } or mod) do
			plugin.cond = false
			table.insert(spec, plugin)
		end
	end
end
add_tier("standard", profile ~= "minimal")
add_tier("full", profile == "full")

local vscode_plugins = { ["flash.nvim"] = true, ["mini.nvim"] = true, ["nvim-spider"] = true }

-- Setup lazy.nvim
require("lazy").setup({
	spec = spec,
	-- cond, not a smaller spec: lazy prunes plugins missing from the spec from the lockfile.
	defaults = {
		cond = vim.g.vscode and function(plugin) return vscode_plugins[plugin.name] == true end or nil,
	},
	install = { missing = not vim.g.vscode },
	-- Configure any other settings here. See the documentation for more details.
	-- automatically check for plugin updates
	checker = { enabled = not vim.g.vscode },
})
