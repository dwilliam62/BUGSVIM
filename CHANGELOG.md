# 📋 bugsvim Changelog

> ** ✨ A comprehensive history of changes, improvements, and updates to
> bugsvim**

---

# 🚧 **Unreleased**

#### 📅 **Updated: Dec, 2026**

- `./install.sh` now reports the actual detected OS instead of only the installer key
  - on Ubuntu and other derivatives the auto-detect line printed `Auto-detected system: debian`, which looked like a misdetection even though dispatching to the Debian/Ubuntu installer is intentional
  - new `detect_os_display_name` helper in `install.sh` reads `PRETTY_NAME` (falling back to `ID`) from `/etc/os-release`, so Ubuntu now prints `Auto-detected system: Ubuntu <version> (using debian installer)`
  - systems whose name already matches the installer key keep the original `Auto-detected system: <key>` message, and installer dispatch is unchanged
- Fixed Fedora 44+ Node.js install failure (`nodejs` / `npm` conflict with the swappable `-bin` alternatives)
  - `installers/install-fedora.sh`: removed `nodejs` and `npm` from the dnf batch list and added `install_nodejs_npm`
  - if `node` and `npm` already work, it skips the install (Fedora 44+ usually has `nodejsXX-bin` already)
  - otherwise it tries `dnf install nodejs npm`; on failure it finds the installed `nodejsXX-bin` package and installs that version plus `nodejsXX-npm-bin`, or picks the newest available `nodejsXX-bin` from dnf
  - fixes the error `installed package nodejs22-bin conflicts with alternative-for(nodejs-bin) provided by nodejs` that made the batch retry every package individually
- Removed hyprls support
  - deleted `nvim/lua/servers/hyprls.lua` and removed its require/enable entries from `nvim/lua/servers/init.lua`
  - removed the interactive `build_hyprls` prompt and function from the Debian, Fedora and openSUSE installers
  - removed `hyprls` from the Arch AUR package list
  - removed hyprls from `README(.es).md`, `POST-INSTALL(.es).md`, `PACKAGES.txt`, `INSTALL.md`, `INSTALL-SCRIPTS(.es).md`
  - new `remove_hyprls` helper in `lib/common.sh` runs on `-d` / `--deps` and `-c` / `--update-config` and deletes leftover `~/.config/nvim/lua/servers/hyprls.lua` and `~/.local/bin/hyprls` files; system packages (e.g. the AUR `hyprls` package) are not removed
- Fixed stale treesitter parsers causing query errors and `noice.nvim` errors on `:`
  - `nvim/lua/plugins/nvim-treesitter.lua`: `build = ':TSUpdate'` returned before the async update task finished, so headless `Lazy sync` exited before rebuilds completed; `build` now waits for `utils.treesitter.sync()`
  - `nvim/lua/utils/treesitter.lua`: new `sync()` helper rebuilds parsers whose pinned grammar revision changed and force-reinstalls legacy parsers missing `parser-info/<lang>.revision` metadata (nvim-treesitter's `update()` asserts on those); the plugin config now calls it alongside `install(parsers)`, since `install(parsers)` only adds missing parsers and leaves old parser binaries behind after grammar revisions change, breaking `vim`/`sql` highlights, folds, injections and locals queries
  - `lib/common.sh` `-c` / `--update-config` now runs a synchronous `utils.treesitter.sync()` after `Lazy sync` so installed parsers are rebuilt before the headless session exits
  - verified by opening a Lua file and entering `:` under NeoVim 0.13: no query error and no `noice.nvim` error notifications
- NeoVim 0.13 compatibility with NeoVim 0.12 support kept
  - `nvim/lua/config/autocmds.lua`: `TextYankPost` highlight uses `vim.hl.hl_op` on NeoVim 0.13+ and falls back to `vim.hl.on_yank` on 0.12, removing the deprecated 0.13 call without dropping 0.12 support
  - minimum NeoVim version raised to 0.12+ in `README.md`, `README.es.md`, `INSTALL.es.md`, `INSTALL-SCRIPTS.es.md`, `WARP.md`, and the version checks in all ten distro installers (Arch, Debian, Fedora, Gentoo, openSUSE, Alpine, Bazzite, FreeBSD, OpenBSD, NetBSD)
  - verified with a NeoVim 0.12.6 tarball: options, autocmds, LSP keymaps, diagnostics and all server configs load, and shared capabilities merge into each server config
- LSP capabilities centralized
  - `nvim/lua/servers/init.lua` sets default capabilities merged with `blink.cmp` capabilities once through `vim.lsp.config('*', { capabilities = capabilities })`
  - all 13 `nvim/lua/servers/*.lua` modules no longer accept a `capabilities` parameter or repeat the `capabilities = capabilities` field
  - `WARP.md` updated for the new server pattern and corrected the LSP implementation key to `gI`
- Diagnostics setup deduplicated
  - removed the second `require('utils.diagnostics').setup()` call from `nvim/lua/plugins/nvim-lspconfig.lua`; setup remains in `nvim/lua/config/lazy.lua`
- Lua cleanup and quality checks
  - `nvim/lua/plugins/snacks.lua`: `vim.loop.fs_stat` -> `vim.uv.fs_stat`
  - `nvim/lua/config/lazy.lua`: lazy bootstrap uses `vim.uv.fs_stat` directly
  - `nvim/.luacheckrc`: added `dd` and `bt` globals, clearing the only luacheck warning
  - formatted `nvim/lua/` with `stylua`; both `stylua --check lua/` and `luacheck lua/` pass with 0 warnings and 0 errors
- `:checkhealth` cleanup
  - disabled the unused Perl provider (`vim.g.loaded_perl_provider = 0`) so `:checkhealth` no longer warns about the missing `Neovim::Ext` Perl module
  - `vim.pack` warning cleared by removing the empty local plugin directories (`~/.local/share/nvim/site/pack/core/opt` and `core`) that had no `nvim-pack-lock.json`
  - `POST-INSTALL.md` now lists the intentional `Snacks.image`/`quickfile`/`scope` disabled messages and `which-key` overlapping-keymap warnings as expected output

#### 📅 **Updated: Oct, 2026**

- Installers reorganized: the per-distro drivers moved from the repo root into `installers/`, leaving `install.sh` as the single root entry point
  - `install.sh` now dispatches to `installers/install-<distro>.sh`
  - each driver sets `REPO_ROOT` to its parent directory, so `lib/common.sh` and `nvim/` resolve no matter what the current directory is
  - drivers still work when invoked directly, e.g. `bash installers/install-arch.sh -u`
  - `install-windows.ps1` stays at the root: it is standalone, and `install.sh` does not detect or handle Windows
  - docs updated: `README(.es).md`, `INSTALL(.es).md`, `INSTALL-SCRIPTS(.es).md`, `PACKAGES.txt`, `WARP.md`
- New `ensure_org_directory` helper in `lib/common.sh`, called by every distro installer's full-install path
  - creates `~/org` and `~/org/refile.org` to match the org.nvim plugin spec (`org_directory`, `agenda_files`, `default_notes_file`)
  - override the location with `ORG_DIRECTORY`
- New `-c` / `--update-config` mode for updating the NeoVim config itself, including new plugins
  - `-u` only re-synced the local checkout: it never fetched upstream and never removed files deleted in the repo, so a removed plugin spec kept loading out of `~/.config/nvim`
  - `-c` runs `git pull --ff-only`, backs up `~/.config/nvim` (once per run), re-syncs with pruning of entries that no longer exist in the repo, then runs `nvim --headless "+Lazy! sync" +qa` so new plugins are installed
  - `sync_neovim_config` now copies dotfiles too: `cp -r nvim/*` never matched `.luacheckrc`, `.luarc.json` or `.stylua.toml`, so those had never reached `~/.config/nvim`
- Added `nvim/lua/plugins/org.lua` (org.nvim), committed disabled with its insert-mode mappings turned off so blink.cmp's `<Tab>`/`<S-Tab>`/`<CR>` keep working in `.org` buffers
- Added Go and Zig language support
  - new `nvim/lua/servers/gopls.lua` and `nvim/lua/servers/zls.lua`, required and enabled in `nvim/lua/servers/init.lua`
  - `gopls` also attaches to `gomod`, `gowork` and `gotmpl` buffers, with unimported completions, placeholders, inlay hints and the `unusedparams`/`unusedwrite` analyses
  - `zls` covers `zig`/`zir` and keeps build-on-save and autofix off, so conform owns formatting and the two do not fight over the same buffer
  - formatters: `goimports` with `gofmt` as the fallback for Go, `zigfmt` (`zig fmt`) for Zig
  - linter: `golangci-lint` for Go (Zig has no standalone linter; zls reports diagnostics instead)
  - `zig` added to the treesitter parser list (`go` was already there)
  - new `install_go_zig_support` step in `lib/common.sh`, called by all ten distro installers and by `install-windows.ps1`; skip it with `INSTALL_GO_ZIG=n`
    - builds `gopls`, `goimports` and `golangci-lint` with `go install` into `~/.local/bin`, trying the golangci-lint `/v2` module path first and falling back to v1
    - installs `zig` and `zls` from the upstream release archives, resolving the current zig version from `ziglang.org/download/index.json` and the asset for the host from the `zigtools/zls` release
    - reports what it cannot provide as optional instead of failing the run: the upstream tarballs are glibc-only, so Alpine uses its own `zig`/`zls` packages and musl hosts are skipped with a hint, and the Go programs are skipped when no Go toolchain is present
  - installers gained the matching packages where they exist: `go gopls zig zls golangci-lint` on Arch, `golang gopls` on Fedora/openSUSE, `go zig zls` on Alpine, `dev-lang/go`/`dev-lang/zig` on Gentoo, `go`/`golang-go`/`golang` on the BSDs, Debian and Bazzite
  - `verify_installation` now reports the Go/Zig toolchain in its own section, so a missing `gopls`/`zls` does not read as a broken core install
  - docs updated: `PACKAGES.txt` and `POST-INSTALL.md` (English)
- Restored Rust linting: `nvim-lint`'s `rust = { 'clippy' }` had no clippy to run
  - new `ensure_rust_clippy` step in `lib/common.sh`, called by every distro installer right after the Go/Zig step
    - rustup-based installs get clippy from the default profile, but the rustup *package* ships no toolchain at all (`apt install rustup`, `pacman -S rustup`), so a stable toolchain is fetched before `rustup component add clippy`
    - the distros that package clippy separately are now listed: `clippy` on Fedora and Bazzite's rpm-ostree path, `rust cargo clippy` on openSUSE (which installed no Rust at all), `rust-clippy` on Alpine
  - `verify_installation` gained a Rust section (`rustc`, `cargo`, `cargo-clippy`), so a missing clippy no longer reads as a broken install
  - known gap left alone: `rust-analyzer` is a separate rustup component and is still not installed, so `servers/rust_analyzer.lua` has no server to start (`rustup component add rust-analyzer`)
  - docs updated: `PACKAGES.txt` and `POST-INSTALL.md`

# 🚀 **Current Release - v1.0.6**

#### 📅 **Updated: Sept, 2026**

- Added: `netBSD` to supported distros (v11.x)
- Arch reported bash-server not installed
  - It only checked via `npm`
  - Fixed check for Arch via pacman
- Huge refactor
  - `install.sh` root installer script
  - Calls distro specific installer code
  - About 50% reduction vs. individual per-distro scripts
  - Common functions lib/common.sh
- Added `-u` to update to nvim v12.x+
- Added checks/install for `luacheck/luarock`
- Added `--deps` to check for all needed pkgs and install
- Fedora reported `shfmt` and `clang` missing after `install.sh -d`
  - `dnf` resolves every argument before installing, so the unavailable `shfmt` name aborted the transaction and silently skipped `clang`, `clang-tools-extra`, `luarocks`, `lua-language-server`, `stylua`, `lazygit` and `python3-devel`
  - Installs now use `--skip-unavailable` with a per-package fallback, and unavailable names are reported instead of swallowed by `|| true`
  - Added the `vgaetera/extras` COPR as the `shfmt` source, with `go install mvdan.cc/sh/v3/cmd/shfmt@latest` as a fallback
- Bazzite installer: same all-or-nothing failure fixed
  - `rpm-ostree` aborts the whole layer on a single unknown name; missing names are now dropped, reported, and the rest are layered with a retry
  - Homebrew installs pre-filter formulae so one unknown formula no longer aborts the batch
  - Enables the relativesure/all-packages, atim/lazygit and vgaetera/extras COPRs (via `dnf copr`, or by writing a repo file on images with no copr plugin)
  - Added `lua-language-server`, uses `tree-sitter-cli` on the rpm-ostree path, and warns that layered packages need a reboot before they are usable
- Docs: Fedora sections of `INSTALL.md`, `INSTALL.es.md`, `PACKAGES.txt` and `INSTALL-SCRIPTS.md` (+`.es.md`) no longer list `shfmt` as a Fedora package and now enable the required COPRs
- All distro installers: package installs are resilient now
  - `apt`, `dnf`, `zypper`, `pacman`, `apk`, `emerge`, `pkg`, `pkgin` and `pkg_add` resolve the entire argument list before installing, so a single unavailable name aborted the transaction and installed *nothing* (verified in containers)
  - New shared `install_packages_resilient` helper in `lib/common.sh`: install the batch first, then retry one package at a time so the resolvable packages still land and only genuinely unavailable names are reported
  - `install-fedora.sh` and `install-bazzite.sh` now use the same helper (dnf keeps `--skip-unavailable` as a first pass)
- Package audit fixes (each previously aborted its whole transaction)
  - openSUSE: `luarocks` -> `lua54-luarocks` (openSUSE only ships versioned luarocks packages)
  - Alpine: dropped `lua5.1-luacheck` and `py3-pyright` (neither exists; pyright comes from pip)
  - Gentoo: `dev-ruby/pkg-config` -> `dev-util/pkgconf`, added `llvm-core/clang`, moved overlay-only tools to guarded steps, and enables the GURU overlay
  - Debian/Ubuntu: `lua-language-server` is not packaged, so it is installed from the upstream release into `~/.local`
  - Docs: Debian/Ubuntu and Arch one-liners no longer list packages those repositories do not provide (`lua-language-server`, `bash-language-server`, `nil`, `alejandra`, `prettier`, `stylua`, `lazygit`)
- BSD installers validated on real FreeBSD 15, OpenBSD 7.8 and NetBSD 11 VMs
  - `run_as_root` now probes which privilege tool actually works: FreeBSD ships `doas` with `permit persist :wheel`, which prompted for a password and aborted the whole run even though `sudo` was passwordless
  - FreeBSD: `lua`, `lua-luarocks`, `lua-luacheck`, `lua51-luacheck` and `py3-pip` do not exist; uses `lua54`, `lua54-luarocks`, `lua54-luacheck`, plus native `ruff` and `py<ver>-pyright` with pip as fallback
  - OpenBSD: dropped `pkgconf`, `npm` (the node package provides it) and `lazygit` (not packaged), fixed `luarocks--lua51` -> `luarocks-lua54`, and added `clang-tools-extra` (provides unversioned clangd/clang-format) and `lua-language-server`
  - All three BSD scripts now install ruff/pyright (previously missing entirely) and pass `--break-system-packages`, since BSD Python is marked externally managed
  - `update_treesitter_cli` sets `LIBCLANG_PATH` when libclang lives in a versioned llvm directory (`/usr/local/llvm*/lib`), which makes the cargo fallback succeed on OpenBSD (verified: tree-sitter-cli 0.27.0)
  - Package-install failures now log the package manager's own error line instead of a generic "unavailable"
- Debian/Ubuntu validated with a full install on a real trixie VM
  - `fd-find` installs `fdfind` (or `fd-find`), while the binary actually named `fd` sits outside PATH in `/usr/lib/cargo/bin`, so `fd` was never resolvable; the installer now locates any of those (including via `dpkg -L`), installs `fd-find` if needed, and links `~/.local/bin/fd`
  - the same helper links Debian's renamed `bat` binary (`batcat`) as `~/.local/bin/bat`
  - `configure_shell_path` only looked for `~/.npm-global/bin`, so a shell rc that already had that line never received `~/.local/bin` - leaving ruff, pyright, lua-language-server, hyprls and the fd link installed but unreachable. Both locations are now checked separately and the missing entry is added
  - `backup_neovim_config` no longer aborts non-interactive installs: the prompt is skipped when stdin is not a tty and the existing config is backed up automatically instead of dying on EOF under `set -e`
  - tree-sitter CLI is now version-checked: Debian trixie packages 0.22.6 while nvim-treesitter requires >= 0.26.1 to compile parsers. A newer prebuilt Linux CLI is downloaded into `~/.local/bin` (cargo build stays as the fallback), and `:TSInstall` now compiles parsers successfully
- Remaining `:checkhealth` errors resolved
  - `snacks.lua` now asserts `vim.ui.input`/`vim.ui.select` immediately after setup: snacks left Neovim's defaults in place, which `Snacks.health` reported as errors
  - New `install_doc_toolchain` step in every installer (skip with `INSTALL_DOC_TOOLS=n`): installs `@mermaid-js/mermaid-cli` (mmdc) via npm and unpacks the static `tectonic` release into `~/.local/bin`, clearing the Mermaid/LaTeX preview errors
  - `POST-INSTALL.md` now documents the `~/.local/bin` PATH requirement (not just `~/.npm-global/bin`), the optional preview tooling, the tree-sitter CLI version requirement, and which `:checkhealth` messages are expected in a headless session (dashboard, kitty graphics, unset `TERM`)

#### 📅 **Updated: August, 2026**

- Updated bash scripts for `env`
- Removed neovim from install scripts
- Added json/jsonc formatters
- Added `jq` to deps
- Fixed stall after hyprls install

#### 📅 **Updated: April, 2026**

- Added:
  - Install script for Bazzite linux

#### 📅 **Updated: January, 2026**

- Added:
  - Install script for Alpine linux

#### 📅 **Updated: December, 2025**

- Added:
  - Install script for gentoo
    - First pass

- 🛠️ Fixed:
  - `blink-cmp` set defaults for completion
    - `tab`, `alt-tab`, `cr`
  - Inline diagnostics
    - Fix virtual_text severity config to properly show inline diagnostics
    - Changed from 'severity = HINT' to 'severity = {min = HINT}'
    - Rename cursor diagnostics keymap from `<leader>Dc` to `<leader>cd`
      - Avoids confusion with debug menu which uses `<leader>d\*`` keybinds
  - `hyprls` build process
  - Markdown preview failed build, modified build order

  - 🚀 Added:
    - 📝 Documentaion
      - Keybinds
      - Markdown LSP preview
      - Install scripts
