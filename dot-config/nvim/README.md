# Neovim config

Lazy.nvim-based config, symlinked into `~/.config/nvim` by home-manager
(`xdg.configFile."nvim"` in `home.nix`). Leader is `<Space>`.

## Profiles

The config loads in one of three tiers, selected at launch via `vim.g.profile`
(read in `lua/config/lazy.lua`). A zsh wrapper in `dot-zshrc` picks the tier:

| Command          | Profile    | Loads                                                  |
| ---------------- | ---------- | ------------------------------------------------------ |
| `nvim`           | `full`     | everything (default)                                   |
| `nvim std FILE`  | `standard` | core + editing/navigation QoL, no language tooling     |
| `nvim min FILE`  | `minimal`  | core only (colorscheme + treesitter)                   |

Under the hood the wrapper just passes `--cmd 'lua vim.g.profile="..."'`.
LSP (`config.lsp`) only loads in `full`.

## VSCode

Under the [VSCode Neovim](https://github.com/vscode-neovim/vscode-neovim)
extension (`vim.g.vscode`), `init.lua` loads only `lua/config/vscode.lua` plus
flash, spider, mini.ai and mini.surround. VSCode handles everything else. To
allow another plugin, add it to `vscode_plugins` in `lua/config/lazy.lua`.

Run `nvim` in a terminal once first: plugins are not installed from VSCode.
VSCode `settings.json` (use the absolute path, the GUI may lack the nix PATH):

```jsonc
"vscode-neovim.neovimExecutablePaths.linux": "/home/<user>/.nix-profile/bin/nvim",
"vscode-neovim.neovimExecutablePaths.darwin": "/Users/<user>/.nix-profile/bin/nvim",
"extensions.experimental.affinity": { "asvetliakov.vscode-neovim": 1 }
```

## Layout

```
init.lua              entry point
lua/config/           settings, loaded for every profile (VSCode: only vscode + lazy)
  options · keymaps · autocmds · lsp · servers · lazy · vscode
lua/plugins/
  core/               loads in all profiles
  standard/           loads in standard + full
  full/               loads in full only (LSP, completion, DAP, language tooling)
```

Settings live entirely in `lua/config/`, so they are shared across all
profiles by construction. Profiles only change *which plugins* load, never the
settings. To move a plugin between tiers, just move its file between the
`core/` / `standard/` / `full/` directories.

## Common tasks

- Apply zsh/home-manager changes: `hms`
- Update/prune plugins: `:Lazy sync`
