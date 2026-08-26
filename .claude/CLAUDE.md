# omarchy-mac-dualboot
Personal wrapper around Asahi Alarm + omarchy-mac for dual-booting a MacBook Pro 18,3 (M1 Pro). We do NOT reimplement the
installer; we wrap it (preflight.sh on macOS, docs/, post/ on Linux).

- `preflight.sh` and `post/verify.sh` must stay read-only. Anything that changes the system lives in `post/personal.sh` or the runbook.
- Facts about hardware support / upstream bugs go in `docs/known-issues.md` with a link; keep the "as of" date current.
- When upstream (omarchy-mac quattro branch, asahi-alarm) changes flags/prompts, update docs/RUNBOOK.md — verify against the
  actual `bin/omarchy-mac-setup` script, don't guess.
- Test `preflight.sh` on macOS with `bash preflight.sh`; `post/*.sh` can only be run on the Linux side.
