#!/usr/bin/env bash
# post/personal.sh — YOUR layer on top of Omarchy. Edit freely; keep it idempotent.
set -euo pipefail

# Extra packages (aarch64-available). omarchy-pkg-add wraps pacman/yay and is idempotent.
PKGS=(
  # tailscale
  # docker
)
(( ${#PKGS[@]} )) && omarchy-pkg-add "${PKGS[@]}"

# Dotfiles: uncomment and point at your repo.
# git clone https://github.com/jack-chaudier/dotfiles ~/.dotfiles && ~/.dotfiles/install

# Trackpad palm rejection (omarchy-mac issue #100)
conf=~/.config/hypr/input.conf
if [[ -f $conf ]] && ! grep -q disable_while_typing "$conf"; then
  printf '\ninput {\n  touchpad {\n    disable_while_typing = true\n  }\n}\n' >> "$conf"
  hyprctl reload >/dev/null 2>&1 || true
fi

echo "personal.sh done"
