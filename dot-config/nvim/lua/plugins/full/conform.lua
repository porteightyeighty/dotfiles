return { -- Autoformat
	"stevearc/conform.nvim",
	event = { "BufWritePre" },
	cmd = { "ConformInfo" },
	keys = {
		{
			"<leader>f",
			function()
				require("conform").format({ async = true, lsp_format = "fallback" })
			end,
			mode = "",
			desc = "[F]ormat buffer",
		},
		{
			"<leader>tf",
			function()
				vim.g.disable_autoformat = not vim.g.disable_autoformat
				vim.notify("Format on save " .. (vim.g.disable_autoformat and "off" or "on"))
			end,
			desc = "[T]oggle [f]ormat on save",
		},
	},
	opts = {
		notify_on_error = true,
		format_on_save = function(bufnr)
			if vim.g.disable_autoformat then
				return nil
			end
			-- Disable "format_on_save lsp_fallback" for languages that don't
			-- have a well standardized coding style. You can add additional
			-- languages here or re-enable it for the disabled ones.
			local disable_filetypes = { c = true, cpp = true }
			local slow_filetypes = { apex = true }
			if disable_filetypes[vim.bo[bufnr].filetype] then
				return nil
			elseif slow_filetypes[vim.bo[bufnr].filetype] then
				return {
					timeout_ms = 3000,
					lsp_format = "fallback",
				}
			else
				return {
					timeout_ms = 2000,
					lsp_format = "fallback",
				}
			end
		end,
		-- Salesforce metadata uses 4 spaces
		formatters = { xmllint = { env = { XMLLINT_INDENT = "    " } } },
		formatters_by_ft = {
			lua = { "stylua" },
			-- Conform can also run multiple formatters sequentially
			python = { "ruff_organize_imports", "ruff_format" },
			apex = { "prettier" },
			java = { "google-java-format" },
			xml = { "xmllint" },
			nix = { lsp_format = "never" },
			css = { "prettier" },
			html = function(bufnr)
				-- Aura files are html here, but prettier has no parser for them
				if vim.api.nvim_buf_get_name(bufnr):match("%.html?$") then
					return { "prettier" }
				end
				return { lsp_format = "never" }
			end,
			javascript = { "prettier" },
			javascriptreact = { "prettier" },
			json = { "prettier" },
			typescript = { "prettier" },
			typescriptreact = { "prettier" },
			vue = { "prettier" },
		},
	},
}
