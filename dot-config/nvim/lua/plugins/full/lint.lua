return {
	"mfussenegger/nvim-lint",
	event = { "BufReadPre", "BufNewFile" },
	config = function()
		local lint = require("lint")
		lint.linters_by_ft = {
			apex = { "pmd" },
			java = { "checkstyle" },
		}

		-- nixpkgs ships PMD 6; nvim-lint's defaults are for PMD 7
		lint.linters.pmd.args = { "-no-cache", "-f", "text", "-R", "rulesets/apex/quickstart.xml", "-d" }
		lint.linters.pmd.parser = require("lint.parser").from_pattern(
			"^.+:(%d+):%s+(.+)$",
			{ "lnum", "message" },
			nil,
			{ source = "pmd", severity = vim.diagnostic.severity.WARN }
		)

		-- checkstyle ships google_checks.xml / sun_checks.xml inside its jar.
		-- Point it at one of those, or swap for a project-local checkstyle.xml.
		lint.linters.checkstyle.config_file = "/google_checks.xml"

		-- checkstyle writes file:/path, nvim-lint only accepts file:///path
		local parse_sarif = lint.linters.checkstyle.parser
		lint.linters.checkstyle.parser = function(output, bufnr, cwd)
			return parse_sarif(output:gsub('"file:/([^/])', '"file:///%1'), bufnr, cwd)
		end

		vim.api.nvim_create_autocmd({ "BufWritePost", "BufReadPost" }, {
			group = vim.api.nvim_create_augroup("nvim-lint", { clear = true }),
			callback = function()
				lint.try_lint()
			end,
		})
	end,
}
