# AGENTS.md

Guidance for AI agents (and future humans) working in this repo.

## What this repo is

Stow-based dotfiles + an Ansible bootstrap that provisions a fresh machine
from zero. Branch of record: `feat/ansible-bootstrap` (the old stow-only
`setup.sh` flow still works but is legacy).

## Architecture map

```
bootstrap.sh                  # entry point: throwaway uv+Ansible, runs the playbook
Brewfile                      # base brew set — ALWAYS bundled on every machine
<token>.Brewfile              # optional profiles: opencode k8s talos infra
Brewfile.local                # gitignored personal extras, auto-bundled when present
setup.sh                      # legacy stow-only flow (kept working, do not grow)
zsh/ nvim/ tmux/ opencode/    # stow packages (link into $HOME)
alacritty/ kde/ sway/ dtsway/ # linux/desktop stow packages
ansible/
  playbook.yml                # vars_prompt selection + roles
  inventory/local.yml         # localhost, connection=local
  group_vars/all.yml          # ALL defaults — the single source of truth
  host_vars/<hostname>.yml    # per-machine overrides, auto-loaded, committable
  requirements.yml            # community.general (zypper lives there)
  roles/
    packages/    # zypper/apt per OS family; skipped on macOS (Darwin)
    homebrew/    # install brew if missing (prefix pre-created w/ sudo), brew bundle
    submodules/  # git submodule update --init --recursive
    stow/        # stow selected packages + oh-my-zsh glue + gitignore copies
    kde/         # custom accent color into kdeglobals (Linux only)
    nvim_work/   # clone optional private nvim plugin repo (nvim_work_repo)
    post/        # login shell, tpm install, nvim lazy sync, completion cache
```

Private/work-only nvim plugins live in a separate private repo cloned to
`~/.config/nvim-work` (`lua/work/*.lua`), imported by `lazy_setup.lua` only
when present. Its URL goes in gitignored `host_vars/<hostname>.local.yml` —
never put work URLs/hostnames in this public repo (not even `.gitmodules`).

## How selection works

- `stow_packages` and `brew_profiles` resolve in this order: extra-vars →
  `host_vars/<hostname>.yml` → vars_prompt (blank = group_vars default) →
  `stow_packages_input=none` skips stowing entirely.
- Prompt inputs (`*_input` vars) accept commas AND spaces as separators.
- Passing `stow_packages_input` / `brew_profiles_input` via `-e` skips the
  interactive prompts (useful for CI and `bootstrap.sh -e ...`).
- Base `Brewfile` is always bundled; profiles bundle `<token>.Brewfile` on
  top. Unknown tokens are rejected up front; missing files warn and skip.

## Conventions that must not be broken

- **Homebrew 6 tap trust**: every third-party tap in a Brewfile needs
  `trusted: true` (e.g. `tap "siderolabs/tap", trusted: true`). Without it,
  `brew bundle` refuses to load the formula.
- **stow → binaries**: a stow package's binary needs must be declared in
  `stow_system_packages` (group_vars) so selecting the package installs it.
  `linux_only_stow_packages` (sway/dtsway/kde) auto-skip on macOS.
- **Single compinit**: never call `compinit` in `.zshrc` — oh-my-zsh runs it.
  `fpath` additions must happen BEFORE `source $ZSH/oh-my-zsh.sh`.
- **Completion cache**: cached completions are fpath-style `_<tool>` files in
  `~/.cache/zsh-completions/` (compinit autoloads them). Regenerate with
  `./bootstrap.sh -e refresh_completions=true`. Do not source them directly —
  cobra-style scripts (`#compdef _tool tool`) misbehave when sourced.
- **nvm is lazy-loaded** in `.zshrc` (stub functions) — don't restore eager
  `source $NVM_DIR/nvm.sh` (~120ms per shell).
- **PATH setup lives at the top of `.zshrc`**, before the `$+commands` guards,
  so brew-installed tools are found (linuxbrew first, then local bins).

## Hard-won gotchas (each one caused a real failure)

1. **uv's installer edits shell rc files** — always run it with
   `UV_NO_MODIFY_PATH=1`. It would otherwise append lines to `~/.zshrc`,
   which is stow-linked to this repo (race with the stow role on fresh machines).
2. **Ansible's sudo has no tty** — a cached sudo timestamp in the user's
   terminal does NOT carry over. The sudo password is collected once by
   `bootstrap.sh` and passed via a 0600 temp file (`-e @file`), deleted on
   exit. Never trust `sudo -n` pre-checks as a proxy for ansible's sudo.
3. **Ansible Jinja**: no list comprehensions in templates; `regex_replace`
   does not expand `\1` backreferences (it passes them through literally);
   prefer building lists with `{% for %}` or looping tokens directly.
4. **Shell word-splitting differs**: zsh does not split unquoted variables,
   sh/bash does. This is why playbook `shell:` commands are templated at
   parse time rather than passing args through variables at runtime.
5. **stow**: idempotent for links it owns, but refuses to convert real
   files/dirs into links (use `stow --adopt` when wiring in an existing
   untracked config, then commit the adopted copy).
6. **Brewfile DSL is not strict YAML** — don't try to lint it as YAML.
7. **vars_prompt runs before anything**; the prompts are skipped only when
   the corresponding `*_input` var is provided via extra-vars.
8. **`~/.config/kglobalshortcutsrc`** (if ever stowed again) is rewritten by
   Plasma at runtime — expect git noise; it was deliberately left untracked
   because its keybinds are defaults anyway.
9. **`bootstrap.sh` on macOS**: fresh macs need Xcode CLT for `git` — the
   brew installer handles the CLT prompt; bootstrap pre-creates
   `/opt/homebrew` with sudo (Apple Silicon) so brew itself installs
   passwordless afterward.
10. **omz vendors some plugins now** (zsh-autosuggestions + zsh-syntax-
   highlighting since Sep 2026). Never glue-symlink an external checkout over
   a path that omz tracks in git: `omz update` runs `git rebase --autostash`
   and autostash dies with "beyond a symbolic link". fzf-tab/zsh-completions
   are still untracked upstream, so their glue links are fine.

## Verification workflow (do this before every commit)

```bash
bash -n bootstrap.sh                       # bootstrap script syntax
zsh -n zsh/.zshrc                          # zshrc parse check
# ansible syntax check — temporary toolchain, nothing touches the system:
TMP=$(mktemp -d)
export UV_INSTALL_DIR="$TMP/uv" UV_PYTHON_INSTALL_DIR="$TMP/python" \
       UV_CACHE_DIR="$TMP/uv-cache" XDG_CACHE_HOME="$TMP/cache" \
       ANSIBLE_COLLECTIONS_PATH="$TMP/collections"
curl -LsSf https://astral.sh/uv/install.sh | UV_NO_MODIFY_PATH=1 sh >/dev/null
export PATH="$UV_INSTALL_DIR:$PATH"
uvx --from ansible-core ansible-galaxy collection install \
    -r ansible/requirements.yml -p "$ANSIBLE_COLLECTIONS_PATH"
uvx --from ansible-core ansible-playbook -i ansible/inventory/local.yml \
    ansible/playbook.yml --syntax-check
rm -rf "$TMP"
```

**Never run the full playbook on a working machine unless that's the
explicit intent** — syntax checks and targeted throwaway-tool tests only.
If debugging with a real run on another machine, ask the user for the log.

## Idempotency contract

A finished bootstrap means: fresh machine → clone (recurse-submodules) →
one `./bootstrap.sh` → done. Every re-run must be safe: zypper/apt
state=present, brew bundle fills gaps (`--no-upgrade` by default,
`-e upgrade_brew=true` to upgrade), stow no-ops on owned links, post role
regenerates only missing bits. Anything added to the playbook must uphold
this.

## Machine context

- **desktop** (this one): openSUSE Tumbleweed, KDE, full tool set.
- **ftw** (laptop): Tumbleweed, KDE; bootstrapped via this branch.
- **work mac**: macOS; base profile only — no omnictl/Talos stack (that's
  homelab-only), keep `siderolabs` out of any default the mac would inherit.
- Machine-specific choices belong in `ansible/host_vars/<hostname>.yml`,
  not in group_vars defaults.
