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

# Trackpad: omarchy-mac default/hypr/input.lua already sets tap_to_click=false for issue #100.
# Hyprland config on quattro is Lua (~/.config/hypr/*.lua) — do not append hyprlang blocks.

echo "personal.sh done"
