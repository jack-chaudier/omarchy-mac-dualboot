# Removing Linux (give the space back to macOS)

There is no uninstaller. From macOS, you delete the Asahi partitions and grow the macOS container back. The wrong `diskutil`
target destroys macOS, so follow the official cheatsheet exactly:

https://asahilinux.org/docs/sw/partitioning-cheatsheet/

Summary of what it does (read the cheatsheet before running anything):
1. `diskutil list` — identify the Asahi partitions: the small `EFI - ASAHI`/stub APFS container created by the installer and the
   Linux root partition(s). **Do not** touch `disk0s1` (iBoot system container), `disk0s2` (macOS container) or `disk0s3` (recovery).
2. Delete the Linux partitions with `diskutil eraseVolume free free <identifier>` (per the cheatsheet), the stub last.
3. Grow the macOS container: `diskutil apfs resizeContainer disk0s2 0`.
4. Reboot; the boot picker no longer shows Asahi.

Save the output of `diskutil list` before and after (`diskutil list > ~/Desktop/diskutil-before.txt`).
