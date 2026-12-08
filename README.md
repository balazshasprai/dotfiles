# dotfiles

zsh / oh-my-zsh, neovim (AstroNvim), tmux, opencode, alacritty, and the
desktop setups (sway / sway+dt / KDE window rules).

## Quick bootstrap (new machine)

Prerequisites: `git` and `curl`, plus `sudo` rights for package installs.

1. Clone with submodules:

   ```console
   $ git clone --recurse-submodules git@gitlab.com:balazs.hasprai/dotfiles.git
   $ cd dotfiles
   ```

2. Run the bootstrap:

   ```console
   $ ./bootstrap.sh
   ```

   You will be asked:
   - **stow packages** — comma-separated, blank = default (`zsh nvim tmux opencode`),
     `none` = skip stowing entirely
   - **Brew profiles** — blank = just the base `Brewfile`; add e.g. `k8s talos`
     (comma- or space-separated) for the homelab stack, `opencode` for the main picks
   - **sudo** — the password is collected once (hidden input) and handed to
     Ansible via a 0600 file inside the temp dir, deleted on exit. Empty input
     = passwordless sudo. A cached sudo timestamp in your terminal does *not*
     carry over to Ansible (per-tty tickets), so this always runs.

   Everything the script itself downloads (uv, Python, Ansible, collections)
   lives in a temp dir that is deleted on exit — nothing is installed
   system- or user-wide by the script; all durable installs happen in the
   playbook (zypper/apt system packages, Homebrew + `brew bundle`).

3. Linux only: the playbook sets zsh as your login shell itself (using the
   sudo password you entered). Log out/in — or reboot — so already-running
   terminal sessions pick up the new `$SHELL`. (Without sudo, the playbook
   prints the manual `chsh` command instead.)

4. Open a new shell.

### Non-interactive run

Setting the `*_input` vars via `-e` skips the prompts:

```console
$ ./bootstrap.sh -e stow_packages_input="zsh nvim opencode alacritty" \
                 -e brew_profiles_input="k8s talos"
$ ./bootstrap.sh -e stow_packages_input=none
```

Any extra arguments are passed through to `ansible-playbook`.

## Configuration

Defaults live in `ansible/group_vars/all.yml`:

| Var | Purpose |
| --- | --- |
| `default_stow_packages` / `stow_packages` | which stow packages to link |
| `stow_system_packages` | per-stow-package system packages, unioned into the zypper/apt install (stow `alacritty` → install alacritty) |
| `linux_only_stow_packages` | auto-skipped (with a warning) on macOS |
| `brew_profile_tokens` | selectable add-on profiles, each bundling `<token>.Brewfile` |
| `brew_profiles` | which profiles a machine bundles (base `Brewfile` is always bundled) |
| `upgrade_brew` | `false` = re-runs don't upgrade outdated brew tools |
| `bootstrap_packages_zypper` / `_apt` | system packages per OS family |
| `run_tpm_install` / `run_nvim_sync` | post-stow plugin installs |
| `zsh_completion_cache` / `refresh_completions` | completions pre-baked fpath-style into `~/.cache/zsh-completions/_<tool>` (regenerate with `-e refresh_completions=true`) |

Per-machine overrides: create `ansible/host_vars/<hostname>.yml`
(see `ansible/host_vars/README.md`) — loaded automatically, ideal for the
"work mac gets no omnictl / homelab machine gets the full stack" split.

## Brew profiles

The base `Brewfile` is always bundled; profiles are add-on toolsets selected
per machine (prompt, `--extra-vars`, or `host_vars/<hostname>.yml`):

| File | Token | Contents |
| --- | --- | --- |
| `Brewfile` | (always) | stow, eza, zoxide, starship, atuin, lazygit, just, uv |
| `opencode.Brewfile` | `opencode` | opencode, glab |
| `k8s.Brewfile` | `k8s` | kubie, kubecolor, kubebuilder, helm |
| `talos.Brewfile` | `talos` | siderolabs tap: talosctl, omnictl, kubectl, kubelogin |
| `infra.Brewfile` | `infra` | influx CLI, opentofu, openbao |
| `Brewfile.local` | (auto) | gitignored, auto-bundled when present — personal extras |

E.g. the work mac: base only; a homelab machine: `brew_profiles: [k8s, talos, infra]`.
Unknown profile names are rejected up front; missing files warn and skip.
Third-party taps are declared with `trusted: true` in their Brewfiles
(Homebrew 6 tap trust — third-party taps refuse to load formulae otherwise).
`brew bundle` is idempotent, so re-running the bootstrap only fills gaps.
Pass `-e upgrade_brew=true` when you want outdated tools upgraded too.

## macOS notes

- If `git` isn't functional, run `xcode-select --install` first — the playbook
  and Homebrew need the CLT anyway.
- On Apple Silicon the playbook pre-creates `/opt/homebrew` with sudo so the
  installer never needs a second password. Intel macs may still hit a sudo
  prompt inside the installer — if that fails, run the installer manually once.
- Homebrew-owned `stow` is used by the playbook on both Linux and macOS.
- No desktop packages are stowed on macOS; `linux_only_stow_packages` guards
  against `sway`/`dtsway`/`kde` even if a machine's selection includes them.

## Manual / legacy setup

The old stow-only flow still works if you don't want Ansible:

1. `git clone --recurse-submodules` this repo to your home dir (if cloned
   elsewhere, add `-t ~` to every stow command)
2. Enter the `dotfiles` directory
3. Run `setup.sh` (links oh-my-zsh theme/plugins, stows zsh/nvim/tmux)
4. Run additional `stow` commands for the configs you need, e.g. `stow sway`
