return {
	"mfussenegger/nvim-jdtls",
	ft = "java",
	config = function()
		local mason_share = vim.fn.stdpath("data") .. "/mason/share"
		local bundles =
			vim.fn.glob(mason_share .. "/java-debug-adapter/com.microsoft.java.debug.plugin-*.jar", true, true)
		-- not OSGi bundles; jdtls can't load them
		local excluded = {
			["com.microsoft.java.test.runner-jar-with-dependencies.jar"] = true,
			["jacocoagent.jar"] = true,
		}
		for _, jar in ipairs(vim.fn.glob(mason_share .. "/java-test/*.jar", true, true)) do
			if not excluded[vim.fs.basename(jar)] then
				table.insert(bundles, jar)
			end
		end

		vim.api.nvim_create_autocmd("FileType", {
			pattern = "java",
			callback = function()
				local root = vim.fs.root(0, { "gradlew", "mvnw", "pom.xml", "build.gradle", ".git" }) or vim.fn.getcwd()
				local name = vim.fn.fnamemodify(root, ":t") .. "-" .. vim.fn.sha256(root):sub(1, 8)
				local workspace = vim.fn.stdpath("cache") .. "/jdtls-workspaces/" .. name

				require("jdtls").start_or_attach({
					cmd = { vim.fn.stdpath("data") .. "/mason/bin/jdtls", "-data", workspace },
					root_dir = root,
					capabilities = require("blink.cmp").get_lsp_capabilities(),
					init_options = { bundles = bundles },
					settings = {
						java = {
							signatureHelp = { enabled = true, description = { enabled = true } },
						},
					},
				})

				vim.keymap.set("n", "<leader>dn", function()
					require("jdtls").test_nearest_method()
				end, { buffer = true, desc = "[D]ebug: [N]earest test" })
				vim.keymap.set("n", "<leader>dN", function()
					require("jdtls").test_class()
				end, { buffer = true, desc = "[D]ebug: Test class" })
			end,
		})
	end,
}
