#!/usr/bin/env bash
# post/verify.sh — run on the Linux side after omarchy-mac finishes. Read-only health check.
set -uo pipefail
pass=0; warn=0; fail=0
ok(){ printf '  \033[32mPASS\033[0m %s\n' "$*"; ((++pass)); }
wrn(){ printf '  \033[33mWARN\033[0m %s\n' "$*"; ((++warn)); }
bad(){ printf '  \033[31mFAIL\033[0m %s\n' "$*"; ((++fail)); }
hdr(){ printf '\n\033[1m%s\033[0m\n' "$*"; }

hdr "Platform"
compat=$(tr -d '\0' < /proc/device-tree/compatible 2>/dev/null || true)
[[ $compat == *apple* ]] && ok "Apple Silicon device tree: ${compat%%,*}" || bad "Not an Asahi system (no apple in /proc/device-tree/compatible)"
[[ $(getconf PAGESIZE) == 16384 ]] && ok "16K page size (expected on Asahi)" || wrn "Page size $(getconf PAGESIZE) — unusual for Asahi"
uname -r | grep -qi asahi && ok "Kernel: $(uname -r)" || wrn "Kernel $(uname -r) is not an -asahi kernel"
if command -v omarchy-version >/dev/null 2>&1; then ok "Omarchy version: $(omarchy-version 2>/dev/null)"; else bad "omarchy-version not found — Omarchy not installed?"; fi

hdr "Graphics"
if command -v vulkaninfo >/dev/null 2>&1; then
  vulkaninfo --summary 2>/dev/null | grep -qi 'honeykrisp\|apple' && ok "Vulkan: Honeykrisp (vulkan-asahi) present" || wrn "vulkaninfo found but no Apple/Honeykrisp device listed"
else pacman -Q vulkan-asahi >/dev/null 2>&1 && ok "vulkan-asahi installed" || wrn "vulkan-asahi not installed (Omarchy's vulkan.sh should have added it)"; fi
pgrep -x Hyprland >/dev/null && ok "Hyprland running" || wrn "Hyprland not running (run from a desktop session to check)"
if command -v hyprctl >/dev/null 2>&1 && hyprctl -j monitors 2>/dev/null | grep -q '"refreshRate": *12[0-9]'; then ok "Internal panel at 120 Hz"; else wrn "Could not confirm 120 Hz (hyprctl monitors)"; fi

hdr "Network / audio / input"
nmcli -t -f DEVICE,STATE dev 2>/dev/null | grep -q ':connected' && ok "NetworkManager connected" || bad "No connected NetworkManager device"
resolvectl query archlinux.org >/dev/null 2>&1 && ok "DNS resolves (systemd-resolved)" || wrn "DNS failing — see omarchy-mac issue #231 (restart systemd-resolved)"
pactl list sinks short 2>/dev/null | grep -q . && ok "Audio sink present: $(pactl list sinks short | head -1 | cut -f2)" || wrn "No PipeWire sink"
pacman -Q lsp-plugins-lv2 >/dev/null 2>&1 && ok "lsp-plugins-lv2 installed (speaker safety limiter)" || wrn "lsp-plugins-lv2 missing — do not push speaker volume"
bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' && ok "Bluetooth powered" || wrn "Bluetooth off/unavailable"

hdr "Storage / boot"
findmnt -no FSTYPE / | grep -q btrfs && ok "Root is btrfs" || wrn "Root is $(findmnt -no FSTYPE /) — snapshots need btrfs"
lsblk -no TYPE 2>/dev/null | grep -q crypt && ok "LUKS encryption active" || wrn "No LUKS device (installed with --no-encrypt?)"
findmnt -no FSTYPE /boot 2>/dev/null | grep -q vfat && ok "/boot is the EFI partition (required before encryption)" || wrn "/boot is not vfat — check omarchy-mac docs/btrfs.md"
[[ -f /etc/snapper/configs/root ]] && ok "snapper root config present (sudo snapper list to see snapshots)" || wrn "snapper not configured"
if passwd -S root 2>/dev/null | awk '{print $2}' | grep -q '^L'; then ok "root password locked"; else wrn "root password not locked (installed with --keep-root-password?)"; fi

hdr "Known-bug checks (omarchy-mac)"
getent group wheel 2>/dev/null | grep -q '\balarm\b' && bad "user 'alarm' is in the wheel group — sudo gpasswd -d alarm wheel (https://github.com/omarchy-mac/omarchy-mac/issues/257)" || ok "user 'alarm' not in wheel group"
grep -qs 'tap_to_click *= *false' ~/.config/hypr/input.lua 2>/dev/null && ok "touchpad tap_to_click=false (omarchy-mac default for issue #100)" || wrn "input.lua lacks tap_to_click=false (issue #100 mitigation)"
id alarm >/dev/null 2>&1 && wrn "stock 'alarm' user still exists — remove: sudo userdel -r alarm" || ok "stock 'alarm' user removed"
if [[ -e /proc/acpi ]]; then ok "/proc/acpi present"; else wrn "/proc/acpi absent → clamshell detection broken upstream (issues #216/#227)"; fi
ls /etc/systemd/system-sleep/ 2>/dev/null | grep -qi brcm && ok "Wi‑Fi resume hook present" || wrn "No brcmfmac resume hook (omarchy-mac ships none, expected) — if Wi‑Fi wedges after suspend (issue #197): sudo modprobe -r brcmfmac && sudo modprobe brcmfmac"

hdr "Summary"; printf '  %d pass, %d warn, %d fail\n' "$pass" "$warn" "$fail"; (( fail == 0 ))
