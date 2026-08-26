# omarchy-mac-dualboot

A repeatable process for turning an Apple Silicon Mac into a **macOS + Omarchy dual-boot**
machine, tuned for a MacBook Pro 14" M1 Pro (MacBookPro18,3) — but the scripts check the
hardware rather than assume it.

This repo deliberately does **not** reimplement the installer. Two mature projects already do
the hard part, and this repo wraps them:

| Layer | Project | What it does |
|---|---|---|
| Firmware / kernel / partitioning | [Asahi Linux](https://asahilinux.org) via [Asahi Alarm](https://asahi-alarm.org) | Resizes APFS non-destructively, installs m1n1 + U-Boot, boots Arch Linux ARM with the Asahi kernel |
| Desktop | [omarchy-mac/omarchy-mac](https://github.com/omarchy-mac/omarchy-mac) (linked from Omarchy's own manual) | One-command Omarchy 4 on Asahi Alarm, with btrfs + snapper + full-disk encryption |
| **This repo** | preflight, runbook, known issues, post-install verify | Makes the process safe and repeatable for *this* machine |

## The process (≈45 min, 3 reboots)

```
macOS ──▶ 1. bash preflight.sh            checks chip, macOS version, free space, snapshots, backup, network
      ──▶ 2. curl https://asahi-alarm.org/installer-bootstrap.sh | sh
              → "Asahi Alarm Minimal (BTRFS)", 300 GB
Linux ──▶ 3. nmtui  (root/root)            get on Wi-Fi
      ──▶ 4. curl -fsSL https://raw.githubusercontent.com/omarchy-mac/omarchy-mac/quattro/bin/omarchy-mac-setup | bash
              → encrypt? hostname, user, password; it reboots itself 3×
      ──▶ 5. bash post/verify.sh           confirms GPU/Wi-Fi/audio/snapshots and lists known M1 Pro gaps
```

Full detail with the exact answers to every prompt: **[docs/RUNBOOK.md](docs/RUNBOOK.md)**.

## Try it before you partition
[themartiano/try-omarchy](https://github.com/themartiano/try-omarchy) builds a native aarch64 **UTM VM** of Omarchy 4 on macOS with no
setup — the lowest-risk way to see whether you actually want this on bare metal.

## Before you start
- `bash preflight.sh` must show **0 fail**. It's read-only. `bash preflight.sh --go` launches the Asahi installer when it passes.
- Make a Time Machine backup. The APFS resize is non-destructive in practice, but there's no undo button.
- Read [docs/known-issues.md](docs/known-issues.md) — Touch ID, Thunderbolt displays, and a few open Omarchy-Mac bugs are things you're signing up for.

## What you get
Omarchy 4 (Hyprland, Walker, Waybar, Alacritty/Ghostty, Neovim, mise, the Omarchy CLI and menu) on Arch Linux ARM, with
working GPU (OpenGL 4.6 / Vulkan 1.3 via Honeykrisp), 120 Hz internal display, speakers, mic, webcam, Wi‑Fi, Bluetooth,
suspend, brightness, battery reporting — booting alongside an untouched macOS via Apple's boot picker (hold power at boot).

## Layout
```
preflight.sh          macOS: is this machine ready? (read-only)
docs/RUNBOOK.md       step-by-step with every prompt answered
docs/known-issues.md  M1 Pro hardware gaps + open omarchy-mac bugs, with links
docs/uninstall.md     how to remove Linux and give the space back to macOS
post/verify.sh        Linux: post-install health check
post/personal.sh      Linux: your own packages/dotfiles hook (edit me)
```

## Keeping it current
`omarchy-mac` tracks upstream Omarchy closely (`omarchy-update` works as normal). Re-run `post/verify.sh` after big updates;
it checks the specific things that have regressed on Apple Silicon before.

## Sources
- Asahi feature matrix (M1 family): https://asahilinux.org/docs/platform/feature-support/m1/
- Asahi broken-software (16K page size) list: https://asahilinux.org/docs/sw/broken-software/
- Asahi partitioning cheatsheet (uninstall): https://asahilinux.org/docs/sw/partitioning-cheatsheet/
- Omarchy manual, "Omarchy on… Apple M1/M2": `manual/49-omarchy-on.md` in basecamp/omarchy
- omarchy-mac README + `docs/btrfs.md`: https://github.com/omarchy-mac/omarchy-mac
- Parallel port, useful as a second reference: https://github.com/maralcbr/omarchy-mx-mac
- Upstream aarch64 work: basecamp/omarchy PR #8039 (aarch64 guards), omacom-io/omarchy-iso `plans/aarch64-support.md` (generic ARM64 ISO, Apple Silicon explicitly out of scope)
