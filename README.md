# env-bootstrap

> [!WARNING]
> **Work in progress.** This is a personal toolkit under active development,
> shared as-is. Tasks, installed tools and settings may be renamed, changed or
> removed at any time without notice or deprecation warnings. Feel free to use
> it, but pin to a specific commit or tag if you need things to stay put, or
> fork it and make it your own.

Use `bootstrap.sh` to set up your WSL environment with one command.

## What it does

The standalone Bash script runs on your local WSL machine and:

1. Checks that you are a regular user, not `root`, and that you can use `sudo`.
2. Adds a rule to `/etc/sudoers.d/99-env-bootstrap-<your-username>` so you can run `sudo`
   without a password. It leaves a matching rule untouched and always confirms
   that passwordless `sudo` works.
3. Installs missing apt packages (`git` and `joe`).
4. Installs [mise](https://mise.jdx.dev) to `~/.local/bin/mise` and activates it
   in `~/.bashrc`.
5. Creates the bootstrap mise config if it is missing. When it installs the
   mise binary, it also installs the configured tools: `node` (LTS, needed by
   `opencode`), `opencode`, `nushell` (`nu`), `uv`, `bat`, `age`, `sops`, and
   `claude` (Claude Code) by default. `claude` and `opencode` are excluded from
   mise's `minimum_release_age`, so they can upgrade as soon as a release is out.
6. Clones [dotfiles](https://github.com/wulfstar/dotfiles) to `~/.dotfiles` and
   uses its `d-msource-add` command to source `~/.dotfiles/dotfiles.sh` from a
   managed block at the end of `~/.bashrc`. An existing `~/.dotfiles` clone is
   not updated; run `git -C ~/.dotfiles pull --ff-only` for that.
7. Copies `/etc/joe/joerc` to `~/.joerc` if needed and turns off backup and
   `DEADJOE` files in the new copy. An existing `~/.joerc` is left untouched.

You can run the script again at any time. It installs missing apt packages and
keeps your existing dotfiles checkout. If `~/.local/bin/mise` is already
executable, the script skips mise and tool installation. To install missing mise
tools, run `~/.local/bin/mise install` from your home directory.

> **Security note:** Passwordless `sudo` lets any process running as your user
> get root access without a password. Use it only on a personal WSL machine.

## Prerequisites

- An apt-based WSL Linux distribution, such as Ubuntu, with Bash and `curl`.
- A regular Linux user account that can already use `sudo`. Your sudo password
  is enough. Do not run the script as `root` or with `sudo`.
- Network access to GitHub, `https://mise.run`, your apt mirrors, and the mise
  tools' download sources.

## Usage

Run this command in a WSL terminal. Enter your Linux password if `sudo` prompts.
Use the same command for the first run and later runs.

```sh
curl -fsSL https://raw.githubusercontent.com/wulfstar/env-bootstrap/main/bootstrap.sh | bash
```

### After the first run

- Open a new terminal so that Bash activates mise and the dotfiles, and the new
  tools and `d-` commands are available.

### Customize packages and tool versions

Edit the **Package configuration** section at the top of `bootstrap.sh`.
Add apt packages to the `apt_packages` array. Add mise tools or change their
default versions in the `[tools]` table inside `mise_bootstrap_config`.

The script writes its tool list to `~/.config/mise/conf.d/env-bootstrap.toml`
only if that file is missing. To apply changes from the script to an existing
setup, edit the existing file. To pin a different version, set it in
`~/.config/mise/config.toml` instead. That file takes priority. For example:

```toml
[tools]
uv = "0.9"
```

To upgrade installed tools, run `mise upgrade`.

### JOE settings

JOE reads `~/.joerc` instead of `/etc/joe/joerc`, so changes from later `joe`
package updates do not reach your copy. To recreate `~/.joerc` from the current
system defaults with backups and `DEADJOE` files disabled, move your existing
`~/.joerc` out of the way and run the script again.

### From a local checkout

```sh
bash bootstrap.sh
```

## Undo bootstrap changes

Bootstrap does not record what was already installed or save a complete snapshot
of your files. Undo only changes you can attribute to bootstrap. If you have a
pre-bootstrap backup, use it to identify changes and restore any settings
bootstrap replaced. If you are unsure whether a file or package was already in
use, keep it.

### Remove shell setup and dotfiles

1. Back up `~/.bashrc` before editing it. Remove the block from
   `# BEGIN wsl-bootstrap mise` through `# END wsl-bootstrap mise`, inclusive,
   if bootstrap added it. Keep any mise activation you set up separately.
2. Before moving the dotfiles checkout, remove only the source entry bootstrap
   added. In a shell where the dotfiles commands are loaded, run:

   ```sh
   d-msource-remove "$HOME/.dotfiles/dotfiles.sh"
   ```

   If the command is unavailable, edit the `dotfiles managed source` block in
   `~/.bashrc`. Remove only the `_dot_managed_source` line for that checkout.
   Remove the whole managed block only if no source entries remain. If you set
   `DOTFILES_RC` when running bootstrap, check that file instead. Keep other
   shell edits; `~/.bashrc.dotfiles.bak` may not reflect the original setup.
   Once you have a separate backup, you can remove the `.dotfiles.bak` file
   if it was created by this setup and you no longer need it.
3. If bootstrap cloned `~/.dotfiles`, move it to an unused backup location
   after checking `git -C ~/.dotfiles status --short --branch`. Keep the backup
   until you have saved any local changes, untracked files, or local commits
   you want to retain. Leave a pre-existing checkout in place.

### Remove mise tools and configuration

1. List installed tool versions with `~/.local/bin/mise ls --installed`. Remove
   only versions that bootstrap installed and that no other project needs. For
   example, if it installed `uv@0.9.0`, preview removal:

   ```sh
   ~/.local/bin/mise uninstall --dry-run uv@0.9.0
   ```

   If the preview matches what you intend to remove, run the same command
   without `--dry-run`.
2. Move `~/.config/mise/conf.d/env-bootstrap.toml` to a backup location outside
   mise's config directories if bootstrap created it. Older runs may also have
   created `~/.config/mise/conf.d/wsl-bootstrap.toml`; check that file too. Keep
   `~/.config/mise/config.toml` and other config files you manage.
3. If bootstrap installed `~/.local/bin/mise` and you no longer use it, move
   the binary out of `~/.local/bin`. If the mise data, cache, and state
   directories belong only to this setup, you can back up and remove them as
   well. The defaults are `~/.local/share/mise`, `~/.cache/mise`, and
   `~/.local/state/mise`; check for custom paths first. Do not remove shared
   mise data or settings created by the tools themselves.

### Restore JOE and review apt packages

1. If bootstrap created `~/.joerc`, move it to an unused backup location. JOE
   will use `/etc/joe/joerc` again. Keep a pre-existing `~/.joerc`; if an older
   bootstrap changed it, restore the previous `nobackups` and `nodeadjoe`
   settings from a backup if available.
2. Check `/var/log/apt/history.log` and its rotated logs for the bootstrap
   install transaction. Remove `git` and `joe` only if bootstrap installed
   them and you no longer need them. For example, to review removal of `joe`:

   ```sh
   sudo apt-get -s remove joe
   ```

   Run `sudo apt-get remove joe` only if the preview lists no packages you
   need. Check for newly installed dependencies in that same transaction;
   preview their removal separately and keep them if you cannot confirm they
   are no longer needed. Do not run a blanket `autoremove` to undo bootstrap.
   Apt's refreshed package indexes can stay in place.

### Remove the passwordless sudo rule

Do this last. Keep a root shell open in a separate terminal (`sudo -i`) until
you have verified you can still use sudo from your regular account. Replace
`<your-username>` below with your regular Linux username, not `root`.

1. From the root shell, inspect
   `/etc/sudoers.d/99-env-bootstrap-<your-username>` and, if present, the legacy
   `/etc/sudoers.d/99-wsl-<your-username>`. The bootstrap rule contains only
   `"<your-username>" ALL=(ALL:ALL) NOPASSWD: ALL`. Move matching files to an
   unused backup location outside `/etc/sudoers.d`. If a file contains other
   rules, use `visudo -f /path/to/file` to remove only the bootstrap rule you
   can identify.
2. In the root shell, run `visudo -c` to check the full sudoers configuration.
   From a separate terminal as your regular user, run `sudo -k`, then
   `sudo -v` to confirm that sudo still works. If either check fails, use the
   open root shell to restore the backup and recheck with `visudo -c`.
3. Exit the root shell and open a fresh Bash terminal to pick up the shell
   changes.
