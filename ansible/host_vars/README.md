# Per-machine overrides

Drop a file named after the machine's short hostname here and it is loaded
automatically at the start of the playbook (before any role runs):

```console
$ cat /etc/hostname
laptop

$ cat ansible/host_vars/laptop.yml
---
stow_packages: [zsh, nvim, opencode]   # no tmux, no desktop stuff
brew_profiles: [opencode]              # main-machine picks; base is always bundled
upgrade_brew: true
```

These files override the defaults in `../group_vars/all.yml` for that machine
only. They can be committed (so machine configs survive reinstalls and can be
shared). Private values (work repo URLs etc.) go in `<hostname>.local.yml`
instead — gitignored, loaded right after `<hostname>.yml`:

```yaml
# ansible/host_vars/work-mac.local.yml
---
nvim_work_repo: git@bitbucket.example.com:~user/nvim-work.git
```

`nvim_work_repo` is cloned to `~/.config/nvim-work` (clone-only); its
`lua/work/*.lua` specs are imported by `nvim/.config/nvim/lua/lazy_setup.lua`
when that directory exists.
