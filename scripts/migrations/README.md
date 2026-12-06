# Migrations

Small scripts that fix up a user's setup after an update, when something
moved (a renamed config key, a changed keybind, a new autostart line).
`scripts/selfupdate.sh apply` runs each `NNN-name.sh` here once, in order,
and lists finished ones in `~/.local/state/nullroot/migrations.done`.

- Number them: `001-…`, `002-…`. Never rename or reorder old ones.
- They get `NR_DIR` (the NullRoot-Shell folder) in the environment.
- Make them safe to run twice, and back up any file before editing it.
- Exit non-zero to have it tried again on the next update.
