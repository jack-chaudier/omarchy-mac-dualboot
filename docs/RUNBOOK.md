# Runbook — MacBook Pro 18,3 (M1 Pro) → macOS + Omarchy

Target layout: macOS keeps ~660 GB, Linux gets **300 GB**, installer reserves 38 GB for macOS updates.
Everything below is what to type and what to answer. Times are for a fast connection.

## Phase 0 — macOS (10 min)

1. Time Machine backup (or at minimum, confirm your important data is synced elsewhere).
2. Plug in power. Close other apps.
3. Preflight:
   ```bash
   cd ~/omarchy-mac && bash preflight.sh
   ```
   - `FAIL` → fix it. Common: not enough free space, APFS verify errors (run First Aid from Recovery), M3+ chip.
   - `WARN: local Time Machine snapshots` → `sudo tmutil thinlocalsnapshots / 999999999999 4`, re-run.
4. Do **not** be on a macOS 27 beta. 26.x is fine.

## Phase 1 — Asahi Alarm installer (10 min, 1 reboot)

```bash
curl https://asahi-alarm.org/installer-bootstrap.sh | sh
```
(or `bash preflight.sh --go`, which runs the same thing after the checks pass)

Answers (in the order the installer asks):
| Prompt | Answer |
|---|---|
| Main menu | `r` — Resize an existing partition to make space for a new OS |
| "Enter the new size for your existing partition" | The **new macOS size**, absolute — `preflight.sh` prints the exact number (container total − 300 GB, e.g. `694GB`). Not a delta. Must leave ≥ used + 38 GB. The installer also prints `Minimum new size: …` — cross-check against preflight's minimum. |
| "Resizing will free up X" → Continue? | `y` |
| "Resize complete. Press enter to continue." then main menu again | Enter, then `f` — Install an OS into free space (now the default) |
| "How much space should be allocated to the new OS?" | default (all of it) |
| "Choose an OS to install" | **Asahi Alarm Minimal (BTRFS)** — not the Hyprland desktop image; omarchy-mac installs its own |
| "Enter a name for your OS" | `Asahi Alarm` (this is the boot-picker label) |
| macOS admin password | yours (needed to install the boot objects) |

After it finishes it tells you to **shut down fully**, then **hold the power button** until "Loading startup options", pick the new
**Asahi Alarm** entry, and follow the on-screen prompts (one-time boot-policy setup; asks for your macOS admin password again). It
reboots into Linux.

macOS stays the default boot target. To switch OS: hold power at boot and pick the other one. (There is no `boot-to-macos`
command in omarchy-mac; `asahi-bless` can set the default from Linux if you install it.)

## Phase 2 — first Linux boot (5 min)

Log in as `root` / `root`.
```bash
nmtui        # Activate a connection → your Wi‑Fi → Quit
ping -c1 archlinux.org
```
If nmtui errors right after connecting: reboot, try again (known quirk).

## Phase 3 — Omarchy (≈15 min, 3 reboots)

Still root:
```bash
curl -fsSL https://raw.githubusercontent.com/omarchy-mac/omarchy-mac/quattro/bin/omarchy-mac-setup | bash
```
Prefer to read it first / pass flags:
```bash
curl -LO https://raw.githubusercontent.com/omarchy-mac/omarchy-mac/quattro/bin/omarchy-mac-setup
bash omarchy-mac-setup              # defaults: encrypt=yes
bash omarchy-mac-setup --no-encrypt # skip FDE and the /boot→ESP move
```
Answers (in the order the script asks):
| Prompt | Answer |
|---|---|
| `Encrypt the disk? [Y/n]` | **Y** (passphrase at boot replaces the login password) |
| `Username to create` | yours |
| `Hostname for this machine` | yours — the prompt shows a bracketed default `[current]`; Enter keeps it |
| It prints its plan, then `Start? [Y/n]` | **Y** |
| `passwd` for the new user | choose |
| "Build packages with no known aarch64 build?" (gum dialog, during the Omarchy step) | **No** (obs-studio compiles for hours then fails) |
| Disk passphrase | choose at the console during the encrypt boot; the block rewrite can be interrupted and resumes |

It moves `/boot` onto the EFI partition, encrypts root, installs Omarchy, and resumes itself on tty1 across reboots. It installs
itself to `/usr/local/bin/omarchy-mac-setup` on first run; after that:
- `omarchy-mac-setup --status` — where it is; `--step <name>` re-runs one of `boot-layout encrypt omarchy fonts autologin keymap done`
- `omarchy-mac-setup --abort` — stop the guided run (deleting `/etc/omarchy-mac-setup.conf` also stops the resume unit)
- log: `/var/log/omarchy-mac-setup.log`
- root's password is locked once your user has sudo (`--keep-root-password` to keep it)

After install Omarchy lives at `/usr/share/omarchy` (pacman package); `~/.local/share/omarchy` is the source checkout.

## Phase 4 — verify + personalize (5 min)

```bash
git clone https://github.com/jack-chaudier/omarchy-mac-dualboot ~/omarchy-mac
bash ~/omarchy-mac/post/verify.sh
getent group wheel   # must NOT contain 'alarm' (omarchy-mac #257)
bash ~/omarchy-mac/post/personal.sh   # your packages / dotfiles (edit first)
```
Then: `omarchy-setup-security-sshd` if you want SSH (Omarchy's firewall closes port 22 by default).

## Rollback / disasters
- Bad update → `omarchy snapshot restore` (snapper + `@fresh` + `@factory` snapshots; works on Apple Silicon).
- `grub rescue>` → `/boot` wasn't on the ESP before encrypting; see omarchy-mac `docs/btrfs.md`.
- Mirrors slow → `bash fix-mirrors.sh` from the omarchy-mac checkout (`~/.local/share/omarchy`).
- Remove Linux entirely → [uninstall.md](uninstall.md).
