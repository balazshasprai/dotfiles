# Profile: infra — optional/legacy infra tools. Selected via the bootstrap
# prompt or `brew_profiles: [infra]` in ansible/host_vars/<hostname>.yml.
#
# trusted: true = Homebrew 6 tap trust (third-party taps must be explicitly
# trusted before their formulae load).

tap "influxdata/influxdb", trusted: true
brew "influxdata/influxdb/influxdb-cli"  # provides the `influx` command
brew "opentofu"
brew "openbao"
