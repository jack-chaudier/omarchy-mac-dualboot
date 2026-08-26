# Known issues — M1 Pro (t6000) + Omarchy Mac, as of 2026-08-26

## Hardware you will not get (Asahi platform limits)
| Item | Status | Source |
|---|---|---|
| Touch ID | Unsupported, no active work | https://asahilinux.org/docs/platform/feature-support/m1/ |
| Thunderbolt / USB-C DisplayPort alt-mode (docks, external monitors over USB-C) | Dev-branch only ("fairydust"), one port, flaky hotplug — treat as **not available**. HDMI port works. | Asahi progress report 2026-02 |
| HDR | Not implemented | feature matrix |
| Notch | Hidden by default (letterboxed). `apple_dcp.show_notch=1` kernel arg shows it; omarchy-mac's bar flows around it. | feature matrix; omarchy-mac README hero |
| Ambient light sensor | Needs re-running the Asahi installer from macOS Recovery for firmware | feature matrix |

Works: GPU (OpenGL 4.6 / Vulkan 1.3), 120 Hz panel, speakers (needs lsp-plugins ≥ 1.0.20, omarchy-mac handles it), mic, webcam,
Wi‑Fi, Bluetooth, suspend, brightness, keyboard backlight, battery reporting (kernel 7.1+).

## 16 KB page size
Asahi runs a 16K-page kernel. Binaries that assume 4K pages crash with "Unsupported system page size".
- Fixed upstream: Chromium 102+, Electron built on it, jemalloc 5.3.1+, Wine 10.5+, Zig 0.14+, WebKitGTK, Emacs 28+, QEMU 8.0.5+.
- Still broken: `hardened_malloc`, Notion desktop (`notion-app`), Waydroid, some prebuilt Rust/Node native modules (older `fd` static builds, `@nx/nx-linux-arm64-gnu`).
- Escape hatch: `muvm` (4K-page microVM + FEX for x86_64 binaries).
- List: https://asahilinux.org/docs/sw/broken-software/

## Open omarchy-mac bugs relevant to a MacBook Pro (check before/after installing)
| # | Title | Impact |
|---|---|---|
| [197](https://github.com/omarchy-mac/omarchy-mac/issues/197) / [255](https://github.com/omarchy-mac/omarchy-mac/issues/255) | Wi‑Fi wedges on every resume from suspend (BCM4387); needs driver reload | Likely affects M1 Pro (BCM4387). Workaround until fixed: `sudo modprobe -r brcmfmac && sudo modprobe brcmfmac` after resume, or a systemd sleep hook |
| [216](https://github.com/omarchy-mac/omarchy-mac/issues/216) / [227](https://github.com/omarchy-mac/omarchy-mac/issues/227) | Clamshell never engages (reads `/proc/acpi`, absent on Apple Silicon) | Lid-close behaviour with external display wrong |
| [254](https://github.com/omarchy-mac/omarchy-mac/issues/254) | Backlight fails to come on automatically | Screen dark after boot/resume; use brightness keys |
| [231](https://github.com/omarchy-mac/omarchy-mac/issues/231) | Installer leaves DNS broken after switching to systemd-resolved | **Appears fixed on quattro as of 2026-08-26.** If no DNS after install: `sudo systemctl restart systemd-resolved; resolvectl status` |
| [220](https://github.com/omarchy-mac/omarchy-mac/issues/220) | Apple Silicon detection grep needs `-a`; Widevine never installed | No DRM video in Chromium until fixed |
| [217](https://github.com/omarchy-mac/omarchy-mac/issues/217) | Chromium freezes with many tabs | — |
| [257](https://github.com/omarchy-mac/omarchy-mac/issues/257) / [256](https://github.com/omarchy-mac/omarchy-mac/issues/256) | `alarm` user left in `wheel`; polkit auth failures | Only affects installs from ~2026-08-23; current quattro has `retire_asahi_admin`. Check `getent group wheel`; `sudo gpasswd -d alarm wheel` |
| [100](https://github.com/omarchy-mac/omarchy-mac/issues/100) | Trackpad too sensitive while typing | omarchy-mac's default `input.lua` already sets `tap_to_click = false` (its comment notes `disable_while_typing` alone doesn't help on Asahi) |

Packages omarchy-mac skips on aarch64 (`install/omarchy-aarch64-unavailable.packages`): `obs-studio dotnet-runtime pinta obsidian`.
Everything else in Omarchy's base set installs (mostly prebuilt from the aarch64 package repo); `mise-bin` is what quattro ships.

## macOS side
- macOS 27 changed boot-picker APFS-flag enforcement and the SMC battery ABI. Asahi patched both (installer ≥ 0.8, kernel ≥ 7.0.12).
  If you upgrade macOS to 27 later and Asahi vanishes from the boot menu, use Asahi's recovery fix tool. Stay on 26.x for now.
- Routine 26.x point updates have not been reported to break the dual boot.
- The installer needs macOS to remain installed (it manages the boot firmware).
