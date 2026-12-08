# Profile: talos — Omni / Talos stack for the homelab. Selected via the
# bootstrap prompt or `brew_profiles: [talos]` in ansible/host_vars/<hostname>.yml.
#
# sidero-tools is a meta formula: talosctl + omnictl + kubectl + kubelogin
# (kubectl-oidc_login) in one go. The tap also ships them individually, e.g.
# `brew "siderolabs/tap/talosctl"` if a machine needs Talos without Omni.
#
# trusted: true = Homebrew 6 tap trust — third-party taps must be explicitly
# trusted before their formulae load (whole-tap here, matching what the
# Sidero Labs docs instruct; brew-bundle can otherwise trip over other
# untrusted items in the tap while processing).

tap "siderolabs/tap", trusted: true
brew "siderolabs/tap/sidero-tools"
