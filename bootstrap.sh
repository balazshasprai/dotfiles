#!/usr/bin/env bash
#
# Temporary-tooling bootstrap for this dotfiles repo.
#
# Downloads uv + Python + Ansible into a throwaway temp dir (deleted on exit)
# and runs the Ansible playbook. Nothing is installed system- or user-wide by
# this script itself; everything durable (zypper/apt packages, Homebrew +
# brew bundle) is installed by the playbook.
#
# Usage:
#   ./bootstrap.sh                        # interactive (stow/brew prompts + sudo password)
#   ./bootstrap.sh -e stow_packages_input=zsh,nvim,opencode,alacritty \
#                  -e brew_files_input=Brewfile,Brewfile.full
#   ./bootstrap.sh -e stow_packages_input=none   # skip stowing entirely
#   ./bootstrap.sh -e upgrade_brew=true          # let brew bundle upgrade outdated tools
#
# Any extra args are passed straight to ansible-playbook. Setting the
# *_input vars via -e skips the interactive prompts.
#
# The sudo password (when one is needed) is collected once and handed to
# ansible via a 0600 file inside the temp dir — deleted on exit, never shown
# or stored anywhere else.

set -euo pipefail

DOTS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# Keep every byte of uv (binary, downloaded Python, caches, ephemeral envs)
# inside the temp dir so nothing lands in ~/.local, ~/.cache or ~/.uv.
export UV_INSTALL_DIR="$TMP/uv"
export UV_PYTHON_INSTALL_DIR="$TMP/python"
export UV_CACHE_DIR="$TMP/uv-cache"
export XDG_CACHE_HOME="$TMP/cache"
export ANSIBLE_COLLECTIONS_PATH="$TMP/collections"
export ANSIBLE_DEPRECATION_WARNINGS=false
export PYTHONWARNINGS=ignore

need() { command -v "$1" >/dev/null 2>&1; }

need curl || { echo "error: curl is required (zypper in curl / brew install curl)"; exit 1; }

# macOS: /usr/bin/git is an Xcode CLT stub until the CLT are installed
if ! git --version >/dev/null 2>&1; then
  echo "error: git is not functional on this machine."
  echo "  - Linux: install git with the system package manager first"
  echo "  - macOS: run 'xcode-select --install', finish the GUI install, then retry"
  exit 1
fi

echo "==> Downloading uv (temporary; removed when this script exits)"
# UV_NO_MODIFY_PATH: don't let the installer touch ~/.zshrc or similar —
# PATH is set right here, and the playbook's stow step must not race with
# a uv-generated shell rc file.
UV_NO_MODIFY_PATH=1 sh -c 'curl -LsSf https://astral.sh/uv/install.sh | sh'
export PATH="$UV_INSTALL_DIR:$PATH"

# sudo: system packages + Homebrew bootstrap need root. Ansible's sudo runs
# without a tty, so a cached sudo timestamp in this terminal does NOT carry
# over (per-tty tickets). Collect the password once and hand it to ansible
# via a 0600 file inside the temp dir rather than relying on -K or caching.
EXTRA_ARGS=()
SUDO_PASS_FILE="$TMP/sudo-pass.yml"

if [[ -t 0 ]]; then
  read -r -p "Use sudo for system packages + Homebrew bootstrap? [Y/n] " ans
  case "$ans" in
    n* | N*)
      EXTRA_ARGS+=(--extra-vars "use_sudo=false")
      ;;
    *)
      read -rs -p "sudo password (empty = passwordless sudo): " spw
      echo
      EXTRA_ARGS+=(--extra-vars "use_sudo=true")
      if [ -n "$spw" ]; then
        # YAML-escape single quotes (each ' becomes '') without bash's
        # ambiguous in-pattern escaping
        local_q="'"
        local_qq="''"
        printf "ansible_become_password: '%s'\n" "${spw//$local_q/$local_qq}" > "$SUDO_PASS_FILE"
        chmod 600 "$SUDO_PASS_FILE"
        EXTRA_ARGS+=(-e "@$SUDO_PASS_FILE")
      fi
      ;;
  esac
else
  EXTRA_ARGS+=(-K --extra-vars "use_sudo=true")
fi

echo "==> Installing Ansible collections (temporary)"
uvx --from ansible-core ansible-galaxy collection install \
  -r "$DOTS/ansible/requirements.yml" \
  -p "$ANSIBLE_COLLECTIONS_PATH"

echo "==> Running the playbook"
uvx --from ansible-core ansible-playbook \
  -i "$DOTS/ansible/inventory/local.yml" \
  "$DOTS/ansible/playbook.yml" \
  "${EXTRA_ARGS[@]}" \
  "$@"

echo
echo "==> Bootstrap finished. Open a new shell to pick everything up."
if [ "$(uname -s)" != "Darwin" ] && command -v zsh >/dev/null 2>&1; then
  echo "    If zsh is not your login shell yet:  chsh -s \"$(command -v zsh)\""
fi
