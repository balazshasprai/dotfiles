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
shared) or kept out of git by naming them `<hostname>.yml.local` and pointing
the hostname match at that — or simply not committing the file.
