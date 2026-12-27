# Copilot CLI language servers

The user-level `lsp-config.json` enables TypeScript/JavaScript (including JSX
and TSX) and Rust in all projects. It uses the same server implementations
as `.config/nvim/lua/jb/lsp.lua`: native TypeScript (`tsc`/`tsgo`) and
`rust-analyzer`. Neovim's configuration is unchanged.

## Setup

From your home directory, link the configuration and launcher directory:

```bash
mkdir -p ~/.copilot
ln -s ~/dotfiles/.copilot/lsp-config.json ~/.copilot/lsp-config.json
ln -s ~/dotfiles/.copilot/lsp ~/.copilot/lsp
```

If either destination already exists, merge or back it up before linking.
Do not replace your entire `~/.copilot` directory: it also holds local state.

The launcher adds Neovim's default Mason bin directory to its own PATH:
`${XDG_DATA_HOME:-$HOME/.local/share}/${NVIM_APPNAME:-nvim}/mason/bin`.
It does not start Neovim or change your shell PATH. Custom Mason installation
directories must already be on the PATH inherited by Copilot.

TypeScript selection matches the pinned nvim-lspconfig `tsc` configuration:
project-root `node_modules/.bin/tsc`, then `tsc` on PATH, then the equivalent
`tsgo` locations. Candidates must report version 7 or newer; older project
compilers are skipped because they do not implement `--lsp`. The selected
binary starts with `--lsp --stdio`. Use your existing installation, or install
TypeScript 7+ with `npm install -g typescript`. The older
`typescript-language-server` package is not used.

Rust uses `rust-analyzer` from Mason or PATH. If needed, install it in Neovim
with `:MasonInstall rust-analyzer`, or with
`rustup component add rust-analyzer`. Rust projects also need their usual
Rust toolchain and Cargo dependencies.

Restart Copilot CLI, or run these commands inside a session:

```text
/lsp reload
/lsp list
/lsp test typescript
/lsp test rust
```

Run the tests from a representative project directory so project-local
TypeScript and Rust toolchain overrides are applied. Use `/lsp logs` to
investigate startup errors. Project `.github/lsp.json` entries can override
these user-level definitions; use `rootUri` there for projects rooted in a
subdirectory of a monorepo.

## User settings

`settings.json` holds user settings (model, theme, permission mode, etc.) and
is safe to track. Link it into `~/.copilot`:

```bash
ln -s ~/dotfiles/.copilot/settings.json ~/.copilot/settings.json
```

Changes made with `copilot config` or `/settings` write through the symlink.
The CLI creates `settings.json.lock` beside the target, which is gitignored.
Leave `config.json` (accounts, trusted folders) and `permissions-config.json`
(per-path tool approvals) local; they are machine-specific state.

## Sharing with Neovim

This reuses installed executables, not a running Neovim language-server
process. Both servers are launched over stdio, and Copilot's documented
configuration exposes process launch commands, not an endpoint for attaching
to Neovim's client. Each client owns its own initialization and open-document
state. Keep Neovim running normally; Copilot starts separate instances.
Sharing a process would require a separate, multi-client-aware LSP proxy and
changes to both clients, which this setup does not introduce.

## References

- [Copilot CLI configuration fields and `/lsp` commands](https://docs.github.com/en/copilot/how-tos/copilot-cli/set-up-copilot-cli/add-lsp-servers#configuration-fields)
- [Configuration priority and automatic startup](https://docs.github.com/en/copilot/concepts/customizations/lsp-servers#how-lsp-servers-are-loaded)
- [Pinned TypeScript server selection and stdio launch](https://github.com/neovim/nvim-lspconfig/blob/e1c6a5a45d95ad22cf55c874db2ff8ab969556f0/lsp/tsc.lua#L68-L80)
