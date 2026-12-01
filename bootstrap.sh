#!/usr/bin/env bash
set -euo pipefail

# Package configuration

# Bootstrap uses git for dotfiles and joe for editor setup.
readonly -a apt_packages=(
  git
  joe
)

mise_bootstrap_config() {
  cat <<'TOML'
# Managed by env-bootstrap. Set overrides in ~/.config/mise/config.toml.
[tools]
# opencode's npm postinstall script needs node.
node = "lts"
opencode = "latest"
nushell = "latest"
uv = "latest"
bat = "latest"
age = "latest"
sops = "latest"
claude = "latest"

[settings]
minimum_release_age_excludes = ["claude", "opencode"]
TOML
}

sudo_cmd=sudo
if [[ -x /usr/bin/sudo.ws ]]; then
  sudo_cmd=/usr/bin/sudo.ws
fi

configure_sudo() (
  user=$(id -un)
  if (( EUID == 0 )) || [[ ! $user =~ ^[a-zA-Z_][a-zA-Z0-9_-]*$ ]]; then
    printf '%s\n' 'Run bootstrap.sh as a regular sudo-capable user with a sudoers-safe username.' >&2
    exit 1
  fi

  "$sudo_cmd" -kn -- /usr/bin/true 2>/dev/null || "$sudo_cmd" -v
  rule=$(mktemp)
  trap 'rm -f -- "$rule"' EXIT
  printf '"%s" ALL=(ALL:ALL) NOPASSWD: ALL\n' "$user" > "$rule"
  sudoers_file=/etc/sudoers.d/99-env-bootstrap-$user
  if ! "$sudo_cmd" cmp -s -- "$rule" "$sudoers_file"; then
    "$sudo_cmd" /usr/sbin/visudo -cf "$rule"
    "$sudo_cmd" install -o root -g root -m 0440 "$rule" "$sudoers_file"
  fi
  sudo -kn -- /usr/bin/true
)

install_apt_packages() {
  local missing=()
  local package
  for package in "${apt_packages[@]}"; do
    if [[ $(dpkg-query -W -f='${db:Status-Status}' "$package" 2>/dev/null) != installed ]]; then
      missing+=("$package")
    fi
  done
  if (( ${#missing[@]} )); then
    "$sudo_cmd" apt-get update
    "$sudo_cmd" apt-get install -y --no-upgrade "${missing[@]}"
  fi
}

install_mise() (
  mise_bin=$HOME/.local/bin/mise
  mise_config=$HOME/.config/mise/conf.d/env-bootstrap.toml
  bashrc=$HOME/.bashrc

  if [[ ! -e $mise_config && ! -L $mise_config ]]; then
    mkdir -p "${mise_config%/*}"
    mise_bootstrap_config > "$mise_config"
  fi

  if [[ ! -x $mise_bin ]]; then
    curl -fsSL https://mise.run |
      MISE_INSTALL_PATH="$mise_bin" MISE_INSTALL_HELP=0 sh
    cd "$HOME"
    "$mise_bin" install --yes
  fi

  if [[ ! -e $bashrc ]] || ! grep -Fxq '# BEGIN wsl-bootstrap mise' "$bashrc"; then
    cat >> "$bashrc" <<'BASHRC'

# BEGIN wsl-bootstrap mise
eval "$("$HOME/.local/bin/mise" activate bash)"
# END wsl-bootstrap mise
BASHRC
  fi
)

install_dotfiles() {
  local dotfiles_dir=$HOME/.dotfiles
  if [[ ! -e $dotfiles_dir ]]; then
    GIT_TERMINAL_PROMPT=0 git clone -- https://github.com/wulfstar/dotfiles.git "$dotfiles_dir"
  fi

  DOTFILES_QUIET=1 bash -s -- "$dotfiles_dir/dotfiles.sh" <<'BASH'
source "$1" && d-msource-add "$1"
BASH
}

configure_joe() {
  local joerc=$HOME/.joerc option
  [[ ! -e $joerc && ! -L $joerc ]] || return 0
  cp /etc/joe/joerc "$joerc"

  # Use the C locale to preserve non-UTF-8 bytes in joerc.
  local -x LC_ALL=C
  for option in nobackups nodeadjoe; do
    if grep -qE "^-$option([[:space:]]|$)" "$joerc"; then
      continue
    fi
    if grep -qE "^[[:blank:]]+-$option([[:space:]]|$)" "$joerc"; then
      sed -Ei --follow-symlinks -f - "$joerc" <<SED
0,/^[[:blank:]]+-$option([[:space:]]|$)/s/^[[:blank:]]+(-$option([[:space:]]|$))/\1/
SED
    else
      sed -i --follow-symlinks -f - "$joerc" <<SED
0,/^ SECOND SECTION/s//-$option\n\n&/
SED
    fi
  done
}

main() {
  configure_sudo
  install_apt_packages
  install_mise
  install_dotfiles
  configure_joe
}

# Keep child commands from reading the script when it is piped into Bash.
main </dev/null
