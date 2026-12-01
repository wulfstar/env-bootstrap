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
