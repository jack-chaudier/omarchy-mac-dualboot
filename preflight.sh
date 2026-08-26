#!/usr/bin/env bash
# preflight.sh — verify THIS Mac is ready for an Omarchy (Asahi Alarm) dual-boot.
# Run on macOS before the Asahi Alarm installer. Read-only: it changes nothing.
#
#   bash preflight.sh            # report
#   bash preflight.sh --go       # report, then launch the Asahi Alarm installer if all checks pass
#
# Tunables (env): LINUX_GB=300  MACOS_RESERVE_GB=38
set -uo pipefail

LINUX_GB="${LINUX_GB:-300}"
MACOS_RESERVE_GB="${MACOS_RESERVE_GB:-38}"   # the Asahi installer keeps this free for macOS updates
GO=0; [[ "${1:-}" == "--go" ]] && GO=1

pass=0; warn=0; fail=0
ok()   { printf '  \033[32mPASS\033[0m %s\n' "$*"; ((++pass)); }
wrn()  { printf '  \033[33mWARN\033[0m %s\n' "$*"; ((++warn)); }
bad()  { printf '  \033[31mFAIL\033[0m %s\n' "$*"; ((++fail)); }
hdr()  { printf '\n\033[1m%s\033[0m\n' "$*"; }

hdr "Hardware"
arch=$(uname -m)
[[ $arch == arm64 ]] && ok "Apple Silicon ($arch)" || bad "Not Apple Silicon ($arch) — Asahi does not apply; use Omarchy's own ISO/T2 path instead"
model=$(sysctl -n hw.model 2>/dev/null || echo unknown)
chip=$(sysctl -n machdep.cpu.brand_string 2>/dev/null || echo unknown)
case "$chip" in
  *M1*|*M2*) ok "Chip: $chip ($model) — supported by Asahi";;
  *M3*|*M4*|*M5*) bad "Chip: $chip — M3 and newer are NOT supported by Asahi Linux (https://asahilinux.org/fedora/#device-support)";;
  *) wrn "Chip: $chip ($model) — check https://asahilinux.org/fedora/#device-support";;
esac
mem_gb=$(( $(sysctl -n hw.memsize) / 1024 / 1024 / 1024 ))
(( mem_gb >= 16 )) && ok "Memory: ${mem_gb} GB" || wrn "Memory: ${mem_gb} GB — workable, but Hyprland + browser + dev tools will be tight"

hdr "macOS"
ver=$(sw_vers -productVersion); major=${ver%%.*}; minor=$(echo "$ver" | cut -d. -f2); minor=${minor:-0}
if (( major >= 27 )); then
  wrn "macOS $ver — macOS 27 changed boot-picker APFS flags and SMC battery ABI; Asahi patched both (kernel 7.0.12+, installer auto-flag). Install with a current Asahi Alarm image or expect boot-menu/battery issues."
elif (( major > 13 || (major == 13 && minor >= 5) )); then
  ok "macOS $ver (installer needs ≥ 13.5; 26.x is a known-good host)"
else
  bad "macOS $ver — update to at least 13.5 (Asahi's MIN_MACOS_VERSION)"
fi
sw_vers -buildVersion | grep -qE '[a-z]$' && wrn "Beta build $(sw_vers -buildVersion) — prefer a release build as the host"
if /usr/bin/csrutil status 2>/dev/null | grep -q enabled; then ok "SIP enabled (normal; Asahi does not need it disabled)"; else wrn "SIP disabled — fine, but unusual"; fi
fv=$(fdesetup status 2>/dev/null | head -1)
[[ $fv == *On* ]] && ok "FileVault on — fine; the installer resizes the APFS container, not the volume" || ok "FileVault off"

hdr "Disk"
disk_info=$(diskutil info / 2>/dev/null)
free_b=$(echo "$disk_info" | awk -F'[()]' '/Container Free Space|Volume Free Space/ {gsub(/ Bytes.*/,"",$2); print $2; exit}')
free_gb=$(( ${free_b:-0} / 1000000000 ))
total_b=$(echo "$disk_info" | awk -F'[()]' '/Container Total Space/ {gsub(/ Bytes.*/,"",$2); print $2; exit}')
total_gb=$(( ${total_b:-0} / 1000000000 ))
used_gb=$(( total_gb - free_gb ))
new_macos_gb=$(( total_gb - LINUX_GB ))
min_macos_gb=$(( used_gb + MACOS_RESERVE_GB ))
need_gb=$(( LINUX_GB + MACOS_RESERVE_GB ))
if (( free_gb >= need_gb )); then
  ok "Free space ${free_gb} GB ≥ ${need_gb} GB needed (Linux ${LINUX_GB} GB + ${MACOS_RESERVE_GB} GB macOS reserve)"
else
  bad "Free space ${free_gb} GB < ${need_gb} GB needed (Linux ${LINUX_GB} GB + ${MACOS_RESERVE_GB} GB reserve) — free space or lower LINUX_GB"
fi
snaps=$(tmutil listlocalsnapshots / 2>/dev/null | grep -c 'com.apple.TimeMachine' || true)
if (( snaps > 0 )); then
  wrn "${snaps} local Time Machine snapshot(s) present — these pin space and can make the APFS resize fail. Thin them first:  sudo tmutil thinlocalsnapshots / 999999999999 4   (or tmutil deletelocalsnapshots <date>)"
else
  ok "No local Time Machine snapshots pinning free space"
fi
if diskutil list internal physical 2>/dev/null | grep -q 'Asahi\|Linux\|EFI - ASAHI'; then
  wrn "Existing Asahi/Linux partitions detected — this is a re-install; see docs/uninstall.md before resizing again"
else
  ok "No existing Linux partitions on the internal disk"
fi
if diskutil verifyVolume / >/dev/null 2>&1; then ok "APFS volume verifies clean (diskutil verifyVolume /)"; else wrn "diskutil verifyVolume / reported problems — run First Aid from Recovery before resizing (\"Storage system verify or repair failed\" is the #1 resize failure)"; fi

hdr "Backup & power"
lb=$(tmutil latestbackup 2>/dev/null || true)
if [[ -n $lb ]]; then ok "Latest Time Machine backup: ${lb##*/}"; else wrn "No Time Machine backup found (or Terminal lacks Full Disk Access). Make a backup — the resize is non-destructive but not risk-free"; fi
if pmset -g batt 2>/dev/null | grep -q "AC Power"; then ok "On AC power"; else wrn "On battery — plug in; the encrypt step rewrites every block of the Linux partition"; fi

hdr "Network"
if curl -fsI --max-time 8 https://asahi-alarm.org/installer-bootstrap.sh >/dev/null 2>&1; then ok "asahi-alarm.org reachable"; else bad "Cannot reach https://asahi-alarm.org/installer-bootstrap.sh"; fi
if curl -fsI --max-time 8 https://raw.githubusercontent.com/omarchy-mac/omarchy-mac/quattro/bin/omarchy-mac-setup >/dev/null 2>&1; then ok "omarchy-mac setup script reachable (branch: quattro)"; else bad "Cannot reach the omarchy-mac setup script"; fi

hdr "Summary"
printf '  %d pass, %d warn, %d fail\n' "$pass" "$warn" "$fail"
echo
echo "  Next: docs/RUNBOOK.md"
echo "  The Asahi installer asks for the NEW macOS SIZE (absolute), not the Linux size."
echo "  Container ${total_gb} GB − Linux ${LINUX_GB} GB  →  type:  ${new_macos_gb}GB   (minimum allowed: ${min_macos_gb}GB = used ${used_gb} + ${MACOS_RESERVE_GB} reserve)"
if (( fail > 0 )); then echo "  Fix the FAIL items before installing."; exit 1; fi
if (( GO )); then
  (( warn > 0 )) && { read -r -p "  There are warnings. Continue to the Asahi Alarm installer? [y/N] " a; [[ $a =~ ^[Yy]$ ]] || exit 1; }
  echo "  Launching:  curl https://asahi-alarm.org/installer-bootstrap.sh | sh"
  curl https://asahi-alarm.org/installer-bootstrap.sh | sh
fi
