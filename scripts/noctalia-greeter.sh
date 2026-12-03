#!/usr/bin/env bash
# Switch Fedora's login screen to Noctalia Greeter (greetd), or back.
#
#   scripts/noctalia-greeter.sh           install + configure, takes effect next boot
#   scripts/noctalia-greeter.sh --revert  restore the previous login manager
#
# Does not restart the display manager (that would end the running session).
# Needs root; re-runs itself through sudo.
set -euo pipefail

STATE_DIR=/var/lib/noctalia-greeter
PREV_DM_FILE="$STATE_DIR/previous-display-manager"
GREETD_CONF=/etc/greetd/config.toml
GREETD_BACKUP="$STATE_DIR/greetd-config.toml.orig"
COPR=lionheartp/Hyprland
SESSION_BIN=/usr/bin/noctalia-greeter-session
SETUP=/usr/share/noctalia-greeter/setup_greeter_system.sh
GREETER_TOML="$STATE_DIR/greeter.toml"
DEFAULT_SESSION="Hyprland (uwsm-managed)"

info() { printf '\033[1m==>\033[0m %s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

if [[ ${1:-} == -h || ${1:-} == --help ]]; then
  sed -n '2,9p' "$0"
  exit 0
fi

if [[ $EUID -ne 0 ]]; then
  exec sudo -- "$0" "$@"
fi

command -v rpm >/dev/null || die "this script is for Fedora (rpm/dnf)."

# Unit behind display-manager.service, e.g. plasmalogin.service.
current_dm() {
  local link
  link=$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null || true)
  [[ -n $link ]] && basename "$link"
}

switch_dm() {
  local from=$1 to=$2
  if [[ -n $from && $from != "$to" ]]; then
    info "Disabling $from"
    systemctl disable "$from"
  fi
  info "Enabling $to"
  systemctl enable "$to"
}

revert() {
  [[ -f $PREV_DM_FILE ]] || die "no saved login manager in $PREV_DM_FILE; nothing to revert."
  local prev
  prev=$(<"$PREV_DM_FILE")
  if [[ -f $GREETD_BACKUP ]]; then
    info "Restoring $GREETD_CONF"
    install -m 0644 "$GREETD_BACKUP" "$GREETD_CONF"
  fi
  switch_dm "$(current_dm)" "$prev"
  rm -f "$PREV_DM_FILE"
  info "Done. $prev is the login manager again from the next boot."
}

install_greeter() {
  local dm
  dm=$(current_dm)

  if ! rpm -q noctalia-greeter-git >/dev/null 2>&1; then
    if ! dnf -q repolist --enabled 2>/dev/null | grep -q 'lionheartp:Hyprland'; then
      info "Enabling COPR $COPR"
      dnf -y copr enable "$COPR"
    fi
    info "Installing noctalia-greeter-git (pulls in greetd)"
    dnf -y install noctalia-greeter-git greetd
  fi
  [[ -x $SESSION_BIN ]] || die "$SESSION_BIN missing after install."

  info "Running the package's system setup"
  "$SETUP"

  mkdir -p "$STATE_DIR"
  # Remember what to go back to (only the first time, so re-runs keep it).
  if [[ ! -f $PREV_DM_FILE && -n $dm && $dm != greetd.service ]]; then
    echo "$dm" >"$PREV_DM_FILE"
  fi
  if [[ ! -f $GREETD_BACKUP && -f $GREETD_CONF ]]; then
    cp -a "$GREETD_CONF" "$GREETD_BACKUP"
  fi

  # Default to the uwsm-managed Hyprland session (value = the session's Name=).
  # Only added when greeter.toml has no [session] table, so edits there stay.
  if ! grep -q '^\[session\]' "$GREETER_TOML"; then
    info "Setting default session in $GREETER_TOML"
    printf '\n[session]\ndefault = "%s"\n' "$DEFAULT_SESSION" >>"$GREETER_TOML"
  fi

  # Fedora's greetd runs greeters as the `greetd` user (sysusers.d/greetd.conf).
  info "Writing $GREETD_CONF"
  cat >"$GREETD_CONF" <<EOF
# Written by scripts/noctalia-greeter.sh (original: $GREETD_BACKUP)
[terminal]
vt = 1

[default_session]
command = "$SESSION_BIN"
user = "greetd"
EOF

  switch_dm "$dm" greetd.service

  info "Done. Noctalia Greeter shows at the next boot."
  info "If it fails: Ctrl+Alt+F3, log in, run: $0 --revert"
}

case ${1:-} in
  "") install_greeter ;;
  --revert) revert ;;
  *) die "unknown argument: $1 (use --revert or --help)" ;;
esac
