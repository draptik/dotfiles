# ZSA Voyager Keyboard configurations

Customization for the [ZSA Voyager Keyboard](https://www.zsa.io/voyager)

This folder contains config files for flashing the keyboard.

## History of config files

Try to add a time stamp to the binary files.

- Move `left-alt` to right bottom pinky position: `zsa_voyager_2025-11-02_OWNAa_ZPeb7z_sanity2.bin`

## German umlauts (EurKEY)

Hold `Esc` (left thumb) to activate layer 5 (`ClipLnx`):

| Key | Sends      | Result |
| --- | ---------- | ------ |
| `a` | `RAlt+A`   | ä      |
| `o` | `RAlt+O`   | ö      |
| `u` | `RAlt+U`   | ü      |
| `s` | `RAlt+S`   | ß      |

Uppercase: additionally hold `d` (Ü/Ö) or `k` (Ä) as shift (home row mods fall through).

Release the thumb last, otherwise `Esc` + letter is sent.

- Permissive hold: `zsa_voyager_2026-11-26_1_permissive_hold_Lmdrq_pjWqED_sanity3.bin`
- Umlauts on layer 5: `zsa_voyager_2026-11-26_2_umlauts_layer5_Lmdrq_eaKBXW_sanity3.bin`

## Toggle internal laptop keyboard using user systemd

Goal: disable/enable internal laptop keyboard depending on connection state of Voyager keyboard.

There are 3 files involved:

- `keyboard-watcher.service`
  - located at `~/.dotfiles/.config/systemd/user/keyboard-watcher.service`
  - the folder should be linked from `~/.config`
- `keyboard-monitor.sh`
  - this is where the actual logic resides
- `~/keyboard-watcher.log`
  - defined in `keyboard-monitor.sh` script

After making changes ensure to run the following commands (as user):

```bash
systemctl --user daemon-reload
systemctl --user restart keyboard-watcher.service
```
