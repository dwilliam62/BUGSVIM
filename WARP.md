# WARP.md

This file provides guidance to WARP (warp.dev) when working with code in this repository.

## Project Overview

This is **Tsukiyo NeoVim** (also referenced as **bugsvim**), a modern Lua-based NeoVim configuration using `lazy.nvim` as the plugin manager. The configuration targets NeoVim 0.12+ (including 0.13) and provides a fully-featured development environment with LSP support, Treesitter highlighting/textobjects, auto-formatting, linting, debugging, UI utilities, and Git integration.

## Architecture

### Repository Structure

```
├── init.lua / nvim/init.lua  # Entry point - bootstraps lazy.nvim and loads config modules
├── install.sh                # Unified root installer & auto-dispatcher (--distro, --debug, --list-distros)
├── lib/
│   └── common.sh             # Sourced shared library for all install scripts
├── installers/               # Per-distro drivers, dispatched to by install.sh
│   ├── install-alpine.sh     # Alpine Linux installation script
│   ├── install-arch.sh       # Arch Linux installation script
│   ├── install-bazzite.sh    # Bazzite (Fedora Atomic) installation script
│   ├── install-debian.sh     # Debian / Ubuntu installation script
│   ├── install-fedora.sh     # Fedora Linux installation script
│   ├── install-freebsd.sh    # FreeBSD installation script
│   ├── install-gentoo.sh     # Gentoo Linux installation script
│   ├── install-netbsd.sh     # NetBSD installation script
│   ├── install-openbsd.sh    # OpenBSD installation script
│   └── install-opensuse.sh   # OpenSUSE installation script
└── install-windows.ps1       # Windows PowerShell installation script (standalone; install.sh does not handle Windows)
```

### Treesitter Architecture

- **`nvim-treesitter` (`main` branch)**:
  - Supports NeoVim 0.12+ (built-in treesitter highlighting with `vim.treesitter.start()`).
  - Requires the `tree-sitter` CLI installed on the system (`tree-sitter-cli` package or via cargo) for compiling language parsers with `:TSUpdate`.
- **`nvim-treesitter-textobjects` (`main` branch)**:
  - Direct Lua API keybindings for textobject selections (`af`/`if`, `ac`/`ic`, `aa`/`ia`), jumping movements (`]m`, `[m`, `]]`, `[[`), and parameter swapping (`<leader>a`, `<leader>A`).

### Installation & Update Scripts

The root `install.sh` is the single entry point: it auto-detects the distribution and `exec`s the matching driver in `installers/`. Each `installers/install-<distro>.sh` driver (and `install-windows.ps1` on Windows, which is standalone) also works when invoked directly and provides full installation, dependency, and modular update modes:
- **Full Install**: `bash install.sh` (or `bash installers/install-<distro>.sh`, or `.\install-windows.ps1 -InstallDeps`)
- **Force Reinstall**: `bash installers/install-<distro>.sh -f` / `--force` (or `.\install-windows.ps1 -Force`)
- **Update Mode**: `bash installers/install-<distro>.sh -u` / `--update` (or `.\install-windows.ps1 -Update`)
  - Runs the `UPDATE_TASKS` pipeline.
  - Verifies and installs `tree-sitter-cli` if missing.
  - Cleans legacy `nvim-treesitter` caches from older `master` checkouts.
  - Syncs the updated `nvim/` config directory to `~/.config/nvim` (or `%LOCALAPPDATA%\nvim` on Windows).
- **Dependency Check & Install**: `bash installers/install-<distro>.sh -d` / `--deps` (or `.\install-windows.ps1 -Deps`)
  - Checks for all required system packages, language servers, formatters, linters, npm packages, python packages, and luarocks tools.
  - Installs any missing dependencies.
  - Runs full verification.
- **Config Update Mode**: `bash install.sh -c` / `--update-config`
  - Pulls the repo (`git pull --ff-only`), backs up `~/.config/nvim`, re-syncs it from `nvim/` (pruning entries no longer in the repo, dotfiles included), then runs `nvim --headless "+Lazy! sync" +qa` so new plugins are installed and updates installed treesitter parsers synchronously.
  - Use this after new plugins are added upstream; `-u` only re-syncs the local checkout and never removes files deleted in the repo.

The full-install path also runs `ensure_org_directory`, which creates `~/org` and `~/org/refile.org` to match the org.nvim plugin spec (`org_directory`, `agenda_files`, `default_notes_file`). Drivers set `REPO_ROOT` to the repo root so `lib/common.sh` and `nvim/` resolve regardless of the current directory.

### Plugin Manager: lazy.nvim

- **Bootstrap**: Automatically clones `lazy.nvim` to `~/.local/share/nvim/lazy/lazy.nvim` if not present.
- **Plugin specs**: Defined in `lua/plugins/` directory and auto-imported.
- **Color scheme**: Defaults to `tokyonight-night`.
- **Lockfile**: Managed at `lazy-lock.json` (`~/.config/nvim/lazy-lock.json`).

### LSP Architecture

LSP is managed through two layers:

1. **`lua/servers/init.lua`**: Central orchestration
   - Sets shared LSP capabilities (default capabilities merged with `blink.cmp` capabilities) for all servers via `vim.lsp.config('*', ...)`.
   - Requires and initializes each language server module in `lua/servers/*.lua`.
   - Enables configured servers via `vim.lsp.enable()`.

2. **`lua/servers/*.lua`**: Individual server configurations
   - Configured with server-specific settings and attach callbacks.

### Formatter & Linter Configuration

**Conform.nvim** (formatting in `lua/plugins/conform.lua`):
- Format on save enabled (500ms timeout, fallback to LSP).
- Formatters:
  - Lua: `stylua`
  - Python: `ruff_format`
  - JavaScript / TypeScript: `prettierd`
  - C / C++: `clang-format`
  - Bash: `shfmt`
  - Web (HTML/CSS/JSON/YAML/Markdown): `prettierd`

**nvim-lint** (linting in `lua/plugins/nvim-lint.lua`):
- Lints on buffer save (`BufWritePost`).
- Linters:
  - JavaScript / TypeScript: `eslint_d`
  - Lua: `luacheck`
  - C / C++: `cpplint`
  - Rust: `clippy`
  - Python: `ruff`

## Common Commands

### Configuration & Code Quality

| Task | Command |
|------|---------|
| Edit NeoVim config | `nvim ~/.config/nvim/init.lua` (or `<leader>rc` inside NeoVim) |
| Format Lua files | `stylua nvim/lua/` (or in NeoVim: `<leader>cf`) |
| Check Lua code | `cd nvim && luacheck lua/` |
| Run Distro Update | `bash install.sh -u` (or `bash installers/install-<distro>.sh -u`) |

### Plugin & Treesitter Management

| Task | Command |
|------|---------|
| View installed plugins | `:Lazy` in NeoVim |
| Sync / Update plugins | `:Lazy sync` or `:Lazy update` |
| Update Treesitter parsers | `:TSUpdate` in NeoVim |
| Install parser manually | `:TSInstall <language>` |
| Check system health | `:checkhealth` in NeoVim |

### LSP Operations

| Keybinding | Action |
|-----------|--------|
| `gd` | Go to definition |
| `gD` | Go to declaration |
| `gr` | Go to references |
| `gI` | Go to implementation |
| `gy` | Go to type definition |
| `<leader>ca` | Code actions |
| `<leader>rn` / `<leader>cR` | Rename symbol / file |

## Development Practices

### Adding a New LSP Server

1. Create a new file `lua/servers/<server_name>.lua` following existing server patterns.
2. Export a function that calls `vim.lsp.config` with the server settings. Shared capabilities come from `vim.lsp.config('*', ...)` in `lua/servers/init.lua`, so no `capabilities` argument is needed.
3. Import and initialize the server in `lua/servers/init.lua`.
4. Add the server name to the `vim.lsp.enable()` table in `lua/servers/init.lua`.

### Adding a New Plugin

1. Create `lua/plugins/<plugin_name>.lua` with a `lazy.nvim` spec.
2. Return the spec table with repository, event/cmd/keys triggers, and `opts`/`config`.
3. `lazy.nvim` will automatically discover and load the file.

### Formatting Rules

- All Lua files must adhere to `.stylua.toml` (160 column width, single quotes, Unix line endings).
- Web and markdown files formatted using `prettierd` / `prettier`.
