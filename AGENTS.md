# env-bootstrap

`bootstrap.sh` is a standalone Bash script for the invoking WSL user. Keep package lists and embedded configuration in the script.

- Verify edits with `bash -n bootstrap.sh` and `shellcheck bootstrap.sh`.
- Do not run the script against the real host unless asked. It changes sudoers, installs packages, and edits user files. Use a disposable WSL instance for live verification. Run as the regular user, never root.
- The piped README command and `bash bootstrap.sh` use the same flow. When sudo needs a password, run from a terminal.
- Keep mise defaults in `~/.config/mise/conf.d/env-bootstrap.toml`. Leave `~/.config/mise/config.toml` to the user. Keep Node for opencode's postinstall script.
- Let dotfiles' `d-msource-add` manage its own `.bashrc` block. Keep the existing mise block marker to avoid duplicates on migration.
- JOE's system config can contain non-UTF-8 bytes. Edit the user copy in the C locale. Global options are active only in column one.
