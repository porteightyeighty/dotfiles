local servers = require("config.servers")

vim.lsp.config("*", {
	before_init = function(params)
		-- get_lsp_capabilities() only returns blink's completion additions; merging keeps
		-- the default capabilities (publishDiagnostics etc.) intact
		params.capabilities =
			vim.tbl_deep_extend("force", params.capabilities, require("blink.cmp").get_lsp_capabilities())
	end,
})

-- Prevent html LSP from attaching to Aura component files (lwc_ls handles those)
vim.lsp.config("html", {
	root_dir = function(bufnr, on_dir)
		local path = vim.api.nvim_buf_get_name(bufnr)
		if path:find("/lwc/", 1, true) then
			return
		end
		on_dir(vim.fn.getcwd())
	end,
})

-- Crashes on initialize without a root
vim.lsp.config("lwc_ls", { workspace_required = true })

-- Vue SFCs: vue_ls handles template/style, vtsls handles TypeScript in <script>
vim.lsp.config("vtsls", {
	filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact", "vue" },
	settings = {
		vtsls = {
			tsserver = {
				globalPlugins = {
					{
						name = "@vue/typescript-plugin",
						location = vim.fn.stdpath("data")
							.. "/mason/packages/vue-language-server/node_modules/@vue/typescript-plugin",
						languages = { "vue" },
						configNamespace = "typescript",
					},
				},
			},
		},
	},
})

-- Apex LSP needs custom args (jar path, heap size) beyond the shared default
vim.lsp.config("apex_ls", {
	apex_jar_path = vim.fn.stdpath("data") .. "/mason/share/apex-language-server/apex-jorje-lsp.jar",
	apex_enable_semantic_errors = true,
	apex_jvm_max_heap = "4096m",
	filetypes = { "apex", "apexcode", "trigger" },
})

-- Run clippy instead of plain `cargo check` on save for richer lints
vim.lsp.config("rust_analyzer", {
	settings = {
		["rust-analyzer"] = {
			check = { command = "clippy" },
		},
	},
})

local lsp_names = vim.tbl_keys(servers)
vim.lsp.enable(lsp_names)
vim.lsp.enable("nixd") -- from home.nix; Mason lacks it

vim.diagnostic.config({
	virtual_text = true,
})

vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("UserLspConfig", {}),
	callback = function(ev)
		local function map(mode, lhs, rhs, desc)
			vim.keymap.set(mode, lhs, rhs, { buffer = ev.buf, desc = desc })
		end

		-- Navigation
		map("n", "gd", vim.lsp.buf.definition, "[G]oto [D]efinition")
		map("n", "gI", vim.lsp.buf.implementation, "[G]oto [I]mplementation")
		map("n", "gD", vim.lsp.buf.declaration, "[G]oto [D]eclaration")

		-- Documentation
		map("n", "K", vim.lsp.buf.hover, "Hover Documentation")

		-- Rename
		map("n", "<leader>rn", vim.lsp.buf.rename, "[R]e[n]ame")

		-- Code actions
		map({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, "[C]ode [A]ction")
		map("n", "<leader>cw", vim.lsp.buf.workspace_symbol, "[C]ode [W]orkspace Symbols")

		-- Inlay hints (off by default; toggle with <leader>ch)
		local client = vim.lsp.get_client_by_id(ev.data.client_id)
		if client and client:supports_method("textDocument/inlayHint") then
			map("n", "<leader>ch", function()
				vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = ev.buf }), { bufnr = ev.buf })
			end, "[C]ode Inlay [H]ints Toggle")
		end
	end,
})
